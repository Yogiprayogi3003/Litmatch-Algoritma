import 'dart:async';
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
class LitmatchApp extends StatelessWidget { const LitmatchApp({super.key});
  @override Widget build(BuildContext context)=>MaterialApp(title:'Litmatch Algoritma',debugShowCheckedModeBanner:false,theme:ThemeData(colorScheme:ColorScheme.fromSeed(seedColor:const Color(0xff8665ff),brightness:Brightness.dark),useMaterial3:true,scaffoldBackgroundColor:const Color(0xff100d2b)),home:const Dashboard());
}
class Dashboard extends StatefulWidget { const Dashboard({super.key}); @override State<Dashboard> createState()=>_DashboardState(); }
class _DashboardState extends State<Dashboard> {
  static const storageKey='litmatch-algoritma-v1';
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


  static const String _apiUrl = 'https://yogidev.web.id/batuice-api/v1/results?limit=1000';
  static const Duration _syncInterval = Duration(seconds: 10);
  final HttpClient _httpClient = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  Timer? _syncTimer;
  List<ResultEntry> history = [];
  String selected = symbols.first.id;
  bool loading = true;
  bool syncing = false;
  String syncStatus = 'Menunggu sinkronisasi';
  DateTime? lastSync;

  SymbolItem item(String id) => symbols.firstWhere((s) => s.id == id);

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    _httpClient.close(force: true);
    super.dispose();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(storageKey);
    if (raw != null) {
      try {
        history = (jsonDecode(raw) as List).map(ResultEntry.fromJson).whereType<ResultEntry>().toList();
      } catch (_) {
        history = [];
      }
    }
    history.sort((a, b) => a.time.compareTo(b.time));
    if (mounted) setState(() => loading = false);
    if (!mounted) return;
    _syncFromBatuice();
    _syncTimer = Timer.periodic(_syncInterval, (_) => _syncFromBatuice());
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
    setState(() { syncing = true; syncStatus = 'Menghubungkan ke Batuice…'; });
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
        incoming.add(ResultEntry(id, date.millisecondsSinceEpoch,
          round: row['round'] as int, source: 'batuice'));
      }
      final existingRounds = history.where((e) => e.round != null).map((e) => e.round).toSet();
      final fresh = incoming.where((e) => !existingRounds.contains(e.round)).toList();
      if (fresh.isNotEmpty) {
        history.addAll(fresh);
        history.sort((a, b) => a.time.compareTo(b.time));
        await save();
      }
      if (!mounted) return;
      setState(() {
        lastSync = DateTime.now();
        syncStatus = fresh.isEmpty
          ? 'Terhubung • tidak ada ronde baru'
          : '${fresh.length} hasil baru diterima';
      });
    } catch (e) {
      if (mounted) setState(() => syncStatus = 'Gagal sinkronisasi: ${e is SocketException ? 'jaringan tidak tersedia' : e.toString()}');
    } finally {
      if (mounted) setState(() => syncing = false);
    }
  }

  Widget _syncCard() => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Icon(syncing ? Icons.sync : (syncStatus.startsWith('Gagal') ? Icons.cloud_off : Icons.cloud_done),
          color: syncStatus.startsWith('Gagal') ? Colors.orangeAccent : const Color(0xff65e5f0)),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Sinkronisasi Batuice', style: TextStyle(fontWeight: FontWeight.bold)),
          Text(syncStatus, style: const TextStyle(fontSize: 12, color: Colors.white70)),
          if (lastSync != null) Text('Pembaruan: ${lastSync!.toLocal().toString().substring(0, 19)}',
            style: const TextStyle(fontSize: 10, color: Colors.white54)),
        ])),
        IconButton(tooltip: 'Sinkronkan sekarang', onPressed: syncing ? null : _syncFromBatuice,
          icon: const Icon(Icons.refresh)),
      ]),
    ),
  );
  Future<void> save() async {final p=await SharedPreferences.getInstance();await p.setString(storageKey,jsonEncode(history.map((e)=>e.toJson()).toList()));}
  Future<void> add() async {setState(()=>history.add(ResultEntry(selected,DateTime.now().millisecondsSinceEpoch)));await save();}
  Future<void> remove(int i) async {setState(()=>history.removeAt(i));await save();}
  Future<void> clear() async {if(await confirm('Hapus seluruh riwayat?')){setState(()=>history=[]);await save();}}
  Future<bool> confirm(String message) async => await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Konfirmasi'),content:Text(message),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Batal')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Hapus'))]))??false;
  Map<String,int> get counts {final c={for(final s in symbols)s.id:0};for(final h in history){c[h.id]=(c[h.id]??0)+1;}return c;}
  List<Map<String,dynamic>> get candidates {
    if(history.isEmpty)return [];
    final n=history.length, c=counts, recent={for(final s in symbols)s.id:0.0}, trans={for(final s in symbols)s.id:0};
    for(var k=0;k<n;k++){recent[history[k].id]=(recent[history[k].id]??0)+pow(.965,n-1-k);}
    final last=history.last.id;var transitionTotal=0;
    for(var k=0;k<n-1;k++){if(history[k].id==last){trans[history[k+1].id]=(trans[history[k+1].id]??0)+1;transitionTotal++;}}
    final maxRecent=recent.values.fold<double>(1,(a,b)=>a>b?a:b), maxCount=c.values.fold<int>(1,(a,b)=>a>b?a:b), maxTrans=trans.values.fold<int>(1,(a,b)=>a>b?a:b);
    final out=symbols.map((s){final score=.55*(recent[s.id]!/maxRecent)+.30*(transitionTotal>0?trans[s.id]!/maxTrans:(c[s.id]!/maxCount))+.15*(c[s.id]!/maxCount);return {'item':s,'score':score,'count':c[s.id]};}).toList();
    out.sort((a,b)=>(b['score'] as double).compareTo(a['score'] as double));return out.take(3).toList();
  }
  double pow(double a,int b){var x=1.0;for(var i=0;i<b;i++)x*=a;return x;}
  Future<void> exportData() async {final data=jsonEncode({'version':1,'history':history.map((e)=>e.toJson()).toList()});await Share.share(data,subject:'Backup Litmatch Algoritma JSON');}
  Future<void> importData() async {final r=await FilePicker.platform.pickFiles(type:FileType.custom,allowedExtensions:['json'],withData:true);if(r==null)return;try{final decoded=jsonDecode(utf8.decode(r.files.single.bytes!));final list=(decoded is Map?decoded['history']:decoded) as List;final imported=list.map(ResultEntry.fromJson).whereType<ResultEntry>().toList();setState(()=>history=imported);await save();if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('${imported.length} hasil berhasil diimpor')));}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('File JSON tidak valid')));}}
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
                leading: const Icon(Icons.add_circle_outline, color: Color(0xffcbbaff)),
                title: const Text('Simpan hasil terpilih'),
                subtitle: const Text('Catat simbol yang dipilih saat ini'),
                onTap: () { Navigator.pop(sheetContext); add(); },
              ),
              ListTile(
                leading: const Icon(Icons.file_download_outlined),
                title: const Text('Impor data JSON'),
                onTap: () { Navigator.pop(sheetContext); importData(); },
              ),
              ListTile(
                leading: const Icon(Icons.ios_share),
                title: const Text('Ekspor / backup JSON'),
                onTap: () { Navigator.pop(sheetContext); exportData(); },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const Text('Hapus seluruh riwayat'),
                onTap: () { Navigator.pop(sheetContext); clear(); },
              ),
            ],
          ),
        ),
      ),
    );
  }
  @override Widget build(BuildContext context){final c=counts,p=candidates;return Scaffold(floatingActionButton:FloatingActionButton.extended(onPressed:_showFloatingMenu,icon:const Icon(Icons.menu_open),label:const Text('Menu')),appBar:AppBar(title:const Text('🎡 Litmatch Algoritma',style:TextStyle(fontWeight:FontWeight.bold)),actions:[IconButton(tooltip:'Aktifkan floating bubble',onPressed:_enableFloatingBubble,icon:const Icon(Icons.bubble_chart)),IconButton(tooltip:'Hentikan floating bubble',onPressed:_disableFloatingBubble,icon:const Icon(Icons.stop_circle_outlined)),IconButton(tooltip:'Ekspor backup',onPressed:exportData,icon:const Icon(Icons.ios_share))]),body:loading?const Center(child:CircularProgressIndicator()):ListView(padding:const EdgeInsets.all(16),children:[
    Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Catat hasil terbaru',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),const SizedBox(height:12),DropdownButtonFormField<String>(value:selected,decoration:const InputDecoration(labelText:'Pilih simbol',border:OutlineInputBorder()),items:symbols.map((s)=>DropdownMenuItem(value:s.id,child:Text('${s.emoji}  ${s.name}'))).toList(),onChanged:(v)=>setState(()=>selected=v??selected)),const SizedBox(height:12),SizedBox(width:double.infinity,child:FilledButton.icon(onPressed:add,icon:const Icon(Icons.add),label:const Text('Simpan hasil'))),const SizedBox(height:12),Row(children:[_stat('Total', '${history.length}'),_stat('Simbol muncul','${c.values.where((v)=>v>0).length}/8'),_stat('Terakhir',history.isEmpty?'—':item(history.last.id).emoji)])]))),
    _syncCard(),
    const SizedBox(height:12),Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('🔮 3 kandidat berikutnya',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),const SizedBox(height:10),if(p.isEmpty)const Text('Tambahkan hasil untuk mulai menghitung kandidat.') else ...p.asMap().entries.map((e)=>ListTile(leading:CircleAvatar(child:Text('${e.key+1}')),title:Text('${(e.value['item'] as SymbolItem).emoji}  ${(e.value['item'] as SymbolItem).name}'),subtitle:LinearProgressIndicator(value:e.value['score'] as double),trailing:Text('${((e.value['score'] as double)*100).toStringAsFixed(1)}%'))),const Text('Estimasi heuristik dari frekuensi berbobot recency (55%), transisi (30%), dan frekuensi keseluruhan (15%). Bukan prediksi pasti atau akses algoritma internal Litmatch.',style:TextStyle(fontSize:12,color:Colors.white60))]))),
    const SizedBox(height:12),Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('📊 Frekuensi simbol',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),const SizedBox(height:10),GridView.count(crossAxisCount:4,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),children:symbols.map((s)=>Column(mainAxisSize:MainAxisSize.min,children:[Text(s.emoji,style:const TextStyle(fontSize:26)),Text('${c[s.id]}',style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),Text(s.name,textAlign:TextAlign.center,style:const TextStyle(fontSize:10))])).toList())]))),
    const SizedBox(height:12),Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[const Expanded(child:Text('🧾 Riwayat hasil',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold))),IconButton(onPressed:importData,tooltip:'Impor JSON',icon:const Icon(Icons.file_download)),IconButton(onPressed:clear,tooltip:'Hapus semua',icon:const Icon(Icons.delete_forever,color:Colors.redAccent))]),if(history.isEmpty)const Text('Belum ada hasil tersimpan.') else ...history.asMap().entries.toList().reversed.map((e)=>ListTile(dense:true,leading:Text(item(e.value.id).emoji,style:const TextStyle(fontSize:24)),title:Text(item(e.value.id).name),subtitle:Text(DateTime.fromMillisecondsSinceEpoch(e.value.time).toLocal().toString()),trailing:IconButton(icon:const Icon(Icons.close),onPressed:()=>remove(e.key))))]))),
    const SizedBox(height:12),const Text('Data manual dan sinkronisasi Batuice tersimpan lokal. Gunakan ekspor JSON untuk cadangan.',textAlign:TextAlign.center,style:TextStyle(color:Colors.white54,fontSize:11))
  ]));}
  Widget _stat(String label,String value)=>Expanded(child:Container(margin:const EdgeInsets.only(right:6),padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:const Color(0xff211b50),borderRadius:BorderRadius.circular(12)),child:Column(children:[Text(value,style:const TextStyle(fontSize:20,fontWeight:FontWeight.bold,color:Color(0xff65e5f0))),Text(label,style:const TextStyle(fontSize:11,color:Colors.white60))])));
}
