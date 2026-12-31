# MoodTube 버전 관리 문서 (CHANGELOG)

MoodTube 프로젝트의 최초 알파 빌드부터 구글 플레이스토어 배포 및 최신 성능 최적화 패치까지의 모든 버전 릴리즈 이력을 기록하는 문서입니다.

---

## [0.4.1+13] - 2026-12-31 (LegitStudio 패밀리룩 Mood Spectrum 다이얼 앱 아이콘 · 라이트/다크 어댑티브 & 스플래시 전면 교체)
### 변경 사항
*   **패밀리룩 정밀 기기 궤도 × Mood Spectrum 다이얼 아이콘 리디자인**: Stillline · Unzee · 오늘사주와 통일된 LegitStudio 기하학 궤도 문법(Warm Paper `#F8F5EE` 라이트 / Midnight Ink `#12131A` 다크, 8분할 정밀 눈금 외곽 다이얼, 12시 다이아몬드 포인터, 점선 내부 궤도)에 MoodTube 고유의 4색 5노드 Mood Spectrum 다이얼·중앙 재생 디스크·5바 이퀄라이저를 결합해 전 해상도 아이콘을 재생성했습니다(`icon/moodtune_store_icon_512.png`, `moodtune_icon_centered_master_2048.png`, `moodtune_icon_dark_512.png`, `web/favicon.png`, `web/icons/`).
*   **Android Adaptive 라이트/다크 런처 & Android 12+ 스플래시 정비**: `values/colors.xml`(`#FFF8F5EE`)·`values-night/colors.xml`(`#FF12131A`)와 `drawable`/`drawable-night/ic_launcher_foreground.png`(432×432 안전영역 투명 전경)로 시스템 테마 반응형 어댑티브 아이콘을 구성하고, 기존 `drawable/ic_launcher.xml` 구형 노란 플레이박스 플레이스홀더를 `@drawable/ic_launcher_foreground` 인셋으로 교체해 Android 12+ 스플래시와 프리-12 스플래시(`splash_logo.png`, `splash_gradient.xml` 라이트/다크)를 일괄 통일했습니다. 구버전 불투명 `mipmap-*/ic_launcher_foreground.png` 및 `drawable/ic_launcher_background.xml`은 정리했습니다.
*   **검증**: `flutter analyze` **0 issues**, `flutter test` **26/26 통과**.
*   **릴리즈 산출물 & Play 상태**: `dist/MoodTube-v0.4.1+13-release.apk`(58.4MB, SHA-256 `4e8c0e91...`), `dist/MoodTube-v0.4.1+13-release.aab`(59.3MB, `59,321,884 bytes`, SHA-256 `047247a8...`) 빌드 완료. 2026-12-31 Play Console 기본 스토어 등록정보 512×512 앱 아이콘 교체(`moodtube_icon_v041_512.png`, `56,634 bytes`, SHA-256 `3d30225f...`) 및 프로덕션 트랙 `13 (0.4.1)` 전체 출시(100%)·en-US/ko-KR/zh-CN 출시 노트 검토 제출 완료(`검토 중인 변경사항`, 차단 오류 0건·경고 0건, 직전 라이브 `12 (0.4.0)` 2026-12-30 게시).

---

