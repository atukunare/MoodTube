import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:moodtube/app.dart';
import 'package:moodtube/data/mock_catalog.dart';
import 'package:moodtube/l10n/app_text.dart';
import 'package:moodtube/models/mood_preset.dart';
import 'package:moodtube/models/video_item.dart';
import 'package:moodtube/screens/library_screen.dart';
import 'package:moodtube/services/search_service.dart';
import 'package:moodtube/state/mood_tube_state.dart';
import 'package:moodtube/widgets/mood_dial.dart';

void main() {
  testWidgets('MoodTube home renders mood cards', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => MoodTubeState(),
        child: const MoodTubeApp(),
      ),
    );

    // The wordmark is rendered as two texts: gradient "Mood" + ink "Tube".
    expect(find.text('Mood'), findsOneWidget);
    expect(find.text('Tube'), findsOneWidget);
    // Atmosphere mood dial node labels (calm -> energetic spectrum).
    expect(find.text('Calm'), findsWidgets);
    expect(find.text('Exciting'), findsWidgets);
    // Smart Picks section is below the fold; scroll to reveal it.
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pump();
    expect(find.text('Smart Picks'), findsWidgets);
  });

  test('scores long playlists higher than short videos', () {
    final score = scoreVideo(
      title: 'relaxing cafe jazz playlist 2 hours',
      durationSeconds: 7200,
      viewCount: 1000000,
      mood: moodPresets[1],
    );

    expect(score, greaterThan(80));
  });

  test('free text search ranks matching mood results', () {
    final results =
        YouTubeSearchService().offlineResultsForQuery('kpop pop playlist');

    expect(results, isNotEmpty);
    // The top result must come from the matched mood's catalog. (Titles are
    // real YouTube titles now, so asserting on title text would couple the
    // test to catalog wording instead of ranking behaviour.)
    final kpopIds =
        mockCatalog['kpop_pop']!.map((video) => video.videoId).toSet();
    expect(kpopIds.contains(results.first.videoId), isTrue);
  });

  test(
      'smart recommendations include Scapetune after search in a variable slot',
      () {
    final candidates =
        YouTubeSearchService().offlineResultsForQuery('rainy night jazz');
    final results = buildSmartRecommendations(candidates,
        lastSearchText: 'rainy night jazz', searchCount: 1);

    expect(results, hasLength(3));
    expect(results.where((item) => item.channelTitle == 'Scapetune'),
        hasLength(1));
  });

  test(
      'mini player resume request only increments for the current playing item',
      () {
    const item = VideoItem(
      videoId: 'resume-video',
      title: 'Resume playback test',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['공부'],
      score: 90,
    );
    const other = VideoItem(
      videoId: 'other-video',
      title: 'Other playback test',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['카페'],
      score: 80,
    );
    final state = MoodTubeState();

    expect(state.miniPlayerResumeToken, 0);
    state.requestMiniPlayerResume(item);
    expect(state.miniPlayerResumeToken, 0);

    state.setCurrentPlaying(item);
    state.requestMiniPlayerResume(other);
    expect(state.miniPlayerResumeToken, 0);

    state.requestMiniPlayerResume(item);
    expect(state.miniPlayerResumeToken, 1);
  });

  test('play queue advances past blacklisted tracks', () {
    const a = VideoItem(
      videoId: 'a',
      title: 'A',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['공부'],
      score: 90,
    );
    const b = VideoItem(
      videoId: 'b',
      title: 'B',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['카페'],
      score: 80,
    );
    const c = VideoItem(
      videoId: 'c',
      title: 'C',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['밤'],
      score: 70,
    );
    final state = MoodTubeState();
    state.startPlayback(a, queue: const [a, b, c]);
    expect(state.currentPlaying?.videoId, 'a');
    expect(state.fullPlayerActive, isFalse);

    state.fullPlayerActive = true;
    expect(state.fullPlayerActive, isTrue);

    // Simulate blacklist without clearing current (caller advances).
    state.blacklistVideo('a');
    final next = state.advanceToNextInQueue();
    expect(next?.videoId, 'b');
    expect(state.currentPlaying?.videoId, 'b');

    state.blacklistVideo('b');
    final last = state.advanceToNextInQueue();
    expect(last?.videoId, 'c');

    state.blacklistVideo('c');
    expect(state.advanceToNextInQueue(), isNull);
  });

  test('play history records mood and builds weekly distribution', () async {
    SharedPreferences.setMockInitialValues({});
    final state = MoodTubeState();
    await state.load();
    const study = VideoItem(
      videoId: 'hist-1',
      title: 'Study mix',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['공부'],
      score: 90,
    );
    const cafe = VideoItem(
      videoId: 'hist-2',
      title: 'Cafe jazz',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['카페'],
      score: 80,
    );
    state.startPlayback(study, moodId: 'study_work');
    await Future<void>.delayed(Duration.zero);
    state.startPlayback(cafe, moodId: 'cafe_jazz');
    await Future<void>.delayed(Duration.zero);
    state.startPlayback(study, moodId: 'study_work');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(state.playHistory.length, greaterThanOrEqualTo(2));
    expect(state.recentPlays.first.item.videoId, 'hist-1');
    expect(state.weeklyPlayCount, greaterThanOrEqualTo(3));
    final top = state.weeklyMoodDistribution.first;
    expect(top.moodId, 'study_work');
    expect(top.count, greaterThanOrEqualTo(2));
  });

  test('full player flag clears with clearCurrentPlaying', () {
    const item = VideoItem(
      videoId: 'x',
      title: 'X',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['공부'],
      score: 90,
    );
    final state = MoodTubeState();
    state.startPlayback(item);
    state.setFullPlayerActive(true);
    expect(state.fullPlayerActive, isTrue);
    state.clearCurrentPlaying();
    expect(state.currentPlaying, isNull);
    expect(state.fullPlayerActive, isFalse);
  });

  test('api daily budget gates and rolls back on empty results path', () async {
    SharedPreferences.setMockInitialValues({});
    final state = MoodTubeState();
    await state.load();
    // Force API mode with empty key → offline path, no budget spend.
    await state.setApiKey('');
    await state.setApiMode(true);
    final before = state.apiSearchesToday;
    final results = await state.searchTextAndRemember('study focus');
    expect(results, isNotEmpty);
    expect(state.apiSearchesToday, before);
  });

  test('catalog unique video ids cover expanded set', () {
    final ids = <String>{};
    for (final list in mockCatalog.values) {
      for (final item in list) {
        ids.add(item.videoId);
      }
    }
    expect(ids.length, greaterThanOrEqualTo(40));
    expect(ids.contains('4xDzrJKXOOY'), isTrue);
    expect(ids.contains('hHW1oY26kxQ'), isTrue);
    expect(ids.contains('q76bMs-NwRk'), isTrue);
  });

  test('AppText.published formats locale-neutral API date tokens', () {
    final en = AppText('en');
    final ko = AppText('ko');
    final zh = AppText('zh');
    expect(en.published('rel:y:2'), '2 years ago');
    expect(ko.published('rel:y:2'), '2년 전');
    expect(zh.published('rel:y:2'), '2年前');
    expect(en.published('rel:m:3'), '3 months ago');
    expect(ko.published('rel:m:1'), '1개월 전');
    expect(en.published('rel:unknown'), 'No upload date');
    // Legacy catalog Korean tokens still work.
    expect(en.published('1년 전'), '1 year ago');
  });

  test('scapetune spotlight queue skips blacklisted ids', () {
    final queue =
        scapetuneSpotlightQueue(isBlacklisted: (id) => id == 'DMgcQptIbMc');
    expect(queue, isNotEmpty);
    expect(queue.any((v) => v.videoId == 'DMgcQptIbMc'), isFalse);
  });

  testWidgets('compact video row keeps thumbnail fallback inside mobile layout',
      (WidgetTester tester) async {
    const item = VideoItem(
      videoId: 'broken-thumb',
      title: 'Long playlist for testing thumbnail fallback',
      channelTitle: 'MoodTube',
      durationSeconds: 7200,
      viewCount: 1200000,
      publishedText: '1년 전',
      tags: ['공부'],
      score: 95,
    );

    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => MoodTubeState(),
        child: MaterialApp(
          theme: ThemeData(useMaterial3: true),
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(20),
              child: CompactVideoRow(item: item),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'aurora mood dial changes selected mood when a mood node is tapped',
      (WidgetTester tester) async {
    var selected = moodPresets.first;

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => MoodTubeState(),
        child: MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: AuroraMoodDial(
                  moods: moodPresets.take(5).toList(),
                  selectedMood: selected,
                  onMoodSelected: (mood) => setState(() => selected = mood),
                  onPrimaryAction: () {},
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Cafe Jazz'));
    await tester.pumpAndSettle();

    expect(find.text('Cafe Jazz'), findsWidgets);
    // New dial footer shows the selected mood as "{mood} vibes".
    expect(find.text('Cafe Jazz vibes'), findsOneWidget);
  });

  test('home shows only eight personalized mood categories', () async {
    SharedPreferences.setMockInitialValues({});
    final state = MoodTubeState();
    final results = await state.searchTextAndRemember('kpop pop playlist');

    expect(results, isNotEmpty);
    expect(state.homeMoodPresets, hasLength(8));
    expect(state.homeMoodPresets.first.id, 'kpop_pop');
  });

  test('library category key uses stamped tags then aliases', () {
    const studyKo = VideoItem(
      videoId: 's1',
      title: 'Late night mix',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['공부'],
      score: 90,
    );
    const studyEn = VideoItem(
      videoId: 's2',
      title: 'Rain sounds',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['Study'],
      score: 90,
    );
    const likesDump = VideoItem(
      videoId: 's3',
      title: 'Random title',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['좋아요'],
      score: 90,
    );
    const moodStamp = VideoItem(
      videoId: 's4',
      title: 'Dreamy mix',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '1년 전',
      tags: ['무드'],
      score: 90,
    );
    expect(libraryCategoryKey(studyKo), 'study');
    expect(libraryCategoryKey(studyEn), 'study');
    expect(libraryCategoryKey(likesDump), 'mood');
    expect(libraryCategoryKey(moodStamp), 'mood');
  });
}
