import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/duration_formatter.dart';

/// Rectangular active-session card with a 60fps fluid perimeter progress line
/// and seamless round-to-round transitions.
class FocusSessionRectCard extends StatefulWidget {
  const FocusSessionRectCard({
    super.key,
    required this.title,
    required this.elapsed,
    required this.isRunning,
    required this.isPaused,
    required this.goalProgress,
  });

  final String title;
  final Duration elapsed;
  final bool isRunning;
  final bool isPaused;
  final double goalProgress;

  @override
  State<FocusSessionRectCard> createState() => _FocusSessionRectCardState();
}

class _FocusSessionRectCardState extends State<FocusSessionRectCard>
    with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Ticker _frameTicker;

  Duration _anchorElapsed = Duration.zero;
  DateTime _anchorTime = DateTime.now();
  int _smoothElapsedMs = 0;

  @override
  void initState() {
    super.initState();
    _anchorElapsed = widget.elapsed;
    _anchorTime = DateTime.now();
    _smoothElapsedMs = widget.elapsed.inMilliseconds;

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _frameTicker = createTicker((_) {
      if (!widget.isRunning) return;
      final deltaMs = DateTime.now().difference(_anchorTime).inMilliseconds;
      final nextMs = _anchorElapsed.inMilliseconds + deltaMs;
      if (nextMs != _smoothElapsedMs) {
        setState(() => _smoothElapsedMs = nextMs);
      }
    });

    if (widget.isRunning) {
      _pulseController.repeat(reverse: true);
      _frameTicker.start();
    }
  }

  @override
  void didUpdateWidget(covariant FocusSessionRectCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.elapsed != oldWidget.elapsed ||
        widget.isRunning != oldWidget.isRunning) {
      _anchorElapsed = widget.elapsed;
      _anchorTime = DateTime.now();
      if (!widget.isRunning) {
        _smoothElapsedMs = widget.elapsed.inMilliseconds;
      }
    }

    if (widget.isRunning && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isRunning && _pulseController.isAnimating) {
      _pulseController.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
      );
    }

    if (widget.isRunning && !_frameTicker.isActive) {
      _frameTicker.start();
    } else if (!widget.isRunning && _frameTicker.isActive) {
      _frameTicker.stop();
    }
  }

  @override
  void dispose() {
    _frameTicker.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final displayTitle =
        widget.title.trim().isEmpty ? 'Focus Session' : widget.title.trim();
    final statusLabel = widget.isRunning ? 'FOCUSING' : 'PAUSED';

    const roundDurationMs = 60000;
    final safeMs = _smoothElapsedMs < 0 ? 0 : _smoothElapsedMs;
    final roundIndex = safeMs ~/ roundDurationMs;
    final roundProgress = (safeMs % roundDurationMs) / roundDurationMs;
    final isDrawingForward = roundIndex.isEven;

    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, _) {
        final pulse = widget.isRunning ? _pulseController.value : 0.0;

        return SizedBox(
          width: double.infinity,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 284),
            child: CustomPaint(
              painter: _RectPerimeterProgressPainter(
                progress: roundProgress,
                isDrawingForward: isDrawingForward,
                pulse: pulse,
                radius: 28,
                backgroundColor: palette.surface,
                trackColor: palette.trackInactive,
                activeColor: palette.accent,
                haloColor: palette.accent.withValues(alpha: 0.06 * pulse),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      statusLabel,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            letterSpacing: 2.2,
                            color: widget.isRunning
                                ? palette.textPrimary
                                : palette.textMuted,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      displayTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 20,
                            color: palette.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 24),
                    Container(
                      width: 48,
                      height: 1,
                      color: palette.border,
                    ),
                    const SizedBox(height: 24),
                    _FixedWidthTimerText(
                      timeText: DurationFormatter.clock(widget.elapsed),
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                            fontSize: 50,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${(widget.goalProgress * 100).round()}% of daily goal',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 13,
                            color: palette.textMuted,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FixedWidthTimerText extends StatelessWidget {
  const _FixedWidthTimerText({
    required this.timeText,
    required this.style,
  });

  final String timeText;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(timeText.length, (index) {
        final char = timeText[index];
        final isColon = char == ':';
        return SizedBox(
          width: isColon ? 14 : 30,
          child: Center(
            child: Text(
              char,
              style: style,
            ),
          ),
        );
      }),
    );
  }
}

class _RectPerimeterProgressPainter extends CustomPainter {
  const _RectPerimeterProgressPainter({
    required this.progress,
    required this.isDrawingForward,
    required this.pulse,
    required this.radius,
    required this.backgroundColor,
    required this.trackColor,
    required this.activeColor,
    required this.haloColor,
  });

  final double progress;
  final bool isDrawingForward;
  final double pulse;
  final double radius;
  final Color backgroundColor;
  final Color trackColor;
  final Color activeColor;
  final Color haloColor;

  Path _buildClockwiseTopCenterPath(Rect rect, double r) {
    final safeR = math.min(r, math.min(rect.width, rect.height) / 2);
    final cx = rect.center.dx;
    return Path()
      ..moveTo(cx, rect.top)
      ..lineTo(rect.right - safeR, rect.top)
      ..arcToPoint(
        Offset(rect.right, rect.top + safeR),
        radius: Radius.circular(safeR),
      )
      ..lineTo(rect.right, rect.bottom - safeR)
      ..arcToPoint(
        Offset(rect.right - safeR, rect.bottom),
        radius: Radius.circular(safeR),
      )
      ..lineTo(rect.left + safeR, rect.bottom)
      ..arcToPoint(
        Offset(rect.left, rect.bottom - safeR),
        radius: Radius.circular(safeR),
      )
      ..lineTo(rect.left, rect.top + safeR)
      ..arcToPoint(
        Offset(rect.left + safeR, rect.top),
        radius: Radius.circular(safeR),
      )
      ..lineTo(cx, rect.top);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(2, 2, size.width - 4, size.height - 4);
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    if (pulse > 0) {
      final haloPaint = Paint()
        ..color = haloColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 + (pulse * 4);
      canvas.drawRRect(rrect, haloPaint);
    }

    final fillPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect, fillPaint);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawRRect(rrect, trackPaint);

    final path = _buildClockwiseTopCenterPath(rect, radius);
    final t = progress.clamp(0.0, 1.0);
    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    for (final metric in path.computeMetrics()) {
      final start = isDrawingForward ? 0.0 : metric.length * t;
      final end = isDrawingForward ? metric.length * t : metric.length;
      if (end - start > 0.5) {
        final segment = metric.extractPath(start, end);
        canvas.drawPath(segment, activePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RectPerimeterProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isDrawingForward != isDrawingForward ||
        oldDelegate.pulse != pulse ||
        oldDelegate.backgroundColor != backgroundColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.activeColor != activeColor;
  }
}
