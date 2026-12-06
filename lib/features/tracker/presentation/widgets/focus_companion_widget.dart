import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

/// Interactive Lottie Cat study companion that animates continuously and
/// reacts playfully when tapped.
class FocusCompanionWidget extends StatefulWidget {
  const FocusCompanionWidget({
    super.key,
    this.compact = false,
  });

  final bool compact;

  @override
  State<FocusCompanionWidget> createState() => _FocusCompanionWidgetState();
}

class _FocusCompanionWidgetState extends State<FocusCompanionWidget>
    with TickerProviderStateMixin {
  late final AnimationController _lottieController;
  late final AnimationController _tapController;

  String? _reactionText;

  @override
  void initState() {
    super.initState();
    _lottieController = AnimationController(vsync: this);
    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 580),
    );
  }

  @override
  void dispose() {
    _lottieController.dispose();
    _tapController.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    _tapController.forward(from: 0);
    if (_lottieController.duration != null) {
      _lottieController
        ..reset()
        ..repeat();
    }
    setState(() => _reactionText = 'purr~');
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted && _tapController.status != AnimationStatus.forward) {
        setState(() => _reactionText = null);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final size = widget.compact ? 124.0 : 172.0;

    return Center(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        child: AnimatedBuilder(
          animation: _tapController,
          builder: (context, child) {
            final tapValue = _tapController.value;
            final jump =
                math.sin(tapValue * math.pi) * (widget.compact ? 8 : 12);
            final scale = 1.0 + math.sin(tapValue * math.pi) * 0.08;

            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(0, -jump),
                  child: Transform.scale(
                    scale: scale,
                    child: child,
                  ),
                ),
                if (_reactionText != null)
                  Positioned(
                    top: -6 - (tapValue * 10),
                    right: -12,
                    child: Opacity(
                      opacity: (1.0 - (tapValue * 0.55)).clamp(0.0, 1.0),
                      child: Text(
                        _reactionText!,
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: palette.textPrimary,
                              fontSize: 12,
                            ),
                      ),
                    ),
                  ),
              ],
            );
          },
          child: SizedBox(
            width: size,
            height: size,
            child: Lottie.asset(
              'assets/lottie/cat.json',
              controller: _lottieController,
              fit: BoxFit.contain,
              onLoaded: (composition) {
                _lottieController
                  ..duration = composition.duration
                  ..repeat();
              },
            ),
          ),
        ),
      ),
    );
  }
}
