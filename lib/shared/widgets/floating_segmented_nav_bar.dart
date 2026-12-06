import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Bottom-center floating pill segmented navigation bar with icon-only tabs.
class FloatingSegmentedNavBar extends StatelessWidget {
  const FloatingSegmentedNavBar({
    super.key,
    required this.currentIndex,
    required this.onChanged,
  });

  final int currentIndex;
  final ValueChanged<int> onChanged;

  static const double _pillWidth = 164;
  static const double _pillHeight = 56;
  static const double _padding = 5;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = context.isNight;

    return Semantics(
      container: true,
      label: 'Primary navigation',
      child: Container(
        width: _pillWidth,
        height: _pillHeight,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.08),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Container(
              padding: const EdgeInsets.all(_padding),
              decoration: BoxDecoration(
                color: palette.pillBackground,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: palette.border,
                  width: 1,
                ),
              ),
              child: Stack(
                children: [
                  // Animated sliding segment indicator
                  AnimatedAlign(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    alignment: currentIndex == 0
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: Container(
                      width: (_pillWidth - _padding * 2) / 2,
                      height: _pillHeight - _padding * 2,
                      decoration: BoxDecoration(
                        color: palette.pillSegmentActive,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      _SegmentButton(
                        icon: LucideIcons.house,
                        selected: currentIndex == 0,
                        tooltip: 'Home',
                        onTap: () => _handleTap(0),
                      ),
                      _SegmentButton(
                        icon: LucideIcons.layoutDashboard,
                        selected: currentIndex == 1,
                        tooltip: 'Dashboard',
                        onTap: () => _handleTap(1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _handleTap(int index) {
    if (index == currentIndex) return;
    HapticFeedback.selectionClick();
    onChanged(index);
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.icon,
    required this.selected,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.expand(
            child: Center(
              child: AnimatedScale(
                duration: const Duration(milliseconds: 200),
                scale: selected ? 1.05 : 0.96,
                child: Icon(
                  icon,
                  size: 22,
                  color: selected ? palette.onAccent : palette.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
