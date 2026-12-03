import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(AlabdiTV());

class Channel {
  final String name, url;
  Channel({required this.name, required this.url});
}

class AlabdiTV extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Directionality(textDirection: TextDirection.rtl, child: HomeScreen()),
      theme: ThemeData.dark(),
    );
  }
}

Future<String> resolveHost(String host) async {
  for (var dohIp in ['1.1.1.1', '8.8.8.8']) {
    try {
      final client = HttpClient();
      client.badCertificateCallback = (cert, h, port) => true;
      client.connectionTimeout = Duration(seconds: 8);
      final req = await client.getUrl(Uri.parse('https://$dohIp/dns-query?name=$host&type=A'));
      req.headers.set('Accept', 'application/dns-json');
      req.headers.set('Host', 'cloudflare-dns.com');
      final res = await req.close();
      final txt = await res.transform(utf8.decoder).join();
      final j = jsonDecode(txt);
      if (j['Answer'] != null && (j['Answer'] as List).isNotEmpty) {
        client.close();
        return (j['Answer'] as List).last['data'].toString();
      }
      client.close();
    } catch (_) {}
  }
  return host;
}

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Channel> all = [];
  String m3uUrl = '';
  bool isLoading = false;

  @override
  void initState() { super.initState(); _loadSaved(); }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    String? saved = prefs.getString('m3u_url');
    if (saved != null && saved.isNotEmpty) { m3uUrl = saved; loadPlaylist(); }
  }

  Future<void> loadPlaylist() async {
    if (m3uUrl.isEmpty) { _showDialog(); return; }
    setState(() { isLoading = true; all = []; });
    try {
      Uri uri = Uri.parse(m3uUrl.trim());
      String ip = await resolveHost(uri.host);
      String body = '';
      if (ip != uri.host) {
        Uri realUri = uri.replace(host: ip);
        final req = http.Request('GET', realUri);
        req.headers['User-Agent'] = 'VLC/3.0.20 LibVLC/3.0.20';
        req.headers['Host'] = uri.host + (uri.hasPort ? ':${uri.port}' : '');
        final streamed = await http.Client().send(req).timeout(Duration(seconds: 25));
        final res = await http.Response.fromStream(streamed);
        if (res.statusCode != 200) throw Exception('كود السيرفر ${res.statusCode}');
        body = utf8.decode(res.bodyBytes, allowMalformed: true);
      } else {
        final proxyUrl = 'https://api.allorigins.win/raw?url=${Uri.encodeComponent(m3uUrl.trim())}';
        final res = await http.get(Uri.parse(proxyUrl), headers: {'User-Agent': 'VLC/3.0.20'}).timeout(Duration(seconds: 30));
        if (res.statusCode != 200) throw Exception('الوسيط رجع ${res.statusCode}');
        body = utf8.decode(res.bodyBytes, allowMalformed: true);
      }
      List<Channel> list = [];
      String name = 'قناة';
      for (var raw in body.split('\n')) {
        String line = raw.trim();
        if (line.toLowerCase().startsWith('#extinf')) {
          if (line.contains(',')) name = line.split(',').last.trim();
          if (name.isEmpty) name = 'قناة';
        } else if (line.startsWith('http')) {
          list.add(Channel(name: name, url: line));
          name = 'قناة';
        }
      }
      if (list.isEmpty) throw Exception('الملف رجع بس ما فيه قنوات');
      setState(() => all = list);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تحميل ${list.length} قناة')));
    } catch (e) {
      showDialog(context: context, builder: (_) => AlertDialog(
        title: Text('تشخيص'),
        content: Text('$e'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text('إغلاق'))],
      ));
    }
    setState(() => isLoading = false);
  }

  void _showDialog() {
    TextEditingController m3uC = TextEditingController(text: m3uUrl);
    TextEditingController hostC = TextEditingController(text: 'http://next-tv.xyz:25461');
    TextEditingController userC = TextEditingController();
    TextEditingController passC = TextEditingController();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('إضافة قائمة'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: hostC, decoration: InputDecoration(labelText: 'السيرفر')),
        SizedBox(height: 8),
        TextField(controller: userC, decoration: InputDecoration(labelText: 'اسم المستخدم')),
        SizedBox(height: 8),
        TextField(controller: passC, decoration: InputDecoration(labelText: 'كلمة السر')),
        SizedBox(height: 16),
        Text('أو رابط M3U كامل'),
        TextField(controller: m3uC, maxLines: 3, decoration: InputDecoration(border: OutlineInputBorder())),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text('إغلاق')),
        ElevatedButton(onPressed: () async {
          String finalUrl = '';
          if (m3uC.text.trim().contains('get.php')) {
            finalUrl = m3uC.text.trim();
          } else if (userC.text.trim().isNotEmpty) {
            String host = hostC.text.trim();
            if (host.endsWith('/')) host = host.substring(0, host.length - 1);
            finalUrl = '$host/get.php?username=${userC.text.trim()}&password=${passC.text.trim()}&type=m3u_plus&output=ts';
          } else {
            finalUrl = m3uC.text.trim();
          }
          setState(() => m3uUrl = finalUrl);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('m3u_url', finalUrl);
          Navigator.pop(ctx);
          loadPlaylist();
        }, child: Text('حفظ')),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('العبدي TV'), actions: [
        IconButton(icon: Icon(Icons.add), onPressed: _showDialog),
        IconButton(icon: Icon(Icons.refresh), onPressed: loadPlaylist),
      ]),
      body: isLoading
          ? Center(child: CircularProgressIndicator())
          : all.isEmpty
              ? Center(child: ElevatedButton(onPressed: _showDialog, child: Text('إضافة رابط')))
              : ListView.builder(
                  itemCount: all.length,
                  itemBuilder: (_, i) {
                    var ch = all[i];
                    return ListTile(
                      leading: Icon(Icons.tv, color: Colors.orange),
                      title: Text(ch.name),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(channel: ch))),
                    );
                  },
                ),
    );
  }
}

class PlayerScreen extends StatefulWidget {
  final Channel channel;
  PlayerScreen({required this.channel});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  VlcPlayerController? _c;
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    Uri uri = Uri.parse(widget.channel.url);
    String ip = await resolveHost(uri.host);
    String playUrl = uri.replace(host: ip).toString();
    _c = VlcPlayerController.network(
      playUrl,
      hwAcc: HwAcc.full,
      autoPlay: true,
      options: VlcPlayerOptions(
        advanced: VlcAdvancedOptions([
          VlcAdvancedOptions.networkCaching(1500),
        ]),
        http: VlcHttpOptions([
          VlcHttpOptions.httpUserAgent('VLC/3.0.20 LibVLC/3.0.20'),
        ]),
      ),
    );
    setState(() {});
  }

  Future<void> _openExternal() async {
    final u = Uri.parse(widget.channel.url);
    if (await canLaunchUrl(u)) await launchUrl(u, mode: LaunchMode.externalApplication);
  }

  @override
  void dispose() { _c?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(widget.channel.name), actions: [
        IconButton(icon: Icon(Icons.open_in_new), onPressed: _openExternal, tooltip: 'فتح في VLC الخارجي'),
      ]),
      body: Center(
        child: _c == null
            ? CircularProgressIndicator()
            : VlcPlayer(controller: _c!, aspectRatio: 16 / 9, placeholder: Center(child: CircularProgressIndicator())),
      ),
    );
  }
}