## [0.4.0+12] - 2026-12-29 (Mood Spectrum × Open UI 전 화면 패밀리룩·인터랙션 업그레이드)
### 변경 사항
*   **디자인 토큰 & 모션 프리미티브 통합**: `DesignTokens`에 프로스트 글래스 크롬(`glassSurface`/`glassBorder`), 칩·스켈레톤·라운드 토큰과 `cardDecoration`/`glassDecoration`/`accentGlow`를 추가하고, `21ar/open-ui` 레퍼런스(YouTube Music `1311556708`, Apple Music `1352194170`/`1397339491`/`1889105194`, Family `1975833472`/`1138593296`/`1284269262`, Insight Timer `1427893408`, Moods Faster `1372240287`, Endel `1955223137`, Airbnb `1382587954`, Cosmos `1463945321`)를 반영한 `lib/widgets/motion.dart`(`TactileScale`, `SpringBookmarkButton`, `StaggeredReveal`, `SlidingSegmentedControl`, `SpectrumButton`, `MoodSkeletonCard`, `spectrumRoute`)를 구축했습니다. 모든 모션은 `MediaQuery.disableAnimations`(동작 줄이기)을 준수하며 AdMob 네이티브 광고 색상도 Mood Spectrum 표면 토큰과 일치시켰습니다.
*   **플로팅 독 · 미니플레이어 · 무드 다이얼**: 블러 처리된 플로팅 필 독과 슬라이딩 인디케이터, 방향성 탭 전환, 플로팅 글래스 미니플레이어(`AnimatedSize` 등장/퇴장, YouTube 임베드 비차단 유지)를 적용했습니다. 무드 다이얼은 드래그 실시간 추적과 릴리즈 스프링 스냅을 분리하고 우측 하단 각도 클램핑 엣지 케이스를 수정했으며, 프로스트 `MoodDialSheet`에 실시간 무드 설명 필을 추가했습니다.
*   **전 화면 패밀리룩 및 마이크로인터랙션 정렬**: 홈(활성 무드 필·스프링 북마크·스태거 리빌·주간 무드 바 진입 모션·무드 코너 틴트), 탐색(포커스 글로우 검색창·`SpectrumButton` CTA), 보관함(선택 필터 칩 중앙 자동 스크롤·카테고리별 배경 틴트·크로스페이드), 결과(스켈레톤 로더·재생시간 배지·스프링 북마크), 플레이어(무드 틴트·트랙 메타 크로스페이드·프로스트 슬립 타이머 시트·활성 대기열 도트), 설정(언어·테마 `SlidingSegmentedControl`·스펙트럼 스와치·아이콘 배지)까지 일괄 업그레이드했습니다.
*   **검증**: `flutter analyze` **0 issues**, `flutter test` **26/26 통과**(좁은/넓은 뷰포트 탭·테마 전환, 다이얼 드래그-릴리즈 커밋, reduced-motion 테스트 추가).
*   **릴리즈 산출물 & Play 상태**: `dist/MoodTube-v0.4.0+12-release.apk`(58.5MB), `dist/MoodTube-v0.4.0+12-release.aab`(59.4MB, SHA-256 `792e8504...`) 빌드 완료. 2026-12-29 Play Console 프로덕션 트랙에 `12 (0.4.0)` 전체 출시(100%) 및 en-US/ko-KR/zh-CN 출시 노트 검토 제출 완료(`검토 중인 변경사항`, 차단 오류 0건·경고 0건, 직전 라이브 `11 (0.3.9)` 게시 중).

---

## [0.3.9+11] - 2026-12-25 (Scapetune 펑크/하드코어/덥스텝 전용 채널 리브랜딩 반영)
### 변경 사항
*   **Scapetune 스포트라이트 에너지 무드 전용화**: `@my_scapetune` 채널의 펑크/하드코어/덥스텝 전환에 맞춰 `scapetuneEligibleMoodIds`(`rock_energy`, `workout_edm`, `party_dance`, `drive`, `gaming_focus`, `mood_energetic`, `mood_exciting`)에만 스포트라이트를 노출하도록 제한했습니다. 수면·카페·비 오는 밤·명상·클래식 등 잔잔한 무드에서는 더 이상 Scapetune이 강제 삽입되지 않습니다.
*   **죽은 영상 2건 및 옛 잔잔한 Scapetune 항목 전량 제거**: `oembed=403 / thumb=404` 상태가 된 예전 chill 스트림(`DMgcQptIbMc`, `lzJv5IFcj-I`)과 15개 잔잔한 무드에 남아 있던 옛 카페/로파이 Scapetune 항목을 전부 정리했습니다.
*   **최신 펑크/하드코어/덥스텝 카탈로그 갱신**: 2026-12-15~25 업로드된 검증 완료 장시간 플레이리스트(`7eNgzT4o7qQ`, `oE_HYKjac-o`, `8ao9MeVJqNg`, `7k-mfsA_aYg`, `A9OD5UveNsc`, `afLxbqmHQGo`, `CaIf-ZFXKys`, `mL4Fh-iuZWU`)와 `41RxXpCO8UU`·`Ez4Vey0kKNE` 등으로 `_scapetuneSpotlights` 및 에너지 무드를 채웠습니다.
*   **키워드·태그·홈 배너 정렬**: `rock_energy`·`workout_edm`에 펑크/하드코어/덥스텝(`ko`/`en`/`zh`) 검색 키워드와 태그 번역을 추가하고, 홈 하단 `_ScapetuneBanner`에 `Scapetune · Punk / Hardcore / Dubstep` 장르 표기 및 `rock_energy` 무드 기록을 연동했습니다.
*   **검증**: `flutter analyze` **0 issues**, `flutter test` **23/23 통과**, `./tools/check_catalog.sh` **전체 46개 영상 ID 정상(oEmbed 200 + 썸네일 200)**.
*   **릴리즈 산출물 & Play 상태**: `dist/MoodTube-v0.3.9+11-release.apk`(58.3MB), `dist/MoodTube-v0.3.9+11-release.aab`(59.3MB) 빌드 완료. 2026-12-25 Play Console 프로덕션 트랙에 `11 (0.3.9)` 전체 출시 및 en-US/ko-KR/zh-CN 출시 노트 검토 제출 완료(차단 오류 0건, 기존 `0.3.8+10` 게시 중).

