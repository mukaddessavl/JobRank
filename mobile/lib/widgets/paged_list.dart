import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../api/models.dart';
import 'status_views.dart';

/// Aşağı kaydırdıkça sonraki sayfayı getiren, çekince yenilenen liste.
class PagedList<T> extends StatefulWidget {
  const PagedList({
    super.key,
    required this.fetch,
    required this.itemBuilder,
    required this.emptyText,
    this.bottomPadding = 8,
  });

  final Future<Paged<T>> Function(int page) fetch;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyText;
  final double bottomPadding;

  @override
  State<PagedList<T>> createState() => _PagedListState<T>();
}

class _PagedListState<T> extends State<PagedList<T>> {
  List<T> _items = const [];
  int _nextPage = 1;
  bool _hasMore = true;
  bool _loading = false;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool refresh = false}) async {
    if (_loading || (!refresh && !_hasMore)) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    final page = refresh ? 1 : _nextPage;
    try {
      final result = await widget.fetch(page);
      if (!mounted) return;
      setState(() {
        _items = refresh ? result.items : [..._items, ...result.items];
        _nextPage = page + 1;
        _hasMore = result.items.isNotEmpty && _items.length < result.totalCount;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_items.isEmpty) {
      if (_error case final error?) return ErrorRetry(error: error, onRetry: _load);
      if (_hasMore) return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: () => _load(refresh: true),
      child: _items.isEmpty
          ? CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [SliverFillRemaining(child: EmptyMessage(widget.emptyText))],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(top: 8, bottom: widget.bottomPadding),
              itemCount: _items.length + (_hasMore ? 1 : 0),
              itemBuilder: (context, index) {
                if (index < _items.length) return widget.itemBuilder(context, _items[index]);
                if (_error case final error?) return ErrorRetry(error: error, onRetry: _load);
                WidgetsBinding.instance.addPostFrameCallback((_) => mounted ? _load() : null);
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              },
            ),
    );
  }
}
