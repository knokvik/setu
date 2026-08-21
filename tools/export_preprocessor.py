#!/usr/bin/env python3
"""Export the NeMo TorchScript preprocessor to a flat binary the native ASR
engines can read without PyTorch.

`assets/preprocessor.ts` is an `AudioToMelSpectrogramPreprocessor` traced by
NeMo. Its forward pass is fully recoverable from the TorchScript archive, so
rather than shipping a second ONNX graph we extract the only two pieces of
learned/derived state it holds -- the analysis window and the mel filterbank --
plus the scalar constants, and reimplement the arithmetic natively.

Reading the archive directly (zipfile + pickle) keeps this tool dependency-free:
it runs on a plain CPython with no torch installed.

Usage:
    python3 tools/export_preprocessor.py \
        indic_conformer_model/assets/preprocessor.ts \
        indic_conformer_model/assets/preprocessor.bin
"""

from __future__ import annotations

import argparse
import io
import pickle
import re
import struct
import sys
import zipfile

MAGIC = b"SETUPREP"
VERSION = 1
SAMPLE_RATE = 16000

# The traced forward pass, for reference (see README of this tool):
#   lengths  = length // hop + 1
#   waveform = x - preemph * pad(x, [1, 0])[:, :-1]
#   padded   = reflect_pad(waveform, n_fft // 2)
#   spec     = |stft(padded, n_fft, hop, win_length, window, center=False)| ** 2
#   mel      = (spec^T @ filters)^T
#   feats    = log(mel + log_zero_guard)
#   feats    = (feats - mean_t) / (std_t + std_eps)   # masked to `lengths`


class _ConstantUnpickler(pickle.Unpickler):
    """Resolves the `torch._utils._rebuild_tensor_v2` graph in constants.pkl
    into plain (storage_key, dtype, offset, shape) descriptors."""

    def __init__(self, data: bytes, archive: zipfile.ZipFile, prefix: str):
        super().__init__(io.BytesIO(data))
        self._archive = archive
        self._prefix = prefix

    def find_class(self, module: str, name: str):
        if name == "_rebuild_tensor_v2":
            return _rebuild_tensor
        if name.endswith("Storage"):
            return _storage_kind(name)
        if module == "collections" and name == "OrderedDict":
            return dict
        raise pickle.UnpicklingError(f"unexpected global {module}.{name}")

    def persistent_load(self, pid):
        # ('storage', <storage cls>, key, location, numel)
        _, storage_cls, key, _location, numel = pid
        raw = self._archive.read(f"{self._prefix}/constants/{key}")
        return _Storage(storage_cls, raw, numel)


class _Storage:
    def __init__(self, kind, raw: bytes, numel: int):
        self.kind = kind
        self.raw = raw
        self.numel = numel


def _storage_kind(name: str) -> str:
    return {
        "FloatStorage": "f",
        "DoubleStorage": "d",
        "LongStorage": "q",
        "IntStorage": "i",
        "HalfStorage": "e",
    }[name]


def _rebuild_tensor(storage: _Storage, offset: int, shape, stride, *_rest):
    fmt = storage.kind
    itemsize = struct.calcsize(f"<{fmt}")
    count = 1
    for dim in shape:
        count *= dim
    if count == 0:
        count = storage.numel
    start = offset * itemsize
    values = struct.unpack_from(f"<{count}{fmt}", storage.raw, start)
    return _Tensor(tuple(shape), list(values))


class _Tensor:
    def __init__(self, shape, values):
        self.shape = shape
        self.values = values

    def item(self):
        if len(self.values) != 1:
            raise ValueError(f"tensor of shape {self.shape} is not a scalar")
        return self.values[0]

    def __repr__(self):  # pragma: no cover - debugging aid
        return f"_Tensor(shape={self.shape}, n={len(self.values)})"


def _archive_prefix(archive: zipfile.ZipFile) -> str:
    for name in archive.namelist():
        if name.endswith("/constants.pkl"):
            return name[: -len("/constants.pkl")]
    raise SystemExit("preprocessor.ts does not look like a TorchScript archive")


