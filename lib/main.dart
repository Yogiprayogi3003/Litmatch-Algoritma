import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';

void main() => runApp(const LitmatchApp());

class SymbolItem {
  final String id, name, emoji;
  const SymbolItem(this.id, this.name, this.emoji);
}
const multipliers = <String, int>{
  'icecream': 5, 'ring': 5, 'balloons': 5, 'boxing': 5,
  'bear': 10, 'princess': 15, 'camera': 25, 'crown': 45,
};
const symbols = <SymbolItem>[
  SymbolItem('princess','Putri','👸'), SymbolItem('boxing','Sarung tinju','🥊'),
  SymbolItem('balloons','Balon','🎈'), SymbolItem('ring','Pelampung','🛟'),
  SymbolItem('bear','Boneka beruang','🧸'), SymbolItem('camera','Kamera','📸'),
  SymbolItem('crown','Mahkota','👑'), SymbolItem('icecream','Es krim','🍦'),
];
class ResultEntry {
  final String id;
  final int time;
  final int? round;
  final String source;
  const ResultEntry(this.id, this.time, {this.round, this.source = 'manual'});

  Map<String, dynamic> toJson() => {
    'id': id, 'time': time, if (round != null) 'round': round, 'source': source,
  };

  static ResultEntry? fromJson(dynamic v) {
    if (v is! Map || !symbols.any((s) => s.id == v['id']) || v['time'] is! int) return null;
    return ResultEntry(v['id'] as String, v['time'] as int,
      round: v['round'] is int ? v['round'] as int : null,
      source: v['source'] == 'batuice' ? 'batuice' : 'manual');
  }
}

class _FrequencyChartPainter extends CustomPainter {
  final List<int> values;
  _FrequencyChartPainter(this.values);
  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty || size.isEmpty) return;
    const left=8.0, top=12.0, bottom=25.0;
    final maxValue=values.fold<int>(1,(a,b)=>a>b?a:b).toDouble();
    final chartHeight=size.height-top-bottom;
    final slot=(size.width-left*2)/values.length;
    final width=slot*.55;
    final paint=Paint()..shader=const LinearGradient(colors:[Color(0xffd28aff),Color(0xff7544d8)],begin:Alignment.topCenter,end:Alignment.bottomCenter).createShader(Rect.fromLTWH(0,top,size.width,chartHeight));
    final text=TextPainter(textDirection:TextDirection.ltr,textAlign:TextAlign.center);
    for(var i=0;i<values.length;i++){
      final h=chartHeight*values[i]/maxValue;
      final x=left+slot*i+(slot-width)/2;
      final y=top+chartHeight-h;
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x,y,width,h.clamp(2,chartHeight).toDouble()),const Radius.circular(5)),paint);
      text.text=TextSpan(text:values[i].toString(),style:const TextStyle(color:Colors.white70,fontSize:10));text.layout();
      text.paint(canvas,Offset(x+(width-text.width)/2,(y-14).clamp(0,size.height-14).toDouble()));
      text.text=TextSpan(text:symbols[i].emoji,style:const TextStyle(fontSize:15));text.layout();
      text.paint(canvas,Offset(x+(width-text.width)/2,size.height-20));
    }
  }
  @override
  bool shouldRepaint(covariant _FrequencyChartPainter oldDelegate)=>oldDelegate.values.toString()!=values.toString();
}

class _PageLoadingSkeleton extends StatefulWidget {
  const _PageLoadingSkeleton({super.key});
  @override
  State<_PageLoadingSkeleton> createState() => _PageLoadingSkeletonState();
}
class _PageLoadingSkeletonState extends State<_PageLoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1100),
  )..repeat();
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  Widget _block(double height, {double? width}) => Container(
    height: height, width: width,
    decoration: BoxDecoration(color: Colors.white.withOpacity(.10),
      borderRadius: BorderRadius.circular(13)),
  );
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) => ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (bounds) => LinearGradient(
        begin: Alignment(-1.5 + 3 * _controller.value, 0),
        end: Alignment(-.5 + 3 * _controller.value, 0),
        colors: const [Color(0xff302449), Color(0xff765a98), Color(0xff302449)],
        stops: const [0.25, 0.5, 0.75],
      ).createShader(bounds),
      child: child,
    ),
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        _block(22, width: 150), const SizedBox(height: 14),
        _block(142), const SizedBox(height: 14),
        Row(children: [Expanded(child: _block(76)), const SizedBox(width: 9),
          Expanded(child: _block(76)), const SizedBox(width: 9), Expanded(child: _block(76))]),
        const SizedBox(height: 18), _block(18, width: 190),
        const SizedBox(height: 10), _block(110), const SizedBox(height: 14),
        _block(18, width: 145), const SizedBox(height: 10), _block(150),
      ],
    ),
  );
}

class LitmatchApp extends StatelessWidget { const LitmatchApp({super.key});
  @override Widget build(BuildContext context)=>MaterialApp(title:'Mentor Litmatch',debugShowCheckedModeBanner:false,theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xffa45bff),brightness:Brightness.dark),useMaterial3:true,scaffoldBackgroundColor:const Color(0xff10091f),appBarTheme:const AppBarTheme(backgroundColor:Color(0xff170d2d),foregroundColor:Colors.white,elevation:0),cardTheme:CardThemeData(color:const Color(0xff21183f),elevation:0,shape:RoundedRectangleBorder(borderRadius:BorderRadius.all(Radius.circular(20)),side:BorderSide(color:Color(0x337c54c9)))),snackBarTheme:const SnackBarThemeData(behavior:SnackBarBehavior.floating)),home:const Dashboard());
}
class Dashboard extends StatefulWidget { const Dashboard({super.key}); @override State<Dashboard> createState()=>_DashboardState(); }
class _DashboardState extends State<Dashboard> {
  static const storageKey='litmatch-algoritma-v1';
  static const archiveStorageKey='litmatch-algoritma-archives-v1';
  static const activeDateStorageKey='litmatch-active-date-v1';
  static const predictionStorageKey='litmatch-predictions-v1';
  static const MethodChannel _floatingChannel = MethodChannel('id.yogidev.litmatch_algoritma/floating_bubble');

