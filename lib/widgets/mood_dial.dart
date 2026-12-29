import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:moodtube/l10n/app_text.dart';
import 'package:moodtube/models/mood_preset.dart';
import 'package:moodtube/screens/home_screen.dart';
import 'package:moodtube/screens/player_screen.dart';
import 'package:moodtube/state/mood_tube_state.dart';
import 'package:moodtube/theme/tokens.dart';
import 'package:moodtube/widgets/motion.dart';
import 'package:moodtube/widgets/navigation.dart';

Future<void> showMoodDialSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.48),
    builder: (_) => const MoodDialSheet(),
  );
}

/// Dynamic frosted mood dial sheet (Family 1138593296 + Endel 1955223137).
class MoodDialSheet extends StatefulWidget {
  const MoodDialSheet({super.key});

  @override
  State<MoodDialSheet> createState() => _MoodDialSheetState();
}

class _MoodDialSheetState extends State<MoodDialSheet> {
  bool isStarting = false;
  MoodPreset? selected;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final reduced = MotionTokens.reduced(context);
    const dialMoods = dialMoodPresets;
    final selectedMood = dialMoods.any((m) => m.id == selected?.id)
        ? selected!
        : defaultDialMoodForTime();
    final accent = atmosphereAccent(selectedMood.id);
    return ClipRRect(
      borderRadius:
          const BorderRadius.vertical(top: Radius.circular(DesignTokens.radiusSheet)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: DesignTokens.sheet.withValues(alpha: 0.94),
            border: Border(top: BorderSide(color: DesignTokens.glassBorder)),
            borderRadius: const BorderRadius.vertical(
                top: Radius.circular(DesignTokens.radiusSheet)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x45000000),
                  blurRadius: 32,
                  offset: Offset(0, -10))
            ],
          ),
          child: SafeArea(
            top: false,
            child: AnimatedSize(
              duration:
                  reduced ? Duration.zero : const Duration(milliseconds: 260),
              curve: MotionTokens.smoothOut,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                          color: DesignTokens.muted.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(999)),
                    ),
                    const SizedBox(height: 16),
                    AuroraMoodDial(
                      moods: dialMoods,
                      selectedMood: selectedMood,
                      onMoodSelected: (mood) => setState(() => selected = mood),
                      onPrimaryAction: () => _play(selectedMood),
                      isPrimaryBusy: isStarting,
                      showFooter: false,
                    ),
                    const SizedBox(height: 12),
                    AnimatedSwitcher(
                      duration:
                          reduced ? Duration.zero : MotionTokens.fast,
                      child: Container(
                        key: ValueKey(selectedMood.id),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: accent.withValues(
                              alpha: DesignTokens.isDark ? 0.14 : 0.09),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.28),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StatusDot(color: accent),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                text.moodDescription(selectedMood.id),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.3,
                                  fontWeight: FontWeight.w600,
                                  color: DesignTokens.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _play(MoodPreset mood) async {
    if (isStarting) return;
    setState(() => isStarting = true);
    try {
      final state = context.read<MoodTubeState>();
      final results = await state.searchMoodAndRemember(mood);
      if (!mounted) return;
      if (results.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppText.of(context).noPlaylistsFound)),
        );
        return;
      }
      final item = results.first;
      state.startPlayback(item,
          queue: results, moodId: mood.id, fullPlayer: true);
      final navigator = Navigator.of(context);
      navigator.pop();
      navigator.push(
        spectrumRoute(
          PlayerScreen(item: item, queue: results, moodId: mood.id),
          vertical: true,
        ),
      );
    } finally {
      if (mounted) setState(() => isStarting = false);
    }
  }
}

class AuroraMoodDial extends StatefulWidget {
  static const Size canvasSize = Size(340, 226);
  static const double cy = 0.78; // dial center, fraction of canvas height
  static const double rx = 134; // node ellipse radius x
  static const double ry = 146; // node ellipse radius y

  const AuroraMoodDial({
    super.key,
    required this.moods,
    required this.selectedMood,
    required this.onMoodSelected,
    required this.onPrimaryAction,
    this.onBrowse,
    this.isPrimaryBusy = false,
    this.showHeader = true,
    this.showFooter = true,
  });

  final List<MoodPreset> moods;
  final MoodPreset selectedMood;
  final ValueChanged<MoodPreset> onMoodSelected;
  final VoidCallback onPrimaryAction;
  final VoidCallback? onBrowse;
  final bool isPrimaryBusy;
  final bool showHeader;
  final bool showFooter;

  @override
  State<AuroraMoodDial> createState() => _AuroraMoodDialState();
}

class _AuroraMoodDialState extends State<AuroraMoodDial> {
  MoodPreset? _localSelectedMood;
  bool _isDragging = false;
  double? _dragProgress;

