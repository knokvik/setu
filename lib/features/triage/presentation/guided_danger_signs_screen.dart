import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_widgets.dart';
import '../domain/models.dart';
import 'providers.dart';
import 'vitals_screen.dart';

class GuidedDangerSignsScreen extends ConsumerStatefulWidget {
  const GuidedDangerSignsScreen({super.key});

  @override
  ConsumerState<GuidedDangerSignsScreen> createState() => _GuidedDangerSignsScreenState();
}

class _GuidedDangerSignsScreenState extends ConsumerState<GuidedDangerSignsScreen> {
  int _index = 0;

  final _questions = const [
    _DangerQuestion('unableToDrink', 'Can the child drink or breastfeed?', 'मुलाला पाणी किंवा दूध पिता येते का?', Icons.local_drink_rounded),
    _DangerQuestion('vomitsEverything', 'Does the child vomit everything?', 'मुलाला सगळे उलटी होते का?', Icons.sick_rounded),
    _DangerQuestion('convulsions', 'Has the child had convulsions?', 'मुलाला आकडी आली आहे का?', Icons.bolt_rounded),
    _DangerQuestion('convulsingNow', 'Is the child convulsing now?', 'मुलाला आत्ता आकडी येत आहे का?', Icons.flash_on_rounded),
    _DangerQuestion('lethargic', 'Is the child very sleepy or difficult to wake?', 'मूल खूप झोपाळू आहे का?', Icons.bedtime_rounded),
    _DangerQuestion('chestIndrawing', 'Does the chest pull in while breathing?', 'श्वास घेताना छाती आत ओढली जाते का?', Icons.air_rounded),
    _DangerQuestion('stridorWhenCalm', 'Is there a harsh sound when the child is calm?', 'मूल शांत असताना श्वासाला कर्कश आवाज आहे का?', Icons.volume_up_rounded),
    _DangerQuestion('diarrhoea', 'Does the child have diarrhoea?', 'मुलाला जुलाब आहेत का?', Icons.water_drop_rounded),
  ];

  Answer _currentAnswer(SymptomChecklist symptoms) => switch (_questions[_index].key) {
    'unableToDrink' => symptoms.unableToDrink,
    'vomitsEverything' => symptoms.vomitsEverything,
    'convulsions' => symptoms.convulsions,
    'convulsingNow' => symptoms.convulsingNow,
    'lethargic' => symptoms.lethargic,
    'chestIndrawing' => symptoms.chestIndrawing,
    'stridorWhenCalm' => symptoms.stridorWhenCalm,
    'diarrhoea' => symptoms.diarrhoea,
    _ => Answer.unknown,
  };

  void _answer(Answer answer) {
    final symptoms = ref.read(draftProvider).symptoms;
    final key = _questions[_index].key;
    final updated = switch (key) {
      'unableToDrink' => symptoms.copyWith(unableToDrink: answer),
      'vomitsEverything' => symptoms.copyWith(vomitsEverything: answer),
      'convulsions' => symptoms.copyWith(convulsions: answer),
      'convulsingNow' => symptoms.copyWith(convulsingNow: answer),
      'lethargic' => symptoms.copyWith(lethargic: answer),
      'chestIndrawing' => symptoms.copyWith(chestIndrawing: answer),
      'stridorWhenCalm' => symptoms.copyWith(stridorWhenCalm: answer),
      'diarrhoea' => symptoms.copyWith(diarrhoea: answer),
      _ => symptoms,
    };
    ref.read(draftProvider.notifier).setSymptoms(updated);
    if (_index < _questions.length - 1) {
      setState(() => _index++);
    } else {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const VitalsScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final question = _questions[_index];
    final answer = _currentAnswer(ref.watch(draftProvider).symptoms);
    return Scaffold(
      appBar: AppBar(title: const Text('Danger signs / धोक्याची चिन्हे')),
      body: SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 24), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ProgressHeader(current: _index + 2, total: _questions.length + 2),
        const SizedBox(height: 36),
        Center(child: Container(width: 92, height: 92, decoration: BoxDecoration(color: const Color(0xFFE7F4EF), borderRadius: BorderRadius.circular(28)), child: Icon(question.icon, size: 48, color: AppTheme.teal))),
        const SizedBox(height: 28),
        Text(question.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 10),
        Text(question.marathi, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppTheme.teal)),
        const SizedBox(height: 12),
        const Text('Ask the caregiver, observe the child, then choose one answer.', style: TextStyle(color: Colors.black54)),
        const Spacer(),
        _AnswerButton(label: 'Yes / होय', icon: Icons.check_circle_outline_rounded, selected: answer == Answer.yes, color: AppTheme.red, onTap: () => _answer(Answer.yes)),
        const SizedBox(height: 12),
        _AnswerButton(label: 'No / नाही', icon: Icons.cancel_outlined, selected: answer == Answer.no, color: AppTheme.green, onTap: () => _answer(Answer.no)),
        const SizedBox(height: 12),
        _AnswerButton(label: 'Unknown / माहीत नाही', icon: Icons.help_outline_rounded, selected: answer == Answer.unknown, color: AppTheme.yellow, onTap: () => _answer(Answer.unknown)),
      ]))),
    );
  }
}

class _DangerQuestion {
  const _DangerQuestion(this.key, this.title, this.marathi, this.icon);
  final String key;
  final String title;
  final String marathi;
  final IconData icon;
}

class _AnswerButton extends StatelessWidget {
  const _AnswerButton({required this.label, required this.icon, required this.selected, required this.color, required this.onTap});
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: double.infinity, height: 62, child: OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, color: color),
      label: Text(label, style: TextStyle(color: color, fontSize: 18, fontWeight: FontWeight.w800)),
      style: OutlinedButton.styleFrom(backgroundColor: selected ? color.withValues(alpha: .12) : Colors.white, side: BorderSide(color: selected ? color : Colors.black26, width: selected ? 2.5 : 1.2)),
    ));
  }
}
