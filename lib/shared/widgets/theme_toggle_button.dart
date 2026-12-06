import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Pill-shaped segmented icon-only Day / Night theme switcher.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({
    super.key,
    required this.isDark,
    required this.onToggle,
    this.onSelectDark,
  });

  final bool isDark;
  final VoidCallback onToggle;
  final ValueChanged<bool>? onSelectDark;

  static const double _width = 88;
  static const double _height = 42;
  static const double _padding = 4;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Semantics(
      container: true,
      label: isDark ? 'Night theme active' : 'Day theme active',
      child: Container(
        width: _width,
        height: _height,
        padding: const EdgeInsets.all(_padding),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.border, width: 1),
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment:
                  isDark ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: (_width - _padding * 2) / 2,
                height: _height - _padding * 2,
                decoration: BoxDecoration(
                  color: palette.pillSegmentActive,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Row(
              children: [
                _ThemeSegment(
                  icon: LucideIcons.sun,
                  selected: !isDark,
                  label: 'Day theme',
                  onTap: () => _select(false),
                ),
                _ThemeSegment(
                  icon: LucideIcons.moon,
                  selected: isDark,
                  label: 'Night theme',
                  onTap: () => _select(true),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _select(bool targetDark) {
    if (targetDark == isDark) return;
    HapticFeedback.selectionClick();
    if (onSelectDark != null) {
      onSelectDark!(targetDark);
    } else {
      onToggle();
    }
  }
}

class _ThemeSegment extends StatelessWidget {
  const _ThemeSegment({
    required this.icon,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.expand(
            child: Center(
              child: Icon(
                icon,
                size: 17,
                color: selected ? palette.onAccent : palette.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
