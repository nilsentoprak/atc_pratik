import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';

void main() => runApp(const AtcApp());

class AtcApp extends StatelessWidget {
  const AtcApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'ATC Pratik',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: Colors.indigo,
          brightness: Brightness.dark,
          useMaterial3: true,
        ),
        home: const ScenarioListScreen(),
      );
}

// ===========================================================================
// VERİ: senaryolar ve adımlar
// ===========================================================================

class AtcStep {
  final String phase; // uçuş evresi etiketi
  final String tower; // kulenin söylediği
  final String expected; // beklenen geri okuma
  const AtcStep(this.phase, this.tower, this.expected);
}

class Scenario {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final List<AtcStep> steps;
  const Scenario({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.steps,
  });
}

const callsign = 'Cessna one two three';

const scenarios = <Scenario>[
  Scenario(
    id: 'kalkis',
    title: 'Kalkış ve tırmanış',
    description: 'Taksiden kalkışa, transpondere ve tırmanışa kadar.',
    icon: Icons.flight_takeoff,
    steps: [
      AtcStep(
        'Taksi',
        '$callsign, taxi to holding point runway three six via Alpha, hold short runway three six.',
        'taxi to holding point runway three six via Alpha hold short runway three six $callsign',
      ),
      AtcStep(
        'Kalkış',
        '$callsign, wind three five zero degrees eight knots, runway three six, cleared for takeoff.',
        'cleared for takeoff runway three six $callsign',
      ),
      AtcStep(
        'Transponder',
        '$callsign, squawk four five two one.',
        'squawk four five two one $callsign',
      ),
      AtcStep(
        'Tırmanış',
        '$callsign, climb and maintain flight level niner zero.',
        'climb and maintain flight level niner zero $callsign',
      ),
    ],
  ),
  Scenario(
    id: 'inis',
    title: 'Yaklaşma ve iniş',
    description: 'Alçalma, frekans değişimi, iniş izni ve pisti boşaltma.',
    icon: Icons.flight_land,
    steps: [
      AtcStep(
        'Alçalma',
        '$callsign, descend and maintain four thousand feet, QNH one zero one three.',
        'descend and maintain four thousand feet QNH one zero one three $callsign',
      ),
      AtcStep(
        'Frekans',
        '$callsign, contact tower one one eight decimal seven.',
        'contact tower one one eight decimal seven $callsign',
      ),
      AtcStep(
        'İniş',
        '$callsign, runway three six, wind calm, cleared to land.',
        'cleared to land runway three six $callsign',
      ),
      AtcStep(
        'Pisti boşalt',
        '$callsign, vacate left via Charlie, taxi to apron.',
        'vacate left via Charlie taxi to apron $callsign',
      ),
    ],
  ),
  Scenario(
    id: 'acil',
    title: 'Acil durum',
    description: 'Mayday sonrası kulenin talimatlarını doğru geri oku.',
    icon: Icons.warning_amber,
    steps: [
      AtcStep(
        'Yön',
        '$callsign, roger mayday, turn left heading two seven zero.',
        'left heading two seven zero $callsign',
      ),
      AtcStep(
        'Acil kod',
        '$callsign, squawk seven seven zero zero.',
        'squawk seven seven zero zero $callsign',
      ),
      AtcStep(
        'Acil iniş',
        '$callsign, runway two seven, cleared to land, emergency services standing by.',
        'cleared to land runway two seven $callsign',
      ),
    ],
  ),
];

// ===========================================================================
// VERİ: deneme geçmişi (cihazda kalıcı)
// ===========================================================================

class Attempt {
  final String scenarioId;
  final String scenarioTitle;
  final DateTime date;
  final List<double> stepScores;

  Attempt({
    required this.scenarioId,
    required this.scenarioTitle,
    required this.date,
    required this.stepScores,
  });

  double get average => stepScores.isEmpty
      ? 0
      : stepScores.reduce((a, b) => a + b) / stepScores.length;

  Map<String, dynamic> toJson() => {
        'scenarioId': scenarioId,
        'scenarioTitle': scenarioTitle,
        'date': date.toIso8601String(),
        'stepScores': stepScores,
      };

  factory Attempt.fromJson(Map<String, dynamic> j) => Attempt(
        scenarioId: j['scenarioId'] as String,
        scenarioTitle: j['scenarioTitle'] as String,
        date: DateTime.parse(j['date'] as String),
        stepScores: (j['stepScores'] as List)
            .map((e) => (e as num).toDouble())
            .toList(),
      );
}

class AttemptStore {
  static const _key = 'attempts';

