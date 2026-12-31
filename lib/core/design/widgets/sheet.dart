import 'package:material_ui/material_ui.dart';

import '../../localization/l10n.dart';
import '../tokens.dart';
import '../volt_icons.dart';
import 'surfaces.dart';

/// Opens [builder]'s sheet, usually a [SheetFrame], over the page.
Future<T?> showAppSheet<T>(BuildContext context, {required WidgetBuilder builder}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  // Over the tabs too.
  useRootNavigator: true,
  builder: builder,
);

/// What every sheet looks like: its title and what it is for, a round button
/// to close it, and [children], which scroll when they don't fit.
class SheetFrame extends StatelessWidget {
  const SheetFrame({super.key, required this.title, required this.children, this.body});

  final String title;
  final String? body;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetTitle(title: title, body: body),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    ),
  );
}

/// The top of a sheet.
class SheetTitle extends StatelessWidget {
  const SheetTitle({super.key, required this.title, this.body});

  final String title;
  final String? body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(header: true, child: Text(title, style: textTheme.headlineSmall)),
                if (body case final body?) ...[
                  const SizedBox(height: 4),
                  Text(body, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        RoundButton(
          icon: VoltIcons.close,
          tooltip: context.l10n.close,
          iconSize: 18,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}
