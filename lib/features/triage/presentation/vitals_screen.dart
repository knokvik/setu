import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../l10n/app_localizations.dart';

/// Phase 3.5 — respiratory-rate tap counter with a 60-second timer.
///
/// Counting breaths for a full minute is the measurement ASHAs get wrong most
/// often, usually by counting for 15 seconds and multiplying. The timer runs
/// the full 60 seconds and the count is the raw number of taps, so the value
/// that reaches the engine is the one that was actually observed.
class RespiratoryRateCounterScreen extends StatefulWidget {
  const RespiratoryRateCounterScreen({super.key});

  @override
  State<RespiratoryRateCounterScreen> createState() => _RespiratoryRateCounterScreenState();
}

class _RespiratoryRateCounterScreenState extends State<RespiratoryRateCounterScreen> {
  static const _duration = Duration(seconds: 60);

  Timer? _timer;
  int _taps = 0;
  int _secondsLeft = 60;
  bool _running = false;
  bool _finished = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      _running = true;
      _finished = false;
      _taps = 0;
      _secondsLeft = 60;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        _secondsLeft = _secondsLeft - 1;
        if (_secondsLeft <= 0) {
          timer.cancel();
          _running = false;
          _finished = true;
        }
      });
    });
  }

  void _tap() {
    if (!_running) return;
    setState(() => _taps++);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final progress = 1 - (_secondsLeft / _duration.inSeconds);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.qRespiratoryRate)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.qRespiratoryRate, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 20),
              LinearProgressIndicator(value: _running || _finished ? progress : 0, minHeight: 10),
              const SizedBox(height: 12),
              Text(
                '$_secondsLeft s',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: GestureDetector(
                  onTap: _tap,
                  child: Container(
                    decoration: BoxDecoration(
                      color: _running ? AppTheme.teal.withValues(alpha: .12) : const Color(0xFFF1F3F5),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: _running ? AppTheme.teal : Colors.black12,
                        width: _running ? 2.5 : 1,
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '$_taps',
                            style: const TextStyle(fontSize: 76, fontWeight: FontWeight.w900),
                          ),
                          Text(l10n.breathsMinute, style: const TextStyle(fontSize: 18)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (!_running && !_finished)
                PrimaryAction(label: l10n.next, icon: Icons.play_arrow_rounded, onPressed: _start),
              if (_finished) ...[
                PrimaryAction(
                  label: l10n.finishAndSave,
                  onPressed: () => Navigator.of(context).pop(_taps),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _start,
                  style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  child: Text(l10n.tryAgain),
                ),
              ],
              const SizedBox(height: 12),
              const DisclaimerBanner(),
            ],
          ),
        ),
      ),
    );
  }
}
