import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import 'model_repository.dart';

/// Debug-only side door for loading a model pack from local storage.
///
/// Field devices get their pack from [ModelRepository.downloadModel]. During
/// development the 700 MB pack is usually already sitting on the machine, and
/// re-downloading it per install is wasteful — hence this picker.
///
/// It must not exist in a release build. Two things enforce that:
///
///  * every entry point returns immediately unless [kDebugMode], so even a
///    mis-wired call site is inert in profile and release; and
///  * [isAvailable] is a compile-time-known `false` in release, so the tree
///    shaker drops the `file_picker` call and the UI that guards on it.
///
/// The chosen path is consumed once, by
/// [ModelRepository.installFromDirectory], which copies and checksum-verifies
/// the files into the fixed internal path. It is never persisted and never
/// reaches a native engine: after a successful pick the engine still reads
/// [ModelRepository.getModelPath], exactly as in production.
abstract final class DebugModelPicker {
  /// False in profile and release builds.
  static bool get isAvailable => kDebugMode;

  /// Prompts for a pack directory and installs it.
  ///
  /// Returns a [DebugPickOutcome] describing what happened so the caller can
  /// show a message; it never throws.
  static Future<DebugPickOutcome> pickAndInstall(ModelRepository repository) async {
    if (!kDebugMode) {
      return const DebugPickOutcome(
        DebugPickStatus.unavailable,
        'The model folder picker is a debug-only tool.',
      );
    }
    try {
      final selected = await FilePicker.platform.getDirectoryPath(
        dialogTitle: 'Choose the IndicConformer pack folder (contains config.json)',
      );
      if (selected == null) {
        return const DebugPickOutcome(DebugPickStatus.cancelled, 'No folder chosen.');
      }
      final installed = await repository.installFromDirectory(selected);
      if (!installed) {
        return DebugPickOutcome(
          DebugPickStatus.rejected,
          repository.state.error ??
              'The folder is incomplete or a file failed checksum verification.',
        );
      }
      return const DebugPickOutcome(
        DebugPickStatus.installed,
        'Model pack copied into app storage and verified.',
      );
    } on Object catch (error) {
      return DebugPickOutcome(DebugPickStatus.rejected, 'Picker failed: $error');
    }
  }
}

enum DebugPickStatus { installed, cancelled, rejected, unavailable }

class DebugPickOutcome {
  const DebugPickOutcome(this.status, this.message);

  final DebugPickStatus status;
  final String message;

  bool get isInstalled => status == DebugPickStatus.installed;
}