---

## [0.3.8+10] - 2026-12-15 (버그 일괄 수정 · 슬립 타이머 · 재생 큐 · UI 폴리시 · 카탈로그 리프레시)
### 버그 수정
*   **플레이어 30초 오버레이 무한 재등장 수정**: 5초 자동 숨김 시 `_overlayDismissed = true`를 설정하고 `Timer`를 정리하도록 수정해 오버레이가 반복 표시되던 버그를 해결했습니다.
*   **재생 오류 마지막 곡 잔류 해결**: 큐에 다음 곡이 없을 때 `clearCurrentPlaying()`을 호출하고 정확한 안내 문구(`playErrorNoNext`)를 표시해 깨진 미니플레이어가 남지 않도록 조치했습니다.
*   **`startPlayback` 중복 호출 및 `moodId` 유실 수정**: `PlayerScreen.initState()`의 중복 `startPlayback` 호출을 막고 `fullPlayer: true`로 원자적 전환을 수행해 주간 무드 통계 왜곡과 1프레임 미니플레이어 깜빡임을 제거했습니다.
*   **중국어(zh) 검색 매칭 복구**: `_queryScoreTitle` 정규식에 한자 범위(`\u4e00-\u9fff`)를 추가하고 20개 활동 무드 + 5개 다이얼 무드 전체에 중국어 키워드를 탑재했습니다.
*   **API 실패 시 일일 쿼터 롤백 정상화**: `YouTubeSearchService.searchText`에 `onApiFailure` 콜백을 연결해 오프라인/빈 결과/예외 폴백 시 일일 API 할당량(12회)이 헛되이 차감되지 않도록 수정했습니다.
*   **네이티브 광고 이중 dispose 및 테마 전환 동기화**: `onAdFailedToLoad` 후 `_ad = null` 처리로 이중 해제를 막고, `ValueKey(DesignTokens.isDark)`로 시스템 다크/라이트 전환 시 광고 템플릿이 즉시 갱신되게 했습니다.
*   **기타 안정성**: `SmartPickCard`의 `videoId` 변경 시 임프레션 플래그 리셋, `PlayerScreen`의 `_syncSystemUi` 중복 호출 방지, 전체 `flutter analyze` info lint 15건까지 모두 해소.

### 추가 기능
*   **슬립 타이머 (15 / 30 / 60 / 90분)**: 풀 플레이어 및 미니플레이어 공통 상태 기반 카운트다운, 종료 5초 전 볼륨 페이드아웃 후 자동 일시정지.
*   **플레이어 재생 큐 컨트롤 & 다음 재생 목록(Up Next)**: 이전/다음 플레이리스트 스킵 버튼과 인라인 대기열 목록을 추가해 뒤로가기 없이 바로 트랙을 전환할 수 있습니다.
*   **플레이리스트 공유**: Android 네이티브 공유 시트(`MainActivity` MethodChannel) + 웹/테스트 클립보드 폴백.
*   **시간대별 기본 무드 제안**: 홈 다이얼과 바텀 시트가 현재 시간대(아침/오후/저녁/심야)에 어울리는 무드로 자연스럽게 시작합니다.
*   **최근 재생 기록 초기화**: 설정 화면에 재생 기록 및 주간 무드 통계 초기화 버튼 추가.

### UI / UX 및 카탈로그
*   **화면별 폴리시**: 플레이어 메타정보(길이·조회수·태그)·버튼 간격 정돈, 탐색 검색창 이중 테두리 제거 및 `X` 지우기 버튼, 결과 화면 썸네일 탭 즉시 재생 + 오류 시 "다시 시도" 버튼, 주간 무드 리포트 행 탭 이동 및 무드 고유 색상 적용, 설정 언어/테마 1탭 `ChoiceChip` 전환, 최소 글자 크기(12pt) 및 접근성 `tooltip` 일괄 보완.
*   **카탈로그 리프레시**: `workout_edm`/`kpop_pop`/`rock_energy`/`party_dance`의 5분 단곡 MV(`gCYcHz2k5x0`)를 제거하고 Scapetune 최신 2026-12 장시간 플레이리스트 4종(`OzKUedjdHiM`, `jJIwFAoX0m4`, `Ez4Vey0kKNE`, `kLtjge1aNiY`)으로 보강했습니다.
*   **검증**: `flutter analyze` **0 issues**, `flutter test` **22/22 통과**, `./tools/check_catalog.sh` **전체 45개 영상 ID 정상(oEmbed 200 + 썸네일 200)**.
*   **릴리즈 산출물 & Play 상태**: `dist/MoodTube-v0.3.8+10-release.apk`(58.3MB), `dist/MoodTube-v0.3.8+10-release.aab`(59.2MB) 빌드 완료. 2026-12-15 Play Console 프로덕션 트랙에 0.3.8+10 AAB 및 en-US/ko-KR/zh-CN 출시 노트를 업로드하고 검토 제출 완료(판매자 상태 선언 포함).

