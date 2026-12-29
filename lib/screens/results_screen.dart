import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:moodtube/ads/ads.dart' as ads;
import 'package:moodtube/l10n/app_text.dart';
import 'package:moodtube/models/mood_preset.dart';
import 'package:moodtube/models/video_item.dart';
import 'package:moodtube/screens/player_screen.dart';
import 'package:moodtube/state/mood_tube_state.dart';
import 'package:moodtube/theme/tokens.dart';
import 'package:moodtube/widgets/motion.dart';
import 'package:moodtube/widgets/navigation.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key, required this.mood, this.sourceText});

  final MoodPreset mood;
  final String? sourceText;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  late Future<List<VideoItem>> resultsFuture;

  @override
  void initState() {
    super.initState();
    resultsFuture = _loadResults();
  }

  Future<List<VideoItem>> _loadResults() {
    final state = context.read<MoodTubeState>();
    final sourceText = widget.sourceText;
    return sourceText == null || sourceText.isEmpty
        ? state.searchMoodAndRemember(widget.mood)
        : state.searchTextAndRemember(sourceText);
  }

  void _retry() {
    setState(() {
      resultsFuture = _loadResults();
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final accent = accentColorForMoodId(widget.mood.id);
    return Scaffold(
      backgroundColor: DesignTokens.background,
      appBar: AppBar(
          title: Text(widget.sourceText == null || widget.sourceText!.isEmpty
              ? text.moodName(widget.mood.id)
              : widget.sourceText!)),
      body: SoftPage(
        tint: accent,
        child: FutureBuilder<List<VideoItem>>(
          future: resultsFuture,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 32, horizontal: 22),
                    decoration: DesignTokens.cardDecoration(radius: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.cloud_off_rounded,
                            size: 40, color: DesignTokens.muted),
                        const SizedBox(height: 12),
                        Text(text.genericError,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: DesignTokens.sage,
                                fontSize: 14,
                                height: 1.4,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.center,
                          children: [
                            SpectrumButton(
                              onPressed: _retry,
                              icon: Icons.refresh_rounded,
                              label: text.retry,
                              height: 44,
                            ),
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: Text(text.tryAnotherMood),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            if (!snapshot.hasData) {
              // Skeleton cards matching final card proportions (Airbnb 1382587954).
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 34),
                children: const [
                  MoodSkeletonCard(),
                  MoodSkeletonCard(),
                  MoodSkeletonCard(),
                ],
              );
            }
            final results = snapshot.data!;
            if (results.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        vertical: 32, horizontal: 22),
                    decoration: DesignTokens.cardDecoration(radius: 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.library_music_outlined,
                            size: 40, color: DesignTokens.muted),
                        const SizedBox(height: 12),
                        Text(text.noPlaylistsFound,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: DesignTokens.ink,
                                fontSize: 15,
                                height: 1.4,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.center,
                          children: [
                            SpectrumButton(
                              onPressed: _retry,
                              icon: Icons.refresh_rounded,
                              label: text.retry,
                              height: 44,
                            ),
                            OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: Text(text.tryAnotherMood),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            final children = <Widget>[
              Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                decoration: BoxDecoration(
                  color: DesignTokens.panel.withValues(
                      alpha: DesignTokens.isDark ? 0.72 : 0.85),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withValues(alpha: 0.28)),
                ),
                child: Row(
                  children: [
                    StatusDot(color: accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(text.moodDescription(widget.mood.id),
                              style: TextStyle(
                                  fontSize: 14.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w700,
                                  color: DesignTokens.ink)),
                          if (widget.sourceText != null &&
                              widget.sourceText!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                                '${text.sourceMoodPrefix}: ${widget.sourceText}',
                                style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: DesignTokens.muted)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ];
            for (var i = 0; i < results.length; i++) {
              children.add(StaggeredReveal(
                index: i,
                child: VideoResultCard(
                    item: results[i], queue: results, moodId: widget.mood.id),
              ));
              // Native ad after the 4th result (index 3) — natural mid-list slot.
              if (i == 3) children.add(ads.resultsListAd());
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 34),
              children: children,
            );
          },
        ),
      ),
    );
  }
}

class ThumbnailFallback extends StatelessWidget {
  const ThumbnailFallback({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            DesignTokens.cobalt.withValues(alpha: 0.22),
            DesignTokens.violet.withValues(alpha: 0.20),
            DesignTokens.rose.withValues(alpha: 0.18),
          ],
        ),
        color: DesignTokens.panelAlt,
      ),
      alignment: Alignment.center,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
            color: DesignTokens.panel.withValues(alpha: 0.8),
            shape: BoxShape.circle),
        child: const Icon(Icons.play_arrow_rounded,
            color: DesignTokens.violet, size: 28),
      ),
    );
  }
}

class VideoResultCard extends StatelessWidget {
  const VideoResultCard(
      {super.key, required this.item, this.queue, this.moodId});

  final VideoItem item;
  final List<VideoItem>? queue;
  final String? moodId;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final state = context.watch<MoodTubeState>();
    final saved = state.isSaved(item.videoId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TactileScale(
        pressedScale: 0.985,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: DesignTokens.cardDecoration(radius: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () => _play(context),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(
                            imageUrl: item.thumbnailUrl,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) =>
                                const ThumbnailFallback()),
                        Center(
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.54),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.72),
                                  width: 1.5),
                            ),
                            child: const Icon(Icons.play_arrow_rounded,
                                color: Colors.white, size: 30),
                          ),
                        ),
                        Positioned(
                          right: 10,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.72),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              text.clockDuration(item.durationSeconds),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 16.5,
                            height: 1.24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: DesignTokens.ink)),
                  ),
                  const SizedBox(width: 4),
                  SpringBookmarkButton(
                    saved: saved,
                    tooltip: saved ? text.saved : text.save,
                    onPressed: () => state.toggleSaved(item),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${item.channelTitle} · ${text.views(item.viewCount)} · ${text.published(item.publishedText)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 12.5,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: DesignTokens.muted),
              ),
              if (item.tags.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ...item.tags
                        .take(4)
                        .map((tag) => Chip(
                              label: Text(text.tag(tag)),
                              visualDensity: VisualDensity.compact,
                            )),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: SpectrumButton(
                  height: 46,
                  icon: Icons.play_arrow_rounded,
                  label: text.play,
                  onPressed: () => _play(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _play(BuildContext context) {
    final playQueue = queue ?? [item];
    context.read<MoodTubeState>().startPlayback(
          item,
          queue: playQueue,
          moodId: moodId,
          fullPlayer: true,
        );
    Navigator.of(context).push(
      spectrumRoute(
        PlayerScreen(item: item, queue: playQueue, moodId: moodId),
        vertical: true,
      ),
    );
  }
}
