import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:moodtube/l10n/app_text.dart';
import 'package:moodtube/models/mood_preset.dart';
import 'package:moodtube/state/mood_tube_state.dart';
import 'package:moodtube/theme/tokens.dart';
import 'package:moodtube/widgets/motion.dart';
import 'package:moodtube/widgets/navigation.dart';

const _privacyPolicyUrl = 'https://legitstudio.cc/moodtube/privacy';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _versionLabel = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _versionLabel = info.version);
    } catch (_) {
      if (!mounted) return;
      setState(() => _versionLabel = '0.4.1');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppText.of(context);
    final state = context.watch<MoodTubeState>();
    return SoftPage(
      tint: DesignTokens.violet,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 34),
        children: [
          PremiumHeader(
              title: text.settings,
              subtitle: text.settingsSubtitle,
              accent: DesignTokens.violet),
          const SizedBox(height: 20),
          // Sliding segmented controls (Cosmos 1463945321 + Family 1975833472).
          StaggeredReveal(
            index: 0,
            child: SettingFieldShell(
              icon: Icons.translate_rounded,
              iconAccent: DesignTokens.cobalt,
              label: text.language,
              helper: text.languageHelp,
              child: SlidingSegmentedControl<String>(
                selected: state.languageCode,
                options: languageOptions
                    .map((option) => SegmentOption<String>(
                          value: option.code,
                          label: option.label(text),
                        ))
                    .toList(),
                onChanged: state.setLanguageCode,
              ),
            ),
          ),
          const SizedBox(height: 16),
          StaggeredReveal(
            index: 1,
            child: SettingFieldShell(
              icon: Icons.palette_outlined,
              iconAccent: DesignTokens.violet,
              label: text.theme,
              helper: text.themeHelp,
              trailing: const _SpectrumMiniSwatch(),
              child: SlidingSegmentedControl<ThemeMode>(
                selected: state.themeMode,
                options: [
                  SegmentOption<ThemeMode>(
                    value: ThemeMode.system,
                    label: text.themeSystem,
                    icon: Icons.brightness_auto_rounded,
                  ),
                  SegmentOption<ThemeMode>(
                    value: ThemeMode.light,
                    label: text.themeLight,
                    icon: Icons.light_mode_rounded,
                  ),
                  SegmentOption<ThemeMode>(
                    value: ThemeMode.dark,
                    label: text.themeDark,
                    icon: Icons.dark_mode_rounded,
                  ),
                ],
                onChanged: state.setThemeMode,
              ),
            ),
          ),
          const SizedBox(height: 16),
          StaggeredReveal(
            index: 2,
            child: SettingFieldShell(
              icon: Icons.history_rounded,
              iconAccent: DesignTokens.rose,
              label: text.resetPlayHistoryLabel,
              helper: text.resetPlayHistoryHelp,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${text.playHistoryCount}: ${state.playHistory.length}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: DesignTokens.ink,
                      ),
                    ),
                  ),
                  TactileScale(
                    pressedScale: 0.94,
                    enabled: state.playHistory.isNotEmpty,
                    child: OutlinedButton(
                      onPressed: state.playHistory.isEmpty
                          ? null
                          : () async {
                              await state.clearPlayHistory();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content:
                                          Text(text.resetPlayHistorySuccess)),
                                );
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: Text(text.resetButtonText),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          StaggeredReveal(
            index: 3,
            child: SettingFieldShell(
              icon: Icons.block_rounded,
              iconAccent: DesignTokens.peach,
              label: text.resetPlayErrorLabel,
              helper: text.resetPlayErrorHelp,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${text.blockedVideosCount}: ${state.blacklistedVideoIds.length}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: DesignTokens.ink,
                      ),
                    ),
                  ),
                  TactileScale(
                    pressedScale: 0.94,
                    enabled: state.blacklistedVideoIds.isNotEmpty,
                    child: OutlinedButton(
                      onPressed: state.blacklistedVideoIds.isEmpty
                          ? null
                          : () async {
                              await state.clearBlacklist();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content:
                                          Text(text.resetPlayErrorSuccess)),
                                );
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      child: Text(text.resetButtonText),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SettingsBlock(
            title: text.appDescriptionTitle,
            body: text.appDescriptionBody,
          ),
          SettingsBlock(
            title: text.policyTitle,
            body: text.policyBody,
          ),
          const SizedBox(height: 4),
          SettingFieldShell(
            icon: Icons.privacy_tip_outlined,
            iconAccent: DesignTokens.mint,
            label: text.privacyPolicy,
            helper: text.privacyPolicyHelp,
            child: Align(
              alignment: Alignment.centerLeft,
              child: TactileScale(
                pressedScale: 0.95,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await launchUrl(
                        Uri.parse(_privacyPolicyUrl),
                        mode: LaunchMode.inAppBrowserView,
                      );
                    } catch (_) {}
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(text.openInBrowser),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (_versionLabel.isNotEmpty)
            Row(
              children: [
                const StatusDot(color: DesignTokens.violet),
                const SizedBox(width: 8),
                Text(text.appVersionLabel(_versionLabel),
                    style: TextStyle(
                        fontSize: 12.5,
                        color: DesignTokens.muted,
                        fontWeight: FontWeight.w700)),
              ],
            ),
        ],
      ),
    );
  }
}

class _SpectrumMiniSwatch extends StatelessWidget {
  const _SpectrumMiniSwatch();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 8,
      decoration: BoxDecoration(
        gradient: DesignTokens.spectrumGradient,
        borderRadius: BorderRadius.circular(999),
      ),
    );
  }
}

class SettingFieldShell extends StatelessWidget {
  const SettingFieldShell({
    super.key,
    required this.label,
    required this.helper,
    required this.child,
    this.icon,
    this.iconAccent,
    this.trailing,
  });

  final String label;
  final String helper;
  final Widget child;
  final IconData? icon;
  final Color? iconAccent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final accent = iconAccent ?? DesignTokens.violet;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: DesignTokens.cardDecoration(radius: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(
                        alpha: DesignTokens.isDark ? 0.18 : 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, size: 16, color: accent),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(label,
                    style: TextStyle(
                        fontSize: 13.5,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        color: DesignTokens.ink)),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 24),
            child: Align(alignment: Alignment.centerLeft, child: child),
          ),
          const SizedBox(height: 10),
          Text(helper,
              style: TextStyle(
                  fontSize: 12,
                  height: 1.38,
                  fontWeight: FontWeight.w500,
                  color: DesignTokens.muted)),
        ],
      ),
    );
  }
}

class SettingsBlock extends StatelessWidget {
  const SettingsBlock({super.key, required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: DesignTokens.cardDecoration(
        color: DesignTokens.panelAlt,
        radius: 22,
        shadow: DesignTokens.smallShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  fontSize: 15.5,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                  color: DesignTokens.ink)),
          const SizedBox(height: 8),
          Text(body,
              style: TextStyle(
                  fontSize: 13,
                  height: 1.48,
                  fontWeight: FontWeight.w500,
                  color: DesignTokens.muted)),
        ],
      ),
    );
  }
}
