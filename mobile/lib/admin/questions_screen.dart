import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import '../widgets/paged_list.dart';
import 'admin_models.dart';
import 'question_form.dart';
import 'search_field.dart';

/// Adminin kendi mesleğinin soruları.
class QuestionsScreen extends StatefulWidget {
  const QuestionsScreen({super.key, required this.api});

  final ApiClient api;

  @override
  State<QuestionsScreen> createState() => _QuestionsScreenState();
}

class _QuestionsScreenState extends State<QuestionsScreen> {
  QuestionOverview? _overview;
  String? _difficulty;
  String _search = '';

  /// Değişince liste baştan yüklenir.
  int _version = 0;

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  Future<void> _loadOverview() async {
    try {
      final overview = await widget.api.questionOverview();
      if (mounted) setState(() => _overview = overview);
    } on ApiException {
      return; // Aynı hatayı tekrar deneme düğmesiyle liste gösterir.
    }
  }

  Future<void> _edit([AdminQuestion? question]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => QuestionForm(
          api: widget.api,
          question: question,
          topics: _overview?.topics ?? const [],
        ),
      ),
    );
    if (!(changed ?? false) || !mounted) return;
    setState(() => _version++);
    await _loadOverview();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_overview?.professionName ?? 'Sorular')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _edit,
      icon: const Icon(Icons.add),
      label: const Text('Soru ekle'),
    ),
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_overview case final overview?) _Stock(overview),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: SearchField(
            hint: 'Soru veya konu ara',
            onSearch: (text) => setState(() => _search = text),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            spacing: 8,
            children: [
              for (final value in [null, ...difficulties])
                ChoiceChip(
                  label: Text(value == null ? 'Tümü' : difficultyLabel(value)),
                  selected: _difficulty == value,
                  onSelected: (_) => setState(() => _difficulty = value),
                ),
            ],
          ),
        ),
        Expanded(
          child: PagedList<AdminQuestion>(
            key: ValueKey((_version, _difficulty, _search)),
            bottomPadding: 96,
            emptyText: _search.isEmpty && _difficulty == null
                ? 'Bu meslekte henüz soru yok.'
                : 'Eşleşen soru yok.',
            fetch: (page) =>
                widget.api.adminQuestions(page, difficulty: _difficulty, search: _search),
            itemBuilder: (context, question) => ListTile(
              title: Text(question.text, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(
                '${question.topic}, ${difficultyLabel(question.difficulty).toLowerCase()}'
                '${question.isActive ? '' : ' (pasif)'}',
              ),
              onTap: () => _edit(question),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Stock extends StatelessWidget {
  const _Stock(this.overview);

  final QuestionOverview overview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final missing = [
      for (final s in overview.stock)
        if (s.active < s.required)
          '${s.required - s.active} ${difficultyLabel(s.difficulty).toLowerCase()}',
    ];
    return Container(
      width: double.infinity,
      color: theme.colorScheme.surfaceContainerHigh,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            [for (final s in overview.stock) '${difficultyLabel(s.difficulty)}: ${s.active}']
                .join('   '),
            style: theme.textTheme.titleSmall,
          ),
          if (!overview.isPlayable)
            Text('Maç başlaması için ${missing.join(', ')} aktif soru daha gerekiyor.'),
        ],
      ),
    );
  }
}
