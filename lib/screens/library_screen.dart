import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:moodtube/l10n/app_text.dart';
import 'package:moodtube/models/mood_preset.dart';
import 'package:moodtube/models/video_item.dart';
import 'package:moodtube/screens/player_screen.dart';
import 'package:moodtube/screens/results_screen.dart';
import 'package:moodtube/state/mood_tube_state.dart';
import 'package:moodtube/theme/tokens.dart';
import 'package:moodtube/widgets/motion.dart';
import 'package:moodtube/widgets/navigation.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.onOpenExplore});

  final VoidCallback? onOpenExplore;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String category = 'all';
  final Map<String, GlobalKey> _chipKeys = {
    for (final key in libraryFilterKeys) key: GlobalKey(),
  };

  Color _categoryTint(String key) {
    return switch (key) {
      'study' => DesignTokens.cobalt,
      'cafe' => DesignTokens.peach,
      'sleep' => DesignTokens.auraBlue,
      'workout' => DesignTokens.rose,
      'drive' => DesignTokens.mint,
      _ => DesignTokens.violet,
    };
  }

  void _selectCategory(String key) {
    if (category == key) return;
    HapticFeedback.selectionClick();
    setState(() => category = key);
    // Auto-scroll selected filter chip toward center (YouTube Music 1311556708).
    final chipContext = _chipKeys[key]?.currentContext;
    if (chipContext != null) {
      Scrollable.ensureVisible(
        chipContext,
        alignment: 0.5,
        duration: MotionTokens.resolve(
            context, const Duration(milliseconds: 280)),
        curve: MotionTokens.smoothOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final reduced = MotionTokens.reduced(context);
    final saved = context.watch<MoodTubeState>().saved;
    final filtered = category == 'all'
        ? saved
        : saved.where((item) => libraryCategoryKey(item) == category).toList();
    final tint = _categoryTint(category);
    return SoftPage(
      tint: tint,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 34),
        children: [
          PremiumHeader(
              title: text.library,
              subtitle: text.librarySubtitle,
              accent: tint),
          const SizedBox(height: 18),
          // Right-edge fade hints that the chip row scrolls (the last chips
          // sit off-screen on narrow devices).
          ShaderMask(
            shaderCallback: (rect) => const LinearGradient(
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0.0, 0.92, 1.0],
            ).createShader(rect),
            blendMode: BlendMode.dstIn,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 28),
              child: Row(
                children: libraryFilterKeys
                    .map((item) => Padding(
                          key: _chipKeys[item],
                          padding: const EdgeInsets.only(right: 8),
                          child: TactileScale(
                            pressedScale: 0.94,
                            child: ChoiceChip(
                              label: Text(text.category(item)),
                              selected: category == item,
                              side: BorderSide(
                                color: category == item
                                    ? tint.withValues(alpha: 0.55)
                                    : DesignTokens.cardBorder,
                              ),
                              selectedColor: tint.withValues(
                                  alpha: DesignTokens.isDark ? 0.24 : 0.14),
                              onSelected: (_) => _selectCategory(item),
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: 20),
          AnimatedSwitcher(
            duration: reduced ? Duration.zero : MotionTokens.fast,
            switchInCurve: MotionTokens.smoothOut,
            child: filtered.isEmpty
                ? Padding(
                    key: ValueKey('empty_$category'),
                    padding: const EdgeInsets.only(top: 32),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 36, horizontal: 20),
                      decoration: DesignTokens.cardDecoration(radius: 24),
                      child: Column(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  tint.withValues(alpha: 0.22),
                                  DesignTokens.rose.withValues(alpha: 0.18),
                                ],
                              ),
                              border: Border.all(
                                color: tint.withValues(alpha: 0.28),
                              ),
                            ),
                            child: Icon(Icons.bookmark_border_rounded,
                                color: tint, size: 30),
                          ),
                          const SizedBox(height: 14),
                          Text(
                              saved.isEmpty
                                  ? text.noSavedItems
                                  : text.libraryFilterEmpty,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: DesignTokens.ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800)),
                          if (saved.isEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              text.libraryEmptySubtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: DesignTokens.muted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                          if (saved.isEmpty &&
                              widget.onOpenExplore != null) ...[
                            const SizedBox(height: 18),
                            SpectrumButton(
                              icon: Icons.travel_explore_rounded,
                              label: text.saveFromExplore,
                              height: 46,
                              onPressed: widget.onOpenExplore,
                            ),
                          ] else if (saved.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            SpectrumButton(
                              label: text.showAllSaved,
                              height: 46,
                              onPressed: () => _selectCategory('all'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                : Column(
                    key: ValueKey('list_${category}_${filtered.length}'),
                    children: [
                      for (var i = 0; i < filtered.length; i++)
                        StaggeredReveal(
                          index: i,
                          child: CompactVideoRow(
                            item: filtered[i],
                            showDelete: true,
                            queue: filtered,
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class CompactVideoRow extends StatelessWidget {
  const CompactVideoRow(
      {super.key, required this.item, this.showDelete = false, this.queue});

  final VideoItem item;
  final bool showDelete;
  final List<VideoItem>? queue;

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TactileScale(
        pressedScale: 0.985,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              final playQueue = queue ?? [item];
              context.read<MoodTubeState>().startPlayback(
                    item,
                    queue: playQueue,
                    fullPlayer: true,
                  );
              Navigator.of(context).push(
                spectrumRoute(
                  PlayerScreen(item: item, queue: playQueue),
                  vertical: true,
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: DesignTokens.cardDecoration(),
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    height: 64,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CachedNetworkImage(
                              imageUrl: item.thumbnailUrl,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) =>
                                  const ThumbnailFallback()),
                          Positioned(
                            right: 5,
                            bottom: 5,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.56),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.65),
                                ),
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 14.5,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                                color: DesignTokens.ink)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.schedule_rounded,
                                size: 13, color: DesignTokens.muted),
                            const SizedBox(width: 4),
                            Text(text.clockDuration(item.durationSeconds),
                                style: TextStyle(
                                    fontSize: 12,
                                    color: DesignTokens.muted,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(width: 10),
                            Icon(Icons.headphones_rounded,
                                size: 13, color: DesignTokens.muted),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(text.listeners(item.viewCount),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: DesignTokens.muted,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  TactileScale(
                    pressedScale: 0.88,
                    child: IconButton(
                      tooltip:
                          showDelete ? text.removeFromLibrary : text.play,
                      visualDensity: VisualDensity.compact,
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        context.read<MoodTubeState>().toggleSaved(item);
                      },
                      icon: Icon(
                          showDelete
                              ? Icons.delete_outline_rounded
                              : Icons.chevron_right_rounded,
                          color: DesignTokens.muted),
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
