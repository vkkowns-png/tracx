import 'package:flutter/services.dart';
import 'ai_client.dart';

class PendingAction {
  const PendingAction(this.kind, this.argument, this.description);
  final String kind, argument, description;
}

class OperatorResult {
  const OperatorResult(this.message, {this.pending});
  final String message;
  final PendingAction? pending;
}

class SeleniumOperator {
  static const _channel = MethodChannel('com.selenium.operator/accessibility');
  final _ai = AiClient.fromEnvironment();

  Future<OperatorResult> process(String command) async {
    final q = command.trim();
    final lower = q.toLowerCase();
    if (q.isEmpty) return const OperatorResult('Please give me a command.');

    final app = _appFor(lower);
    if (app != null) {
      return OperatorResult('I can open $app. Shall I launch it?',
          pending: PendingAction('launch', app, 'Open $app'));
    }

    if (_matches(lower, ['help', 'मदद', 'सहायता'])) {
      return const OperatorResult(
        'You can ask me to open apps, go back, tap visible text, tell the time or date, or ask an online question. Try: YouTube kholo, Instagram kholo, वापस जाओ, or समय बताओ.');
    }
    if (_matches(lower, ['back', 'go back', 'पीछे जाओ', 'वापस जाओ', 'पीछे'])) {
      return const OperatorResult('I can go back in the current app. Confirm?',
          pending: PendingAction('back', '', 'Go back in the current app'));
    }
    if (_matches(lower, ['time', 'समय', 'टाइम'])) {
      final d = DateTime.now();
      return OperatorResult('The device time is ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}.');
    }
    if (_matches(lower, ['date', 'तारीख', 'आज की डेट'])) {
      final d = DateTime.now();
      return OperatorResult('Today is ${d.day}/${d.month}/${d.year}.');
    }

    final tap = RegExp(r'^(?:tap|click|दबाओ|क्लिक करो)\s+(.+)$', caseSensitive: false).firstMatch(q);
    if (tap != null) {
      final target = tap.group(1)!.trim();
      return OperatorResult('I can tap “$target”. Confirm only if this is the intended control.',
          pending: PendingAction('tapText', target, 'Tap visible text: $target'));
    }

    if (RegExp(r'\b(send|delete|pay|purchase|buy|भेजो|डिलीट|खरीदो|भुगतान)\b', caseSensitive: false).hasMatch(q)) {
      return const OperatorResult('I will not send, delete, buy, or pay without a dedicated, verified action flow. This action is not available yet.');
    }

    try {
      return OperatorResult(await _ai.ask(q));
    } catch (_) {
      return const OperatorResult('I can still run supported offline commands. The online AI brain is unavailable until its backend is deployed and configured.');
    }
  }

  bool _matches(String q, List<String> terms) => terms.any(q.contains);

  String? _appFor(String q) {
    const apps = <String, List<String>>{
      'YouTube': ['youtube', 'यूट्यूब'],
      'Instagram': ['instagram', 'इंस्टाग्राम'],
      'WhatsApp': ['whatsapp', 'वॉट्सऐप', 'व्हाट्सएप'],
      'Chrome': ['chrome', 'क्रोम', 'browser', 'ब्राउज़र'],
      'Settings': ['settings', 'सेटिंग', 'सेटिंग्स'],
      'Spotify': ['spotify', 'स्पॉटिफाई'],
      'Telegram': ['telegram', 'टेलीग्राम'],
      'Maps': ['maps', 'google maps', 'मैप्स', 'नक्शा'],
      'Gmail': ['gmail', 'जीमेल'],
    };
    final prefixes = ['open ', 'launch ', 'start ', 'खोलो ', 'खोलिए ', 'ओपन '];
    var target = q;
    for (final prefix in prefixes) {
      if (target.startsWith(prefix)) {
        target = target.substring(prefix.length).trim();
        break;
      }
    }
    for (final entry in apps.entries) {
      if (entry.value.any((alias) => target == alias || target.contains(alias))) return entry.key;
    }
    // Natural Hindi word order: "यूट्यूब खोलो".
    if (q.endsWith(' खोलो') || q.endsWith(' ओपन करो')) {
      for (final entry in apps.entries) {
        if (entry.value.any(q.contains)) return entry.key;
      }
    }
    return null;
  }

  Future<String> execute(PendingAction action) async {
    try {
      switch (action.kind) {
        case 'launch':
          await _channel.invokeMethod('launchApp', {'app': action.argument});
          return 'Opened ${action.argument}.';
        case 'back':
          final ok = await _channel.invokeMethod<bool>('globalBack') ?? false;
          return ok ? 'Done.' : 'Accessibility service is not enabled. Enable Selenium in Android Accessibility settings.';
        case 'tapText':
          final ok = await _channel.invokeMethod<bool>('tapText', {'text': action.argument}) ?? false;
          return ok ? 'Tapped ${action.argument}.' : 'I could not find visible text matching ${action.argument}.';
        default:
          return 'Unsupported action.';
      }
    } on PlatformException catch (e) {
      return e.message ?? 'The action could not be completed. Check Accessibility settings.';
    }
  }

  Future<String> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
      return 'Enable Selenium Operator in Android Accessibility settings, then return here.';
    } catch (_) {
      return 'Could not open Accessibility settings on this device.';
    }
  }
}
