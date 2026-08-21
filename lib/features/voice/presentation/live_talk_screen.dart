import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/theme/app_theme.dart';
import '../../../localization/language_switcher.dart';
import '../../triage/data/services/permission_service.dart';
import '../../triage/presentation/providers.dart';
import '../../../services/model_repository.dart';
import '../application/live_talk_controller.dart';
import '../domain/voice_models.dart';
import 'voice_pack_settings_screen.dart';

class LiveTalkScreen extends ConsumerWidget {
  const LiveTalkScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(liveTalkControllerProvider);
    final state = controller.state;
    final packState = ref.watch(modelRepositoryStateProvider).valueOrNull ??
        ref.watch(modelRepositoryProvider).state;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Talk'),
        actions: const [Padding(padding: EdgeInsets.only(right: 12), child: LanguageSwitcher())],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _PackBanner(state: packState),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: _LanguageCard(controller: controller, session: state.session),
            ),
            Expanded(
              child: state.turns.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(28),
                        child: Text(
                          'Choose a language side, speak, and show the transcript to the other person. Live Talk does not submit triage.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 17, height: 1.4, color: Colors.black54),
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      itemCount: state.turns.length,
                      itemBuilder: (context, index) => _TurnCard(
                        turn: state.turns[index],
                        onSpeak: () => controller.speak(state.turns[index]),
                      ),
                    ),
            ),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Card(
                  color: const Color(0xFFFFF5E3),
                  child: ListTile(
                    leading: const Icon(Icons.keyboard_alt_rounded, color: AppTheme.yellow),
                    title: const Text('Manual fallback available'),
                    subtitle: Text(state.error!),
                  ),
                ),
              ),
            _ManualTalkEntry(controller: controller, state: state),
            _MicControls(controller: controller, state: state),
          ],
        ),
      ),
    );
  }
}

class _ManualTalkEntry extends StatefulWidget {
  const _ManualTalkEntry({required this.controller, required this.state});

  final LiveTalkController controller;
  final LiveTalkState state;

  @override
  State<_ManualTalkEntry> createState() => _ManualTalkEntryState();
}

class _ManualTalkEntryState extends State<_ManualTalkEntry> {
  final _textController = TextEditingController();
  TalkSide _side = TalkSide.myLanguage;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
    child: Row(
      children: [
        DropdownButton<TalkSide>(
          value: _side,
          items: [
            DropdownMenuItem(value: TalkSide.myLanguage, child: Text(widget.state.session.myLanguage.toUpperCase())),
            DropdownMenuItem(value: TalkSide.otherLanguage, child: Text(widget.state.session.otherLanguage.toUpperCase())),
          ],
          onChanged: (value) => setState(() => _side = value ?? _side),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _textController,
            decoration: const InputDecoration(hintText: 'Type a message'),
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _add(),
          ),
        ),
        IconButton(onPressed: _add, icon: const Icon(Icons.send_rounded)),
      ],
    ),
  );

  void _add() {
    widget.controller.addManualTurn(side: _side, text: _textController.text);
    _textController.clear();
  }
}

class _PackBanner extends StatelessWidget {
  const _PackBanner({required this.state});

  final ModelRepositoryState state;

  @override
  Widget build(BuildContext context) {
    if (state.status == ModelRepositoryStatus.ready) {
      return const SizedBox.shrink();
    }
    return MaterialBanner(
      content: Text(
        state.status == ModelRepositoryStatus.downloading
            ? 'Voice pack downloading…'
            : 'Voice pack not ready. You can still type manually.',
      ),
      leading: const Icon(Icons.info_outline_rounded),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const VoicePackSettingsScreen()),
          ),
          child: const Text('Voice settings'),
        ),
      ],
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({required this.controller, required this.session});

  final LiveTalkController controller;
  final LanguageSession session;

  @override
  Widget build(BuildContext context) {
    Widget selector(String label, String value, ValueChanged<String?> onChanged) => Expanded(
      child: DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final language in voiceLanguages)
            DropdownMenuItem(value: language.code, child: Text(language.nativeName)),
        ],
        onChanged: onChanged,
      ),
    );

    return Row(
      children: [
        selector('My language', session.myLanguage, (value) {
          if (value != null) controller.setMyLanguage(value);
        }),
        IconButton(
          tooltip: 'Swap languages',
          onPressed: controller.swapLanguages,
          icon: const Icon(Icons.swap_horiz_rounded),
        ),
        selector('Other language', session.otherLanguage, (value) {
          if (value != null) controller.setOtherLanguage(value);
        }),
      ],
    );
  }
}

class _MicControls extends StatelessWidget {
  const _MicControls({required this.controller, required this.state});

  final LiveTalkController controller;
  final LiveTalkState state;

  @override
  Widget build(BuildContext context) {
    final active = state.activeSide;
    final busy = state.status == MicStatus.processing;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      child: active == null
          ? Row(
              children: [
                Expanded(child: _TalkButton(label: 'Speak in my language', icon: Icons.mic_rounded, onTap: () => _start(context, TalkSide.myLanguage))),
                const SizedBox(width: 10),
                Expanded(child: _TalkButton(label: 'Speak in other language', icon: Icons.record_voice_over_rounded, onTap: () => _start(context, TalkSide.otherLanguage))),
              ],
            )
          : Row(
              children: [
                Expanded(child: _TalkButton(label: busy ? 'Processing…' : 'Stop ${active == TalkSide.myLanguage ? 'my' : 'other'} side', icon: busy ? Icons.hourglass_top_rounded : Icons.stop_rounded, onTap: busy ? null : controller.stop, color: AppTheme.red)),
                const SizedBox(width: 10),
                OutlinedButton(
                  onPressed: busy ? null : controller.cancel,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 54),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                  ),
                  child: const Text('Cancel'),
                ),
              ],
            ),
    );
  }

  Future<void> _start(BuildContext context, TalkSide side) async {
    final permission = await PermissionService().requestMicrophone();
    if (permission != PermissionStatus.granted) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Microphone permission is required.')));
      }
      return;
    }
    await controller.start(side);
  }
}

class _TalkButton extends StatelessWidget {
  const _TalkButton({required this.label, required this.icon, required this.onTap, this.color = AppTheme.teal});

  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onTap,
    style: FilledButton.styleFrom(
      backgroundColor: color,
      minimumSize: const Size(0, 54),
    ),
    icon: Icon(icon),
    label: Text(label, textAlign: TextAlign.center),
  );
}

class _TurnCard extends StatelessWidget {
  const _TurnCard({required this.turn, required this.onSpeak});

  final TalkTurn turn;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final mine = turn.side == TalkSide.myLanguage;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Card(
        color: mine ? const Color(0xFFE7F4EF) : Colors.white,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${mine ? 'My language' : 'Other language'} · ${turn.language.toUpperCase()}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.teal)),
                    const SizedBox(height: 4),
                    Text(turn.text, style: const TextStyle(fontSize: 17, height: 1.3)),
                  ],
                ),
              ),
              IconButton(onPressed: onSpeak, icon: const Icon(Icons.volume_up_rounded)),
            ],
          ),
        ),
      ),
    );
  }
}
