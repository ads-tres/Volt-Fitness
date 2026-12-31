import 'package:material_ui/material_ui.dart';

import '../../core/design/tokens.dart';
import '../../core/design/widgets/controls.dart';

/// The top of a desk page: a round back button with the title beside it,
/// and what the page offers at the right.
class PageBar extends StatelessWidget implements PreferredSizeWidget {
  const PageBar({super.key, required this.title, this.actions = const [], this.bottom});

  final String title;
  final List<Widget> actions;

  /// Under it, such as the parts of the page to choose from.
  final PreferredSizeWidget? bottom;

  static const height = 64.0;

  @override
  Size get preferredSize => Size.fromHeight(height + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final canGoBack = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: height,
      leadingWidth: 20 + 44,
      leading: canGoBack
          ? Align(
              alignment: AlignmentDirectional.centerEnd,
              child: BackButton(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.press,
                  iconSize: 20,
                  minimumSize: const Size.square(44),
                  maximumSize: const Size.square(44),
                  padding: EdgeInsets.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            )
          : null,
      titleSpacing: canGoBack ? 14 : 20,
      // On one line: a long name gets smaller rather than cut.
      title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
      actions: [
        ...actions,
        SizedBox(width: actions.isEmpty ? 6 : 20),
      ],
      bottom: bottom,
    );
  }
}

/// The tabs of a page on a grey track, under its [PageBar].
class PageTabs extends StatelessWidget implements PreferredSizeWidget {
  const PageTabs({super.key, required this.tabs, this.isScrollable = false});

  final List<Tab> tabs;

  /// For more names than fit beside each other.
  final bool isScrollable;

  @override
  Size get preferredSize => const Size.fromHeight(62);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
    child: SegmentTrack(
      child: TabBar(
        tabs: tabs,
        isScrollable: isScrollable,
        tabAlignment: isScrollable ? TabAlignment.start : null,
        labelPadding: isScrollable ? const EdgeInsets.symmetric(horizontal: 14) : null,
      ),
    ),
  );
}
