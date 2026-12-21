import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'services/operator.dart';

void main() => runApp(const SeleniumApp());

class SeleniumApp extends StatelessWidget {
  const SeleniumApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Selenium',
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: const Color(0xFF08090D),
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB51F35), brightness: Brightness.dark),
    ),
    home: const OperatorScreen(),
  );
}

class OperatorScreen extends StatefulWidget {
  const OperatorScreen({super.key});
  @override
  State<OperatorScreen> createState() => _OperatorScreenState();
}

class _OperatorScreenState extends State<OperatorScreen> {
  final _input = TextEditingController();
  final _speech = stt.SpeechToText();
  final _tts = FlutterTts();
  final _operator = SeleniumOperator();
  bool _listening = false, _busy = false, _hindi = false;
  String _status = 'Ready • Offline commands available';
  String _reply = 'Hello. I am Selenium. Give me a command in English or Hindi.';
  PendingAction? _pending;
  List<PendingAction> _plan = [];
  int _stepIndex = 0;

  @override
  void initState() {
    super.initState();
    _configureVoice();
  }

  Future<void> _configureVoice() async {
    await _tts.setSpeechRate(0.43);
    await _tts.setLanguage(_hindi ? 'hi-IN' : 'en-IN');
  }

  Future<void> _toggleLanguage() async {
    setState(() => _hindi = !_hindi);
    await _configureVoice();
    if (mounted) {
      setState(() => _status = _hindi ? 'Hindi voice selected' : 'English voice selected');
    }
  }

  Future<void> _speak(String text) async {
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> _listen() async {
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    final available = await _speech.initialize(
      onStatus: (s) {
        if (mounted && s == 'done') setState(() => _listening = false);
      },
      onError: (_) {
        if (mounted) setState(() {
          _listening = false;
          _status = 'Speech recognition unavailable';
        });
      },
    );
    if (!available) {
      setState(() => _status = 'Speech recognition is unavailable on this device.');
      return;
    }
    setState(() {
      _listening = true;
      _status = _hindi ? 'सुन रहा हूँ…' : 'Listening…';
    });
    await _speech.listen(
      localeId: _hindi ? 'hi_IN' : 'en_IN',
      listenFor: const Duration(seconds: 25),
      onResult: (r) {
        if (!mounted) return;
        setState(() => _input.text = r.recognizedWords);
        if (r.finalResult) {
          setState(() => _listening = false);
          _run();
        }
      },
    );
  }

  Future<void> _run() async {
    final command = _input.text.trim();
    if (command.isEmpty || _busy) return;
    setState(() {
      _busy = true;
      _pending = null;
      _plan = [];
      _stepIndex = 0;
      _status = 'Understanding your task…';
    });
    final result = await _operator.process(command);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _reply = result.message;
      _pending = result.pending;
      _plan = result.plan;
      _stepIndex = result.pending == null ? 0 : 1;
      _status = result.pending == null ? 'Ready' : (result.plan.length > 1 ? 'Plan ready • Step 1 of ${result.plan.length}' : 'Waiting for your confirmation');
    });
    await _speak(result.message);
  }

  Future<void> _confirm() async {
    final action = _pending;
    if (action == null) return;
    setState(() {
      _busy = true;
      _status = 'Executing approved action…';
    });
    final message = await _operator.execute(action);
    if (!mounted) return;
    final failed = message.startsWith('I could not') || message.startsWith('Accessibility service') || message.startsWith('The action could not');
    final completed = _stepIndex;
    final hasNext = !failed && _plan.isNotEmpty && completed < _plan.length;
    setState(() {
      _busy = false;
      if (hasNext) {
        _pending = _plan[completed];
        _stepIndex = completed + 1;
        _reply = '$message Next: ${_pending!.description}. Confirm to continue.';
        _status = 'Plan progress • Step ${_stepIndex} of ${_plan.length}';
      } else {
        _pending = null;
        _plan = [];
        _stepIndex = 0;
        _reply = failed ? '$message Remaining steps cancelled.' : message;
        _status = failed ? 'Plan stopped' : 'Task complete';
      }
    });
    await _speak(_reply);
  }

  @override
  void dispose() {
    _input.dispose();
    _speech.stop();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('SELENIUM'),
      centerTitle: true,
      actions: [
        IconButton(
          tooltip: 'Switch English / Hindi',
          icon: const Icon(Icons.translate),
          onPressed: _toggleLanguage,
        ),
        IconButton(
          tooltip: 'Enable accessibility',
          icon: const Icon(Icons.accessibility_new),
          onPressed: () async {
            final m = await _operator.openAccessibilitySettings();
            if (mounted) setState(() => _reply = m);
          },
        ),
      ],
    ),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 18),
            const Icon(Icons.auto_awesome, size: 52, color: Color(0xFFE04B60)),
            const SizedBox(height: 10),
            const Text('Your phone. Your command.', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(_hindi ? 'हिंदी + English • Voice • App control' : 'English + Hindi • Voice • App control',
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: const Color(0xFF171923), borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_status, style: const TextStyle(color: Color(0xFFE76B7B), fontSize: 12)),
                  const SizedBox(height: 10),
                  Text(_reply, style: const TextStyle(fontSize: 16)),
                  if (_pending != null) ...[
                    const SizedBox(height: 12),
                    Text('Proposed action: ${_pending!.description}' + (_plan.length > 1 ? ' (step $_stepIndex of ${_plan.length})' : ''), style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: FilledButton(onPressed: _busy ? null : _confirm, child: const Text('CONFIRM'))),
                      const SizedBox(width: 8),
                      Expanded(child: OutlinedButton(
                        onPressed: () => setState(() {
                          _pending = null;
                          _plan = [];
                          _stepIndex = 0;
                          _status = 'Plan cancelled';
                        }),
                        child: const Text('CANCEL'),
                      )),
                    ]),
                  ],
                ],
              ),
            ),
            const Spacer(),
            TextField(
              controller: _input,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Try “open YouTube” / “YouTube kholo”',
                filled: true,
                fillColor: const Color(0xFF171923),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: FilledButton.icon(
                onPressed: _busy ? null : _run,
                icon: const Icon(Icons.play_arrow),
                label: Text(_busy ? 'WORKING…' : 'RUN'),
              )),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                onPressed: _busy ? null : _listen,
                icon: Icon(_listening ? Icons.stop : Icons.mic),
                iconSize: 28,
              ),
            ]),
            const SizedBox(height: 8),
            const Text(
              'Screen actions require enabling Selenium Accessibility in Android Settings. Sensitive actions are not enabled.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.white38),
            ),
          ],
        ),
      ),
    ),
  );
}