  static Future<List<Attempt>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    final list = <Attempt>[];
    for (final s in raw) {
      try {
        list.add(Attempt.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {
        // bozuk kayıt varsa atla
      }
    }
    return list;
  }

  static Future<void> add(Attempt a) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    raw.add(jsonEncode(a.toJson()));
    await prefs.setStringList(_key, raw);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

// ===========================================================================
// YARDIMCILAR
// ===========================================================================

String percent(double v) => '%${(v * 100).round()}';

String formatDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}.${two(d.month)}.${d.year}  ${two(d.hour)}:${two(d.minute)}';
}

const _numMap = {
  'zero': '0', 'one': '1', 'two': '2', 'three': '3', 'tree': '3',
  'four': '4', 'five': '5', 'fife': '5', 'six': '6', 'seven': '7',
  'eight': '8', 'nine': '9', 'niner': '9',
};

// Puanlamada sayılmayan kelimeler ("118.7" tanınınca "decimal" kaybolmasın diye)
const _ignored = {'decimal', 'point'};

/// Sayıları ("four" / "4" / "45") tek tek rakamlara çevirir.
List<String> tokenize(String s) {
  final out = <String>[];
  final cleaned = s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9 ]'), ' ');
  for (final w in cleaned.split(RegExp(r'\s+'))) {
    if (w.isEmpty || _ignored.contains(w)) continue;
        if (w == 'thousand') {
      out.addAll(['0', '0', '0']);
      continue;
    }
    if (_numMap.containsKey(w)) {
      out.add(_numMap[w]!);
    } else if (RegExp(r'^\d+$').hasMatch(w)) {
      out.addAll(w.split(''));
    } else {
      out.add(w);
    }
  }
  return out;
}

// Konuşma tanıma tek bir kez başlatılır; her uçuş ekranı kendi
// durum dinleyicisini buraya bağlar.
final stt = SpeechToText();
bool sttReady = false;
void Function(String status)? sttStatusHandler;

Future<bool> ensureStt() async {
  if (sttReady) return true;
  sttReady = await stt.initialize(
    onError: (e) => debugPrint('stt: $e'),
    onStatus: (s) => sttStatusHandler?.call(s),
  );
  return sttReady;
}

// ===========================================================================
// EKRAN 1: Senaryo listesi (ana sayfa)
// ===========================================================================

class ScenarioListScreen extends StatefulWidget {
  const ScenarioListScreen({super.key});

  @override
  State<ScenarioListScreen> createState() => _ScenarioListScreenState();
}

class _ScenarioListScreenState extends State<ScenarioListScreen> {
  Map<String, double> best = {};

  @override
  void initState() {
    super.initState();
    loadBest();
  }

  Future<void> loadBest() async {
    final attempts = await AttemptStore.load();
    final m = <String, double>{};
    for (final a in attempts) {
      final cur = m[a.scenarioId];
      if (cur == null || a.average > cur) m[a.scenarioId] = a.average;
    }
    if (mounted) setState(() => best = m);
  }

  Future<void> open(Scenario s) async {
    // Uçuş ekranı bitince adım puanlarını geri döndürür.
    final scores = await Navigator.push<List<double>>(
      context,
      MaterialPageRoute(builder: (_) => FlightScreen(scenario: s)),
    );
    if (scores == null || !mounted) return; // yarıda bırakıldı

    await AttemptStore.add(Attempt(
      scenarioId: s.id,
      scenarioTitle: s.title,
      date: DateTime.now(),
      stepScores: scores,
    ));
    await loadBest();
    if (!mounted) return;

    final again = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (_) => ResultScreen(scenario: s, scores: scores)),
    );
    if (again == true && mounted) open(s);
  }

  Future<void> openHistory() async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => const HistoryScreen()));
    loadBest();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('ATC Telsiz Pratiği'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Geçmiş',
            onPressed: openHistory,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Çağrı adın: $callsign', style: text.titleMedium),
          const SizedBox(height: 4),
          const Text('Bir senaryo seç. Sağdaki değer o senaryodaki en iyi puanın.'),
          const SizedBox(height: 16),
          for (final s in scenarios)
            Card(
              child: ListTile(
                leading: Icon(s.icon, size: 32),
                title: Text(s.title),
                subtitle: Text('${s.description}\n${s.steps.length} evre'),
                isThreeLine: true,
                trailing: Text(
                  best[s.id] == null ? '—' : percent(best[s.id]!),
                  style: text.titleMedium,
                ),
                onTap: () => open(s),
              ),
            ),
        ],
      ),
    );
  }
}

// ===========================================================================
// EKRAN 2: Uçuş pratiği
// ===========================================================================

enum Phase { idle, tower, ready, listening, result }