---

## [0.3.7+9] - 2026-08-28 (완성도 폴리시)
### 추가 및 변경 사항
*   **미니플레이어 → 풀 플레이어**: 제목 영역 또는 위 화살표를 누르면 전체 화면 플레이어로 돌아갑니다. 유튜브 임베드 위는 덮지 않습니다.
*   **홈 밀도**: 다이얼·그리드와 겹치던 상단 빠른 칩 행을 제거했습니다. 활동 무드는 "무드로 둘러보기" 그리드와 탐색 칩으로만 들어갑니다.
*   **빈/오류 안내**: 다이얼 결과가 없으면 스낵바. 결과 화면이 비거나 실패하면 안내와 "다른 무드 고르기" 버튼.
*   **보관함 필터**: 한국어 태그 문자열 대신 `study`/`cafe`/`sleep`/`workout`/`drive`/`mood` 키로 분류합니다. 애매했던 "좋아요"는 "분위기"로 바꿨습니다.
*   **설정**: 홈 우측 아이콘을 프로필에서 설정으로 바꾸고, 개인정보처리방침 링크를 추가했습니다.
*   **스토어 문구**: 제목/짧은설명/본문에서 폐기된 "Aurora" 표현을 빼고, 무드 다이얼·긴 유튜브 플레이리스트 키워드로 ko/en/zh를 맞춤. 전문은 `marketing/play-listing.md`.
*   **Play**: 2026-08-28 프로덕션에 0.3.7+9 AAB와 en/ko/zh 등록정보를 올려 검토 중.
*   검증: `flutter test` 16/16 통과. `flutter analyze` 에러/경고 0(기존 style info만).

---

## [0.3.6+8] - 2026-08-09 (인앱 리뷰 요청 — ASO)
### 추가 및 변경 사항
*   **인앱 리뷰 요청 (ASO)**: `in_app_review` 패키지 추가. 보관함에 **3번째 저장할 때 Google Play 인앱 리뷰 팝업 1회 요청**.
*   구현 위치: `lib/state/mood_tube_state.dart` — `toggleSaved()`가 저장(추가) 시 `_maybeRequestReview()` 호출. `review_save_count`(누적 저장 횟수) / `review_requested`(요청 완료 플래그 — 1회만) 키 사용, `review.isAvailable()` 확인 후 `requestReview()`.
*   실패 시 무시(try-catch) — 사용자 흐름 방해 없음. Google Play 정책상 인앱 리뷰 요청 횟수 제한 준수(앱당 1회).
*   검증: `flutter analyze` 0 error/0 warning(신규 코드), `flutter test` 14/14 통과, `flutter build apk --debug` 성공(네이티브 연결 확인).
*   ⚠️ 배포 미완료: 패키징(AAB 빌드·Play 업로드)은 다음 기능 추가 때 함께 진행 예정 (문서만 갱신).

---

## [0.3.6+8] - 2026-08-09 (리텐션 — 최근 재생 · 주간 무드)
### 추가 및 변경 사항
*   **최근 재생**: 재생한 플레이리스트를 로컬에 저장하고 홈에서 다시 들을 수 있습니다.
*   **이번 주 나의 무드**: 최근 7일 재생 기준으로 무드 분포 바를 홈에 표시합니다(재생 3회 이상일 때).
*   재생 기록에 moodId를 함께 남겨 히스토리와 주간 리포트가 같은 데이터 모델을 씁니다.

---

## [0.3.5+7] - 2026-08-06 (안정성 폴리시)
### 추가 및 변경 사항
*   **보관함·Scapetune 스킵 큐**: 보관함 목록과 홈 Scapetune 배너 재생 시에도 오류 나면 다음 트랙으로 이어집니다.
*   **API 업로드일 로케일 중립화**: YouTube API 경로의 날짜를 `rel:y:`/`rel:m:` 토큰으로 저장하고 `AppText.published`가 ko/en/zh로 포맷합니다.
*   **Explore API 쿼터 절약**: 스포트라이트용 두 번째 `search.list`(+ 채널 resolve)를 제거하고 오프라인 Scapetune 카탈로그를 사용합니다. 탐색 검색당 API 호출이 절반 이하로 줄었습니다.
*   **설정 버전 폴백**: PackageInfo 실패 시 표시값을 0.3.5로 맞춤.
*   **문서**: DEVELOPMENT/ADS_GUIDE를 출시 후 현실(UMP·Results 광고)에 맞게 갱신.

