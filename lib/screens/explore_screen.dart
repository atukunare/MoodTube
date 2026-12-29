import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:moodtube/l10n/app_text.dart';
import 'package:moodtube/models/mood_preset.dart';
import 'package:moodtube/screens/home_screen.dart';
import 'package:moodtube/screens/results_screen.dart';
import 'package:moodtube/state/mood_tube_state.dart';
import 'package:moodtube/theme/tokens.dart';
import 'package:moodtube/widgets/motion.dart';
import 'package:moodtube/widgets/navigation.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final controller = TextEditingController();
  final focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (_focused != focusNode.hasFocus) {
      setState(() => _focused = focusNode.hasFocus);
    }
  }

  @override
  void dispose() {
    focusNode.removeListener(_onFocusChange);
    focusNode.dispose();
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final reduced = MotionTokens.reduced(context);
    return SoftPage(
      tint: DesignTokens.cobalt,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 34),
        children: [
          PremiumHeader(
              title: text.explore,
              subtitle: text.smartMoodMatching,
              accent: DesignTokens.cobalt),
          const SizedBox(height: 24),
          AnimatedContainer(
            duration: reduced ? Duration.zero : MotionTokens.fast,
            curve: MotionTokens.smoothOut,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: _focused
                  ? DesignTokens.accentGlow(DesignTokens.violet)
                  : DesignTokens.smallShadow,
            ),
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                labelText: text.searchHint,
                suffixIcon: AnimatedSwitcher(
                  duration: reduced ? Duration.zero : MotionTokens.fast,
                  child: controller.text.isEmpty
                      ? const SizedBox.shrink(key: ValueKey('empty'))
                      : IconButton(
                          key: const ValueKey('clear'),
                          tooltip: text.clearSearch,
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            controller.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.close_rounded, size: 20),
                        ),
                ),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(context),
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: SpectrumButton(
              icon: Icons.travel_explore_rounded,
              label: text.findRecommendations,
              onPressed: () => _search(context),
            ),
          ),
          const SizedBox(height: 26),
          _buildRecentSearches(context, text),
          Text(text.tryReco,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: DesignTokens.ink)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: text.searchExamples
                .map((example) => TactileScale(
                      pressedScale: 0.94,
                      child: ActionChip(
                        label: Text(example),
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          controller.text = example;
                          _search(context);
                        },
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 26),
          Text(text.quickMoods,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: DesignTokens.ink)),
          const SizedBox(height: 12),
          ShaderMask(
            shaderCallback: (rect) => const LinearGradient(
              colors: [Colors.white, Colors.white, Colors.transparent],
              stops: [0.0, 0.92, 1.0],
            ).createShader(rect),
            blendMode: BlendMode.dstIn,
            child: SizedBox(
              height: 98,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: 24),
                clipBehavior: Clip.none,
                itemCount: dialMoodPresets.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (context, index) => StaggeredReveal(
                  index: index,
                  offsetY: 8,
                  child: QuickMoodChip(mood: dialMoodPresets[index]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSearches(BuildContext context, AppText text) {
    final state = context.watch<MoodTubeState>();
    final recent = state.recentSearches;
    if (recent.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              text.recentSearches,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: DesignTokens.ink,
              ),
            ),
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                state.clearRecentSearches();
              },
              child: Text(
                text.clearAll,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: DesignTokens.violet,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: recent.map((query) {
            return TactileScale(
              pressedScale: 0.94,
              child: InputChip(
                label: Text(query),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  controller.text = query;
                  _search(context);
                },
                onDeleted: () => state.removeRecentSearch(query),
                deleteIcon: const Icon(Icons.close, size: 16),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 26),
      ],
    );
  }

  void _search(BuildContext context) {
    final languageCode = context
        .read<MoodTubeState>()
        .effectiveLanguageCode(Localizations.localeOf(context));
    final fallback = AppText(languageCode).emptySearchFallback;
    final query =
        controller.text.trim().isEmpty ? fallback : controller.text.trim();
    Navigator.of(context).push(
      spectrumRoute(
        ResultsScreen(mood: matchMood(query), sourceText: query),
      ),
    );
  }
}
