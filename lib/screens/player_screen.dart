import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import 'package:moodtube/l10n/app_text.dart';
import 'package:moodtube/models/mood_preset.dart';
import 'package:moodtube/models/video_item.dart';
import 'package:moodtube/screens/results_screen.dart';
import 'package:moodtube/services/share_service.dart';
import 'package:moodtube/state/mood_tube_state.dart';
import 'package:moodtube/theme/tokens.dart';

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.item,
    this.queue,
    this.moodId,
  });

  final VideoItem item;

  /// Optional skip-queue used when advancing tracks or when a video errors.
  final List<VideoItem>? queue;

  /// Optional mood context preserved across history & queue skips.
  final String? moodId;

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late YoutubePlayerController controller;
  late final MoodTubeState _tubeState;
  late VideoItem _item;
  var _shouldResumeMiniPlayer = true;
  bool _showYouTubeOverlay = false;
  bool _overlayDismissed = false;
  bool _handlingError = false;
  bool? _lastLandscape;
  Timer? _overlayTimer;
  int _lastHandledSleepPauseToken = 0;

  @override
  void initState() {
    super.initState();
    _tubeState = context.read<MoodTubeState>();
    _item = widget.item;
    _lastHandledSleepPauseToken = _tubeState.sleepPauseToken;
    _tubeState.setFullPlayerActive(true);
    _tubeState.addListener(_onStateChanged);
    // Only record/start playback when PlayerScreen was opened directly without
    // the caller already calling startPlayback for this item (avoids clobbering
    // moodId or double-recording when expanding from MiniPlayer).
    if (_tubeState.currentPlaying?.videoId != _item.videoId) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _tubeState.startPlayback(
          _item,
          queue: widget.queue,
          moodId: widget.moodId,
          fullPlayer: true,
        );
      });
    }
    controller = _buildController(_item.videoId);
    controller.addListener(_trackPlaybackIntent);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.play();
    });
  }

  YoutubePlayerController _buildController(String videoId) {
    return YoutubePlayerController(
      initialVideoId: videoId,
    );
  }

  void _onStateChanged() {
    if (!mounted) return;
    // Smooth fade-out during the final 5 seconds of a sleep timer.
    final remaining = _tubeState.sleepRemaining;
    if (remaining != null &&
        remaining.inSeconds > 0 &&
        remaining.inSeconds <= 5) {
      try {
        controller.setVolume((remaining.inSeconds * 20).clamp(10, 100));
      } catch (_) {}
    }
    if (_tubeState.sleepPauseToken != _lastHandledSleepPauseToken) {
      _lastHandledSleepPauseToken = _tubeState.sleepPauseToken;
      _shouldResumeMiniPlayer = false;
      try {
        controller.pause();
        controller.setVolume(100);
      } catch (_) {}
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppText.of(context).sleepTimerFinished)),
      );
    }
  }

  @override
  void dispose() {
    _overlayTimer?.cancel();
    _tubeState.removeListener(_onStateChanged);
    _tubeState.setFullPlayerActive(false);
    if (_shouldResumeMiniPlayer) {
      _tubeState.requestMiniPlayerResume(_item);
    }
    controller.removeListener(_trackPlaybackIntent);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final state = context.watch<MoodTubeState>();
    final saved = state.isSaved(_item.videoId);
    final queue = state.playQueue;
    final sleepRemaining = state.sleepRemaining;
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    final player = YoutubePlayer(
      controller: controller,
      key: ValueKey(_item.videoId),
    );
    _syncSystemUi(isLandscape);
    if (isLandscape) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: SizedBox.expand(child: player),
      );
    }

    return Scaffold(
      backgroundColor: DesignTokens.background,
      appBar: AppBar(
        title: Text(text.play),
        actions: [
          if (sleepRemaining != null)
            TextButton.icon(
              onPressed: () => _showSleepTimerSheet(context),
              icon: const Icon(Icons.bedtime_rounded,
                  size: 18, color: DesignTokens.violet),
              label: Text(
                _formatCountdown(sleepRemaining),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: DesignTokens.violet,
                ),
              ),
            )
          else
            IconButton(
              tooltip: text.sleepTimer,
              onPressed: () => _showSleepTimerSheet(context),
              icon: const Icon(Icons.bedtime_outlined),
            ),
          IconButton(
            tooltip: text.share,
            onPressed: () => _shareCurrent(context),
            icon: const Icon(Icons.share_rounded),
          ),
        ],
      ),
      body: Stack(
        children: [
          SoftPage(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 34),
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: softPanelDecoration(color: DesignTokens.panelAlt),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: YoutubePlayerBuilder(
                      player: player,
                      builder: (context, player) => player,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(_item.title,
                    style: TextStyle(
                        fontSize: 21,
                        height: 1.2,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: DesignTokens.ink)),
                const SizedBox(height: 8),
                Text(_item.channelTitle,
                    style: TextStyle(
                        fontSize: 14,
                        color: DesignTokens.sage,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  '${text.duration(_item.durationSeconds)} · ${text.views(_item.viewCount)} · ${text.published(_item.publishedText)}',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: DesignTokens.muted,
                  ),
                ),
                if (_item.tags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _item.tags
                        .take(4)
                        .map((tag) => Chip(
                              label: Text(text.tag(tag)),
                              visualDensity: VisualDensity.compact,
                            ))
                        .toList(),
                  ),
                ],
                if (queue.length > 1) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: softPanelDecoration(
                        color: DesignTokens.panel,
                        shadow: DesignTokens.smallShadow),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: text.previousTrack,
                          onPressed: state.hasPreviousInQueue
                              ? () {
                                  final prev = state.stepToPreviousInQueue();
                                  if (prev != null) {
                                    HapticFeedback.selectionClick();
                                    _swapToVideo(prev);
                                  }
                                }
                              : null,
                          icon: const Icon(Icons.skip_previous_rounded),
                        ),
                        Expanded(
                          child: Text(
                            '${state.playQueueIndex + 1} / ${queue.length}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: DesignTokens.sage,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: text.nextTrack,
                          onPressed: state.hasNextInQueue
                              ? () {
                                  final next = state.advanceToNextInQueue();
                                  if (next != null) {
                                    HapticFeedback.selectionClick();
                                    _swapToVideo(next);
                                  }
                                }
                              : null,
                          icon: const Icon(Icons.skip_next_rounded),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => state.toggleSaved(_item),
                        icon: Icon(saved
                            ? Icons.bookmark
                            : Icons.bookmark_add_outlined),
                        label: Text(saved ? text.saved : text.savePlaylist),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final mood =
                              matchMood('${_item.title} ${_item.tags.join(' ')}');
                          Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => ResultsScreen(mood: mood)));
                        },
                        icon: const Icon(Icons.queue_music),
                        label: Text(
                          text.similarPlaylists,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () async {
                      try {
                        await launchUrl(Uri.parse(_item.youtubeUrl),
                            mode: LaunchMode.inAppBrowserView);
                      } catch (_) {
                        // Keep playback usable even if the in-app browser is absent.
                      }
                    },
                    icon: const Icon(Icons.open_in_new),
                    label: Text(text.openInYouTube),
                  ),
                ),
                if (queue.length > 1) ...[
                  const SizedBox(height: 26),
                  Text(
                    text.upNext,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: DesignTokens.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < queue.length; i++)
                    if (!state.isBlacklisted(queue[i].videoId))
                      _QueueRow(
                        item: queue[i],
                        active: i == state.playQueueIndex,
                        onTap: () {
                          if (i == state.playQueueIndex) return;
                          final jumped = state.jumpToQueueIndex(i);
                          if (jumped != null) {
                            HapticFeedback.selectionClick();
                            _swapToVideo(jumped);
                          }
                        },
                      ),
                ],
              ],
            ),
          ),
          if (_showYouTubeOverlay)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 400),
                opacity: _showYouTubeOverlay ? 1.0 : 0.0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.85),
                        Colors.black.withValues(alpha: 0.35),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.5, 1.0],
                    ),
                  ),
                  padding: EdgeInsets.only(
                    top: 30,
                    left: 20,
                    right: 20,
                    bottom: MediaQuery.of(context).padding.bottom + 20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.open_in_new_rounded,
                              color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              text.overlaySeeMore,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: text.close,
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              _overlayTimer?.cancel();
                              setState(() {
                                _showYouTubeOverlay = false;
                                _overlayDismissed = true;
                              });
                            },
                            icon: const Icon(Icons.close_rounded,
                                color: Colors.white70, size: 22),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            _overlayTimer?.cancel();
                            setState(() {
                              _showYouTubeOverlay = false;
                              _overlayDismissed = true;
                            });
                            launchUrl(
                              Uri.parse(_item.youtubeUrl),
                              mode: LaunchMode.externalApplication,
                            );
                          },
                          icon: const Icon(Icons.open_in_new, size: 18),
                          label: Text(text.openInYouTube),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFF0000),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _shareCurrent(BuildContext context) async {
    final text = AppText.of(context);
    final payload = text.shareMessage(_item.title, _item.youtubeUrl);
    final openedSheet = await ShareService.shareText(
      payload,
      subject: _item.title,
    );
    if (!openedSheet && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text.shareCopied)),
      );
    }
  }

  void _showSleepTimerSheet(BuildContext context) {
    final text = AppText.of(context);
    final state = context.read<MoodTubeState>();
    const presets = [15, 30, 60, 90];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Container(
          decoration: BoxDecoration(
            color: DesignTokens.sheet,
            border: Border(top: BorderSide(color: DesignTokens.cardBorder)),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: DesignTokens.muted.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Icon(Icons.bedtime_rounded,
                          color: DesignTokens.violet, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        text.sleepTimer,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: DesignTokens.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    text.sleepTimerHelp,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: DesignTokens.muted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: presets
                        .map((min) => FilledButton.tonal(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                state.setSleepTimer(Duration(minutes: min));
                                Navigator.of(sheetContext).pop();
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                        content: Text(text.sleepTimerSet(min))),
                                  );
                                }
                              },
                              child: Text(text.sleepTimerMinutes(min)),
                            ))
                        .toList(),
                  ),
                  if (state.hasSleepTimer) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () {
                          state.cancelSleepTimer();
                          try {
                            controller.setVolume(100);
                          } catch (_) {}
                          Navigator.of(sheetContext).pop();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(text.sleepTimerCanceled)),
                            );
                          }
                        },
                        child: Text(text.sleepTimerOff),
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

  static String _formatCountdown(Duration d) {
    final total = d.inSeconds;
    final m = total ~/ 60;
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _syncSystemUi(bool isLandscape) {
    if (_lastLandscape == isLandscape) return;
    _lastLandscape = isLandscape;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      SystemChrome.setEnabledSystemUIMode(
        isLandscape ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
      );
    });
  }

  void _trackPlaybackIntent() {
    final value = controller.value;
    if (value.hasError) {
      if (_handlingError) return;
      _handlingError = true;
      controller.removeListener(_trackPlaybackIntent);
      final videoId = _item.videoId;
      _tubeState.blacklistVideo(videoId);

      final next = _tubeState.advanceToNextInQueue();
      if (next != null) {
        final errMsg = AppText.of(context).playErrorGeneric;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errMsg)),
          );
          _swapToVideo(next);
        });
        return;
      }

      // No next playable track in queue: clear broken currentPlaying so
      // MiniPlayer doesn't stick around with the blacklisted video.
      _shouldResumeMiniPlayer = false;
      _tubeState.clearCurrentPlaying();
      final errMsg = AppText.of(context).playErrorNoNext;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errMsg)),
          );
          Navigator.of(context).pop();
        }
      });
      return;
    }
    if (value.playerState == PlayerState.paused ||
        value.playerState == PlayerState.ended) {
      _shouldResumeMiniPlayer = false;
      return;
    }
    if (value.isPlaying ||
        value.playerState == PlayerState.playing ||
        value.playerState == PlayerState.buffering) {
      _shouldResumeMiniPlayer = true;
    }
    if (value.isPlaying &&
        value.position.inSeconds >= 30 &&
        !_overlayDismissed &&
        !_showYouTubeOverlay) {
      setState(() => _showYouTubeOverlay = true);
      _overlayTimer?.cancel();
      _overlayTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) {
          setState(() {
            _showYouTubeOverlay = false;
            _overlayDismissed = true;
          });
        }
      });
    }
  }

  void _swapToVideo(VideoItem next) {
    _overlayTimer?.cancel();
    controller.removeListener(_trackPlaybackIntent);
    final old = controller;
    setState(() {
      _item = next;
      _showYouTubeOverlay = false;
      _overlayDismissed = false;
      _handlingError = false;
      _shouldResumeMiniPlayer = true;
      controller = _buildController(next.videoId);
    });
    controller.addListener(_trackPlaybackIntent);
    Future.microtask(() => old.dispose());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.play();
    });
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final VideoItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: active
                  ? DesignTokens.violet.withValues(alpha: 0.14)
                  : DesignTokens.panel,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: active
                    ? DesignTokens.violet.withValues(alpha: 0.45)
                    : DesignTokens.cardBorder,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  active
                      ? Icons.graphic_eq_rounded
                      : Icons.play_arrow_rounded,
                  size: 20,
                  color: active ? DesignTokens.violet : DesignTokens.muted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight:
                              active ? FontWeight.w800 : FontWeight.w700,
                          color: active
                              ? DesignTokens.violet
                              : DesignTokens.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.channelTitle} · ${text.clockDuration(item.durationSeconds)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: DesignTokens.muted,
                        ),
                      ),
                    ],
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
