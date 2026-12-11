import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import 'admin_form.dart';
import 'admin_models.dart';

class QuestionForm extends StatefulWidget {
  const QuestionForm({super.key, required this.api, required this.topics, this.question});

  final ApiClient api;
  final List<String> topics;
  final AdminQuestion? question;

  @override
  State<QuestionForm> createState() => _QuestionFormState();
}

class _QuestionFormState extends State<QuestionForm> {
  late final _topic = TextEditingController(text: widget.question?.topic);
  final _topicFocus = FocusNode();
  late final _text = TextEditingController(text: widget.question?.text);
  late final _options = [
    for (var i = 0; i < 4; i++) TextEditingController(text: widget.question?.options[i]),
  ];
  late final _explanation = TextEditingController(text: widget.question?.explanation);
  late String _difficulty = widget.question?.difficulty ?? difficulties.first;
  late int? _correct = widget.question?.correctOption;
  late bool _active = widget.question?.isActive ?? true;

  @override
  void dispose() {
    for (final controller in [_topic, _text, ..._options, _explanation]) {
      controller.dispose();
    }
    _topicFocus.dispose();
    super.dispose();
  }

  String? _validateOption(int index, String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Şıkkı yaz.';
    final repeated = _options.indexed.any((o) => o.$1 != index && o.$2.text.trim() == text);
    return repeated ? 'Bu şık başka bir şıkla aynı.' : null;
  }

  Iterable<String> _suggestTopics(TextEditingValue value) {
    final text = value.text.trim().toLowerCase();
    return widget.topics.where((t) => t.toLowerCase().contains(text) && t != value.text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final id = widget.question?.id;
    return AdminForm(
      title: id == null ? 'Soru ekle' : 'Soruyu düzenle',
      deletePrompt: 'Soru kalıcı olarak silinir.',
      onDelete: id == null ? null : () => widget.api.deleteQuestion(id),
      onSave: () => widget.api.saveQuestion(
        AdminQuestion(
          id: id,
          topic: _topic.text.trim(),
          difficulty: _difficulty,
          text: _text.text.trim(),
          options: [for (final option in _options) option.text.trim()],
          correctOption: _correct!,
          explanation: _explanation.text.trim(),
          isActive: _active,
        ),
      ),
      builder: (markChanged) => [
        RawAutocomplete<String>(
          textEditingController: _topic,
          focusNode: _topicFocus,
          optionsBuilder: _suggestTopics,
          onSelected: (_) => markChanged(),
          fieldViewBuilder: (context, controller, focusNode, _) => TextFormField(
            controller: controller,
            focusNode: focusNode,
            maxLength: 60,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Konu',
              helperText: 'Maçtaki sorular konulara dengeli dağıtılır.',
            ),
            validator: minLength(2),
          ),
          optionsViewBuilder: (context, onSelected, options) => Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 3,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  children: [
                    for (final option in options)
                      ListTile(title: Text(option), onTap: () => onSelected(option)),
                  ],
                ),
              ),
            ),
          ),
        ),
        SegmentedButton<String>(
          segments: [
            for (final value in difficulties)
              ButtonSegment(value: value, label: Text(difficultyLabel(value))),
          ],
          selected: {_difficulty},
          onSelectionChanged: (selection) {
            setState(() => _difficulty = selection.single);
            markChanged();
          },
        ),
        TextFormField(
          controller: _text,
          maxLength: 1000,
          minLines: 2,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Soru'),
          validator: minLength(5),
        ),
        FormField<int>(
          validator: (_) => _correct == null ? 'Doğru şıkkın yanındaki daireyi işaretle.' : null,
          builder: (field) => RadioGroup<int>(
            groupValue: _correct,
            onChanged: (value) {
              setState(() => _correct = value);
              field.didChange(value);
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Text('Şıklar, doğru olanı işaretle', style: theme.textTheme.titleSmall),
                for (final (i, option) in _options.indexed)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        label: '${'ABCD'[i]} şıkkı doğru',
                        child: Radio<int>(value: i),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: TextFormField(
                          controller: option,
                          maxLength: 300,
                          minLines: 1,
                          maxLines: 3,
                          decoration: InputDecoration(labelText: 'ABCD'[i], counterText: ''),
                          validator: (value) => _validateOption(i, value),
                        ),
                      ),
                    ],
                  ),
                if (field.errorText case final error?)
                  Text(error, style: TextStyle(color: theme.colorScheme.error)),
              ],
            ),
          ),
        ),
        TextFormField(
          controller: _explanation,
          maxLength: 1000,
          minLines: 2,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Açıklama',
            helperText: 'Maç bitince doğru cevapla gösterilir.',
          ),
          validator: minLength(3),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Maçlarda sorulsun'),
          value: _active,
          onChanged: (value) {
            setState(() => _active = value);
            markChanged();
          },
        ),
      ],
    );
  }
}
