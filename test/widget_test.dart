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
import 'package:moodtube/widgets/motion.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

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
      'smart recommendations include Scapetune for energy moods and skip it for calm moods',
      () {
    final energyCandidates =
        YouTubeSearchService().offlineResultsForQuery('punk hardcore rock');
    final energyResults = buildSmartRecommendations(energyCandidates,
        lastSearchText: 'punk hardcore rock', searchCount: 1);

    expect(energyResults, hasLength(3));
    expect(energyResults.where((item) => item.channelTitle == 'Scapetune'),
        hasLength(1));

    final calmCandidates =
        YouTubeSearchService().offlineResultsForQuery('rainy night jazz');
    final calmResults = buildSmartRecommendations(calmCandidates,
        lastSearchText: 'rainy night jazz', searchCount: 1);

    expect(calmResults, hasLength(3));
    expect(calmResults.where((item) => item.channelTitle == 'Scapetune'),
        isEmpty);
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
    const en = AppText('en');
    const ko = AppText('ko');
    const zh = AppText('zh');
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
        scapetuneSpotlightQueue(isBlacklisted: (id) => id == '7eNgzT4o7qQ');
    expect(queue, isNotEmpty);
    expect(queue.any((v) => v.videoId == '7eNgzT4o7qQ'), isFalse);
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

  test('Chinese search queries match the intended mood presets', () {
    expect(matchMood('雨夜爵士').id, 'rainy_night');
    expect(matchMood('咖啡馆音乐').id, 'cafe_jazz');
    expect(matchMood('编程专注音乐').id, 'study_work');
    expect(matchMood('运动时的 EDM').id, 'workout_edm');
    expect(matchMood('助眠钢琴').id, 'sleep_piano');
    expect(matchMood('朋克硬核').id, 'rock_energy');
  });

  test('punk, hardcore, and dubstep queries match energy moods', () {
    expect(matchMood('street punk hardcore').id, 'rock_energy');
    expect(matchMood('펑크 하드코어').id, 'rock_energy');
    expect(matchMood('dark dubstep workout').id, 'workout_edm');
    expect(matchMood('덥스텝 운동').id, 'workout_edm');
  });

  test('queue supports previous, next, jump, and preserves moodId', () async {
    SharedPreferences.setMockInitialValues({});
    final state = MoodTubeState();
    const a = VideoItem(
      videoId: 'q1',
      title: 'First',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '최근',
      tags: ['카페'],
      score: 90,
    );
    const b = VideoItem(
      videoId: 'q2',
      title: 'Second',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '최근',
      tags: ['카페'],
      score: 80,
    );
    const c = VideoItem(
      videoId: 'q3',
      title: 'Third',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 1000,
      publishedText: '최근',
      tags: ['카페'],
      score: 70,
    );

    state.startPlayback(a, queue: const [a, b, c], moodId: 'cafe_jazz', fullPlayer: true);
    expect(state.fullPlayerActive, isTrue);
    expect(state.currentMoodId, 'cafe_jazz');
    expect(state.hasPreviousInQueue, isFalse);
    expect(state.hasNextInQueue, isTrue);

    final jumped = state.jumpToQueueIndex(2);
    expect(jumped?.videoId, 'q3');
    expect(state.hasPreviousInQueue, isTrue);
    expect(state.hasNextInQueue, isFalse);

    final prev = state.stepToPreviousInQueue();
    expect(prev?.videoId, 'q2');
    expect(state.currentMoodId, 'cafe_jazz');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(state.playHistory.first.moodId, 'cafe_jazz');
  });

  test('sleep timer tracks remaining time, cancels, and triggers pause token', () async {
    final state = MoodTubeState();
    expect(state.hasSleepTimer, isFalse);
    expect(state.sleepRemaining, isNull);

    state.setSleepTimer(const Duration(minutes: 15));
    expect(state.hasSleepTimer, isTrue);
    expect(state.sleepRemaining!.inMinutes, greaterThanOrEqualTo(14));

    state.cancelSleepTimer();
    expect(state.hasSleepTimer, isFalse);
    expect(state.sleepRemaining, isNull);

    final beforeToken = state.sleepPauseToken;
    state.setSleepTimer(const Duration(milliseconds: 200));
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(state.hasSleepTimer, isFalse);
    expect(state.sleepPauseToken, beforeToken + 1);
    state.dispose();
  });

  test('clearPlayHistory wipes recent plays and weekly mood stats', () async {
    SharedPreferences.setMockInitialValues({});
    final state = MoodTubeState();
    await state.load();
    const item = VideoItem(
      videoId: 'clear-1',
      title: 'Rainy jazz',
      channelTitle: 'MoodTube',
      durationSeconds: 3600,
      viewCount: 5000,
      publishedText: '최근',
      tags: ['비'],
      score: 80,
    );
    state.startPlayback(item, moodId: 'rainy_night');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(state.playHistory, isNotEmpty);

    await state.clearPlayHistory();
    expect(state.playHistory, isEmpty);
    expect(state.recentPlays, isEmpty);
    expect(state.weeklyPlayCount, 0);
  });

  test('defaultDialMoodForTime varies by hour of day', () {
    expect(defaultDialMoodForTime(DateTime(2026, 12, 15, 8)).id, 'mood_calm');
    expect(
        defaultDialMoodForTime(DateTime(2026, 12, 15, 14)).id, 'mood_energetic');
    expect(defaultDialMoodForTime(DateTime(2026, 12, 15, 20)).id, 'mood_dreamy');
    expect(defaultDialMoodForTime(DateTime(2026, 12, 15, 23)).id,
        'mood_melancholy');
  });

  test('searchText invokes onApiFailure when API search throws or fails',
      () async {
    var failed = false;
    final results = await YouTubeSearchService().searchText(
      query: 'cafe jazz',
      mood: moodPresets[1],
      apiMode: true,
      apiKey: 'invalid-test-key',
      onApiFailure: () async {
        failed = true;
      },
    );
    expect(failed, isTrue);
    expect(results, isNotEmpty);
  });

  testWidgets('floating dock switches all tabs cleanly on narrow viewport',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => MoodTubeState(),
        child: const MoodTubeApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    // Switch through Explore -> Library -> Settings -> Home.
    await tester.tap(find.text('Explore'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Try searching'), findsOneWidget);

    await tester.tap(find.text('Library'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('No saved playlists yet.'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Dark'), findsOneWidget);

    // Switch theme via SlidingSegmentedControl.
    await tester.tap(find.text('Dark'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Home'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Mood'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Verify wide viewport renders without layout exceptions as well.
    await tester.binding.setSurfaceSize(const Size(1024, 800));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Mood'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('aurora mood dial drag updates preview and commits on release',
      (WidgetTester tester) async {
    var committed = dialMoodPresets.first;

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => MoodTubeState(),
        child: MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: AuroraMoodDial(
                  moods: dialMoodPresets,
                  selectedMood: committed,
                  onMoodSelected: (mood) => setState(() => committed = mood),
                  onPrimaryAction: () {},
                ),
              );
            },
          ),
        ),
      ),
    );

    final paintBox = tester.getRect(find.descendant(
      of: find.byType(AuroraMoodDial),
      matching: find.byType(CustomPaint),
    ));
    // Drag across the upper arc from left-center toward the right side (Exciting).
    await tester.dragFrom(
      Offset(paintBox.left + 80, paintBox.top + 130),
      const Offset(180, -30),
    );
    await tester.pumpAndSettle();

    expect(committed.id, isNot(dialMoodPresets.first.id));
    expect(tester.takeException(), isNull);
  });

  testWidgets('SpringBookmarkButton and SlidingSegmentedControl respect reduced motion',
      (WidgetTester tester) async {
    var saved = false;
    var selected = 'a';

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Column(
                  children: [
                    SpringBookmarkButton(
                      saved: saved,
                      tooltip: 'Save',
                      onPressed: () => setState(() => saved = !saved),
                    ),
                    SlidingSegmentedControl<String>(
                      selected: selected,
                      options: const [
                        SegmentOption(value: 'a', label: 'Alpha'),
                        SegmentOption(value: 'b', label: 'Beta'),
                      ],
                      onChanged: (next) => setState(() => selected = next),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.byType(SpringBookmarkButton));
    await tester.pumpAndSettle();
    expect(saved, isTrue);

    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    expect(selected, 'b');
    expect(tester.takeException(), isNull);
  });
}