---

## [0.3.4+6] - 2026-07-10 (안정성 · 콘텐츠 · 수익화 스프린트)
### 추가 및 변경 사항
*   **이중 YouTube 컨트롤러 차단**: 풀스크린 `PlayerScreen`이 열려 있는 동안 `fullPlayerActive`로 미니플레이어 컨트롤러 생성을 막아 오디오 겹침을 제거했습니다.
*   **재생 오류 시 다음 곡 스킵**: 검색/무드 결과 큐를 유지하고, 임베드 오류 시 블랙리스트 후 다음 트랙으로 자동 전환합니다.
*   **설정 버전 표기**: `package_info_plus`로 실제 앱 버전을 표시합니다(기존 0.1.2 하드코딩 제거).
*   **중국어 오타 수정**: 재생 오류 초기화 도움말의 한국어 조사 혼입을 수정했습니다.
*   **카탈로그 고유 ID 확장**: Lofi Girl / Good Life / rain 등 검증된 신규 ID 6개를 추가했습니다.
*   **CI**: GitHub Actions에서 `flutter analyze` · `flutter test` · `check_catalog.sh`를 실행합니다.
*   **UMP 동의**: AdMob 초기화 전 User Messaging Platform 동의 폼을 요청합니다.
*   **Results 네이티브 광고**: 검색 결과 4번째 항목 뒤에 네이티브 슬롯을 추가했습니다.
*   **단위 테스트**: 재생 큐 스킵, full-player 플래그, API 예산, 카탈로그 고유 ID 테스트를 추가했습니다.

---

## [0.3.3+5] - 2026-07-05 (프론트엔드 품질 대개편 — 죽은 카탈로그 청산 + 모션 도입)
### 추가 및 변경 사항
*   **죽은 영상 ID 전면 청산 (콘텐츠 신뢰 회복)**: 카탈로그의 43개 영상 ID를 YouTube oEmbed로 전수 검증한 결과 20개가 삭제/비공개 상태(회색 썸네일·재생 불가의 원인)였습니다. 전부 실존 검증된 영상(Lofi Girl 라디오, HALIDONMUSIC Best of Mozart, Chillhop Radio, The Good Life Radio 등)으로 교체하고 실제 제목/채널명으로 표기를 정정했습니다. 정기 검증용 `tools/check_catalog.sh`(oEmbed 200 + 썸네일 존재 검사)를 신설했습니다.
*   **재생수 표기 정리**: `8500.0만회` 같은 무의미한 `.0` 소수점을 제거했습니다(100 미만 스케일 값만 소수 1자리 유지). 한국어/중국어/영어 포맷 공통 적용(`AppText._scaled`).
*   **무드 다이얼 폴리시**: 선택 무드 라벨이 노드 밑과 재생 버튼 밑에 중복 표시되던 것을 노드 라벨 하나로 정리했고, 게이지 호와 노브가 `TweenAnimationBuilder`(260ms, easeOutCubic)로 부드럽게 이동하도록 모션을 넣었습니다.
*   **스마트 픽 카드 정돈**: 부제에 내부 검색 쿼리가 날것으로 노출되던 것을 `'{무드명}' 무드 기준 추천` 문구로 가공했고, 스포트라이트 카드는 배지 옆 태그를 1개로 제한 + 채널명 태그 중복 제거했습니다. 배지 폰트를 9.5→12로 올려 디자인 시스템 최소 글자 규칙을 준수합니다.
*   **무드 그리드 & Scapetune 배너**: 그리드 카드에 무드 설명 한 줄을 추가해 비어 보이던 중앙을 채우고(비율 1.48→1.22), 홀수 슬롯이라 마지막 줄에 외톨이로 남던 `_ScapetuneGridCard`를 그리드 아래 **전폭 배너**(`_ScapetuneBanner`: 썸네일 + '오늘의 채널 픽' 아이브로우 + 스펙트럼 재생 버튼)로 전환했습니다.
*   **시그니처 모션 — 무드가 화면을 물들임**: 홈 다이얼에서 무드를 선택하면 `SoftBackdrop` 하단 글로우가 해당 무드의 액센트 색으로 700ms에 걸쳐 서서히 물듭니다(`SoftPage.tint`).
*   **화면 전환/광고 모션**: 하단 탭 전환에 220ms 크로스페이드(`AnimatedSwitcher`)를 적용했고, 네이티브 광고 로드 시 110px가 한 프레임에 끼어들며 리스트가 튀던 것을 `AnimatedSize`(300ms)로 부드럽게 펼쳐지게 했습니다.
*   **화면별 폴리시**: 탐색 부제를 한 줄 카피로 교체("기분을 검색해 딱 맞는 음악을 찾아보세요."), 보관함 카테고리 칩 행에 우측 페이드로 스크롤 힌트 추가, 설정 화면을 인터랙티브 항목(언어/테마/차단 초기화) 우선으로 재배치하고 초기화를 `OutlinedButton`으로 교체해 버튼 어포던스를 살렸습니다.
*   **AdMob 최종 승인 및 연동 완료**: 구글 플레이 스토어 출시 이후 AdMob 콘솔에서 앱 연동, 앱 인증(`확인됨`) 및 승인 상태(`준비됨`)를 모두 획득하여 온전한 광고 수익화 환경 조성을 완결했습니다.
*   **검증**: `flutter analyze` 경고 0(스타일 info만), `flutter test` 8개 전원 통과(카탈로그 실제 제목 전환에 맞춰 순위 테스트를 videoId 기반으로 보강), 웹 미리보기 라이트/다크 전 화면 스크린샷 확인 완료.

