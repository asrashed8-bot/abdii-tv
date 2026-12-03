import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:video_player/video_player.dart';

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
      String url = m3uUrl.trim();
      final client = http.Client();
      final request = http.Request('GET', Uri.parse(url));
      request.headers['User-Agent'] = 'VLC/3.0.20 LibVLC/3.0.20';
      request.headers['Accept'] = '*/*';
      request.followRedirects = true;
      final streamed = await client.send(request).timeout(Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed);
      String preview = '';
      try { preview = utf8.decode(response.bodyBytes.take(500).toList(), allowMalformed: true); } catch (_) {}
      if (response.statusCode != 200) throw Exception('السيرفر رد بالكود ${response.statusCode}\n$preview');
      if (response.bodyBytes.length < 100) throw Exception('السيرفر رجع ملف فاضي\n$preview');
      final body = utf8.decode(response.bodyBytes, allowMalformed: true);
      List<Channel> list = [];
      List<String> lines = body.split('\n');
      String name = 'قناة', logo = '', group = 'عام';
      for (var raw in lines) {
        String line = raw.trim();
        if (line.toLowerCase().startsWith('#extinf')) {
          if (line.contains(',')) name = line.split(',').last.trim();
          if (name.isEmpty) name = 'قناة';
          logo = RegExp(r'tvg-logo="([^"]*)"').firstMatch(line)?.group(1) ?? '';
          group = RegExp(r'group-title="([^"]*)"').firstMatch(line)?.group(1) ?? 'عام';
        } else if (line.startsWith('http') || line.startsWith('rtmp') || line.startsWith('rtsp')) {
          list.add(Channel(name: name, url: line, logo: logo, group: group));
          name = 'قناة';
        }
      }
      if (list.isEmpty) throw Exception('ما لقيت قنوات\nأول الرد:\n$preview');
      setState(() => all = list);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تحميل ${list.length} قناة')));
    } catch (e) {
      showDialog(context: context, builder: (_) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: Text('تشخيص المشكلة'),
        content: SingleChildScrollView(child: Text('$e')),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text('إغلاق'))],
      ));
    }
    setState(() => isLoading = false);
  }

  void _showUrlDialog() {
    TextEditingController hostC = TextEditingController(text: 'http://agyntwk.online:80');
    TextEditingController userC = TextEditingController();
    TextEditingController passC = TextEditingController();
    TextEditingController m3uC = TextEditingController(text: m3uUrl);
    showDialog(context: context, builder: (_) => AlertDialog(
      backgroundColor: Colors.grey[900],
      title: Text('إضافة قائمة'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('دخول Xtream', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
        SizedBox(height: 8),
        TextField(controller: hostC, decoration: InputDecoration(labelText: 'السيرفر', border: OutlineInputBorder())),
        SizedBox(height: 8),
        TextField(controller: userC, decoration: InputDecoration(labelText: 'اسم المستخدم', border: OutlineInputBorder())),
        SizedBox(height: 8),
        TextField(controller: passC, decoration: InputDecoration(labelText: 'كلمة السر', border: OutlineInputBorder())),
        SizedBox(height: 16),
        Text('--- أو الصق رابط M3U كامل ---', style: TextStyle(color: Colors.grey)),
        SizedBox(height: 8),
        TextField(controller: m3uC, maxLines: 3, decoration: InputDecoration(hintText: 'رابط M3U كامل', border: OutlineInputBorder())),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text('إلغاء')),
        ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.orange), onPressed: () async {
          String finalUrl = '';
          if (m3uC.text.trim().isNotEmpty && m3uC.text.trim() != m3uUrl) {
            finalUrl = m3uC.text.trim();
          } else if (userC.text.trim().isNotEmpty) {
            String host = hostC.text.trim();
            if (host.endsWith('/')) host = host.substring(0, host.length - 1);
            finalUrl = '$host/get.php?username=${userC.text.trim()}&password=${passC.text.trim()}&type=m3u_plus&output=ts';
          } else {
            finalUrl = m3uC.text.trim();
          }
          setState(() => m3uUrl = finalUrl);
          await _saveUrl(finalUrl);
          Navigator.pop(context);
          loadPlaylist();
        }, child: Text('حفظ وتشغيل')),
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
  late VideoPlayerController _controller;
  bool _init = false;
  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.channel.url), httpHeaders: {'User-Agent': 'VLC/3.0.20 LibVLC/3.0.20'});
    _controller.initialize().then((_) { setState(() => _init = true); _controller.play(); });
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: Colors.black, appBar: AppBar(backgroundColor: Colors.black, title: Text(widget.channel.name, maxLines: 1, overflow: TextOverflow.ellipsis)), body: Center(child: _init ? AspectRatio(aspectRatio: _controller.value.aspectRatio, child: VideoPlayer(_controller)) : CircularProgressIndicator(color: Colors.orange)));
  }
}