  @override
  void initState() {
    super.initState();
    _localSelectedMood = widget.selectedMood;
  }

  @override
  void didUpdateWidget(covariant AuroraMoodDial oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedMood.id != widget.selectedMood.id) {
      _localSelectedMood = widget.selectedMood;
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final reduced = MotionTokens.reduced(context);
    final currentMood = _localSelectedMood ?? widget.selectedMood;
    final selectedIndex =
        max(0, widget.moods.indexWhere((mood) => mood.id == currentMood.id));
    final committedProgress = widget.moods.length <= 1
        ? 0.0
        : selectedIndex / (widget.moods.length - 1);
    final targetProgress =
        (_isDragging && _dragProgress != null) ? _dragProgress! : committedProgress;
    final moodLabel = text.moodName(currentMood.id);
    final activeAccent = accentColorForMoodId(currentMood.id);
    return Column(
      children: [
        if (widget.showHeader) ...[
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text.dialTitle,
              maxLines: 1,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 24,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: DesignTokens.ink),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            text.dialSubtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: DesignTokens.muted),
          ),
          const SizedBox(height: 12),
        ],
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: AuroraMoodDial.canvasSize.width,
              height: AuroraMoodDial.canvasSize.height,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (d) =>
                        _selectFromOffset(d.localPosition, dragging: true),
                    onPanUpdate: (d) =>
                        _selectFromOffset(d.localPosition, dragging: true),
                    onPanEnd: (_) => _finalizeSelection(),
                    onPanCancel: () => _finalizeSelection(),
                    onTapDown: (d) =>
                        _selectFromOffset(d.localPosition, dragging: false),
                    onTapUp: (_) => _finalizeSelection(),
                    // Direct tracking during drag, spring settle on release
                    // (Insight Timer 1427893408 + Open UI AI.md motion rule).
                    child: TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: activeAccent),
                      duration: reduced
                          ? Duration.zero
                          : const Duration(milliseconds: 340),
                      curve: MotionTokens.smoothOut,
                      builder: (context, animatedAccent, _) =>
                          TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: targetProgress),
                        duration: (_isDragging || reduced)
                            ? Duration.zero
                            : const Duration(milliseconds: 280),
                        curve: reduced
                            ? Curves.linear
                            : MotionTokens.springOut,
                        builder: (context, animatedProgress, _) => CustomPaint(
                          size: AuroraMoodDial.canvasSize,
                          painter: _AuroraDialPainter(
                            progress: animatedProgress,
                            isDark: DesignTokens.isDark,
                            accent: animatedAccent ?? activeAccent,
                            dragging: _isDragging,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: AuroraMoodDial.canvasSize.width / 2 - 29,
                    top: AuroraMoodDial.canvasSize.height * AuroraMoodDial.cy -
                        29,
                    child: _CenterPlay(
                        busy: widget.isPrimaryBusy,
                        accent: activeAccent,
                        onTap: widget.onPrimaryAction),
                  ),
                  ...List.generate(widget.moods.length, (index) {
                    final mood = widget.moods[index];
                    final angle = _angleForIndex(index);
                    final cx = AuroraMoodDial.canvasSize.width / 2 +
                        cos(angle) * AuroraMoodDial.rx;
                    final cy =
                        AuroraMoodDial.canvasSize.height * AuroraMoodDial.cy +
                            sin(angle) * AuroraMoodDial.ry;
                    return Positioned(
                      left: cx - 34,
                      top: cy - 26,
                      child: _MoodDialNode(
                        mood: mood,
                        label: text.moodName(mood.id),
                        selected: mood.id == currentMood.id,
                        onTap: () {
                          setState(() {
                            _isDragging = false;
                            _dragProgress = null;
                            _localSelectedMood = mood;
                          });
                          widget.onMoodSelected(mood);
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
        if (widget.showFooter) ...[
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: reduced ? Duration.zero : MotionTokens.fast,
            child: Text(
              text.moodVibes(moodLabel),
              key: ValueKey(currentMood.id),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: DesignTokens.ink),
            ),
          ),
          if (widget.onBrowse != null) ...[
            const SizedBox(height: 4),
            TactileScale(
              pressedScale: 0.95,
              child: GestureDetector(
                onTap: widget.onBrowse,
                behavior: HitTestBehavior.opaque,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(text.findPlaylists,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: DesignTokens.muted)),
                    Icon(Icons.chevron_right_rounded,
                        size: 18, color: DesignTokens.muted),
                  ],
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }

  double _angleForIndex(int index) {
    if (widget.moods.length <= 1) return 1.5 * pi;
    return pi + (pi * index / (widget.moods.length - 1));
  }

  void _selectFromOffset(Offset offset, {required bool dragging}) {
    final center = Offset(AuroraMoodDial.canvasSize.width / 2,
        AuroraMoodDial.canvasSize.height * AuroraMoodDial.cy);
    final rawAngle = atan2(offset.dy - center.dy, offset.dx - center.dx);
    final angle = rawAngle < 0 ? rawAngle + (2 * pi) : rawAngle;
    // Upper arc spans [pi, 2*pi]. Below the horizon, snap bottom-right to 1.0
    // and bottom-left to 0.0 so scrubbing near the right edge never wraps back.
    final normalized = angle < pi
        ? (angle < pi / 2 ? 1.0 : 0.0)
        : ((angle - pi) / pi).clamp(0.0, 1.0);
    final index = (normalized * (widget.moods.length - 1))
        .round()
        .clamp(0, widget.moods.length - 1);
    final targetMood = widget.moods[index];
    final moodChanged = targetMood.id != _localSelectedMood?.id;
    if (moodChanged) {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _isDragging = dragging;
      _dragProgress = dragging ? normalized : null;
      if (moodChanged) {
        _localSelectedMood = targetMood;
      }
    });
  }

  void _finalizeSelection() {
    if (_isDragging || _dragProgress != null) {
      setState(() {
        _isDragging = false;
        _dragProgress = null;
      });
    }
    if (_localSelectedMood != null) {
      widget.onMoodSelected(_localSelectedMood!);
    }
  }
}

class _CenterPlay extends StatelessWidget {
  const _CenterPlay({
    required this.busy,
    required this.accent,
    required this.onTap,
  });

  final bool busy;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduced = MotionTokens.reduced(context);
    return TactileScale(
      pressedScale: 0.90,
      enabled: !busy,
      child: GestureDetector(
        onTap: busy
            ? null
            : () {
                HapticFeedback.mediumImpact();
                onTap();
              },
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: reduced ? Duration.zero : MotionTokens.medium,
          curve: MotionTokens.smoothOut,
          width: 58,
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: DesignTokens.spectrum,
            ),
            border: Border.all(color: DesignTokens.background, width: 3),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.44),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
              ...DesignTokens.glowShadow,
            ],
          ),
          child: AnimatedSwitcher(
            duration: reduced ? Duration.zero : MotionTokens.fast,
            child: busy
                ? const SizedBox(
                    key: ValueKey('busy'),
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.4, color: Colors.white))
                : const Icon(
                    Icons.play_arrow_rounded,
                    key: ValueKey('play'),
                    size: 30,
                    color: Colors.white,
                  ),
          ),
        ),
      ),
    );
  }
}

