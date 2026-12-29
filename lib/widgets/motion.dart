import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:moodtube/theme/tokens.dart';

/// Shared motion tokens and micro-interaction primitives inspired by Open UI
/// reference studies (YouTube Music 1311556708, Apple Music 1352194170 /
/// 1397339491 / 1889105194, Family 1975833472 / 1138593296 / 1284269262,
/// Airbnb 1382587954, Cosmos 1463945321).
///
/// Every primitive checks [MotionTokens.reduced] so users with reduced motion
/// enabled get crisp, instant state changes without travel or overshoot.
class MotionTokens {
  static const Duration press = Duration(milliseconds: 95);
  static const Duration release = Duration(milliseconds: 260);
  static const Duration fast = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 420);
  static const Duration ambient = Duration(milliseconds: 560);

  static const Curve smoothOut = Curves.easeOutCubic;
  static const Curve snappy = Curves.easeOutQuart;
  static const Curve springOut = Curves.easeOutBack;

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  static Duration resolve(BuildContext context, Duration normal) =>
      reduced(context) ? Duration.zero : normal;

  static Curve resolveSpring(BuildContext context) =>
      reduced(context) ? Curves.linear : springOut;
}

/// Non-intrusive tactile press feedback (Airbnb 1382587954 / Apple Music
/// 1397339491 / Family 1975833472).
///
/// Uses a passive [Listener] so it never competes in the gesture arena with
/// child [InkWell]s, [GestureDetector]s, or scrollable ancestors. Cancels the
/// pressed state automatically if the pointer drifts into a scroll drag.
class TactileScale extends StatefulWidget {
  const TactileScale({
    super.key,
    required this.child,
    this.pressedScale = 0.97,
    this.enabled = true,
  });

  final Widget child;
  final double pressedScale;
  final bool enabled;

  @override
  State<TactileScale> createState() => _TactileScaleState();
}

class _TactileScaleState extends State<TactileScale> {
  bool _pressed = false;
  Offset? _downPosition;

  void _setPressed(bool next) {
    if (_pressed == next) return;
    setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final reduced = MotionTokens.reduced(context);
    if (reduced) return widget.child;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (event) {
        _downPosition = event.position;
        _setPressed(true);
      },
      onPointerMove: (event) {
        final origin = _downPosition;
        if (origin != null && (event.position - origin).distance > 12) {
          _setPressed(false);
        }
      },
      onPointerUp: (_) {
        _downPosition = null;
        _setPressed(false);
      },
      onPointerCancel: (_) {
        _downPosition = null;
        _setPressed(false);
      },
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1.0,
        duration: _pressed ? MotionTokens.press : MotionTokens.release,
        curve: _pressed ? MotionTokens.snappy : MotionTokens.springOut,
        child: widget.child,
      ),
    );
  }
}

/// Bookmark toggle with tactile spring pop and subtle Mood Spectrum spark ring
/// (Apple Music 1352194170 + Family 1284269262).
class SpringBookmarkButton extends StatefulWidget {
  const SpringBookmarkButton({
    super.key,
    required this.saved,
    required this.tooltip,
    required this.onPressed,
    this.size = 22,
    this.activeColor,
    this.inactiveColor,
  });

  final bool saved;
  final String tooltip;
  final VoidCallback onPressed;
  final double size;
  final Color? activeColor;
  final Color? inactiveColor;

  @override
  State<SpringBookmarkButton> createState() => _SpringBookmarkButtonState();
}

