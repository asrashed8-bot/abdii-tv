import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(AlabdiTV());

class Channel {
  final String name, url, logo, group;
  Channel({required this.name, required this.url, required this.logo, required this.group});
}

class AlabdiTV extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'العبدي TV',
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: Color(0xFF0E0E0E)),
      home: Directionality(textDirection: TextDirection.rtl, child: HomeScreen()),
    );
  }
}

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Channel> all = [];
  String selectedCategory = 'الكل';
  String m3uUrl = '';
  bool isLoading = false;

  @override
  void initState() { super.initState(); _loadSaved(); }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    String? saved = prefs.getString('m3u_url');
    if (saved != null && saved.isNotEmpty) { setState(() => m3uUrl = saved); loadPlaylist(); }
  }

  Future<void> _saveUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('m3u_url', url);
  }

  List<String> get categories {
    Set<String> c = {'الكل'};
    for (var ch in all) c.add(ch.group);
    return c.toList();
  }

  List<Channel> get filtered {
    if (selectedCategory == 'الكل') return all;
    return all.where((e) => e.group == selectedCategory).toList();
  }

  Future<void> loadPlaylist() async {
    if (m3uUrl.isEmpty) { _showUrlDialog(); return; }
    setState(() { isLoading = true; all = []; });
    try {
      final response = await http.get(Uri.parse(m3uUrl.trim()), headers: {'User-Agent': 'Mozilla/5.0'}).timeout(Duration(seconds: 15));
      if (response.statusCode != 200) throw Exception('status');
      final body = utf8.decode(response.bodyBytes);
      List<Channel> list = [];
      List<String> lines = body.split('\n');
      String name = '', logo = '', group = '';
      for (var line in lines) {
        if (line.startsWith('#EXTINF')) {
          name = line.contains(',') ? line.split(',').last.trim() : 'قناة';
          logo = RegExp(r'tvg-logo="([^"]*)"').firstMatch(line)?.group(1) ?? '';
          group = RegExp(r'group-title="([^"]*)"').firstMatch(line)?.group(1) ?? 'عام';
        } else if (line.trim().startsWith('http')) {
          list.add(Channel(name: name, url: line.trim(), logo: logo, group: group));
        }
      }
      setState(() => all = list);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('الرابط ما يفتح، اضغط + وحط رابط جديد')));
    }
    setState(() => isLoading = false);
  }

  void _showUrlDialog() {
    TextEditingController c = TextEditingController(text: m3uUrl);
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: Colors.grey[900],
      title: Text('إضافة قائمة M3U'),
      content: TextField(controller: c, decoration: InputDecoration(hintText: 'الصق رابط M3U هنا', border: OutlineInputBorder())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('إلغاء')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.orange), onPressed: () async { setState(() => m3uUrl = c.text); await _saveUrl(c.text); Navigator.pop(context); loadPlaylist(); }, child: Text('حفظ وتشغيل')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.black, title: Text('العبدي TV'), actions: [
        IconButton(icon: Icon(Icons.add), onPressed: _showUrlDialog),
        IconButton(icon: Icon(Icons.refresh), onPressed: loadPlaylist),
      ]),
      body: Column(children: [
        if (all.isNotEmpty) Container(height: 50, child: ListView(scrollDirection: Axis.horizontal, children: categories.map((cat) => Padding(padding: EdgeInsets.all(4), child: ChoiceChip(label: Text(cat), selected: selectedCategory == cat, selectedColor: Colors.orange, onSelected: (_) => setState(() => selectedCategory = cat)))).toList())),
        Expanded(child: isLoading ? Center(child: CircularProgressIndicator(color: Colors.orange)) : all.isEmpty ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text('ما فيه قنوات للحين', style: TextStyle(fontSize: 18)), SizedBox(height: 12), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.orange), onPressed: _showUrlDialog, child: Text('إضافة رابط M3U'))])) : GridView.builder(padding: EdgeInsets.all(12), gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.7, crossAxisSpacing: 10, mainAxisSpacing: 10), itemCount: filtered.length, itemBuilder: (_, i) {
          var ch = filtered[i];
          return InkWell(onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(channel: ch))), child: Column(children: [
            Expanded(child: Container(decoration: BoxDecoration(color: Colors.grey[800], borderRadius: BorderRadius.circular(12)), clipBehavior: Clip.antiAlias, child: ch.logo.isNotEmpty ? Image.network(ch.logo, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Center(child: Icon(Icons.tv, size: 40, color: Colors.orange))) : Center(child: Icon(Icons.tv, size: 40, color: Colors.orange)))),
            SizedBox(height: 5), Text(ch.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12)),
          ]));
        })),
      ]),
    );
  }
}

class PlayerScreen extends StatefulWidget {
  final Channel channel;
  PlayerScreen({required this.channel});
  @override
  _PlayerScreenState createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late VideoPlayerController _vc;
  bool ready = false;
  String error = '';
  @override
  void initState() {
    super.initState();
    _vc = VideoPlayerController.networkUrl(Uri.parse(widget.channel.url), httpHeaders: {'User-Agent': 'Mozilla/5.0'});
    _vc.initialize().then((_) { setState(() => ready = true); _vc.play(); }).catchError((e) { setState(() => error = 'ما اشتغلت هنا'); });
    Future.delayed(Duration(seconds: 8), () { if (!ready && mounted && error.isEmpty) setState(() => error = 'ما اشتغلت هنا'); });
  }
  @override
  void dispose() { _vc.dispose(); super.dispose(); }
  Future<void> _openExternal() async {
    final uri = Uri.parse(widget.channel.url);
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
    else ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('نزل VLC من المتجر وارجع جرب')));
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black, title: Text(widget.channel.name, maxLines: 1, overflow: TextOverflow.ellipsis)), body: Center(child: error.isNotEmpty ? Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.tv_off, color: Colors.orange, size: 60), SizedBox(height: 12), Text('المشغل الداخلي ما شغلها', style: TextStyle(fontSize: 16)), SizedBox(height: 6), Text('جربها في VLC، بتشغلها أكيد', style: TextStyle(color: Colors.grey)), SizedBox(height: 16), ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.orange), onPressed: _openExternal, child: Text('فتح في VLC / مشغل خارجي')), SizedBox(height: 8), TextButton(onPressed: () { setState(() { error=''; ready=false; }); _vc.initialize().then((_) { setState(()=> ready=true); _vc.play(); }); }, child: Text('حاول داخل التطبيق مرة ثانية'))]) : ready ? AspectRatio(aspectRatio: _vc.value.aspectRatio, child: VideoPlayer(_vc)) : CircularProgressIndicator(color: Colors.orange)), floatingActionButton: ready ? FloatingActionButton(backgroundColor: Colors.orange, onPressed: () { setState(() { _vc.value.isPlaying ? _vc.pause() : _vc.play(); }); }, child: Icon(_vc.value.isPlaying ? Icons.pause : Icons.play_arrow)) : null);
  }
}
