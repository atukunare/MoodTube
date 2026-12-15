import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:moodtube/data/mock_catalog.dart';
import 'package:moodtube/models/mood_preset.dart';
import 'package:moodtube/models/play_history_entry.dart';
import 'package:moodtube/models/video_item.dart';
import 'package:moodtube/services/search_service.dart';

/// 인앱 리뷰: 보관함 저장 3회째에 1회만 요청 (Google Play In-App Review 제한 준수)
const String _kReviewSaveCountKey = 'review_save_count';
const String _kReviewRequestedKey = 'review_requested';
const int _kReviewSaveThreshold = 3;
const String _kPlayHistoryKey = 'playHistory';
const int _kPlayHistoryLimit = 50;

class MoodTubeState extends ChangeNotifier {
  final YouTubeSearchService searchService = YouTubeSearchService();
  final List<VideoItem> _saved = [];
  final Map<String, int> _moodSearchCounts = {};
  final List<String> _recentSearches = [];
  List<String> get recentSearches => List.unmodifiable(_recentSearches);
  List<VideoItem> _lastSearchResults = [];
  VideoItem? currentPlaying;

  /// When true, [PlayerScreen] owns the YouTube controller — Shell must not
  /// create a mini-player controller (avoids dual-audio overlap).
  bool fullPlayerActive = false;
  List<VideoItem> _playQueue = [];
  int _playQueueIndex = 0;
  String? _currentMoodId;
  int homeRefreshSeed = 0;
  bool apiMode =
      true; // use the YouTube API (gated by daily cap), else internal
  String apiKey = kBundledYouTubeApiKey;
  String smartPinnedChannel = 'Scapetune';
  // YouTube API daily budget (per device). App is internal-catalog-first.
  int apiSearchesToday = 0;
  String apiSearchDate = '';
  String languageCode = 'auto';
  ThemeMode themeMode = ThemeMode.system;
  String lastSearchText = '';
  int searchCount = 0;
  // v0.1.3: A/B badge copy variant ('A' = Featured, 'B' = mood channel).
  // Assigned randomly once on first load and persisted.
  String badgeVariant = 'A';
  int _miniPlayerResumeToken = 0;
  final Set<String> _blacklistedVideoIds = {};
  final List<PlayHistoryEntry> _playHistory = [];

  // Sleep timer state (shared across full player and mini player).
  Timer? _sleepTimer;
  DateTime? _sleepEndsAt;
  int _sleepPauseToken = 0;

  List<VideoItem> get saved => List.unmodifiable(_saved);
  List<VideoItem> get playQueue => List.unmodifiable(_playQueue);
  int get playQueueIndex => _playQueueIndex;
  String? get currentMoodId => _currentMoodId;
  int get miniPlayerResumeToken => _miniPlayerResumeToken;
  List<String> get blacklistedVideoIds => _blacklistedVideoIds.toList();
  List<PlayHistoryEntry> get playHistory => List.unmodifiable(_playHistory);
  bool get hasSleepTimer => _sleepEndsAt != null;
  int get sleepPauseToken => _sleepPauseToken;

  Duration? get sleepRemaining {
    final endsAt = _sleepEndsAt;
    if (endsAt == null) return null;
    final diff = endsAt.difference(DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  bool get hasPreviousInQueue {
    for (var i = _playQueueIndex - 1; i >= 0; i--) {
      if (!_blacklistedVideoIds.contains(_playQueue[i].videoId)) return true;
    }
    return false;
  }

  bool get hasNextInQueue {
    for (var i = _playQueueIndex + 1; i < _playQueue.length; i++) {
      if (!_blacklistedVideoIds.contains(_playQueue[i].videoId)) return true;
    }
    return false;
  }

  /// Unique recent plays for the home strip (newest first, de-duped by video).
  List<PlayHistoryEntry> get recentPlays {
    final seen = <String>{};
    final result = <PlayHistoryEntry>[];
    for (final entry in _playHistory) {
      if (!seen.add(entry.item.videoId)) continue;
      if (isBlacklisted(entry.item.videoId)) continue;
      result.add(entry);
      if (result.length >= 12) break;
    }
    return result;
  }

  /// Mood distribution from plays in the last 7 days (sorted by count desc).
  List<WeeklyMoodShare> get weeklyMoodDistribution {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    final counts = <String, int>{};
    for (final entry in _playHistory) {
      if (entry.playedAt.isBefore(cutoff)) continue;
      counts[entry.moodId] = (counts[entry.moodId] ?? 0) + 1;
    }
    final total = counts.values.fold<int>(0, (sum, n) => sum + n);
    if (total == 0) return const [];
    final shares = counts.entries
        .map((e) => WeeklyMoodShare(
              moodId: e.key,
              count: e.value,
              fraction: e.value / total,
            ))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));
    return shares;
  }