class FlightScreen extends StatefulWidget {
  final Scenario scenario;
  const FlightScreen({super.key, required this.scenario});

  @override
  State<FlightScreen> createState() => _FlightScreenState();
}

class _FlightScreenState extends State<FlightScreen> {
  final tts = FlutterTts();

  Phase phase = Phase.idle;
  int step = 0;
  String heard = '';
  List<String> expectedTokens = [];
  List<bool> matched = [];
  late final List<double?> scores =
      List.filled(widget.scenario.steps.length, null);

  List<AtcStep> get steps => widget.scenario.steps;

  @override
  void initState() {
    super.initState();
    sttStatusHandler = onSttStatus;
    _init();
  }

  Future<void> _init() async {
    await tts.setLanguage('en-US');
    await tts.setSpeechRate(0.45);
    await tts.awaitSpeakCompletion(true);
    await ensureStt();
    if (mounted) setState(() {});
  }

  void onSttStatus(String s) {
    // Tanıyıcı kendiliğinden durursa (sessizlik vb.) sonucu göster.
    if ((s == 'done' || s == 'notListening') && phase == Phase.listening) {
      Future.delayed(const Duration(milliseconds: 400), finish);
    }
  }

  @override
  void dispose() {
    if (sttStatusHandler == onSttStatus) sttStatusHandler = null;
    tts.stop();
    stt.cancel();
    super.dispose();
  }

  // --- Akış ---------------------------------------------------------------

  Future<void> startStep() async {
    setState(() {
      phase = Phase.tower;
      heard = '';
    });
    await tts.speak(steps[step].tower);
    if (mounted && phase == Phase.tower) setState(() => phase = Phase.ready);
  }

  Future<void> onMicTap() async {
    switch (phase) {
      case Phase.tower:
        await tts.stop(); // kuleyi kes, hemen konuşmaya geç
        await startListening();
      case Phase.ready:
        await startListening();
      case Phase.listening:
        await stopListening();
      default:
        break;
    }
  }

  Future<void> startListening() async {
    final ok = await ensureStt();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Mikrofon / konuşma tanıma izni yok ya da desteklenmiyor.')));
      setState(() => phase = Phase.ready);
      return;
    }
    setState(() {
      phase = Phase.listening;
      heard = '';
    });
    await stt.listen(
      localeId: 'en_US',
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 6),
      onResult: (r) {
        if (!mounted) return;
        setState(() => heard = r.recognizedWords);
        if (r.finalResult) finish();
      },
    );
  }

  Future<void> stopListening() async {
    await stt.stop();
    await Future.delayed(const Duration(milliseconds: 350));
    finish();
  }

  void finish() {
    if (!mounted || phase != Phase.listening) return;
    stt.stop();
        if (heard.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Seni duyamadım, tekrar dene.')));
      setState(() => phase = Phase.ready);
      return;
    }
    expectedTokens = tokenize(steps[step].expected);
    final pool = tokenize(heard);
    matched = [];
    for (final t in expectedTokens) {
      final i = pool.indexOf(t);
      if (i >= 0) {
        pool.removeAt(i);
        matched.add(true);
      } else {
        matched.add(false);
      }
    }
    scores[step] = matched.where((m) => m).length / expectedTokens.length;
    setState(() => phase = Phase.result);
  }

  void retry() {
    scores[step] = null;
    setState(() {
      heard = '';
      phase = Phase.ready;
    });
  }

  void next() {
    if (step == steps.length - 1) {
      // Puanları ana sayfaya geri gönder; kayıt ve sonuç ekranı orada.
      Navigator.pop(context, scores.map((s) => s ?? 0.0).toList());
    } else {
      step++;
      startStep();
    }
  }

  // --- Arayüz -------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.scenario.title)),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: phase == Phase.idle ? idleView() : flightView(),
      ),
    );
  }

  Widget idleView() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.scenario.icon, size: 72),
            const SizedBox(height: 16),
            Text(widget.scenario.description, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('Çağrı adın: $callsign',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'Kuleyi dinle, mikrofon düğmesine basıp geri okumayı söyle.\n'
              'Bitirince düğmeye tekrar bas.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: startStep,
              icon: const Icon(Icons.play_arrow),
              label: const Text('Uçuşa başla'),
            ),
          ],
        ),
      );

  Widget flightView() {
    final s = steps[step];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Evre ${step + 1}/${steps.length}: ${s.phase}',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        LinearProgressIndicator(value: (step + 1) / steps.length),
        const SizedBox(height: 16),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.cell_tower),
                    title: const Text('KULE'),
                    subtitle: Text(s.tower,
                        style: const TextStyle(fontSize: 18, height: 1.4)),
                    trailing: IconButton(
                      icon: const Icon(Icons.replay),
                      tooltip: 'Tekrar dinle',
                      onPressed:
                          (phase == Phase.tower || phase == Phase.listening)
                              ? null
                              : () => tts.speak(s.tower),
                    ),
                  ),
                ),
                if (heard.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text('Senin söylediğin:'),
                  Text('"$heard"', style: const TextStyle(fontSize: 18)),
                ],
                if (phase == Phase.result) ...[
                  const SizedBox(height: 16),
                  const Text(
                      'Doğru geri okuma (yeşil = söyledin, kırmızı = eksik):'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (var i = 0; i < expectedTokens.length; i++)
                        Chip(
                          label: Text(expectedTokens[i]),
                          backgroundColor: matched[i]
                              ? Colors.green.shade800
                              : Colors.red.shade800,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Puan: ${percent(scores[step] ?? 0)}',
                      style: Theme.of(context).textTheme.titleLarge),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (phase == Phase.result)
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: retry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tekrar dene'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: next,
                  child: Text(step == steps.length - 1
                      ? 'Sonuçları gör'
                      : 'Sonraki evre'),
                ),
              ),
            ],
          )
        else
          micButton(),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget micButton() {
    final listening = phase == Phase.listening;
    final label = switch (phase) {
      Phase.tower => 'Kule konuşuyor... (atlamak için mikrofona bas)',
      Phase.ready => 'Konuşmak için mikrofona bas',
      Phase.listening => 'Dinliyorum... bitirince tekrar bas',
      _ => '',
    };
    return Column(
      children: [
        SizedBox(
          width: 88,
          height: 88,
          child: FilledButton(
            style: FilledButton.styleFrom(
              shape: const CircleBorder(),
              padding: EdgeInsets.zero,
              backgroundColor: listening ? Colors.redAccent : null,
            ),
            onPressed: onMicTap,
            child: Icon(listening ? Icons.stop : Icons.mic, size: 40),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, textAlign: TextAlign.center),
      ],
    );
  }
}

