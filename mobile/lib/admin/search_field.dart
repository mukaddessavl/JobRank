import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Yazma durunca arar.
class SearchField extends StatefulWidget {
  const SearchField({super.key, required this.hint, required this.onSearch});

  final String hint;
  final ValueChanged<String> onSearch;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  Timer? _debounce;
  String _last = '';

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _search(String value) {
    _debounce?.cancel();
    final text = value.trim();
    if (text == _last) return;
    _last = text;
    widget.onSearch(text);
  }

  @override
  Widget build(BuildContext context) => TextField(
    decoration: InputDecoration(
      hintText: widget.hint,
      prefixIcon: const Icon(Icons.search),
      isDense: true,
      counterText: '',
    ),
    maxLength: 100,
    textInputAction: TextInputAction.search,
    onChanged: (value) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 500), () => _search(value));
    },
    onSubmitted: _search,
  );
}