class _MoodDialNode extends StatelessWidget {
  const _MoodDialNode(
      {required this.mood,
      required this.label,
      required this.selected,
      required this.onTap});

  final MoodPreset mood;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = accentColorForMoodId(mood.id);
    final reduced = MotionTokens.reduced(context);
    final dia = selected ? 50.0 : 44.0;
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      child: TactileScale(
        pressedScale: 0.90,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox(
            width: 68,
            child: AnimatedOpacity(
              duration: reduced ? Duration.zero : MotionTokens.fast,
              // Subtle focus hierarchy (Moods Faster 1372240287): unselected
              // nodes step back slightly so the active mood stands out.
              opacity: selected ? 1.0 : 0.84,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: reduced ? Duration.zero : MotionTokens.fast,
                    curve: MotionTokens.resolveSpring(context),
                    width: dia,
                    height: dia,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected
                          ? DesignTokens.panel
                          : DesignTokens.panel.withValues(alpha: 0.76),
                      border: Border.all(
                          color: selected
                              ? accent.withValues(alpha: 0.85)
                              : DesignTokens.cardBorder,
                          width: selected ? 2.2 : 1),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                  color: accent.withValues(alpha: 0.36),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6))
                            ]
                          : DesignTokens.smallShadow,
                    ),
                    child: Icon(MoodGlyph.iconForMood(mood.id),
                        color: accent, size: selected ? 24 : 21),
                  ),
                  const SizedBox(height: 5),
                  Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                          color:
                              selected ? DesignTokens.ink : DesignTokens.sage)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuroraDialPaintCache {
  _AuroraDialPaintCache({required this.dark});

  final bool dark;

  late final RadialGradient faceGradient = RadialGradient(
    center: const Alignment(0, -0.12),
    radius: 0.98,
    colors: dark
        ? const [Color(0x24ffffff), Color(0x0fffffff), Color(0x00ffffff)]
        : const [Color(0xffffffff), Color(0x99f6f5f2), Color(0x00f6f5f2)],
    stops: const [0.0, 0.6, 1.0],
  );
  late final SweepGradient gaugeBackgroundGradient = SweepGradient(
    startAngle: pi,
    colors: dark
        ? const [Color(0x14ffffff), Color(0x3dffffff), Color(0x14ffffff)]
        : const [Color(0x26ffffff), Color(0x66ffffff), Color(0x26ffffff)],
  );
  late final SweepGradient gaugeFillGradient = const SweepGradient(
    startAngle: pi,
    colors: DesignTokens.spectrum,
  );
  late final Paint facePaint = Paint();
  late final Paint gaugeBackgroundPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 18
    ..strokeCap = StrokeCap.round;
  late final Paint gaugeFillPaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 11
    ..strokeCap = StrokeCap.round;
  late final Paint tickPaint = Paint()
    ..color =
        dark ? Colors.white.withValues(alpha: 0.35) : const Color(0x26000000)
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round;
  late final Paint knobPanelPaint = Paint()
    ..color = dark ? const Color(0xff15151e) : const Color(0xffffffff);

  Rect? _faceRect;
  Rect? _gaugeRect;

  Paint face(Rect rect) {
    if (_faceRect != rect) {
      _faceRect = rect;
      facePaint.shader = faceGradient.createShader(rect);
    }
    return facePaint;
  }

  Paint gaugeBackground(Rect rect) {
    if (_gaugeRect != rect) {
      _gaugeRect = rect;
      gaugeBackgroundPaint.shader = gaugeBackgroundGradient.createShader(rect);
      gaugeFillPaint.shader = gaugeFillGradient.createShader(rect);
    }
    return gaugeBackgroundPaint;
  }

  Paint gaugeFill(Rect rect) {
    gaugeBackground(rect);
    return gaugeFillPaint;
  }
}

