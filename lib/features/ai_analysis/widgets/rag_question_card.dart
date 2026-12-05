import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/constants/app_text_styles.dart';
import '../data/rag_service.dart';
import 'section_card.dart';

class RagQuestionCard extends StatefulWidget {
  const RagQuestionCard({super.key});
  @override
  State<RagQuestionCard> createState() => _RagQuestionCardState();
}

class _RagQuestionCardState extends State<RagQuestionCard> {
  final _controller = TextEditingController();
  RagAnswer? _answer;
  String? _error;
  bool _loading = false;

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  Future<void> _ask() async {
    final question = _controller.text.trim();
    if (question.isEmpty || _loading) return;
    setState(() { _loading = true; _error = null; });
    try {
      final answer = await const RagService().ask(question);
      if (mounted) setState(() { _answer = answer; _loading = false; });
    } on RagException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) => SectionCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Ask the thesis assistant', style: AppTextStyles.sectionTitle.copyWith(color: AppColors.navy)),
          const SizedBox(height: AppConstants.spacingSmall),
          Text('Answers are restricted to the three indexed cephalometry PDFs.', style: AppTextStyles.caption),
          const SizedBox(height: AppConstants.spacingMedium),
          Row(children: [
            Expanded(child: TextField(controller: _controller, minLines: 1, maxLines: 3, onSubmitted: (_) => _ask(), decoration: const InputDecoration(hintText: 'Ex: Quelles sont les normes de Tweed ?'))),
            const SizedBox(width: AppConstants.spacingSmall),
            FilledButton.icon(onPressed: _loading ? null : _ask, icon: _loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.question_answer_outlined), label: const Text('Ask')),
          ]),
          if (_error != null) ...[const SizedBox(height: AppConstants.spacingSmall), Text(_error!, style: const TextStyle(color: AppColors.error))],
          if (_answer != null) ...[
            const SizedBox(height: AppConstants.spacingMedium),
            Text(_answer!.answer, style: AppTextStyles.body.copyWith(color: AppColors.navy)),
            for (final detail in _answer!.details) Text('${detail['label'] ?? ''}: ${detail['value'] ?? ''} (p. ${detail['source_page'] ?? '?'})', style: AppTextStyles.caption),
            if (_answer!.sources.isNotEmpty) ...[const SizedBox(height: 4), Text('Sources: ${_answer!.sources.join(' · ')}', style: AppTextStyles.caption)],
            if (_answer!.confidenceNote.isNotEmpty) Text(_answer!.confidenceNote, style: AppTextStyles.caption),
          ],
        ]),
      );
}
