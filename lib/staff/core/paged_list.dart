import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../core/design/widgets/feedback.dart';
import '../../core/errors/failure.dart';
import '../../core/localization/l10n.dart';
import '../../core/network/json.dart';

/// One page of a list, and whether there is another.
typedef DeskPage<T> = ({List<T> items, bool hasMore});

/// Reads a page as the staff API pages its lists: `data`, and while there is
/// another, `links.next`, or a `meta.last_page` further on.
DeskPage<T> deskPageFromJson<T>(Object? response, T Function(Map<String, dynamic>) read) => readResponse(() {
  final json = response! as Map<String, dynamic>;
  final meta = json.optional<Map<String, dynamic>>('meta');
  return (
    items: [for (final item in json.objects('data')) read(item)],
    hasMore:
        json.optional<Map<String, dynamic>>('links')?.optional<String>('next') != null ||
        (meta?.optional<int>('current_page') ?? 1) < (meta?.optional<int>('last_page') ?? 1),
  );
});

/// A list loaded a page at a time.
final class PagedList<T> {
  const PagedList({this.items = const [], this.nextPage = 1, this.isLoading = false, this.failure});

  final List<T> items;

  /// The page to load next, or null when all are loaded.
  final int? nextPage;
  final bool isLoading;
  final Failure? failure;
}

/// Pages through a list of the staff API, newest first.
abstract base class PagedNotifier<T> extends Notifier<PagedList<T>> {
  Future<DeskPage<T>> fetch(int page);

  @override
  PagedList<T> build() {
    Future.microtask(refresh);
    return const PagedList(isLoading: true);
  }

  Future<void> refresh() async {
    // The page may be gone before the first load starts.
    if (!ref.mounted) return;
    state = const PagedList(isLoading: true);
    await _load(1, const []);
  }

  Future<void> loadMore() async {
    final next = state.nextPage;
    if (next == null || state.isLoading) return;
    state = PagedList(items: state.items, nextPage: next, isLoading: true);
    await _load(next, state.items);
  }

  Future<void> _load(int page, List<T> keep) async {
    try {
      final result = await fetch(page);
      if (ref.mounted) state = PagedList(items: [...keep, ...result.items], nextPage: result.hasMore ? page + 1 : null);
    } on Failure catch (failure) {
      if (ref.mounted) state = PagedList(items: keep, nextPage: page, failure: failure);
    }
  }
}

const listLoading = Padding(
  padding: EdgeInsets.all(16),
  child: Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.ink)),
);

/// The loading spinner, error card or Load more under a paged list.
List<Widget> pagedFooter<T>(BuildContext context, PagedList<T> list, VoidCallback loadMore, VoidCallback retry) => [
  if (list.failure case final failure?) LoadFailedCard(failure: failure, onRetry: retry),
  if (list.isLoading) listLoading,
  if (!list.isLoading && list.failure == null && list.nextPage != null && list.items.isNotEmpty)
    Align(
      alignment: Alignment.centerLeft,
      child: TextButton(onPressed: loadMore, child: Text(context.l10n.memberLoadMore)),
    ),
];