def _traced_source(archive: zipfile.ZipFile, prefix: str) -> str:
    for name in archive.namelist():
        if name.startswith(f"{prefix}/code/") and name.endswith(".py"):
            return archive.read(name).decode()
    raise SystemExit("no traced forward pass found in preprocessor.ts")


def _stft_args(source: str) -> tuple[int, int, int]:
    """Pull (n_fft, hop_length, win_length) out of the traced torch.stft call."""
    match = re.search(r"torch\.stft\([^,]+,\s*(\d+),\s*(\d+),\s*(\d+)", source)
    if not match:
        raise SystemExit("could not locate torch.stft in the traced graph")
    return int(match.group(1)), int(match.group(2)), int(match.group(3))


def _reflect_pad(source: str) -> int:
    match = re.search(r'torch\.pad\([^,]+,\s*\[(\d+),\s*(\d+)\],\s*"reflect"', source)
    if not match:
        raise SystemExit("could not locate the reflect pad in the traced graph")
    left, right = int(match.group(1)), int(match.group(2))
    if left != right:
        raise SystemExit(f"asymmetric reflect pad ({left}, {right}) is not supported")
    return left


def _constant_index(source: str, pattern: str) -> int:
    match = re.search(pattern, source)
    if not match:
        raise SystemExit(f"could not resolve constant for /{pattern}/")
    return int(match.group(1))


def export(ts_path: str, out_path: str) -> None:
    with zipfile.ZipFile(ts_path) as archive:
        prefix = _archive_prefix(archive)
        source = _traced_source(archive, prefix)
        constants = _ConstantUnpickler(
            archive.read(f"{prefix}/constants.pkl"), archive, prefix
        ).load()

    n_fft, hop_length, win_length = _stft_args(source)
    pad_left = _reflect_pad(source)

    # Constants are referenced positionally in the traced graph; resolve each by
    # the expression it appears in so a re-export with a different ordering
    # still produces a correct pack.
    preemph = constants[_constant_index(source, r"torch\.mul\(torch\.slice\(_\d+, 1, 0, -1\), CONSTANTS\.c(\d+)\)")].item()
    window = constants[_constant_index(source, r"torch\.stft\([^)]*?CONSTANTS\.c(\d+)")]
    mel_filters = constants[_constant_index(source, r"torch\.matmul\(torch\.transpose\(specgram, -1, -2\), CONSTANTS\.c(\d+)\)")]
    log_guard = constants[_constant_index(source, r"features0 = torch\.add\(features, CONSTANTS\.c(\d+)\)")].item()
    std_eps = constants[_constant_index(source, r"torch\.div\(_\d+, torch\.add\(stds, CONSTANTS\.c(\d+)\)\)")].item()

    if len(window.values) != win_length:
        raise SystemExit(
            f"window length {len(window.values)} does not match win_length {win_length}"
        )
    n_freq = n_fft // 2 + 1
    if len(mel_filters.values) % n_freq != 0:
        raise SystemExit("mel filterbank is not a multiple of the frequency bin count")
    n_mels = len(mel_filters.values) // n_freq

    header = MAGIC + struct.pack(
        "<9I3f",
        VERSION,
        SAMPLE_RATE,
        n_fft,
        hop_length,
        win_length,
        n_mels,
        n_freq,
        pad_left,
        0,  # reserved
        preemph,
        log_guard,
        std_eps,
    )
    body = struct.pack(f"<{win_length}f", *window.values)
    body += struct.pack(f"<{len(mel_filters.values)}f", *mel_filters.values)

    with open(out_path, "wb") as handle:
        handle.write(header)
        handle.write(body)

    print(
        f"wrote {out_path}\n"
        f"  sample_rate={SAMPLE_RATE} n_fft={n_fft} hop={hop_length} "
        f"win={win_length} n_mels={n_mels} n_freq={n_freq}\n"
        f"  reflect_pad={pad_left} preemph={preemph} "
        f"log_zero_guard={log_guard} std_eps={std_eps}\n"
        f"  bytes={len(header) + len(body)}",
        file=sys.stderr,
    )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("preprocessor_ts")
    parser.add_argument("output_bin")
    args = parser.parse_args()
    export(args.preprocessor_ts, args.output_bin)


if __name__ == "__main__":
    main()
