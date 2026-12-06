import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/duration_formatter.dart';

/// Precision minimalist timer dial with subtle breathing halo when active.
class FocusTimerDial extends StatefulWidget {
  const FocusTimerDial({
    super.key,
    required this.elapsed,
    required this.isRunning,
    required this.isPaused,
    required this.goalProgress,
  });

  final Duration elapsed;
  final bool isRunning;
  final bool isPaused;
  final double goalProgress;

  @override
  State<FocusTimerDial> createState() => _FocusTimerDialState();
}

class _FocusTimerDialState extends State<FocusTimerDial>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (widget.isRunning) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant FocusTimerDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRunning && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isRunning && _pulseController.isAnimating) {
      _pulseController.animateTo(0, duration: const Duration(milliseconds: 300));
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isActive = widget.isRunning || widget.isPaused;
    final statusText = widget.isRunning
        ? 'FOCUSING'
        : widget.isPaused
            ? 'PAUSED'
            : null;

    // Minute sweep gives continuous visual feedback without distracting colors.
    final minuteProgress =
        (widget.elapsed.inSeconds % 60) / 60.0;
    final ringProgress = isActive ? minuteProgress : widget.goalProgress;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final pulse = widget.isRunning ? _pulseController.value : 0.0;
        return SizedBox(
          width: 260,
          height: 260,
          child: CustomPaint(
            painter: _TimerRingPainter(
              progress: ringProgress,
              pulse: pulse,
              isActive: isActive,
              trackColor: palette.trackInactive,
              activeColor: palette.accent,
              haloColor: palette.accent.withValues(alpha: 0.08 * pulse),
              borderColor: palette.border,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (statusText != null) ...[
                    Text(
                      statusText,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            letterSpacing: 2.0,
                            color: widget.isRunning
                                ? palette.textPrimary
                                : palette.textMuted,
                          ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Text(
                    DurationFormatter.clock(widget.elapsed),
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          fontSize: 44,
                          fontWeight: FontWeight.w400,
                          letterSpacing: -0.5,
                        ),
                  ),
                  if (isActive) ...[
                    const SizedBox(height: 8),
                    Text(
                      '${(widget.goalProgress * 100).round()}% of daily goal',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            color: palette.textMuted,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  const _TimerRingPainter({
    required this.progress,
    required this.pulse,
    required this.isActive,
    required this.trackColor,
    required this.activeColor,
    required this.haloColor,
    required this.borderColor,
  });

  final double progress;
  final double pulse;
  final bool isActive;
  final Color trackColor;
  final Color activeColor;
  final Color haloColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = size.width / 2 - 16;

    // Subtle breathing halo while running
    if (pulse > 0) {
      final haloPaint = Paint()
        ..color = haloColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10 + (pulse * 6);
      canvas.drawCircle(center, baseRadius + 4 + (pulse * 3), haloPaint);
    }

    // Outer hairline ring
    final outerHairline = Paint()
      ..color = borderColor.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, baseRadius + 10, outerHairline);

    // Base track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, baseRadius, trackPaint);

    // Active progress arc
    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0 || isActive) {
      final sweep = math.max(clamped, isActive ? 0.015 : 0.0) * 2 * math.pi;
      final activePaint = Paint()
        ..color = activeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: baseRadius),
        -math.pi / 2,
        sweep,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TimerRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.pulse != pulse ||
        oldDelegate.isActive != isActive ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.activeColor != activeColor;
  }
}