// ===========================================================================
// EKRAN 3: Sonuç
// ===========================================================================

class ResultScreen extends StatelessWidget {
  final Scenario scenario;
  final List<double> scores;
  const ResultScreen({super.key, required this.scenario, required this.scores});

  String feedback(double avg) {
    if (avg >= 0.9) return 'Mükemmel! Kule seninle gurur duyar.';
    if (avg >= 0.7) return 'İyi gidiyorsun, birkaç eksik var.';
    return 'Biraz daha pratik yapmalısın.';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final avg = scores.isEmpty
        ? 0.0
        : scores.reduce((a, b) => a + b) / scores.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Sonuç')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Icon(scenario.icon, size: 72),
          const SizedBox(height: 12),
          Text(scenario.title,
              style: text.headlineSmall, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text('Ortalama doğruluk: ${percent(avg)}',
              style: text.titleLarge, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(feedback(avg), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          for (var i = 0; i < scores.length; i++)
            ListTile(
              leading: Icon(
                scores[i] >= 0.8 ? Icons.check_circle : Icons.error_outline,
                color: scores[i] >= 0.8 ? Colors.green : Colors.orange,
              ),
              title: Text(scenario.steps[i].phase),
              trailing: Text(percent(scores[i]), style: text.titleMedium),
            ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Ana sayfa'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Tekrar uç'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ===========================================================================
// EKRAN 4: Geçmiş denemeler
// ===========================================================================

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Attempt>? attempts;

  @override
  void initState() {
    super.initState();
    AttemptStore.load().then((a) {
      if (mounted) setState(() => attempts = a.reversed.toList());
    });
  }

  Future<void> clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Geçmiş silinsin mi?'),
        content: const Text('Tüm denemeler ve en iyi puanlar silinecek.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sil')),
        ],
      ),
    );
    if (ok != true) return;
    await AttemptStore.clear();
    if (mounted) setState(() => attempts = []);
  }

  @override
  Widget build(BuildContext context) {
    final list = attempts;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Geçmiş denemeler'),
        actions: [
          if (list != null && list.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Geçmişi sil',
              onPressed: clearAll,
            ),
        ],
      ),
      body: list == null
          ? const Center(child: CircularProgressIndicator())
          : list.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Henüz deneme yok.\nBir senaryoyu tamamladığında burada görünür.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final a = list[i];
                    return ListTile(
                      leading: const Icon(Icons.flight),
                      title: Text(a.scenarioTitle),
                      subtitle: Text(formatDate(a.date)),
                      trailing: Text(percent(a.average),
                          style: Theme.of(context).textTheme.titleMedium),
                    );
                  },
                ),
    );
  }
}