class _SpringBookmarkButtonState extends State<SpringBookmarkButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _bursting = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didUpdateWidget(covariant SpringBookmarkButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.saved != widget.saved) {
      if (MotionTokens.reduced(context)) {
        _bursting = false;
        _controller.value = 1.0;
      } else {
        _bursting = widget.saved;
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _iconScale(double t) {
    if (t <= 0 || t >= 1) return 1.0;
    if (widget.saved) {
      // Compress slightly, then spring upward and settle cleanly.
      if (t < 0.22) {
        return lerpDouble(1.0, 0.82, t / 0.22)!;
      }
      if (t < 0.58) {
        return lerpDouble(
            0.82, 1.22, Curves.easeOutCubic.transform((t - 0.22) / 0.36))!;
      }
      return lerpDouble(
          1.22, 1.0, Curves.easeOutCubic.transform((t - 0.58) / 0.42))!;
    }
    // Gentle release settle when unsaving.
    if (t < 0.35) {
      return lerpDouble(1.0, 0.86, t / 0.35)!;
    }
    return lerpDouble(
        0.86, 1.0, Curves.easeOutCubic.transform((t - 0.35) / 0.65))!;
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.activeColor ?? DesignTokens.violet;
    final inactive = widget.inactiveColor ?? DesignTokens.muted;
    final reduced = MotionTokens.reduced(context);

    return Semantics(
      button: true,
      toggled: widget.saved,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip,
        child: TactileScale(
          pressedScale: 0.88,
          child: SizedBox(
            width: 44,
            height: 44,
            child: InkResponse(
              onTap: () {
                HapticFeedback.lightImpact();
                widget.onPressed();
              },
              radius: 22,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = reduced ? 1.0 : _controller.value;
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      if (_bursting && !reduced && t > 0.05 && t < 0.98)
                        CustomPaint(
                          size: const Size(42, 42),
                          painter: _SpectrumSparkPainter(progress: t),
                        ),
                      Transform.scale(
                        scale: reduced ? 1.0 : _iconScale(t),
                        child: Icon(
                          widget.saved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          size: widget.size,
                          color: widget.saved ? active : inactive,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpectrumSparkPainter extends CustomPainter {
  const _SpectrumSparkPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final travel = Curves.easeOutCubic.transform(progress);
    final fade = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    if (fade <= 0.01) return;

    const count = 6;
    for (var i = 0; i < count; i++) {
      final angle = (-math.pi / 2) + (2 * math.pi * i / count);
      final distance = 8.0 + (12.0 * travel);
      final dotCenter = Offset(
        center.dx + math.cos(angle) * distance,
        center.dy + math.sin(angle) * distance,
      );
      final color = DesignTokens.spectrum[i % DesignTokens.spectrum.length];
      final radius = (2.6 * (1.0 - 0.55 * travel)).clamp(0.8, 3.0);
      final paint = Paint()..color = color.withValues(alpha: fade * 0.92);
      canvas.drawCircle(dotCenter, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpectrumSparkPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Subtle staggered vertical fade-slide reveal for card lists
/// (Airbnb 1382587954 + Family 1138593296).
///
/// Uses a single [AnimationController] with an [Interval] so there are zero
/// dangling timers and the primary content settles immediately under reduced
/// motion.
class StaggeredReveal extends StatefulWidget {
  const StaggeredReveal({
    super.key,
    required this.index,
    required this.child,
    this.offsetY = 12,
  });

  final int index;
  final Widget child;
  final double offsetY;

  @override
  State<StaggeredReveal> createState() => _StaggeredRevealState();
}

class _StaggeredRevealState extends State<StaggeredReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    final capped = widget.index.clamp(0, 6);
    final delayMs = capped * 42;
    const animMs = 280;
    final totalMs = delayMs + animMs;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delayMs / totalMs,
        1.0,
        curve: MotionTokens.smoothOut,
      ),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MotionTokens.reduced(context)) return widget.child;
    return AnimatedBuilder(
      animation: _animation,
      child: widget.child,
      builder: (context, child) {
        final v = _animation.value;
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, widget.offsetY * (1.0 - v)),
            child: child,
          ),
        );
      },
    );
  }
}

/// Option descriptor for [SlidingSegmentedControl].
class SegmentOption<T> {
  const SegmentOption({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

/// Pill-track segmented control with a spring-gliding thumb indicator
/// (Cosmos 1463945321 + Family 1975833472).
class SlidingSegmentedControl<T> extends StatelessWidget {
  const SlidingSegmentedControl({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<SegmentOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final reduced = MotionTokens.reduced(context);
    final selectedIndex = math.max(
      0,
      options.indexWhere((o) => o.value == selected),
    );
    final count = math.max(1, options.length);

    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: DesignTokens.panelAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DesignTokens.cardBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final slotWidth = constraints.maxWidth / count;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: reduced ? Curves.linear : MotionTokens.snappy,
                left: slotWidth * selectedIndex,
                top: 0,
                bottom: 0,
                width: slotWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: DesignTokens.panel,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: DesignTokens.violet.withValues(alpha: 0.35),
                    ),
                    boxShadow: DesignTokens.smallShadow,
                  ),
                ),
              ),
              Row(
                children: [
                  for (final option in options)
                    Expanded(
                      child: _SegmentButton<T>(
                        option: option,
                        selected: option.value == selected,
                        onTap: () {
                          if (option.value == selected) return;
                          HapticFeedback.selectionClick();
                          onChanged(option.value);
                        },
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SegmentButton<T> extends StatelessWidget {
  const _SegmentButton({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final SegmentOption<T> option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? DesignTokens.ink : DesignTokens.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: option.label,
      child: TactileScale(
        pressedScale: 0.95,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (option.icon != null) ...[
                    Icon(
                      option.icon,
                      size: 15,
                      color: selected ? DesignTokens.violet : fg,
                    ),
                    const SizedBox(width: 5),
                  ],
                  Flexible(
                    child: AnimatedDefaultTextStyle(
                      duration: MotionTokens.resolve(
                        context,
                        MotionTokens.fast,
                      ),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                        color: fg,
                      ),
                      child: Text(
                        option.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Brand Mood Spectrum primary CTA button with tactile compression and quiet
/// ambient glow.
class SpectrumButton extends StatelessWidget {
  const SpectrumButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    return TactileScale(
      enabled: onPressed != null,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            gradient: DesignTokens.spectrumGradient,
            borderRadius: BorderRadius.circular(18),
            boxShadow: DesignTokens.accentGlow(DesignTokens.violet),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onPressed == null
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    onPressed!();
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, color: Colors.white, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft pulsing skeleton card for result lists (Airbnb 1382587954).
class MoodSkeletonCard extends StatefulWidget {
  const MoodSkeletonCard({super.key});

  @override
  State<MoodSkeletonCard> createState() => _MoodSkeletonCardState();
}

class _MoodSkeletonCardState extends State<MoodSkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MotionTokens.reduced(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = reduced ? 0.35 : Curves.easeInOut.transform(_controller.value);
        final bone = Color.lerp(
          DesignTokens.shimmerBase,
          DesignTokens.shimmerHighlight,
          t,
        )!;
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(14),
          decoration: DesignTokens.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: bone,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                height: 16,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: bone,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 12,
                width: 190,
                decoration: BoxDecoration(
                  color: bone,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: bone,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: bone,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Cohesive page route transition for MoodTube screens.
///
/// Uses a gentle vertical rise when [vertical] is true (e.g., opening
/// [PlayerScreen], referencing Apple Music 1889105194) and a subtle horizontal
/// push otherwise. Respects reduced motion with an immediate crossfade.
Route<T> spectrumRoute<T>(Widget page, {bool vertical = false}) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, __, ___) => page,
    reverseTransitionDuration: const Duration(milliseconds: 240),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MotionTokens.reduced(context)) {
        return FadeTransition(opacity: animation, child: child);
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: MotionTokens.smoothOut,
        reverseCurve: Curves.easeInCubic,
      );
      final beginOffset =
          vertical ? const Offset(0, 0.06) : const Offset(0.04, 0);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: beginOffset, end: Offset.zero)
              .animate(curved),
          child: child,
        ),
      );
    },
  );
}