---

## [0.3.2+4] - 2026-07-05 (안정성 강화 및 다국어 완비 버그 릴리즈)
### 추가 및 변경 사항
*   **미니플레이어 이중 재생 및 오디오 겹침 해결**: 검색 결과 화면(`ResultsScreen`) 내 미니플레이어 UI 및 불필요한 컨트롤러 관리를 영구 제거하여, 소리가 중복 재생되거나 시스템 오디오 리소스 락이 걸리는 문제를 원천 차단했습니다.
*   **Flutter 빌드 생명주기 안정화**: 미니플레이어 동기화 컨트롤러의 해제(`dispose()`) 과정을 `Future.microtask`를 활용해 비동기 포스트프레임으로 격리시켜, 빌드 루프 수행 중 리소스가 파괴되는 Flutter 규칙 위반 에러를 완전히 해결했습니다.
*   **다이얼 테마 전환 실시간 동기화**: 감정 무드 다이얼 화가(`_AuroraDialPainter`)에 `isDark` 상태값을 직접 바인딩하고 `shouldRepaint`에서 이를 함께 비교하도록 리팩토링하여, 다크/라이트 모드 전환 시 다이얼 컴포넌트가 실시간으로 완벽히 리페인팅되도록 수정했습니다.
*   **다국어(i18n) 자체 개발 규격 완수**:
    *   업로드일 라벨 하드코딩 제거 및 `AppText.published` 파서에 `'업로드일 정보 없음'`의 다국어 번역(`No upload date`, `无上传日期`) 매핑을 완료했습니다.
    *   플레이어 오버레이 버튼의 하드코딩을 제거하고 `text.openInYouTube` 게터로 바인딩했습니다.
    *   보관함 빈 상태의 인라인 삼항연산자 분기 텍스트를 `text.libraryEmptySubtitle` 로 캡슐화 이관했습니다.
*   **API 호출 실패 시 일일 쿼터 롤백**: YouTube API 호출이 예기치 못하게 실패(403 권한 해제 포함)하거나 빈 결과가 유입될 때 쿼터를 헛되이 낭비하지 않고 차감했던 카운트를 복구하는 `rollbackApiCall()` 보정 장치를 탑재했습니다.
*   **트래킹 데이터 누적 한도(50개) 가비지 컬렉터 도입**: 노출 및 클릭 트래킹 데이터가 무한히 쌓여 로컬 DB 용량을 잠식하는 것을 방지하기 위해, 저장 시점에 노출일이 가장 오래된 데이터부터 자동으로 삭제하여 최대 50개 데이터만 유지하는 슬라이딩 윈도우 GC를 구현했습니다.
*   **홈 스마트픽 썸네일 캐싱 적용**: 홈 화면의 스마트 픽 위젯(`SmartPickCard`) 썸네일 로딩부를 `Image.network`에서 `CachedNetworkImage`로 교체하여 불필요한 재로딩 및 프레임 드랍을 해소했습니다.
*   **광고 템플릿 테마 동기화**: Native Ad 로딩 시 라이트/다크 테마 판단 기준을 기기 시스템 밝기에서 앱 내부 테마 설정인 `DesignTokens.isDark`에 직접 정렬시켜 눈부심 및 테마 불일치를 해결했습니다.
*   **README.md 아키텍처 최적화**: 모듈화 완료 시점의 낡은 설명을 지우고, 기본 API 우선 모드(`apiMode: true`) 기술 불일치와 기능별 16개 독립 모듈 아키텍처 설명을 공식 업데이트했습니다.