  int get weeklyPlayCount =>
      weeklyMoodDistribution.fold<int>(0, (sum, share) => sum + share.count);

  bool isBlacklisted(String videoId) => _blacklistedVideoIds.contains(videoId);

  Future<void> blacklistVideo(String videoId) async {
    if (_blacklistedVideoIds.add(videoId)) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
          'blacklistedVideoIds', _blacklistedVideoIds.toList());
      // Callers decide whether to skip-to-next or clear playback.
      notifyListeners();
    }
  }

  Future<void> clearBlacklist() async {
    if (_blacklistedVideoIds.isNotEmpty) {
      _blacklistedVideoIds.clear();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('blacklistedVideoIds');
      notifyListeners();
    }
  }

  List<VideoItem> get smartRecommendations {
    final candidates = _lastSearchResults.isNotEmpty
        ? _lastSearchResults
        : searchService.offlineResultsForQuery(
            lastSearchText.isEmpty ? 'study focus' : lastSearchText,
            mood: lastSearchText.isEmpty
                ? moodPresets.first
                : matchMood(lastSearchText),
            includeSpotlight: shouldShowSpotlight,
            spotlightChannel: smartPinnedChannel,
          );
    final filtered = candidates
        .where((item) => !_blacklistedVideoIds.contains(item.videoId))
        .toList();
    return buildSmartRecommendations(
      filtered,
      lastSearchText: lastSearchText,
      searchCount: searchCount,
      spotlightChannel: smartPinnedChannel,
      isBlacklisted: isBlacklisted,
    );
  }

  // Always surface a Scapetune pick (the user's own channel) — even on the
  // first open before any search.
  bool get shouldShowSpotlight => true;
  Locale? get appLocale => languageCode == 'auto' ? null : Locale(languageCode);

  List<MoodPreset> get homeMoodPresets {
    final ordered = [...moodPresets];
    ordered.sort((a, b) {
      final countCompare = (_moodSearchCounts[b.id] ?? 0)
          .compareTo(_moodSearchCounts[a.id] ?? 0);
      if (countCompare != 0) return countCompare;
      final aIndex = moodPresets.indexOf(a);
      final bIndex = moodPresets.indexOf(b);
      if ((_moodSearchCounts[a.id] ?? 0) == 0 &&
          (_moodSearchCounts[b.id] ?? 0) == 0) {
        return ((aIndex + homeRefreshSeed) % moodPresets.length)
            .compareTo((bIndex + homeRefreshSeed) % moodPresets.length);
      }
      return aIndex.compareTo(bIndex);
    });
    return ordered.take(8).toList(growable: false);
  }

  void refreshHomeMoods() {
    homeRefreshSeed = (homeRefreshSeed + 3) % moodPresets.length;
    notifyListeners();
  }

  void setCurrentPlaying(VideoItem item) {
    currentPlaying = item;
    notifyListeners();
  }

  void setFullPlayerActive(bool value) {
    if (fullPlayerActive == value) return;
    fullPlayerActive = value;
    notifyListeners();
  }

  /// Start playback with an optional skip-queue (used when a video errors).
  /// Pass [fullPlayer] = true when immediately opening [PlayerScreen] so
  /// ShellScreen doesn't create a throwaway mini-player controller for a frame.
  void startPlayback(
    VideoItem item, {
    List<VideoItem>? queue,
    String? moodId,
    bool fullPlayer = false,
  }) {
    if (fullPlayer) {
      fullPlayerActive = true;
    }
    if (queue != null && queue.isNotEmpty) {
      _playQueue = List<VideoItem>.from(queue);
      final idx = _playQueue.indexWhere((v) => v.videoId == item.videoId);
      _playQueueIndex = idx >= 0 ? idx : 0;
      currentPlaying = _playQueue[_playQueueIndex];
    } else {
      _playQueue = [item];
      _playQueueIndex = 0;
      currentPlaying = item;
    }
    _currentMoodId = _resolveMoodId(currentPlaying!, moodId);
    notifyListeners();
    unawaited(_recordPlay(currentPlaying!, moodId: _currentMoodId));
  }

  /// Advance past the current (usually blacklisted or skipped) track.
  /// Returns null if none remains.
  VideoItem? advanceToNextInQueue() {
    for (var i = _playQueueIndex + 1; i < _playQueue.length; i++) {
      final next = _playQueue[i];
      if (_blacklistedVideoIds.contains(next.videoId)) continue;
      _playQueueIndex = i;
      currentPlaying = next;
      notifyListeners();
      unawaited(_recordPlay(next, moodId: _currentMoodId));
      return next;
    }
    return null;
  }

  /// Step backwards to the previous non-blacklisted track in the queue.
  VideoItem? stepToPreviousInQueue() {
    for (var i = _playQueueIndex - 1; i >= 0; i--) {
      final prev = _playQueue[i];
      if (_blacklistedVideoIds.contains(prev.videoId)) continue;
      _playQueueIndex = i;
      currentPlaying = prev;
      notifyListeners();
      unawaited(_recordPlay(prev, moodId: _currentMoodId));
      return prev;
    }
    return null;
  }

  /// Jump directly to a track inside the current queue.
  VideoItem? jumpToQueueIndex(int index) {
    if (index < 0 || index >= _playQueue.length) return null;
    final target = _playQueue[index];
    if (_blacklistedVideoIds.contains(target.videoId)) return null;
    _playQueueIndex = index;
    currentPlaying = target;
    notifyListeners();
    unawaited(_recordPlay(target, moodId: _currentMoodId));
    return target;
  }

  void setSleepTimer(Duration duration) {
    _sleepTimer?.cancel();
    if (duration <= Duration.zero) {
      _sleepEndsAt = null;
      notifyListeners();
      return;
    }
    _sleepEndsAt = DateTime.now().add(duration);
    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final endsAt = _sleepEndsAt;
      if (endsAt == null) {
        _sleepTimer?.cancel();
        _sleepTimer = null;
        return;
      }
      if (!DateTime.now().isBefore(endsAt)) {
        _sleepTimer?.cancel();
        _sleepTimer = null;
        _sleepEndsAt = null;
        _sleepPauseToken += 1;
      }
      notifyListeners();
    });
    notifyListeners();
  }

  void cancelSleepTimer() {
    if (_sleepTimer == null && _sleepEndsAt == null) return;
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepEndsAt = null;
    notifyListeners();
  }

  void clearCurrentPlaying() {
    currentPlaying = null;
    fullPlayerActive = false;
    _currentMoodId = null;
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepEndsAt = null;
    notifyListeners();
  }

  Future<void> clearPlayHistory() async {
    if (_playHistory.isEmpty) return;
    _playHistory.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPlayHistoryKey);
    notifyListeners();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    super.dispose();
  }

  void requestMiniPlayerResume(VideoItem item) {
    if (currentPlaying?.videoId != item.videoId) return;
    _miniPlayerResumeToken += 1;
    notifyListeners();
  }

  String effectiveLanguageCode(Locale locale) {
    if (languageCode == 'ko') return 'ko';
    if (languageCode == 'en') return 'en';
    if (languageCode == 'zh') return 'zh';
    // auto: follow device language
    final code = locale.languageCode;
    if (code == 'ko') return 'ko';
    if (code == 'zh') return 'zh';
    return 'en';
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    apiMode = prefs.getBool('apiMode') ?? true;
    apiKey = prefs.getString('apiKey') ?? kBundledYouTubeApiKey;
    apiSearchDate = prefs.getString('apiSearchDate') ?? '';
    apiSearchesToday = prefs.getInt('apiSearchesToday') ?? 0;
    smartPinnedChannel =
        prefs.getString('smartPinnedChannel') ?? smartPinnedChannel;
    languageCode = prefs.getString('languageCode') ?? 'auto';
    themeMode = _themeModeFromString(prefs.getString('themeMode'));
    lastSearchText = prefs.getString('lastSearchText') ?? '';
    searchCount = prefs.getInt('searchCount') ?? 0;
    _moodSearchCounts
      ..clear()
      ..addAll(_decodeSearchCounts(prefs.getString('moodSearchCounts')));
    final raw = prefs.getStringList('savedItems') ?? [];
    _saved
      ..clear()
      ..addAll(raw.map((item) => VideoItem.fromJson(jsonDecode(item))));
    _recentSearches
      ..clear()
      ..addAll(prefs.getStringList('recentSearches') ?? []);
    _blacklistedVideoIds
      ..clear()
      ..addAll(prefs.getStringList('blacklistedVideoIds') ?? []);
    _playHistory
      ..clear()
      ..addAll(_decodePlayHistory(prefs.getStringList(_kPlayHistoryKey)));
    var bv = prefs.getString('badgeVariant');
    if (bv == null) {
      bv = Random().nextBool() ? 'A' : 'B';
      await prefs.setString('badgeVariant', bv);
    }
    badgeVariant = bv;
    notifyListeners();
  }

  Future<void> setApiMode(bool value) async {
    apiMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('apiMode', value);
    notifyListeners();
  }

  Future<void> setApiKey(String value) async {
    apiKey = value.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('apiKey', apiKey);
    notifyListeners();
  }

  Future<void> setLanguageCode(String value) async {
    languageCode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('languageCode', value);
    notifyListeners();
  }

  static ThemeMode _themeModeFromString(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('themeMode', mode.name);
    notifyListeners();
  }

  Future<void> setSmartPinnedChannel(String value) async {
    smartPinnedChannel = value.trim().isEmpty ? 'Scapetune' : value.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('smartPinnedChannel', smartPinnedChannel);
    notifyListeners();
  }

  bool isSaved(String videoId) => _saved.any((item) => item.videoId == videoId);

  Future<void> toggleSaved(VideoItem item) async {
    HapticFeedback.lightImpact();
    if (isSaved(item.videoId)) {
      _saved.removeWhere((savedItem) => savedItem.videoId == item.videoId);
    } else {
      _saved.insert(0, item);
      _maybeRequestReview();
    }
    await _persistSaved();
    notifyListeners();
  }

  /// 보관함에 저장할 때마다 카운트를 올리고, 3회째에 인앱 리뷰를 1회 요청한다.
  /// Google Play 정책상 요청 횟수가 제한되므로 반드시 1회만 요청해야 한다.
  Future<void> _maybeRequestReview() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_kReviewRequestedKey) ?? false) return;
      final count = (prefs.getInt(_kReviewSaveCountKey) ?? 0) + 1;
      await prefs.setInt(_kReviewSaveCountKey, count);
      if (count < _kReviewSaveThreshold) return;
      final review = InAppReview.instance;
      final available = await review.isAvailable();
      if (!available) return;
      await review.requestReview();
      await prefs.setBool(_kReviewRequestedKey, true);
    } catch (_) {
      // 리뷰 요청 실패는 사용자 흐름을 방해하지 않는다.
    }
  }

  Future<void> addRecentSearch(String query) async {
    final text = query.trim();
    if (text.isEmpty) return;
    _recentSearches.remove(text);
    _recentSearches.insert(0, text);
    if (_recentSearches.length > 10) {
      _recentSearches.removeLast();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recentSearches', _recentSearches);
    notifyListeners();
  }

  Future<void> removeRecentSearch(String query) async {
    _recentSearches.remove(query);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recentSearches', _recentSearches);
    notifyListeners();
  }

  Future<void> clearRecentSearches() async {
    _recentSearches.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('recentSearches', []);
    notifyListeners();
  }

  Future<List<VideoItem>> searchMoodAndRemember(MoodPreset mood) async {
    await _rememberSearch(mood.queries.first, mood);
    // Mood browsing/dial play stays on the curated internal catalog (no API
    // call) to conserve the shared quota. Only free-text Explore search uses
    // the YouTube API (see searchTextAndRemember).
    final results = await searchService.searchMood(
      mood: mood,
      apiMode: false,
      apiKey: apiKey,
      includeSpotlight: shouldShowSpotlight,
      searchCount: searchCount,
      spotlightChannel: smartPinnedChannel,
    );
    final filtered = results
        .where((item) => !_blacklistedVideoIds.contains(item.videoId))
        .toList();
    _lastSearchResults = filtered;
    notifyListeners();
    return filtered;
  }

  Future<void> rollbackApiCall() async {
    if (apiSearchesToday > 0) {
      apiSearchesToday -= 1;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('apiSearchesToday', apiSearchesToday);
      notifyListeners();
    }
  }

  Future<List<VideoItem>> searchTextAndRemember(String rawText) async {
    final query =
        rawText.trim().isEmpty ? 'study focus playlist' : rawText.trim();
    final mood = matchMood(query);
    await _rememberSearch(query, mood);
    if (rawText.trim().isNotEmpty) {
      await addRecentSearch(rawText.trim());
    }
    final useApi = await _allowApiCall();
    var apiRolledBack = false;
    Future<void> rollbackOnce() async {
      if (!useApi || apiRolledBack) return;
      apiRolledBack = true;
      await rollbackApiCall();
    }

    List<VideoItem> results = [];
    try {
      results = await searchService.searchText(
        query: query,
        mood: mood,
        apiMode: useApi,
        apiKey: apiKey,
        includeSpotlight: shouldShowSpotlight,
        searchCount: searchCount,
        spotlightChannel: smartPinnedChannel,
        onApiFailure: useApi ? rollbackOnce : null,
      );
      if (useApi && results.isEmpty) {
        await rollbackOnce();
      }
    } catch (_) {
      await rollbackOnce();
      rethrow;
    }
    final filtered = results
        .where((item) => !_blacklistedVideoIds.contains(item.videoId))
        .toList();
    _lastSearchResults = filtered;
    notifyListeners();
    return filtered;
  }

  // App defaults to the internal catalog. The YouTube API is only ever used
  // when API mode is on AND a key is set AND today's call budget isn't spent.
  // This caps per-device API usage so the shared quota can't be blown.
  Future<bool> _allowApiCall() async {
    if (!apiMode || apiKey.isEmpty) return false;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (apiSearchDate != today) {
      apiSearchDate = today;
      apiSearchesToday = 0;
    }
    if (apiSearchesToday >= kDailyApiSearchLimit) return false;
    apiSearchesToday += 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('apiSearchDate', apiSearchDate);
    await prefs.setInt('apiSearchesToday', apiSearchesToday);
    return true;
  }

  Future<void> _rememberSearch(String query, MoodPreset mood) async {
    lastSearchText = query;
    searchCount += 1;
    _moodSearchCounts[mood.id] = (_moodSearchCounts[mood.id] ?? 0) + 1;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lastSearchText', lastSearchText);
    await prefs.setInt('searchCount', searchCount);
    await prefs.setString('moodSearchCounts', jsonEncode(_moodSearchCounts));
  }

  Map<String, int> _decodeSearchCounts(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((key, value) => MapEntry(key, (value as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  Future<void> _persistSaved() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'savedItems',
      _saved.map((item) => jsonEncode(item.toJson())).toList(),
    );
  }

  String _resolveMoodId(VideoItem item, String? moodId) {
    if (moodId != null && moodId.isNotEmpty) return moodId;
    if (lastSearchText.isNotEmpty) return matchMood(lastSearchText).id;
    return matchMood('${item.title} ${item.tags.join(' ')}').id;
  }

  Future<void> _recordPlay(VideoItem item, {String? moodId}) async {
    final resolvedMood = _resolveMoodId(item, moodId);
    final entry = PlayHistoryEntry(
      item: item,
      playedAt: DateTime.now(),
      moodId: resolvedMood,
    );
    // Drop an immediate duplicate of the same video at the head (re-taps).
    if (_playHistory.isNotEmpty &&
        _playHistory.first.item.videoId == item.videoId) {
      _playHistory.removeAt(0);
    }
    _playHistory.insert(0, entry);
    while (_playHistory.length > _kPlayHistoryLimit) {
      _playHistory.removeLast();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _kPlayHistoryKey,
      _playHistory.map((e) => jsonEncode(e.toJson())).toList(),
    );
    notifyListeners();
  }

  List<PlayHistoryEntry> _decodePlayHistory(List<String>? raw) {
    if (raw == null || raw.isEmpty) return [];
    final entries = <PlayHistoryEntry>[];
    for (final row in raw) {
      try {
        entries.add(
            PlayHistoryEntry.fromJson(jsonDecode(row) as Map<String, dynamic>));
      } catch (_) {
        // Skip corrupt rows.
      }
    }
    return entries;
  }

  // ── v0.1.3: Local tracking ──
  static const String _trackingKey = 'moodtube_tracking';

  Future<Map<String, Map<String, dynamic>>> _loadTracking() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_trackingKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) =>
          MapEntry(k, (v as Map<String, dynamic>).cast<String, dynamic>()));
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveTracking(Map<String, Map<String, dynamic>> data) async {
    // Keep tracking database under 50 items to avoid shared preferences storage bloat
    if (data.length > 50) {
      final sortedKeys = data.keys.toList()
        ..sort((a, b) {
          final aTime = data[a]?['lastImpression'] as String? ?? '';
          final bTime = data[b]?['lastImpression'] as String? ?? '';
          return aTime.compareTo(bTime);
        });
      while (data.length > 50 && sortedKeys.isNotEmpty) {
        data.remove(sortedKeys.removeAt(0));
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_trackingKey, jsonEncode(data));
  }

  Future<void> trackImpression(String videoId, String channelTitle,
      {String source = 'smart_pick'}) async {
    if (channelTitle != 'Scapetune') return;
    final data = await _loadTracking();
    final now = DateTime.now().toIso8601String();
    final record = data.putIfAbsent(
        videoId,
        () => {
              'videoId': videoId,
              'channel': channelTitle,
              'impressions': 0,
              'clicks': 0,
              'ctr': 0.0,
              'lastImpression': now,
              'source': source,
            });
    record['impressions'] = (record['impressions'] as int) + 1;
    record['lastImpression'] = now;
    final clicks = record['clicks'] as int;
    final impressions = record['impressions'] as int;
    record['ctr'] = impressions > 0 ? clicks / impressions : 0.0;
    await _saveTracking(data);
  }

  Future<void> trackClick(String videoId, String channelTitle,
      {String source = 'smart_pick'}) async {
    if (channelTitle != 'Scapetune') return;
    final data = await _loadTracking();
    final now = DateTime.now().toIso8601String();
    final record = data.putIfAbsent(
        videoId,
        () => {
              'videoId': videoId,
              'channel': channelTitle,
              'impressions': 0,
              'clicks': 0,
              'ctr': 0.0,
              'lastImpression': now,
              'source': source,
            });
    record['clicks'] = (record['clicks'] as int) + 1;
    record['lastImpression'] = now;
    final clicks = record['clicks'] as int;
    final impressions = record['impressions'] as int;
    record['ctr'] = impressions > 0 ? clicks / impressions : 0.0;
    await _saveTracking(data);
  }

  Future<Map<String, Map<String, dynamic>>> getTrackingData() async {
    return _loadTracking();
  }
}
