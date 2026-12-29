import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import 'package:moodtube/l10n/app_text.dart';
import 'package:moodtube/models/video_item.dart';
import 'package:moodtube/screens/explore_screen.dart';
import 'package:moodtube/screens/home_screen.dart';
import 'package:moodtube/screens/library_screen.dart';
import 'package:moodtube/screens/player_screen.dart';
import 'package:moodtube/screens/settings_screen.dart';
import 'package:moodtube/state/mood_tube_state.dart';
import 'package:moodtube/theme/tokens.dart';
import 'package:moodtube/widgets/mood_dial.dart';
import 'package:moodtube/widgets/motion.dart';

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  var index = 0;
  var _slideDirection = 1;
  YoutubePlayerController? miniController;
  String? miniVideoId;

  void _selectTab(int next) {
    if (next == index) return;
    HapticFeedback.selectionClick();
    setState(() {
      _slideDirection = next > index ? 1 : -1;
      index = next;
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final reduced = MotionTokens.reduced(context);
    final screens = [
      HomeScreen(
        onOpenExplore: () => _selectTab(1),
        onOpenSettings: () => _selectTab(3),
      ),
      const ExploreScreen(),
      LibraryScreen(onOpenExplore: () => _selectTab(1)),
      const SettingsScreen(),
    ];
    final playerState = context.watch<MoodTubeState>();
    final playing = playerState.currentPlaying;
    // Full-screen PlayerScreen owns the YouTube controller — do not create a
    // second mini-player controller while it is open (dual-audio risk).
    final showMini = playing != null && !playerState.fullPlayerActive;
    _syncMiniController(showMini ? playing : null);
    return Scaffold(
      backgroundColor: DesignTokens.background,
      body: SafeArea(
        bottom: false,
        // Subtle directional slide + fade between tabs (Family 1975833472).
        child: AnimatedSwitcher(
          duration: reduced ? Duration.zero : const Duration(milliseconds: 240),
          switchInCurve: MotionTokens.smoothOut,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            if (reduced) {
              return FadeTransition(opacity: animation, child: child);
            }
            final isIncoming = child.key == ValueKey(index);
            final dx = isIncoming
                ? 0.03 * _slideDirection
                : -0.02 * _slideDirection;
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(dx, 0),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          child: KeyedSubtree(key: ValueKey(index), child: screens[index]),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration:
                  reduced ? Duration.zero : const Duration(milliseconds: 280),
              curve: MotionTokens.smoothOut,
              alignment: Alignment.bottomCenter,
              child: AnimatedSwitcher(
                duration: reduced
                    ? Duration.zero
                    : const Duration(milliseconds: 220),
                switchInCurve: MotionTokens.smoothOut,
                child: (showMini && miniController != null)
                    ? MiniPlayer(
                        key: ValueKey('mini_${playing.videoId}'),
                        item: playing,
                        controller: miniController!,
                        resumeToken: playerState.miniPlayerResumeToken,
                      )
                    : const SizedBox.shrink(key: ValueKey('mini_empty')),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
              child: SizedBox(
                height: 76,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.bottomCenter,
                  children: [
                    _FloatingPillDock(
                      selectedIndex: index,
                      labels: [
                        text.home,
                        text.explore,
                        text.library,
                        text.settings,
                      ],
                      onSelect: _selectTab,
                    ),
                    Align(
                      alignment: Alignment.topCenter,
                      child: _CenterGlowButton(
                        onTap: () => showMoodDialSheet(context),
                        label: text.openMoodDial,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _syncMiniController(VideoItem? item) {
    if (item == null) {
      if (miniController != null) {
        final toDispose = miniController;
        miniController = null;
        miniVideoId = null;
        Future.microtask(() => toDispose?.dispose());
      }
      return;
    }
    if (miniVideoId == item.videoId) return;
    final toDispose = miniController;
    miniVideoId = item.videoId;
    miniController = YoutubePlayerController(
      initialVideoId: item.videoId,
      flags: const YoutubePlayerFlags(
          controlsVisibleAtStart: true, enableCaption: false),
    );
    if (toDispose != null) {
      Future.microtask(() => toDispose.dispose());
    }
  }

  @override
  void dispose() {
    miniController?.dispose();
    super.dispose();
  }
}

/// Frosted floating bottom dock with a spring-gliding active pill indicator
/// (Family Bottom Navigation 1975833472).
class _FloatingPillDock extends StatelessWidget {
  const _FloatingPillDock({
    required this.selectedIndex,
    required this.labels,
    required this.onSelect,
  });

  final int selectedIndex;
  final List<String> labels;
  final ValueChanged<int> onSelect;

  static const double _centerGap = 68;

  @override
  Widget build(BuildContext context) {
    final reduced = MotionTokens.reduced(context);
    final dark = DesignTokens.isDark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: DesignTokens.glassDecoration(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final slotWidth = (constraints.maxWidth - _centerGap) / 4;
              final pillLeft = selectedIndex < 2
                  ? slotWidth * selectedIndex
                  : slotWidth * 2 + _centerGap + slotWidth * (selectedIndex - 2);
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: reduced
                        ? Duration.zero
                        : const Duration(milliseconds: 280),
                    curve: reduced ? Curves.linear : MotionTokens.snappy,
                    left: pillLeft + 3,
                    top: 6,
                    bottom: 6,
                    width: (slotWidth - 6).clamp(24.0, double.infinity),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: DesignTokens.violet
                            .withValues(alpha: dark ? 0.22 : 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: DesignTokens.violet
                              .withValues(alpha: dark ? 0.34 : 0.22),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      _NavTab(
                        icon: Icons.home_outlined,
                        selectedIcon: Icons.home_rounded,
                        label: labels[0],
                        selected: selectedIndex == 0,
                        onTap: () => onSelect(0),
                      ),
                      _NavTab(
                        icon: Icons.explore_outlined,
                        selectedIcon: Icons.explore_rounded,
                        label: labels[1],
                        selected: selectedIndex == 1,
                        onTap: () => onSelect(1),
                      ),
                      const SizedBox(width: _centerGap),
                      _NavTab(
                        icon: Icons.bookmarks_outlined,
                        selectedIcon: Icons.bookmarks_rounded,
                        label: labels[2],
                        selected: selectedIndex == 2,
                        onTap: () => onSelect(2),
                      ),
                      _NavTab(
                        icon: Icons.settings_outlined,
                        selectedIcon: Icons.settings_rounded,
                        label: labels[3],
                        selected: selectedIndex == 3,
                        onTap: () => onSelect(3),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? DesignTokens.violet : DesignTokens.muted;
    final reduced = MotionTokens.reduced(context);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: TactileScale(
          pressedScale: 0.90,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: selected ? 1.08 : 1.0,
                  duration: reduced ? Duration.zero : MotionTokens.fast,
                  curve: MotionTokens.resolveSpring(context),
                  child: Icon(
                    selected ? selectedIcon : icon,
                    size: 22,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedDefaultTextStyle(
                  duration: reduced ? Duration.zero : MotionTokens.fast,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? DesignTokens.ink : DesignTokens.muted,
                  ),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CenterGlowButton extends StatelessWidget {
  const _CenterGlowButton({required this.onTap, required this.label});

  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: TactileScale(
        pressedScale: 0.90,
        child: GestureDetector(
          onTap: () {
            HapticFeedback.mediumImpact();
            onTap();
          },
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: DesignTokens.spectrum,
              ),
              border: Border.all(color: DesignTokens.background, width: 3),
              boxShadow: DesignTokens.glowShadow,
            ),
            child: Container(
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.24),
                ),
              ),
              child: const Icon(
                Icons.graphic_eq_rounded,
                color: Colors.white,
                size: 27,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MiniPlayer extends StatefulWidget {
  const MiniPlayer(
      {super.key,
      required this.item,
      required this.controller,
      required this.resumeToken});

  final VideoItem item;
  final YoutubePlayerController controller;
  final int resumeToken;

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  YoutubePlayerController? _listeningController;
  MoodTubeState? _tubeState;
  int _lastHandledSleepPauseToken = 0;

  @override
  void initState() {
    super.initState();
    _tubeState = context.read<MoodTubeState>();
    _lastHandledSleepPauseToken = _tubeState!.sleepPauseToken;
    _tubeState!.addListener(_onStateChanged);
    _subscribeToController();
    _playAfterVisible();
  }

  @override
  void didUpdateWidget(covariant MiniPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      _unsubscribeFromController();
      _subscribeToController();
    }
    if (oldWidget.item.videoId != widget.item.videoId ||
        oldWidget.resumeToken != widget.resumeToken) {
      _playAfterVisible();
    }
  }

  @override
  void dispose() {
    _tubeState?.removeListener(_onStateChanged);
    _unsubscribeFromController();
    super.dispose();
  }

  void _onStateChanged() {
    if (!mounted) return;
    final state = _tubeState;
    if (state == null) return;
    final remaining = state.sleepRemaining;
    if (remaining != null &&
        remaining.inSeconds > 0 &&
        remaining.inSeconds <= 5) {
      try {
        widget.controller.setVolume((remaining.inSeconds * 20).clamp(10, 100));
      } catch (_) {}
    }
    if (state.sleepPauseToken != _lastHandledSleepPauseToken) {
      _lastHandledSleepPauseToken = state.sleepPauseToken;
      try {
        widget.controller.pause();
        widget.controller.setVolume(100);
      } catch (_) {}
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppText.of(context).sleepTimerFinished)),
      );
    }
  }

  void _subscribeToController() {
    _listeningController = widget.controller;
    _listeningController?.addListener(_onControllerStateChanged);
  }

  void _unsubscribeFromController() {
    _listeningController?.removeListener(_onControllerStateChanged);
    _listeningController = null;
  }

  void _onControllerStateChanged() {
    if (!mounted) return;
    final controller = _listeningController;
    if (controller == null) return;
    if (controller.value.hasError) {
      _unsubscribeFromController();
      final videoId = widget.item.videoId;
      final tubeState = context.read<MoodTubeState>();
      tubeState.blacklistVideo(videoId);

      if (!mounted) return;
      final next = tubeState.advanceToNextInQueue();
      if (next != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppText.of(context).playErrorGeneric)),
        );
        // Shell will rebuild mini controller for the new currentPlaying.
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppText.of(context).playErrorNoNext)),
      );
      tubeState.clearCurrentPlaying();
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final state = context.watch<MoodTubeState>();
    final sleepRemaining = state.sleepRemaining;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 2),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 6, 8),
            decoration: DesignTokens.glassDecoration(
              radius: 20,
              shadow: DesignTokens.cardShadow,
            ),
            child: Row(
              children: [
                // Official YouTube embed — kept completely unobstructed.
                SizedBox(
                  width: 124,
                  height: 70,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: YoutubePlayer(
                      controller: widget.controller,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: text.openFullPlayer,
                    child: TactileScale(
                      pressedScale: 0.98,
                      child: InkWell(
                        onTap: _openFullPlayer,
                        borderRadius: BorderRadius.circular(10),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                  color: DesignTokens.ink,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  if (sleepRemaining != null) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      margin: const EdgeInsets.only(right: 6),
                                      decoration: BoxDecoration(
                                        color: DesignTokens.violet
                                            .withValues(alpha: 0.16),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.bedtime_rounded,
                                              size: 11,
                                              color: DesignTokens.violet),
                                          const SizedBox(width: 3),
                                          Text(
                                            '${sleepRemaining.inMinutes}:${(sleepRemaining.inSeconds % 60).toString().padLeft(2, '0')}',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              color: DesignTokens.violet,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                  Expanded(
                                    child: Text(
                                      widget.item.channelTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: DesignTokens.muted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                TactileScale(
                  pressedScale: 0.88,
                  child: IconButton(
                    tooltip: text.openFullPlayer,
                    visualDensity: VisualDensity.compact,
                    onPressed: _openFullPlayer,
                    icon: const Icon(Icons.keyboard_arrow_up_rounded),
                  ),
                ),
                TactileScale(
                  pressedScale: 0.88,
                  child: IconButton(
                    tooltip: text.close,
                    visualDensity: VisualDensity.compact,
                    onPressed: state.clearCurrentPlaying,
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFullPlayer() {
    final state = context.read<MoodTubeState>();
    final queue = state.playQueue;
    state.setFullPlayerActive(true);
    Navigator.of(context).push(
      spectrumRoute(
        PlayerScreen(
          item: widget.item,
          queue: queue.isEmpty ? [widget.item] : queue,
          moodId: state.currentMoodId,
        ),
        vertical: true,
      ),
    );
  }

  void _playAfterVisible() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.play();
    });
  }
}

class PremiumHeader extends StatelessWidget {
  const PremiumHeader(
      {super.key,
      required this.title,
      required this.subtitle,
      required this.accent,
      this.trailing});

  final String title;
  final String subtitle;
  final Color accent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    // Editorial header: a slim spectrum bar + oversized tight-tracked title on
    // the page background itself — no boxed card, the type carries the design.
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: DesignTokens.spectrum,
              ),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 10,
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 32,
                        height: 1.05,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                        color: DesignTokens.ink)),
                const SizedBox(height: 6),
                Text(subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: DesignTokens.muted)),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 14),
            trailing!,
          ],
        ],
      ),
    );
  }
}

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
              color: color.withValues(alpha: 0.48),
              blurRadius: 10,
              spreadRadius: 1)
        ],
      ),
    );
  }
}