  Future<void> _enableFloatingBubble() async {
    try {
      final allowed = await _floatingChannel.invokeMethod<bool>('hasOverlayPermission') ?? false;
      if (!allowed) {
        final granted = await _floatingChannel.invokeMethod<bool>('requestOverlayPermission') ?? false;
        if (!granted) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Izin tampil di atas aplikasi lain belum diberikan.')));
          return;
        }
      }
      await _floatingChannel.invokeMethod<void>('startFloatingBubble');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Floating bubble aktif. Anda bisa membuka Litmatch.')));
    } on PlatformException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Gagal mengaktifkan floating bubble')));
    }
  }

  Future<void> _disableFloatingBubble() async {
    try {
      await _floatingChannel.invokeMethod<void>('stopFloatingBubble');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Floating bubble dihentikan.')));
    } on PlatformException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Gagal menghentikan floating bubble')));
    }
  }


  static const String _apiUrl = 'https://api.yogidev.web.id/batuice-api/v1/results?limit=1000';
  final HttpClient _httpClient = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  Timer? _syncTimer;
  Timer? _dayTimer;
  List<ResultEntry> history = [];
  Map<String, List<ResultEntry>> archives = {};
  List<Map<String, dynamic>> predictions = [];
  String activeDateKey = '';
  final Map<String, String> _apiIcons = {};
  bool loading = true;
  bool startupOnline = false;
  bool startupChecking = true;
  bool pageLoading = false;
  bool pageRefreshLoading = false;
  Timer? _pageLoadingTimer;
  bool syncing = false;
  int candidateCount = 3;
  String syncStatus = 'Menunggu sinkronisasi';
  DateTime? lastSync;
  int selectedTab = 0;
  int refreshSeconds = 5;
  int failedSyncs = 0;
  Duration? lastLatency;
  DateTime? selectedHistoryDate;
  bool compactMode = false;
  final TextEditingController historySearch = TextEditingController();

  SymbolItem item(String id) => symbols.firstWhere((s) => s.id == id);
  String iconFor(String id) => _apiIcons[id] ?? item(id).emoji;
  ResultEntry? get latestResult {
    if (history.isEmpty) return null;
    final sorted = [...history]..sort((a, b) => b.time.compareTo(a.time));
    return sorted.first;
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _dayTimer?.cancel();
    _pageLoadingTimer?.cancel();
    _httpClient.close(force: true);
    historySearch.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    candidateCount = p.getInt('candidate-count') ?? 3;
    refreshSeconds = p.getInt('refresh-seconds') ?? 5;
    compactMode = p.getBool('compact-mode') ?? false;
    final today = _dateKey(DateTime.now());
    activeDateKey = p.getString(activeDateStorageKey) ?? today;
    try {
      final archiveRaw = p.getString(archiveStorageKey);
      if (archiveRaw != null) {
        final decodedArchives = jsonDecode(archiveRaw);
        if (decodedArchives is Map) {
          archives = decodedArchives.map((key, value) => MapEntry(
            key.toString(),
            value is List ? value.map(ResultEntry.fromJson).whereType<ResultEntry>().toList() : <ResultEntry>[],
          ));
        }
      }
      final predictionRaw = p.getString(predictionStorageKey);
      if (predictionRaw != null) {
        final decodedPredictions = jsonDecode(predictionRaw);
        if (decodedPredictions is List) {
          predictions = decodedPredictions.whereType<Map>().map((v) => Map<String, dynamic>.from(v)).toList();
        }
      }
      final raw = p.getString(storageKey);
      if (raw != null) {
        final loaded = (jsonDecode(raw) as List).map(ResultEntry.fromJson).whereType<ResultEntry>()
            .where((e) => e.source == 'batuice' && e.round != null).toList();
        for (final entry in loaded) {
          final day = _dateKey(DateTime.fromMillisecondsSinceEpoch(entry.time).toLocal());
          if (day == today) {
            history.add(entry);
          } else {
            (archives[day] ??= []).add(entry);
          }
        }
      }
    } catch (_) {
      history = [];
    }
    activeDateKey = today;
    await _saveAll();
    history.sort((a, b) => (a.round ?? 0).compareTo(b.round ?? 0));
    _dayTimer = Timer.periodic(const Duration(minutes: 1), (_) => _checkDayRollover());
    if (mounted) setState(() => loading = false);
    if (!mounted) return;
    // Tahan splash selama proses koneksi, sinkronisasi, dan penyimpanan awal.
    // Durasi minimum memberi waktu agar data live selesai diproses sebelum dashboard dibuka.
    final startupStarted = DateTime.now();
    await _syncFromBatuice();
    if (!mounted) return;
    final startupSucceeded = !syncStatus.startsWith('Gagal');
    if (startupSucceeded) {
      // Pastikan riwayat, arsip, dan evaluasi prediksi tersimpan sebelum masuk dashboard.
      await _saveAll();
      final elapsed = DateTime.now().difference(startupStarted);
      const minimumSplash = Duration(seconds: 3);
      if (elapsed < minimumSplash) {
        await Future.delayed(minimumSplash - elapsed);
      }
    }
    if (!mounted) return;
    setState(() {
      startupOnline = startupSucceeded;
      startupChecking = false;
    });
    _syncTimer = Timer.periodic(Duration(seconds: refreshSeconds), (_) => _syncFromBatuice());
  }

  String? _symbolId(dynamic row) {
    final outcome = (row['outcome'] ?? '').toString().toLowerCase();
    const aliases = <String, String>{
      'tinju': 'boxing', 'boxing': 'boxing',
      'baloon': 'balloons', 'balloon': 'balloons', 'balloons': 'balloons',
      'pelampung': 'ring', 'ring': 'ring',
      'mahkota': 'crown', 'crown': 'crown',
      'ice': 'icecream', 'icecream': 'icecream',
      'princess': 'princess', 'putri': 'princess',
      'kamera': 'camera', 'camera': 'camera',
      'bear': 'bear', 'teddy': 'bear', 'boneka beruang': 'bear',
    };
    final mapped = aliases[outcome];
    if (mapped != null) return mapped;
    final symbol = (row['symbol'] ?? '').toString();
    for (final item in symbols) {
      if (item.emoji == symbol) return item.id;
    }
    return null;
  }

  Future<void> _syncFromBatuice() async {
    if (syncing || !mounted) return;
    syncing = true;
    final started = DateTime.now();
    try {
      final request = await _httpClient.getUrl(Uri.parse(_apiUrl)).timeout(const Duration(seconds: 15));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 15));
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}');
      }
      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map || decoded['results'] is! List) {
        throw const FormatException('Format respons API tidak sesuai');
      }
      final incoming = <ResultEntry>[];
      for (final row in decoded['results'] as List) {
        if (row is! Map || row['round'] is! int) continue;
        final id = _symbolId(row);
        final date = DateTime.tryParse((row['time_wib'] ?? '').toString());
        if (id == null || date == null) continue;
        final apiSymbol = (row['symbol'] ?? '').toString().trim();
        if (apiSymbol.isNotEmpty) _apiIcons[id] = apiSymbol;
        incoming.add(ResultEntry(id, date.millisecondsSinceEpoch,
          round: row['round'] as int, source: 'batuice'));
      }
      await _checkDayRollover();
      final archiveChanged = await _archiveByApiDay(incoming);
      final todayKey = _dateKey(DateTime.now());
      var predictionChanged = false;
      for (final entry in incoming) {
        final day = _dateKey(DateTime.fromMillisecondsSinceEpoch(entry.time).toLocal());
        if (day != todayKey) continue;
        for (final prediction in predictions) {
          if (prediction['date'] == day && prediction['round'] == entry.round && prediction['actual'] == null) {
            final selected = (prediction['candidates'] as List? ?? const []).map((v) => v.toString()).toSet();
            prediction['actual'] = entry.id;
            prediction['hit'] = selected.contains(entry.id);
            predictionChanged = true;
          }
        }
      }
      final today = _dateKey(DateTime.now());
      final todayIncoming = incoming.where((e) =>
        _dateKey(DateTime.fromMillisecondsSinceEpoch(e.time).toLocal()) == today).toList();
      final existingKeys = history.map((e) => '${_dateKey(DateTime.fromMillisecondsSinceEpoch(e.time).toLocal())}-${e.round}').toSet();
      final fresh = todayIncoming.where((e) =>
        !existingKeys.contains('${_dateKey(DateTime.fromMillisecondsSinceEpoch(e.time).toLocal())}-${e.round}')).toList();
      if (fresh.isNotEmpty) {
        history.addAll(fresh);
        history.sort((a, b) => (a.round ?? 0).compareTo(b.round ?? 0));
      }
      if (history.isNotEmpty) {
        final latestRound = history.map((e) => e.round ?? 0).fold<int>(0, (a, b) => a > b ? a : b);
        final hasPending = predictions.any((p) => p['date'] == todayKey && p['round'] == latestRound + 1 && p['actual'] == null);
        if (!hasPending) {
          final ranked = candidates;
          if (ranked.isNotEmpty) {
            predictions.add({'date': todayKey, 'round': latestRound + 1,
              'candidates': ranked.map((v) => (v['item'] as SymbolItem).id).toList(),
              'createdAt': DateTime.now().millisecondsSinceEpoch, 'actual': null, 'hit': null});
            predictionChanged = true;
          }
        }
      }
      if (fresh.isNotEmpty || archiveChanged || predictionChanged) await _saveAll();
      failedSyncs = 0;
      lastLatency = DateTime.now().difference(started);
      if (!mounted) return;
      final nextStatus = fresh.isEmpty
        ? 'Terhubung • tidak ada ronde baru'
        : '${fresh.length} hasil baru diterima';
      if (fresh.isNotEmpty || syncStatus != nextStatus) {
        setState(() {
          lastSync = DateTime.now();
          syncStatus = nextStatus;
        });
      }
    } catch (e) {
      failedSyncs++;
      lastLatency = DateTime.now().difference(started);
      final errorStatus = 'Gagal sinkronisasi: ${e is SocketException ? 'jaringan tidak tersedia' : e.toString()}';
      if (mounted && syncStatus != errorStatus) setState(() => syncStatus = errorStatus);
    } finally {
      syncing = false;
      if (mounted) setState(() {});
    }
  }

  Widget _syncCard() {
    final failed = syncStatus.startsWith('Gagal');
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xff21183f),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: failed ? Colors.orangeAccent.withOpacity(.45) : const Color(0xff7654d8).withOpacity(.4)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Icon(failed ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
              key: ValueKey(failed), color: failed ? Colors.orangeAccent : const Color(0xff65e5f0), size: 26),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('SINKRONISASI BATUICE', style: TextStyle(fontSize: 11, letterSpacing: 1, fontWeight: FontWeight.w800, color: Colors.white70)),
            const SizedBox(height: 3),
            AnimatedSwitcher(duration: const Duration(milliseconds: 180),
              child: Text(syncStatus, key: ValueKey(syncStatus), maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.white))),
            if (lastSync != null) Text('Update: ${lastSync!.toLocal().toString().substring(11, 19)}',
              style: const TextStyle(fontSize: 10, color: Colors.white54)),
          ])),
          IconButton(
            tooltip: syncing ? 'Sedang memperbarui' : 'Refresh sekarang',
            onPressed: syncing || pageRefreshLoading ? null : _refreshWithShimmer,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: syncing
                ? const SizedBox(key: ValueKey('busy'), width: 19, height: 19, child: CircularProgressIndicator(strokeWidth: 2.2))
                : const Icon(Icons.refresh_rounded, key: ValueKey('refresh')),
            ),
          ),
        ]),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: syncing
            ? const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(minHeight: 3, backgroundColor: Colors.white12,
                  valueColor: AlwaysStoppedAnimation(Color(0xffc18aff))),
              )
            : const SizedBox(height: 3),
        ),
      ]),
    );
  }
  String _dateKey(DateTime value) {
    final local = value.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
  }

  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(history.map((e) => e.toJson()).toList()));
    await prefs.setString(archiveStorageKey, jsonEncode(
      archives.map((day, entries) => MapEntry(day, entries.map((e) => e.toJson()).toList())),
    ));
    await prefs.setString(activeDateStorageKey, activeDateKey);
    await prefs.setString(predictionStorageKey, jsonEncode(predictions));
  }

  Future<void> save() => _saveAll();

  Future<void> _checkDayRollover() async {
    final today = _dateKey(DateTime.now());
    if (activeDateKey.isEmpty || activeDateKey == today) return;
    final oldDay = activeDateKey;
    if (history.isNotEmpty) {
      archives[oldDay] = [...(archives[oldDay] ?? []), ...history]
        .fold<Map<String, ResultEntry>>({}, (map, entry) {
          map['${_dateKey(DateTime.fromMillisecondsSinceEpoch(entry.time))}-${entry.round}'] = entry;
          return map;
        }).values.toList()
        ..sort((a, b) => (a.round ?? 0).compareTo(b.round ?? 0));
    }
    history = [];
    activeDateKey = today;
    await _saveAll();
    if (mounted) setState(() {});
  }

  Future<bool> _archiveByApiDay(List<ResultEntry> incoming) async {
    final today = _dateKey(DateTime.now());
    await _checkDayRollover();
    var changed = false;
    for (final entry in incoming) {
      final day = _dateKey(DateTime.fromMillisecondsSinceEpoch(entry.time).toLocal());
      if (day == today) continue;
      final bucket = archives[day] ??= [];
      if (!bucket.any((old) => old.round == entry.round &&
          _dateKey(DateTime.fromMillisecondsSinceEpoch(old.time).toLocal()) == day)) {
        bucket.add(entry);
        bucket.sort((a, b) => (a.round ?? 0).compareTo(b.round ?? 0));
        changed = true;
      }
    }
    return changed;
  }
  // Batasi evaluasi ke ronde yang benar-benar ada pada riwayat live hari aktif.
  // Ini juga menyaring prediksi lama yang keliru tersimpan dengan tanggal hari ini.
  Set<int> get _liveRoundNumbers => history
      .where((entry) => _dateKey(DateTime.fromMillisecondsSinceEpoch(entry.time).toLocal()) == activeDateKey)
      .map((entry) => entry.round)
      .whereType<int>()
      .toSet();
  int get _latestLiveRound => _liveRoundNumbers.fold<int>(0, (a, b) => a > b ? a : b);
  List<Map<String, dynamic>> get todayPredictions => predictions.where((p) {
    if (p['date'] != activeDateKey || p['round'] is! int) return false;
    final round = p['round'] as int;
    return _liveRoundNumbers.contains(round) || round == _latestLiveRound + 1;
  }).toList();
  List<Map<String, dynamic>> get evaluatedPredictions => todayPredictions.where((p) =>
      p['actual'] != null && p['hit'] is bool && _liveRoundNumbers.contains(p['round'])).toList();
  int get predictionHits => evaluatedPredictions.where((p) => p['hit'] == true).length;
  double get predictionAccuracy => evaluatedPredictions.isEmpty ? 0 : predictionHits / evaluatedPredictions.length;
  Map<String,int> get counts {final c={for(final s in symbols)s.id:0};for(final h in history){c[h.id]=(c[h.id]??0)+1;}return c;}
  // Ensemble v2: transition Bayesian + recency + interval regularity.
  // Frequency is deliberately capped at 8% so raw popularity cannot dominate.
  // Scores are relative ranking indices, never calibrated probabilities.
  List<Map<String,dynamic>> get candidates {
    if (history.isEmpty) return [];
    final ordered = [...history]..sort((a, b) => a.time.compareTo(b.time));
    final n = ordered.length;
    final totals = {for (final s in symbols) s.id: 0};
    final positions = <String, List<int>>{for (final s in symbols) s.id: []};
    for (var i = 0; i < n; i++) {
      final id = ordered[i].id;
      totals[id] = (totals[id] ?? 0) + 1;
      positions[id]!.add(i);
    }

    final recentStart = n > 40 ? n - 40 : 0;
    final transitionStart = n > 160 ? n - 160 : 0;
    final lastId = ordered.last.id;
    final raw = <String, Map<String, double>>{};

    for (final symbol in symbols) {
      final id = symbol.id;
      // Exponentially weighted recent evidence; decay is intentionally modest.
      var recencyMass = 0.0;
      var recencyTotal = 0.0;
      for (var i = recentStart; i < n; i++) {
        final weight = pow(.94, n - 1 - i);
        recencyTotal += weight;
        if (ordered[i].id == id) recencyMass += weight;
      }
      final recency = recencyTotal == 0 ? 0.0 : recencyMass / recencyTotal;

      // Bayesian transition posterior with a symmetric Dirichlet prior.
      // This avoids treating a tiny transition sample as a strong signal.
      var transitionSamples = 0;
      var transitionHits = 0;
      for (var i = transitionStart; i < n - 1; i++) {
        if (ordered[i].id == lastId) {
          transitionSamples++;
          if (ordered[i + 1].id == id) transitionHits++;
        }
      }
      const priorPerSymbol = 2.0;
      final transition = (transitionHits + priorPerSymbol) /
          (transitionSamples + priorPerSymbol * symbols.length);

      // Long-window Bayesian base rate, with weak influence in final ranking.
      final windowStart = n > 100 ? n - 100 : 0;
      final windowLength = n - windowStart;
      final windowHits = positions[id]!.where((i) => i >= windowStart).length;
      final frequency = (windowHits + 1.0) /
          (windowLength + symbols.length);

      // Inter-arrival regularity is treated as a weak descriptive feature,
      // not as a claim that an "overdue" symbol is due to appear.
      final hits = positions[id]!;
      var interval = 0.0;
      var stability = 0.0;
      if (hits.length >= 4) {
        final recentHits = hits.length > 8 ? hits.sublist(hits.length - 8) : hits;
        final gaps = <int>[];
        for (var i = 1; i < recentHits.length; i++) {
          gaps.add(recentHits[i] - recentHits[i - 1]);
        }
        final mean = gaps.reduce((a, b) => a + b) / gaps.length;
        final variance = gaps.map((g) => (g - mean) * (g - mean))
            .fold<double>(0, (sum, value) => sum + value) / gaps.length;
        final cv = mean <= 0 ? 1.0 : math.sqrt(variance) / mean;
        stability = (1 / (1 + cv)).clamp(0.0, 1.0).toDouble();
        final currentGap = n - 1 - hits.last;
        final relativeDeviation = mean <= 0 ? 1.0 : (currentGap - mean).abs() / mean;
        interval = (1 / (1 + relativeDeviation)).clamp(0.0, 1.0).toDouble();
        // Reliability increases gradually with the number of observed gaps.
        final reliability = ((gaps.length - 1) / 6).clamp(0.0, 1.0).toDouble();
        interval *= reliability;
        stability *= reliability;
      }

      raw[id] = {
        'recency': recency,
        'transition': transition,
        'frequency': frequency,
        'interval': interval,
        'stability': stability,
      };
    }

    double normalized(String feature, String id) {
      final values = raw.values.map((v) => v[feature] ?? 0.0).toList();
      final total = values.fold<double>(0, (a, b) => a + b);
      if (total <= 0) return 1 / symbols.length;
      return (raw[id]![feature] ?? 0.0) / total;
    }

    final out = symbols.map((symbol) {
      final id = symbol.id;
      final recencyScore = normalized('recency', id);
      final transitionScore = normalized('transition', id);
      final frequencyScore = normalized('frequency', id);
      final intervalScore = raw[id]!['interval']!;
      final stabilityScore = raw[id]!['stability']!;

      // Frequency contributes only 8%; no tie-break on historical count.
      final score = .30 * transitionScore +
          .28 * recencyScore +
          .14 * intervalScore +
          .10 * stabilityScore +
          .08 * frequencyScore +
          .10 / symbols.length;

      return {
        'item': symbol,
        'score': score,
        'count': totals[id] ?? 0,
        'pattern': intervalScore,
        'recency': recencyScore,
        'transition': transitionScore,
        'frequency': frequencyScore,
        'stability': stabilityScore,
      };
    }).toList();

    out.sort((a, b) =>
        (b['score'] as double).compareTo(a['score'] as double));
    return out.take(candidateCount).toList();
  }
  double pow(double a,int b){var x=1.0;for(var i=0;i<b;i++)x*=a;return x;}
  Future<void> _setCandidateCount(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('candidate-count', value);
    if (mounted) setState(() => candidateCount = value);
  }
  void _showFloatingMenu() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xff211b3d),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 8, bottom: 8),
                child: Text('Menu Litmatch Algoritma',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                leading: const Icon(Icons.refresh),
                title: const Text('Sinkronkan data Batuice sekarang'),
                onTap: () { Navigator.pop(sheetContext); _syncFromBatuice(); },
              ),
            ],
          ),
        ),
      ),
    );
  }
  Future<void> _retryStartupConnection() async {
    if (startupChecking || !mounted) return;
    setState(() => startupChecking = true);
    final started = DateTime.now();
    await _syncFromBatuice();
    if (!mounted) return;
    final succeeded = !syncStatus.startsWith('Gagal');
    if (succeeded) {
      await _saveAll();
      final elapsed = DateTime.now().difference(started);
      const minimumSplash = Duration(seconds: 3);
      if (elapsed < minimumSplash) {
        await Future.delayed(minimumSplash - elapsed);
      }
    }
    if (!mounted) return;
    setState(() {
      startupOnline = succeeded;
      startupChecking = false;
    });
  }

  Widget _startupSplash() => Scaffold(
    backgroundColor: const Color(0xff10051f),
    body: Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: [Color(0xff35105f), Color(0xff120824), Color(0xff080d24)],
        ),
      ),
      child: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 174, height: 174,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(colors: [Color(0xffa94dff), Color(0xff42117c), Color(0xff1b0a35)]),
              border: Border.all(color: const Color(0xffd79aff), width: 3),
              boxShadow: const [BoxShadow(color: Color(0x997d27ff), blurRadius: 38, spreadRadius: 5)],
            ),
            child: const Center(child: Stack(alignment: Alignment.center, children: [
              Icon(Icons.auto_awesome_rounded, size: 112, color: Color(0xffffd36a)),
              Positioned(bottom: 25, child: Icon(Icons.chat_bubble_rounded, size: 52, color: Colors.white)),
              Positioned(top: 12, child: Icon(Icons.workspace_premium_rounded, size: 39, color: Color(0xffffdf75))),
            ])),
          ),
          const SizedBox(height: 27),
          const Text('MENTOR LITMATCH', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 1.2, color: Colors.white)),
          const SizedBox(height: 8),
          const Text('ALGORITMA • ANALISIS BATUICE', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, letterSpacing: 2, color: Color(0xffe3c6ff), fontWeight: FontWeight.w700)),
          const SizedBox(height: 30),
          Container(
            width: double.infinity, padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(color: const Color(0xaa24113e), borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0x667e4bb4))),
            child: Column(children: [
              Icon(startupOnline ? Icons.cloud_done_rounded : Icons.cloud_sync_rounded,
                color: const Color(0xff69e7f0), size: 30),
              const SizedBox(height: 10),
              Text(startupChecking ? 'Menghubungkan ke Batuice…'
                : startupOnline ? 'Koneksi berhasil • Memulai aplikasi'
                : 'Koneksi internet / API Batuice tidak tersedia',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
              const SizedBox(height: 7),
              Text(startupChecking
                ? 'Memeriksa koneksi, mengambil data live, lalu menyimpan riwayat dan arsip.'
                : startupOnline ? 'Data live siap digunakan.'
                : 'Mentor Litmatch memerlukan koneksi internet untuk memuat data live.',
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60, fontSize: 11)),
              if (startupChecking) ...[
                const SizedBox(height: 17),
                const LinearProgressIndicator(minHeight: 4,
                  backgroundColor: Colors.white12,
                  valueColor: AlwaysStoppedAnimation(Color(0xffd18aff))),
              ],
              if (!startupChecking && !startupOnline) ...[
                const SizedBox(height: 16),
                SizedBox(width: double.infinity, child: FilledButton.icon(
                  onPressed: _retryStartupConnection,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Coba sambungkan kembali'),
                  style: FilledButton.styleFrom(backgroundColor: const Color(0xff8d43d8), foregroundColor: Colors.white),
                )),
              ],
            ]),
          ),
          const SizedBox(height: 24),
          const Text('LIVE DATA • SMART ANALYTICS • REAL-TIME SYNC',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 9, letterSpacing: 1.1, color: Colors.white38)),
        ]),
      ))),
    ),
  );

  Future<void> _refreshWithShimmer() async {
    if (pageRefreshLoading || syncing || !mounted) return;
    setState(() => pageRefreshLoading = true);
    try {
      await _syncFromBatuice();
      await Future.delayed(const Duration(milliseconds: 450));
    } finally {
      if (mounted) setState(() => pageRefreshLoading = false);
    }
  }

  void _selectPage(int index) {
    if (index == selectedTab || loading) return;
    _pageLoadingTimer?.cancel();
    // Keep the shimmer visible for a perceptible transition on every tab change.
    setState(() {
      selectedTab = index;
      pageLoading = true;
    });
    _pageLoadingTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      setState(() => pageLoading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = counts;
    final p = candidates;
    final pages = [_dashboardPage(c, p), _analysisPage(c), _historyPage(), _settingsPage()];
    return Scaffold(
      appBar: loading || !startupOnline ? null : AppBar(title: const Text('✨ Mentor Litmatch', style: TextStyle(fontWeight: FontWeight.w900)),
        actions: [
          IconButton(tooltip: 'Aktifkan floating bubble', onPressed: _enableFloatingBubble, icon: const Icon(Icons.bubble_chart_rounded)),
          IconButton(tooltip: 'Hentikan floating bubble', onPressed: _disableFloatingBubble, icon: const Icon(Icons.stop_circle_outlined)),
        ]),
      body: loading
        ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            CircularProgressIndicator(color: Color(0xffc18aff)), SizedBox(height: 14), Text('Menyiapkan Mentor Litmatch…')]))
        : !startupOnline
            ? _startupSplash()
            : AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: pageLoading
                ? const _PageLoadingSkeleton(key: ValueKey('page-skeleton'))
                : KeyedSubtree(key: ValueKey('page-$selectedTab'), child: pages[selectedTab]),
          ),
      bottomNavigationBar: loading || !startupOnline ? null : NavigationBar(
        height: 68, backgroundColor: const Color(0xff1a1230),
        selectedIndex: selectedTab, onDestinationSelected: _selectPage,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights_rounded), label: 'Analisis'),
          NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history_rounded), label: 'Riwayat'),
          NavigationDestination(icon: Icon(Icons.tune_rounded), selectedIcon: Icon(Icons.settings_rounded), label: 'Setelan'),
        ]),
    );
  }

  Widget _shell(List<Widget> children) => Container(
    decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xff1d1037), Color(0xff10091f), Color(0xff0c1026)])),
    child: RefreshIndicator(
      color: const Color(0xffc18aff),
      onRefresh: _refreshWithShimmer,
      child: pageRefreshLoading
          ? const _PageLoadingSkeleton()
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: children,
            ),
    ));

  Widget _dashboardPage(Map<String,int> c, List<Map<String,dynamic>> p) => _shell([
    Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xff7135bd), Color(0xff35206e), Color(0xff17244b)]),
      borderRadius: BorderRadius.circular(23)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('DASHBOARD ANALISIS', style: TextStyle(fontSize: 10, letterSpacing: 1.4, color: Color(0xffe6d4ff))),
        const SizedBox(height: 5), const Text('Pantau hasil terbaru', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
        const SizedBox(height: 16),
        if (latestResult == null) const Text('Menunggu hasil ronde dari API Batuice…')
        else Row(children: [
          Text(iconFor(latestResult!.id), style: const TextStyle(fontSize: 42)), const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(item(latestResult!.id).name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text('RONDE #' + (latestResult!.round?.toString() ?? '—')),
            Text(DateTime.fromMillisecondsSinceEpoch(latestResult!.time).toLocal().toString().substring(0,19), style: const TextStyle(fontSize: 10)),
          ])),
        ]),
        const SizedBox(height: 16), Row(children: [
          _stat('TOTAL RONDE', history.length.toString()),
          _stat('SIMBOL AKTIF', c.values.where((v)=>v>0).length.toString() + '/8'),
          _stat('RONDE TERAKHIR', latestResult?.round?.toString() ?? '—'),
        ]),
      ])),
    // Status sinkronisasi dan monitor API tetap tersedia untuk diagnostik,
    // tetapi disembunyikan dari dashboard agar area utama lebih ringkas.
    const SizedBox(height: 17), _sectionHeading('Kandidat analisis', 'Peringkat multi-periode • indeks, bukan probabilitas', Icons.auto_awesome_rounded),
    _candidatePanel(p),
    const SizedBox(height: 16), _sectionHeading('Frekuensi simbol', 'Rekap kemunculan hari ini', Icons.bar_chart_rounded),
    _frequencyGrid(c),
  ]);

  Widget _candidatePanel(List<Map<String,dynamic>> p) => Card(child: Padding(padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Expanded(child: Text('Jumlah kandidat', style: TextStyle(fontWeight: FontWeight.w700))),
        DropdownButton<int>(value: candidateCount, items: const [3,4,5].map((v)=>DropdownMenuItem(value:v,child:Text('$v kandidat'))).toList(),
          onChanged:(v){if(v!=null)_setCandidateCount(v);}),
      ]),
      if(p.isEmpty) const Text('Menunggu data ronde dari API Batuice.')
      else ...p.asMap().entries.map((e) {
        final itemData=e.value['item'] as SymbolItem; final score=e.value['score'] as double;
        return Padding(padding: const EdgeInsets.only(top:8), child: Row(children: [
          CircleAvatar(radius:15,child:Text((e.key+1).toString())), const SizedBox(width:8),
          Text(itemData.emoji,style:const TextStyle(fontSize:23)), const SizedBox(width:8),
          Expanded(child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text(itemData.name,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
            const SizedBox(height:5), ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:score,minHeight:4)),
            const SizedBox(height:4), Text('Frekuensi ${((e.value["frequency"] as double)*100).toStringAsFixed(0)}%  •  Transisi ${((e.value["transition"] as double)*100).toStringAsFixed(0)}%  •  Konsistensi ${((e.value["stability"] as double)*100).toStringAsFixed(0)}%', style: const TextStyle(fontSize:9,color:Colors.white54)),
          ])),
          const SizedBox(width:8), Text((score*100).toStringAsFixed(1),style:const TextStyle(color:Color(0xffffd36a),fontWeight:FontWeight.bold)),
        ]));
      }),
      const SizedBox(height:8), const Text('Skor historis tidak menjamin hasil ronde berikutnya.',style:TextStyle(fontSize:10,color:Colors.white54)),
    ])));

  Widget _frequencyGrid(Map<String,int> c) => Card(child: Padding(padding:const EdgeInsets.all(12),
    child:GridView.count(crossAxisCount:4,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),children:symbols.map((s)=>Column(mainAxisSize:MainAxisSize.min,children:[
      Text(iconFor(s.id),style:const TextStyle(fontSize:25)),Text((c[s.id]??0).toString(),style:const TextStyle(fontWeight:FontWeight.w900)),
      Text(s.name,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:9,color:Colors.white60)),
    ])).toList())));

  Widget _weeklySummaryCard() {
    final cutoff = DateTime.now().subtract(const Duration(days: 6));
    final allEntries = <ResultEntry>[
      ...history,
      ...archives.values.expand((entries) => entries),
    ].where((entry) =>
      !DateTime.fromMillisecondsSinceEpoch(entry.time).isBefore(
        DateTime(cutoff.year, cutoff.month, cutoff.day),
      )).toList();
    final weeklyCounts = {for (final symbol in symbols) symbol.id: 0};
    for (final entry in allEntries) {
      weeklyCounts[entry.id] = (weeklyCounts[entry.id] ?? 0) + 1;
    }
    final ranked = [...symbols]
      ..sort((a, b) => (weeklyCounts[b.id] ?? 0).compareTo(weeklyCounts[a.id] ?? 0));
    final top = allEntries.isEmpty ? null : ranked.first;
    final active = weeklyCounts.values.where((value) => value > 0).length;
    return Card(child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.date_range_rounded, color: Color(0xff65e5f0)),
          const SizedBox(width: 8),
          const Expanded(child: Text('Ringkasan 7 hari', style: TextStyle(fontWeight: FontWeight.w900))),
          Text('${allEntries.length} ronde', style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _stat('SIMBOL AKTIF', '$active/8'),
          _stat('TERBANYAK', top?.emoji ?? '—'),
          _stat('TOTAL DATA', allEntries.length.toString()),
        ]),
        const SizedBox(height: 8),
        Text(
          top == null
            ? 'Belum ada data pada rentang 7 hari terakhir.'
            : 'Simbol terbanyak: ${top.name} (${weeklyCounts[top.id]} kali). Ringkasan dihitung dari riwayat aktif dan arsip.',
          style: const TextStyle(fontSize: 10, color: Colors.white60),
        ),
      ]),
    ));
  }

  Widget _analysisPage(Map<String,int> c) {
    final ranked=[...symbols]..sort((a,b)=>(c[b.id]??0).compareTo(c[a.id]??0));
    final maxValue=c.values.fold<int>(1,(a,b)=>a>b?a:b);
    return _shell([
      _sectionHeading('Grafik analisis','Distribusi hasil hari ini',Icons.insights_rounded),
      Container(height:230,padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xff21183f),borderRadius:BorderRadius.circular(20)),
        child:CustomPaint(painter:_FrequencyChartPainter(symbols.map((s)=>c[s.id]??0).toList()))),
      const SizedBox(height:15),_sectionHeading('Peringkat frekuensi','Paling sering muncul hari ini',Icons.leaderboard_rounded),
      ...ranked.map((s)=>Padding(padding:const EdgeInsets.only(bottom:10),child:Row(children:[
        SizedBox(width:30,child:Text(s.emoji,style:const TextStyle(fontSize:22))),
        SizedBox(width:95,child:Text(s.name,style:const TextStyle(fontSize:11))),
        Expanded(child:ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:(c[s.id]??0)/maxValue,minHeight:7))),
        const SizedBox(width:8),Text((c[s.id]??0).toString(),style:const TextStyle(fontWeight:FontWeight.w800)),
      ]))),
      const SizedBox(height:8),Text('Total ronde: '+history.length.toString()+' • Arsip: '+archives.length.toString()+' hari',style:const TextStyle(color:Colors.white60,fontSize:11)),
      const SizedBox(height:14), _predictionPerformanceCard(),
      const SizedBox(height: 12),
      _weeklySummaryCard(),
      const Text('Grafik menunjukkan frekuensi historis, bukan peluang prediksi. Hasil sebelumnya tidak menjamin hasil berikutnya.',style:TextStyle(color:Colors.white54,fontSize:10)),
    ]);
  }

  Widget _predictionPerformanceCard() {
    final checked = evaluatedPredictions;
    final pending = todayPredictions.where((p) => p['actual'] == null).toList();
    final recent = [...checked]..sort((a, b) => (b['round'] as int).compareTo(a['round'] as int));
    return Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Icon(Icons.track_changes_rounded, color: Color(0xff65e5f0)), const SizedBox(width: 8), const Expanded(child: Text('Evaluasi prediksi aktual', style: TextStyle(fontWeight: FontWeight.w900))), Text('${(predictionAccuracy * 100).toStringAsFixed(1)}%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xffffd36a)))]),
      const SizedBox(height: 8),
      Text('${predictionHits} tepat dari ${checked.length} ronde yang sudah dievaluasi • ${pending.length} prediksi menunggu hasil', style: const TextStyle(fontSize: 11, color: Colors.white70)),
      const SizedBox(height: 9),
      ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: checked.isEmpty ? 0 : predictionAccuracy, minHeight: 7, backgroundColor: Colors.white12, valueColor: const AlwaysStoppedAnimation(Color(0xff65e5f0)))),
      const SizedBox(height: 10),
      if (recent.isEmpty) const Text('Belum ada prediksi yang bisa dievaluasi. Data evaluasi mulai terkumpul setelah ronde berikutnya.', style: TextStyle(fontSize: 11, color: Colors.white54))
      else ...recent.take(5).map((p) { final actual = item(p['actual'] as String); final ids = (p['candidates'] as List? ?? const []).map((v) => v.toString()).toList(); return Padding(padding: const EdgeInsets.only(top: 6), child: Row(children: [Icon(p['hit'] == true ? Icons.check_circle : Icons.cancel, size: 16, color: p['hit'] == true ? const Color(0xff65e5f0) : Colors.orangeAccent), const SizedBox(width: 7), Expanded(child: Text('Ronde #${p['round']} • ${ids.map((id) => item(id).emoji).join(' ')}', style: const TextStyle(fontSize: 11))), Text('Aktual ${actual.emoji}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700))])); }),
      const SizedBox(height: 8), const Text('Evaluasi ini mencatat apakah hasil aktual masuk dalam daftar kandidat. Bukan ukuran peluang menang atau jaminan prediksi.', style: TextStyle(fontSize: 10, color: Colors.white54)),
    ])));
  }

  Widget _historyPage() {
    final q=historySearch.text.trim().toLowerCase();
    final filtered=history.reversed.take(300).where((e)=>q.isEmpty||item(e.id).name.toLowerCase().contains(q)||(e.round?.toString().contains(q)??false)).toList();
    final days=archives.keys.toList()..sort((a,b)=>b.compareTo(a));
    return _shell([
      _sectionHeading('Smart History','Cari hasil berdasarkan simbol atau ronde',Icons.manage_search_rounded),
      TextField(controller:historySearch,onChanged:(_)=>setState((){}),decoration:InputDecoration(
        hintText:'Cari simbol atau nomor ronde…',prefixIcon:const Icon(Icons.search_rounded),
        suffixIcon:q.isEmpty?null:IconButton(icon:const Icon(Icons.close),onPressed:(){historySearch.clear();setState((){});}),
        filled:true,fillColor:const Color(0xff21183f),border:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:BorderSide.none))),
      const SizedBox(height:12),Text('Hari ini • '+activeDateKey+' • '+filtered.length.toString()+' hasil',style:const TextStyle(fontWeight:FontWeight.w800)),
      if(filtered.isEmpty) const Padding(padding:EdgeInsets.all(20),child:Text('Tidak ada hasil yang cocok.'))
      else ...filtered.map((e)=>_historyTile(e)),
      const SizedBox(height:14), _sectionHeading('Kalender statistik','Pilih tanggal untuk melihat arsip',Icons.calendar_month_rounded),
      Card(child: ListTile(leading:const Icon(Icons.event_available_rounded),title:Text(selectedHistoryDate == null ? 'Pilih tanggal' : _dateKey(selectedHistoryDate!)),subtitle:const Text('Lihat hasil pada tanggal tertentu'),trailing:const Icon(Icons.chevron_right_rounded),onTap:_pickHistoryDate)),
      if(selectedHistoryDate != null) ..._entriesForDate(selectedHistoryDate!).map((e)=>_historyTile(e)),
      if(days.isNotEmpty) ...[
        const SizedBox(height:14),_sectionHeading('Arsip tanggal',days.length.toString()+' hari tersimpan',Icons.calendar_month_rounded),
        ...days.map((day)=>Card(child:ListTile(leading:const Icon(Icons.calendar_today_rounded),title:Text(day),
          subtitle:Text((archives[day]?.length??0).toString()+' ronde tersimpan'),trailing:const Icon(Icons.chevron_right_rounded),onTap:()=>_showArchive(day)))),
      ],
    ]);
  }


  Widget _connectionMonitor() => Card(child: Padding(padding:const EdgeInsets.all(12),child:Row(children:[
    Icon(syncStatus.startsWith('Gagal')?Icons.wifi_off_rounded:Icons.wifi_rounded,color:syncStatus.startsWith('Gagal')?Colors.orangeAccent:const Color(0xff65e5f0)),
    const SizedBox(width:9),
    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(syncStatus.startsWith('Gagal')?'API tidak tersedia':'API Batuice '+(lastSync==null?'memeriksa':'online'),style:const TextStyle(fontWeight:FontWeight.w800,fontSize:12)),
      Text('Refresh '+refreshSeconds.toString()+'s • Gagal berturut-turut: '+failedSyncs.toString()+' • Latensi: '+(lastLatency?.inMilliseconds??0).toString()+' ms',style:const TextStyle(fontSize:10,color:Colors.white60)),
    ])),
    IconButton(tooltip:'Coba lagi',onPressed:syncing||pageRefreshLoading?null:_refreshWithShimmer,icon:const Icon(Icons.refresh_rounded)),
  ])));

  Future<void> _pickHistoryDate() async {
    final chosen=await showDatePicker(context:context,initialDate:selectedHistoryDate??DateTime.now(),firstDate:DateTime(2020),lastDate:DateTime.now().add(const Duration(days:1)));
    if(chosen!=null&&mounted)setState(()=>selectedHistoryDate=chosen);
  }

  List<ResultEntry> _entriesForDate(DateTime date) {
    final key=_dateKey(date);
    final source=key==activeDateKey?history:(archives[key]??<ResultEntry>[]);
    return [...source]..sort((a,b)=>(b.round??0).compareTo(a.round??0));
  }

  Widget _settingsPage() => _shell([
    _sectionHeading('Pengaturan','Atur pengalaman Mentor Litmatch',Icons.tune_rounded),
    Card(child:Column(children:[
      ListTile(leading:const Icon(Icons.speed_rounded),title:const Text('Interval sinkronisasi'),subtitle:Text('Setiap '+refreshSeconds.toString()+' detik'),trailing:DropdownButton<int>(value:refreshSeconds,items:const [5,10,15,30,60].map((v)=>DropdownMenuItem(value:v,child:Text(v.toString()+'s'))).toList(),onChanged:(v)async{if(v==null)return;final prefs=await SharedPreferences.getInstance();await prefs.setInt('refresh-seconds',v);_syncTimer?.cancel();if(mounted)setState(()=>refreshSeconds=v);_syncTimer=Timer.periodic(Duration(seconds:v),(_)=>_syncFromBatuice());})),
      SwitchListTile(secondary:const Icon(Icons.density_small_rounded),title:const Text('Tampilan ringkas'),subtitle:const Text('Kurangi kepadatan visual'),value:compactMode,onChanged:(v)async{final prefs=await SharedPreferences.getInstance();await prefs.setBool('compact-mode',v);if(mounted)setState(()=>compactMode=v);}),
      ListTile(leading:const Icon(Icons.format_list_numbered_rounded),title:const Text('Jumlah kandidat'),subtitle:Text(candidateCount.toString()+' kandidat'),trailing:DropdownButton<int>(value:candidateCount,items:const [3,4,5].map((v)=>DropdownMenuItem(value:v,child:Text(v.toString()))).toList(),onChanged:(v){if(v!=null)_setCandidateCount(v);})),
    ])),
    const SizedBox(height:14),_sectionHeading('Backup & ekspor','Simpan atau pindahkan data riwayat',Icons.backup_rounded),
    Card(child:Column(children:[
      ListTile(leading:const Icon(Icons.ios_share_rounded),title:const Text('Ekspor backup JSON'),subtitle:const Text('Riwayat aktif dan seluruh arsip'),onTap:_exportBackup),
      ListTile(leading:const Icon(Icons.table_view_rounded),title:const Text('Ekspor riwayat CSV'),subtitle:const Text('Untuk Excel atau spreadsheet'),onTap:_exportCsv),
      ListTile(leading:const Icon(Icons.restore_rounded),title:const Text('Pulihkan backup JSON'),subtitle:const Text('Impor file backup Mentor Litmatch'),onTap:_restoreBackup),
    ])),
    const Padding(padding:EdgeInsets.all(12),child:Text('Simpan salinan backup di tempat aman.',style:TextStyle(fontSize:10,color:Colors.white54))),
  ]);

  Future<void> _shareTextFile(String name,String contents,String mime) async {
    final file=File(Directory.systemTemp.path+'/'+name);
    await file.writeAsString(contents,flush:true);
    await Share.shareXFiles([XFile(file.path,mimeType:mime)],text:'Mentor Litmatch • '+name);
  }

  Future<void> _exportBackup() async {
    final payload={'format':'mentor-litmatch-backup-v1','exported_at':DateTime.now().toIso8601String(),
      'history':history.map((e)=>e.toJson()).toList(),
      'archives':archives.map((k,v)=>MapEntry(k,v.map((e)=>e.toJson()).toList())),
      'predictions':predictions};
    await _shareTextFile('mentor_litmatch_backup.json',const JsonEncoder.withIndent('  ').convert(payload),'application/json');
  }

  Future<void> _exportCsv() async {
    final all=[...history,...archives.values.expand((v)=>v)];
    final rows=['date,round,symbol_id,symbol_name,time_local'];
    for(final e in all){
      final date=DateTime.fromMillisecondsSinceEpoch(e.time).toLocal();
      final name=item(e.id).name.replaceAll('"','""');
      rows.add(_dateKey(date)+','+(e.round?.toString()??'')+','+e.id+',"'+name+'","'+date.toIso8601String()+'"');
    }
    await _shareTextFile('mentor_litmatch_history.csv',rows.join('\n'),'text/csv');
  }

  Future<void> _restoreBackup() async {
    final picked=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['json'],withData:true);
    if(picked==null||picked.files.single.bytes==null)return;
    try {
      final decoded=jsonDecode(utf8.decode(picked.files.single.bytes!));
      if(decoded is! Map||decoded['format']!='mentor-litmatch-backup-v1'||decoded['history'] is! List||decoded['archives'] is! Map)throw const FormatException('Format backup tidak dikenal');
      final restoredHistory=(decoded['history'] as List).map(ResultEntry.fromJson).whereType<ResultEntry>().where((e)=>e.source=='batuice'&&e.round!=null).toList();
      final restoredPredictions = decoded['predictions'] is List
        ? (decoded['predictions'] as List).whereType<Map>().map((v) => Map<String, dynamic>.from(v)).toList()
        : <Map<String, dynamic>>[];
      final restoredArchives=<String,List<ResultEntry>>{};
      for(final entry in (decoded['archives'] as Map).entries){
        if(entry.value is List)restoredArchives[entry.key.toString()]=(entry.value as List).map(ResultEntry.fromJson).whereType<ResultEntry>().toList();
      }
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Pulihkan backup?'),content:const Text('Data aktif dan arsip saat ini akan diganti oleh isi backup.'),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Pulihkan'))]));
      if(ok!=true)return;
      setState((){history=restoredHistory;archives=restoredArchives;predictions=restoredPredictions;});
      await _saveAll();
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Backup berhasil dipulihkan.')));
    }catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Backup tidak valid: '+e.toString())));}
  }

  Widget _historyTile(ResultEntry e)=>Card(margin:EdgeInsets.only(bottom:compactMode?3:6),child:ListTile(dense:compactMode,
    leading:Text(iconFor(e.id),style:const TextStyle(fontSize:23)),
    title:Text(item(e.id).name+' • Ronde #'+(e.round?.toString()??'—'),style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
    subtitle:Text(DateTime.fromMillisecondsSinceEpoch(e.time).toLocal().toString().substring(0,19),style:const TextStyle(fontSize:10)),
    trailing:const Icon(Icons.cloud_done_rounded,size:17,color:Color(0xff65e5f0))));

  void _showArchive(String day) {
    final entries=[...(archives[day]??[]) ]..sort((a,b)=>(b.round??0).compareTo(a.round??0));
    showModalBottomSheet<void>(context:context,isScrollControlled:true,showDragHandle:true,backgroundColor:const Color(0xff21183f),
      builder:(ctx)=>SafeArea(child:SizedBox(height:MediaQuery.of(ctx).size.height*.72,child:Column(children:[
        Padding(padding:const EdgeInsets.all(16),child:Text('Arsip '+day,style:const TextStyle(fontSize:17,fontWeight:FontWeight.w800))),
        Expanded(child:ListView.builder(itemCount:entries.length,itemBuilder:(_,i)=>_historyTile(entries[i]))),
      ]))));
  }

  Widget _sectionHeading(String title,String subtitle,IconData icon)=>Padding(padding:const EdgeInsets.only(bottom:9),child:Row(children:[
    Icon(icon,color:const Color(0xffd09aff),size:19),const SizedBox(width:8),
    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w900)),
      Text(subtitle,style:const TextStyle(fontSize:10,color:Colors.white54)),
    ])),
  ]));
  Widget _stat(String label,String value)=>Expanded(child:Container(margin:const EdgeInsets.only(right:6),padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:const Color(0xff211b50),borderRadius:BorderRadius.circular(12)),child:Column(children:[Text(value,style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:Color(0xff65e5f0))),Text(label,style:const TextStyle(fontSize:11,color:Colors.white60))])));
}
