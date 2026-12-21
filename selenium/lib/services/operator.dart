import 'package:flutter/services.dart';
import 'ai_client.dart';

class PendingAction {
  const PendingAction(this.kind, this.argument, this.description);
  final String kind, argument, description;
}

class OperatorResult {
  const OperatorResult(this.message, {this.pending, this.plan = const []});
  final String message;
  final PendingAction? pending;
  final List<PendingAction> plan;
}

class SeleniumOperator {
  static const _channel = MethodChannel('com.selenium.operator/accessibility');
  final _ai = AiClient.fromEnvironment();

  Future<OperatorResult> process(String command) async {
    final q = command.trim();
    if (q.isEmpty) return const OperatorResult('Please give me a command.');
    final parts = _splitSteps(q);
    if (parts.length > 1) {
      final actions = <PendingAction>[];
      for (final part in parts) {
        final action = _parseAction(part);
        if (action == null) {
          return OperatorResult('I understood a multi-step task, but cannot safely execute every step yet. Unsupported step: “$part”. Nothing was started.');
        }
        actions.add(action);
      }
      return OperatorResult('I made a ${actions.length}-step plan. I will ask before each step and wait for it to finish before moving on.',
          pending: actions.first, plan: actions);
    }
    final action = _parseAction(q);
    if (action != null) return OperatorResult('I can ${action.description.toLowerCase()}. Confirm?', pending: action);
    if (_matches(q.toLowerCase(), ['help', 'मदद', 'सहायता'])) {
      return const OperatorResult('Try: “Open Instagram”, “tap Messages”, “type hello”, “scroll down”, “go back”, or chain them with then. I ask before each supported action.');
    }
    if (RegExp(r'\b(send|delete|pay|purchase|buy|भेजो|डिलीट|खरीदो|भुगतान)\b', caseSensitive: false).hasMatch(q)) {
      return const OperatorResult('Sending messages, deleting data, purchases and payments are not enabled. Typing is supported, but you must review and tap Send yourself.');
    }
    try {
      return OperatorResult(await _ai.ask(q));
    } catch (_) {
      return const OperatorResult('I can still run supported offline commands. The online AI brain is unavailable until its backend is deployed and configured.');
    }
  }

  List<String> _splitSteps(String command) {
    final normalized = command
        .replaceAll(RegExp(r'\s*;\s*'), ' THEN ')
        .replaceAll(RegExp(r'\s*,\s*(?:then|after that|next)\s+', caseSensitive: false), ' THEN ');
    final pieces = normalized.split(RegExp(
      r'\s+(?:and then|then|after that|next|phir|fir|uske baad|फिर|उसके बाद)\s+',
      caseSensitive: false,
    ));
    return pieces.map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
  }

  PendingAction? _parseAction(String command) {
    final q = command.trim();
    final lower = q.toLowerCase();
    if (q.isEmpty) return null;
    final app = _appFor(lower);
    if (app != null) return PendingAction('launch', app, 'Open $app');
    if (_matches(lower, ['back', 'go back', 'पीछे जाओ', 'वापस जाओ', 'पीछे'])) {
      return const PendingAction('back', '', 'Go back in the current app');
    }
    if (RegExp(r'^(?:scroll down|swipe up|नीचे स्क्रॉल करो)$', caseSensitive: false).hasMatch(q)) {
      return const PendingAction('scroll', 'forward', 'Scroll down');
    }
    if (RegExp(r'^(?:scroll up|swipe down|ऊपर स्क्रॉल करो)$', caseSensitive: false).hasMatch(q)) {
      return const PendingAction('scroll', 'backward', 'Scroll up');
    }
    final type = RegExp(r'^(?:type|enter|write|लिखो|टाइप करो)\s+(.+)$', caseSensitive: false).firstMatch(q);
    if (type != null) {
      final value = type.group(1)!.trim();
      return PendingAction('typeText', value, 'Type: $value');
    }
    final tap = RegExp(r'^(?:tap|click|दबाओ|क्लिक करो)\s+(.+)$', caseSensitive: false).firstMatch(q);
    if (tap != null) {
      final target = tap.group(1)!.trim();
      return PendingAction('tapText', target, 'Tap visible text: $target');
    }
    return null;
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
          return ok ? 'Went back.' : 'Accessibility service is not enabled. Enable Selenium in Android Accessibility settings.';
        case 'tapText':
          final ok = await _channel.invokeMethod<bool>('tapText', {'text': action.argument}) ?? false;
          return ok ? 'Tapped ${action.argument}.' : 'I could not find visible text matching ${action.argument}.';
        case 'typeText':
          final ok = await _channel.invokeMethod<bool>('typeText', {'text': action.argument}) ?? false;
          return ok ? 'Typed the requested text. Review it before sending.' : 'I could not find an editable text field. Tap the input box first.';
        case 'scroll':
          final ok = await _channel.invokeMethod<bool>('scroll', {'direction': action.argument}) ?? false;
          return ok ? 'Scrolled.' : 'I could not find a scrollable area.';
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
