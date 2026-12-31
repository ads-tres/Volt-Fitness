import 'package:material_ui/material_ui.dart';

import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/localization/l10n.dart';

/// The member app's bar: four named tabs with the QR as a round button in
/// the gym's colour in the middle, since members open it at the gym door on
/// every visit.
class VoltNavigationBar extends StatelessWidget {
  const VoltNavigationBar({super.key, required this.currentIndex, required this.onSelect});

  /// The QR tab's index; the others sit two on each side.
  static const qrIndex = 2;

  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    Widget tab(int index, IconData icon, IconData openIcon, String label) => Expanded(
      child: BarTab(
        icon: currentIndex == index ? openIcon : icon,
        label: label,
        selected: currentIndex == index,
        onTap: () => onSelect(index),
      ),
    );

    return BarFrame(
      children: [
        tab(0, VoltIcons.home, VoltIcons.homeOpen, l10n.navHome),
        tab(1, VoltIcons.card, VoltIcons.cardOpen, l10n.navMembership),
        Expanded(
          child: Center(
            child: _QrButton(label: l10n.navQr, selected: currentIndex == qrIndex, onTap: () => onSelect(qrIndex)),
          ),
        ),
        tab(3, VoltIcons.wallet, VoltIcons.walletOpen, l10n.navPayments),
        tab(4, VoltIcons.person, VoltIcons.personOpen, l10n.navProfile),
      ],
    );
  }
}

/// The white bar at the bottom of both apps, with a line over it.
class BarFrame extends StatelessWidget {
  const BarFrame({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.page,
    shape: const Border(top: BorderSide(color: AppColors.line)),
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: SizedBox(
          height: 74,
          // The names stay on one line at large text.
          child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.2, child: Row(children: children)),
        ),
      ),
    ),
  );
}

/// A tab of the bar: its icon over its name, in the gym's colour when open.
class BarTab extends StatelessWidget {
  const BarTab({super.key, required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.brand.primary : AppColors.textSecondary;
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      // Held down, it says its whole name, which may be cut at large text.
      child: Tooltip(
        message: label,
        child: InkResponse(
          onTap: onTap,
          radius: 34,
          child: SizedBox(
            height: 56,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 23, color: color),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 11, height: 14 / 11, color: color),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QrButton extends StatelessWidget {
  const _QrButton({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        // A ring shows the QR is the open one.
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: selected ? brand.primary : Colors.transparent, width: 2),
          ),
          child: Material(
            color: brand.primary,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox.square(dimension: 54, child: Icon(VoltIcons.qr, color: brand.onPrimary, size: 24)),
            ),
          ),
        ),
      ),
    );
  }
}
