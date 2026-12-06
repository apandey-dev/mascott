import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

/// iOS-style "slide to answer" pill slider to start a study session.
class SlideToStartPill extends StatefulWidget {
  const SlideToStartPill({
    super.key,
    required this.onSlideComplete,
    this.label = 'Slide to start',
  });

  final Future<void> Function() onSlideComplete;
  final String label;

  @override
  State<SlideToStartPill> createState() => _SlideToStartPillState();
}

class _SlideToStartPillState extends State<SlideToStartPill>
    with TickerProviderStateMixin {
  static const double _trackHeight = 64;
  static const double _thumbSize = 54;
  static const double _horizontalPadding = 5;
  static const double _completionThreshold = 0.78;

  late final AnimationController _shimmerController;
  late final AnimationController _snapController;
  double _dragProgress = 0.0;
  double _snapStart = 0.0;
  bool _triggered = false;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )..addListener(() {
        setState(() {
          _dragProgress =
              _snapStart * (1.0 - Curves.easeOutCubic.transform(_snapController.value));
        });
      });
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    _snapController.dispose();
    super.dispose();
  }

  void _animateBack() {
    _snapStart = _dragProgress;
    _snapController.forward(from: 0);
  }

  Future<void> _completeSlide() async {
    if (_triggered) return;
    _triggered = true;
    HapticFeedback.mediumImpact();
    setState(() => _dragProgress = 1.0);
    await widget.onSlideComplete();
    if (mounted) {
      _triggered = false;
      _animateBack();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final availableWidth = MediaQuery.sizeOf(context).width - 48;
    final trackWidth = availableWidth.clamp(240.0, 480.0);
    final maxTravel = trackWidth - _thumbSize - (_horizontalPadding * 2);
    final thumbOffset = _horizontalPadding + (_dragProgress * maxTravel);
    final labelOpacity = (1.0 - (_dragProgress * 1.6)).clamp(0.0, 1.0);

    return Center(
      child: Container(
            width: trackWidth,
            height: _trackHeight,
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.border, width: 1),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                // Shimmering center prompt
                IgnorePointer(
                  child: Center(
                    child: Opacity(
                      opacity: labelOpacity,
                      child: AnimatedBuilder(
                        animation: _shimmerController,
                        builder: (context, _) {
                          return ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: (bounds) {
                              final slide = _shimmerController.value * 2 - 0.5;
                              return LinearGradient(
                                begin: Alignment(slide - 0.6, 0),
                                end: Alignment(slide + 0.6, 0),
                                colors: [
                                  palette.textMuted,
                                  palette.textPrimary,
                                  palette.textMuted,
                                ],
                                stops: const [0.0, 0.5, 1.0],
                              ).createShader(bounds);
                            },
                            child: Padding(
                              padding: const EdgeInsets.only(left: 26),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    widget.label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontSize: 15,
                                          letterSpacing: 0.2,
                                        ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    LucideIcons.chevronRight,
                                    size: 17,
                                    color: palette.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // Draggable circular thumb
                Positioned(
                  left: thumbOffset,
                  child: GestureDetector(
                    onHorizontalDragStart: (_) {
                      _snapController.stop();
                    },
                    onHorizontalDragUpdate: (details) {
                      if (_triggered || maxTravel <= 0) return;
                      setState(() {
                        _dragProgress =
                            (_dragProgress + details.delta.dx / maxTravel)
                                .clamp(0.0, 1.0);
                      });
                    },
                    onHorizontalDragEnd: (_) {
                      if (_triggered) return;
                      if (_dragProgress >= _completionThreshold) {
                        _completeSlide();
                      } else {
                        _animateBack();
                      }
                    },
                    onHorizontalDragCancel: () {
                      if (!_triggered) _animateBack();
                    },
                    child: Container(
                      width: _thumbSize,
                      height: _thumbSize,
                      decoration: BoxDecoration(
                        color: palette.accent,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Icon(
                          LucideIcons.arrowRight,
                          size: 20,
                          color: palette.onAccent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
  }
}
