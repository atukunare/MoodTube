import 'package:flutter/services.dart';

/// Shares plain text using the native Android share sheet via MethodChannel,
/// falling back to copying to clipboard (e.g. on web or in widget tests).
/// Returns `true` if a native share sheet was opened, `false` if copied to
/// clipboard instead.
class ShareService {
  static const _channel = MethodChannel('com.moodtube.app/share');

  static Future<bool> shareText(String text, {String? subject}) async {
    try {
      final shared = await _channel.invokeMethod<bool>('shareText', {
        'text': text,
        if (subject != null) 'subject': subject,
      });
      if (shared == true) return true;
    } catch (_) {
      // Fallback to clipboard when native share sheet isn't available.
    }
    await Clipboard.setData(ClipboardData(text: text));
    return false;
  }
}
