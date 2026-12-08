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
    final q = command.trim(), lower = command.trim().toLowerCase();
    final app = _appFor(lower);
    if (app != null) return OperatorResult('I can open ' + app + '. Shall I launch it?', pending: PendingAction('launch', app, 'Open ' + app));
    if (lower == 'help' || lower == 'मदद') return const OperatorResult('Try: open YouTube, open Instagram, go back, tap text Settings, or ask a question online.');
    if (lower == 'back' || lower.contains('go back') || lower.contains('पीछे')) return const OperatorResult('Going back.', pending: PendingAction('back', '', 'Go back in the current app'));
    final tap = RegExp(r'^(?:tap|click)\s+(?:text\s+)?(.+)$', caseSensitive: false).firstMatch(q);
    if (tap != null) {
      final target = tap.group(1)!.trim();
      return OperatorResult('I can tap “' + target + '”. Confirm only if this is the intended control.', pending: PendingAction('tapText', target, 'Tap visible text: ' + target));
    }
    if (['send ', 'delete ', 'pay ', 'purchase ', 'buy '].any(lower.contains)) return const OperatorResult('That action can have consequences. It is not automated in this build.');
    if (lower.contains('time') || lower.contains('समय')) return OperatorResult('The device time is ' + DateTime.now().hour.toString().padLeft(2, '0') + ':' + DateTime.now().minute.toString().padLeft(2, '0') + '.');
    if (lower.contains('date') || lower.contains('तारीख')) { final d = DateTime.now(); return OperatorResult('Today is ' + d.day.toString() + '/' + d.month.toString() + '/' + d.year.toString() + '.'); }
    try { return OperatorResult(await _ai.ask(q)); }
    catch (_) { return const OperatorResult('I can do basic offline commands, but the online AI brain is not configured yet. Add a secure backend URL to enable it.'); }
  }
  Future<String> execute(PendingAction action) async {
    try {
      switch (action.kind) {
        case 'launch': await _channel.invokeMethod('launchApp', {'app': action.argument}); return 'Opened ' + action.argument + '.';
        case 'back': await _channel.invokeMethod('globalBack'); return 'Done.';
        case 'tapText':
          final ok = await _channel.invokeMethod<bool>('tapText', {'text': action.argument}) ?? false;
          return ok ? 'Tapped ' + action.argument + '.' : 'I could not find visible text matching ' + action.argument + '.';
        default: return 'Unsupported action.';
      }
    } on PlatformException catch (e) { return e.message ?? 'The action could not be completed. Check Accessibility settings.'; }
  }
  Future<String> openAccessibilitySettings() async {
    try { await _channel.invokeMethod('openAccessibilitySettings'); return 'Enable Selenium Operator in Android Accessibility settings, then return here.'; }
    catch (_) { return 'Could not open Accessibility settings on this device.'; }
  }
  String? _appFor(String q) {
    const apps = {'youtube':'YouTube','instagram':'Instagram','whatsapp':'WhatsApp','chrome':'Chrome','settings':'Settings','spotify':'Spotify','telegram':'Telegram','maps':'Maps','gmail':'Gmail'};
    final m = RegExp(r'^(?:open|launch|start|खोलो|खोलिए)\s+(.+)$').firstMatch(q);
    final target = (m?.group(1) ?? '').trim();
    for (final key in apps.keys) { if (target == key || target.contains(key)) return apps[key]; }
    return null;
  }
}