---

## [0.1.3] - 2026-06-29 (프로덕션 배포용 빌드 - 최신화)
### 추가 및 변경 사항
*   **A/B 테스트 배지 및 다국어 지원**: 추천 채널 배지의 A/B 테스트 검증을 위해 A안('추천 채널')과 B안('이 분위기엔 이 채널')의 번역 리소스를 탑재하고 노출 분기 처리를 완료했습니다.
*   **스포트라이트 임프레션/클릭 지표 트래킹 연동**: 스마트 픽 내 Scapetune 등 스포트라이트 추천 곡의 기기 노출 시 `trackImpression`, 재생 시 `trackClick`을 동적으로 호출하여 마케팅 통계 지표를 수집할 수 있도록 추적 코드를 추가했습니다.
*   **그리드 꼬리 큐레이션 전용 카드 신설**: '무드로 둘러보기' 그리드 맨 끝 슬롯에 브랜드 스펙트럼 데코레이션을 입힌 `_ScapetuneGridCard` 위젯을 신설 배치하여, 터치 시 당일의 추천 큐레이션 플레이어 화면으로 바로 진입할 수 있는 스페셜 루트를 구축했습니다.
*   **추천 스코어링 알고리즘 고도화**: 스포트라이트 비디오 추천 시 기존 고정 `+30점` 가중치 대신, 해당 무드 키워드와 추천 비디오 태그의 겹침 수에 따라 추가 보너스 점수를 비례해서 지급하는 동적 가중치 공식(`15 + matchBonus * 5`)으로 업그레이드했습니다.
*   **main.dart 구조 모듈화 (C1)**: 5,145줄 of 단일 소스 파일을 16개의 독립된 기능별 모듈(state, services, widgets, screens 등)로 완전히 분리하여 가독성 및 유지보수성을 극대화했습니다.
*   **API 재시도 로직 보강 (W5)**: 네트워크 일시 오류나 API Rate Limit(429), 5xx transient 에러 시 최대 3회까지 지수 백오프 대기 시간(Exponential Backoff)을 두고 자동 재시도하는 `_retryGet` 비동기 헬퍼를 도입하여 네트워크 불안정 대응력을 대폭 강화했습니다.
*   **MaterialApp 렌더링 최적화 (W9)**: 기존 `Consumer`에서 Dart 3.0 레코드 구조 분해 문법을 활용한 `Selector<MoodTubeState, (ThemeMode, Locale?)>`로 리팩토링했습니다. 음악 재생 시간, 볼륨 등 무관한 상태가 변할 때 `MaterialApp` 전체가 통째로 빌드되어 Jank(프레임 렉)를 일으키던 낭비를 완벽히 차단했습니다.
*   **미니플레이어 메모리 누수 및 레이스컨디션 해결 (W12)**:
    *   재생이 정지되어 하단 미니플레이어가 사라질 때, 기존 컨트롤러 인스턴스(`miniController`)를 즉각 `dispose`하고 null로 초기화해 메모리 누수 및 오디오 중복 재생 오류를 차단했습니다.
    *   비동기 채널 상태 이벤트 리스너 내부에서 `context`를 참조하기 전 `!mounted` 체크를 보강하여 화면 이동 시 발생하는 unmounted context 크래시를 원천 예방했습니다.
*   **내부 카탈로그(mockCatalog) 다양화 (06-26)**: Lofi Girl, Classic FM, Nature Ambience 등에서 임베드 제한이 없는 8개의 실존 고품질 플레이리스트 비디오 ID를 mockCatalog 각 장르 카테고리에 분배 이식하여 오프라인/API 한도 초과 시에도 풍성한 큐레이션을 즐길 수 있도록 보강했습니다.
*   **이미지 캐싱 보강 (C3)**: `cached_network_image` 패키지를 연동하고 기존 `Image.network`를 `CachedNetworkImage`로 일괄 대체하여 썸네일 재로딩 프레임 지연을 해소했습니다.
*   **전역 에러 핸들러 (C4)**: `FlutterError.onError`와 `PlatformDispatcher.instance.onError`를 진입점에 바인딩하여 예기치 못한 네이티브/플러터단 런타임 오류 시 크래시(앱 다운) 없이 전역 로깅하도록 개선했습니다.
*   **PlayerScreen 컨텍스트 릭 수정 (C2)**: 플레이어 화면이 dispose되는 시점의 비동기 안전성을 위해 `initState` 단계에서 `MoodTubeState`를 미리 캐싱해두어 BuildContext leak을 방지했습니다.

