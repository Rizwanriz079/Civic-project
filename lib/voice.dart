import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

class Dictate extends StatefulWidget {
  final TextEditingController target;
  const Dictate(this.target, {super.key});
  @override
  State<Dictate> createState() => _DictateState();
}

class _DictateState extends State<Dictate> {
  final speech = SpeechToText();
  String lang = 'ml-IN', hint = '';
  bool active = false;
  static const fail =
      'Voice unavailable. Check microphone access or type instead.';
  void status(bool value, [String? text]) {
    if (mounted)
      setState(() {
        active = value;
        if (text != null) hint = text;
      });
  }

  Future<void> listen() async {
    try {
      if (active) {
        await speech.stop();
        status(false);
        return;
      }
      status(true, 'Allow microphone access. Review the text before sending.');
      final ok = await speech.initialize(
        onError: (_) => status(false, fail),
        onStatus: (v) {
          if (v == 'done' || v == 'notListening') status(false);
        },
      );
      if (!ok || !mounted) {
        status(false, fail);
        return;
      }
      final prefix = widget.target.text.trim();
      await speech.listen(
        listenOptions: SpeechListenOptions(
          localeId: lang,
          listenMode: ListenMode.dictation,
          cancelOnError: true,
        ),
        onResult: (r) {
          if (!mounted) return;
          widget.target.text = '$prefix ${r.recognizedWords}'.trim();
          if (r.finalResult) status(false, 'Check the text before sending.');
        },
      );
    } catch (_) {
      status(false, fail);
    }
  }

  @override
  void dispose() {
    if (active) speech.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TextButton.icon(
            onPressed: listen,
            icon: Icon(active ? Icons.stop_circle_outlined : Icons.mic_none),
            label: Text(active ? 'Stop' : 'Dictate'),
          ),
          DropdownButton<String>(
            value: lang,
            items: const [
              DropdownMenuItem(value: 'ml-IN', child: Text('മലയാളം')),
              DropdownMenuItem(value: 'en-IN', child: Text('English')),
            ],
            onChanged: active ? null : (v) => setState(() => lang = v!),
          ),
        ],
      ),
      if (hint.isNotEmpty) Text(hint, style: const TextStyle(fontSize: 13)),
    ],
  );
}