class _AuroraDialPainter extends CustomPainter {
  const _AuroraDialPainter({
    required this.progress,
    required this.isDark,
    required this.accent,
    required this.dragging,
  });

  static final _lightPaintCache = _AuroraDialPaintCache(dark: false);
  static final _darkPaintCache = _AuroraDialPaintCache(dark: true);

  final double progress;
  final bool isDark;
  final Color accent;
  final bool dragging;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * AuroraMoodDial.cy);
    final p = progress.clamp(0.0, 1.0);
    const rx = AuroraMoodDial.rx; // node ellipse radius x
    const ry = AuroraMoodDial.ry; // node ellipse radius y
    final cache = isDark ? _darkPaintCache : _lightPaintCache;

    // 1) mood-tinted halo behind the dial
    final haloRect =
        Rect.fromCenter(center: center, width: rx * 2.7, height: ry * 2.7);
    final haloPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.05),
        radius: 0.62,
        colors: [
          accent.withValues(alpha: isDark ? 0.24 : 0.16),
          DesignTokens.violet.withValues(alpha: isDark ? 0.12 : 0.08),
          const Color(0x00000000),
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(haloRect);
    canvas.drawRect(haloRect, haloPaint);

    // 2) inner face disk — fades out toward the edges (incl. bottom)
    const faceR = rx * 0.74;
    final faceRect = Rect.fromCircle(center: center, radius: faceR);
    canvas.drawCircle(center, faceR, cache.face(faceRect));

    // 3) gauge arc on the NODE ellipse so it links icon-to-icon
    final rect = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
    canvas.drawArc(rect, pi, pi, false, cache.gaugeBackground(rect));
    canvas.drawArc(rect, pi, pi * p, false, cache.gaugeFill(rect));

    // 4) ticks inside the ellipse (active ticks subtly highlight up to progress)
    final activeTickPaint = Paint()
      ..color = accent.withValues(alpha: isDark ? 0.65 : 0.52)
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i <= 28; i++) {
      final frac = i / 28;
      final a = pi + pi * frac;
      final inner =
          Offset(center.dx + cos(a) * rx * 0.6, center.dy + sin(a) * ry * 0.6);
      final outer = Offset(
          center.dx + cos(a) * rx * 0.73, center.dy + sin(a) * ry * 0.73);
      canvas.drawLine(
        inner,
        outer,
        frac <= p + 0.01 ? activeTickPaint : cache.tickPaint,
      );
    }

    // 5) knob riding the ellipse (slightly expands while actively scrubbing)
    final ka = pi + pi * p;
    final kc = Offset(center.dx + cos(ka) * rx, center.dy + sin(ka) * ry);
    final knobGlowPaint = Paint()
      ..color = accent.withValues(alpha: dragging ? 0.45 : 0.30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    final knobInnerPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.white, accent],
      ).createShader(Rect.fromCircle(center: kc, radius: 7));
    canvas.drawCircle(kc, dragging ? 17 : 15, knobGlowPaint);
    canvas.drawCircle(kc, dragging ? 12 : 11, cache.knobPanelPaint);
    canvas.drawCircle(kc, dragging ? 6.5 : 6, knobInnerPaint);
  }

  @override
  bool shouldRepaint(covariant _AuroraDialPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isDark != isDark ||
      oldDelegate.accent != accent ||
      oldDelegate.dragging != dragging;
}