---

## [0.1.2] - 2026-06-21 (최초 플레이 스토어 배포 버전)
### 추가 및 변경 사항
*   **유튜브 재생 불가 영상 자동 차단 (블랙리스트)**: 임베드 차단이나 지역 제한으로 재생 시점 오류를 내뿜는 비디오 ID를 동적으로 포착하여 로컬 블랙리스트(`SharedPreferences`)에 영속 등록하고, 향후 추천/검색 결과 UI 노출에서 원천 제외 및 다음 곡 자동 스킵을 지원하도록 조치했습니다.
*   **무드 다이얼 게이지 렉 해결**: 매 드래그 프레임마다 전체 화면이 리빌드되어 UX를 저해하던 현상을 `AuroraMoodDial` 내부 로컬 상태 격리 및 드래그 종료 시점(`onPanEnd`, `onTapUp`) 1회 전파 방식으로 최적화하여 60FPS UX를 확보했습니다.
*   **바텀 시트 다이얼 레이아웃 비율 고정**: 기기 화면 폭이 좁거나 바텀 패딩 축소 시 렌더링이 찌그러지던 현상을 `FittedBox` 비율 스케일다운을 적용하여 완벽하게 방어하고, 메인 화면 다이얼과 헤더 스타일을 통일했습니다.
*   **카테고리/검색 결과 뒤로가기 재생 연동**: `ResultsScreen`에서 재생 중인 플레이어를 닫고 뒤로 나올 때 소리가 끊기던 문제를 해결하기 위해 결과 화면 내에 `MiniPlayer` 생명주기를 완벽 연동했습니다.
*   **적응형 앱 아이콘 & 오로라 스플래시**: 다이얼-게이지 모티프의 전경 레이어와 라벤더 핑크 배경을 적용한 Android 12+ 적응형 아이콘(`ic_launcher_foreground.png` 등) 및 라이트/다크 모드에 모두 반응하는 오로라 스플래시 화면을 최종 팩킹했습니다.

---

## [0.1.1] - 2026-06-12 (상용 빌드 및 마켓 준비 버전)
### 추가 및 변경 사항
*   **정식 Application ID 적용**: 패키지 식별자를 `com.moodtube.app`으로 전면 변경하고 Android 네이티브 디렉토리 구조와 `MainActivity.kt` 파일을 정밀하게 이관했습니다.
*   **릴리즈 서명 설정**: 릴리즈 키스토어(`upload-keystore.jks`) 및 비밀 설정 파일(`key.properties`) 구조를 구성하여 빌드 오토메이션을 적용했습니다.
*   **최근 검색어 기능 구현**: SharedPreferences를 통해 각 국어별 최근 검색어를 영속 저장하고, 칩(Chip) UI를 활용한 이력 조회 및 개별 삭제 기능을 추가했습니다.
*   **햅틱 피드백 미세조정**: 북마크(`lightImpact`), 재생(`mediumImpact`), 다이얼 탭/드래그(`selectionClick`) 등 터치 피드백을 인터랙션 강도별로 세분화했습니다.
*   **개인정보처리방침 구축**: 다국어(영/한/중) `PRIVACY.md`와 상용 호스팅이 가능한 `docs/privacy.html` 배포를 마쳤습니다. (호스팅 URL: `https://legitstudio.cc/moodtube/privacy`)
*   **R8/난독화 최적화**: `minifyEnabled` 및 `shrinkResources`를 켜고 AAB 빌드 시 Play Console 오류 추적을 위한 디버그 심볼 테이블(`SYMBOL_TABLE`)을 포함하도록 Gradle 설정을 완료했습니다.

---

## [0.1.0] - 2026-06-03 (최초 알파 빌드)
### 추가 및 변경 사항
*   **무드 스펙트럼 다이얼**: 감정 다이얼 게이지를 돌려 에너지를 측정하고 기분에 어울리는 음악을 분석하는 큐레이션 엔진을 구현했습니다.
*   **임베드 유튜브 플레이어**: `youtube_player_flutter` 기반의 단일 오디오 재생 플레이어 및 미니플레이어를 결합했습니다.
*   **YouTube Data API 연동**: 유튜브 검색 API 통신 및 통신 실패 시 내부 mock 카탈로그로 즉시 안전하게 fallback하는 기능을 탑재했습니다.
*   **3개 국어 다국어 및 시스템 테마 연동**: 영어, 한국어, 중국어(간체) 번역 시스템 구축 및 시스템 다크/라이트 테마 전환 영속 기능을 최초로 안착시켰습니다.
