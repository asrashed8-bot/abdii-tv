import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import 'package:video_player/video_player.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(AlabdiTV());

class Playlist {
  final String id, name, url;
  Playlist({required this.id, required this.name, required this.url});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'url': url};
  factory Playlist.fromJson(Map<String, dynamic> j) => Playlist(id: j['id'], name: j['name'], url: j['url']);
}

class Channel {
  final String name, url;
  Channel({required this.name, required this.url});
}

enum PlayerType { vlc, exo, mx }
String playerName(PlayerType p) {
  switch (p) {
    case PlayerType.vlc: return 'VLC Player';
    case PlayerType.exo: return 'ExoPlayer';
    case PlayerType.mx: return 'MX Player';
  }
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

// إصلاح 1: نجيب IP بدون DNS وبدون شهادة، عن طريق http://8.8.8.8 مباشرة
Future<String> resolveHost(String host) async {
  for (var dohIp in ['8.8.8.8', '1.1.1.1', '8.8.4.4']) {
    try {
      final client = HttpClient();
      client.connectionTimeout = Duration(seconds: 6);
      final req = await client.getUrl(Uri.parse('http://$dohIp/resolve?name=$host&type=A'));
      req.headers.set('Accept', 'application/dns-json');
      final res = await req.close();
      final txt = await res.transform(utf8.decoder).join();
      client.close();
      final j = jsonDecode(txt);
      if (j['Answer'] != null && (j['Answer'] as List).isNotEmpty) {
        return (j['Answer'] as List).last['data'].toString();
      }
    } catch (_) {}
  }
  // احتياط: جرب dns.google بالطريقة العادية
  try {
    final res = await http.get(Uri.parse('https://dns.google/resolve?name=$host&type=A')).timeout(Duration(seconds: 6));
    final j = jsonDecode(res.body);
    if (j['Answer'] != null && (j['Answer'] as List).isNotEmpty) return (j['Answer'] as List).last['data'].toString();
  } catch (_) {}
  return host;
}

// إصلاح 2: يشفر @@ تلقائياً
String fixUrl(String raw) {
  String s = raw.trim();
  // لو فيه @@ في اسم المستخدم، حوله لـ %40%40
  if (s.contains('get.php')) {
    try {
      Uri u = Uri.parse(s);
      Map<String, String> q = Map.from(u.queryParameters);
      if (q.containsKey('username')) {
        q['username'] = q['username']!.replaceAll('@', '%40');
      }
      // أعد بناء الرابط مشفر
      String base = '${u.scheme}://${u.host}${u.hasPort ? ':${u.port}' : ''}${u.path}';
      String query = q.entries.map((e) => '${e.key}=${Uri.encodeComponent(Uri.decodeComponent(e.value))}').join('&');
      return '$base?$query';
    } catch (_) {
      return s.replaceAll('@@', '%40%40').replaceAll('@', '%40');
    }
  }
  return s;
}

Future<String> fetchM3U(String urlStr) async {
  String fixed = fixUrl(urlStr);
  Uri uri = Uri.parse(fixed);
  String ip = await resolveHost(uri.host);
  if (ip == uri.host) {
    final res = await http.get(uri, headers: {'User-Agent': 'VLC/3.0.20'}).timeout(Duration(seconds: 25));
    if (res.statusCode != 200) throw Exception('السيرفر رجع ${res.statusCode}');
    return utf8.decode(res.bodyBytes, allowMalformed: true);
  }
  Uri ipUri = uri.replace(host: ip);
  final client = HttpClient();
  client.connectionTimeout = Duration(seconds: 25);
  final req = await client.getUrl(ipUri);
  req.headers.set('User-Agent', 'VLC/3.0.20 LibVLC/3.0.20');
  req.headers.set('Host', uri.host + (uri.hasPort ? ':${uri.port}' : ''));
  final res = await req.close();
  final bytes = <int>[];
  await for (var chunk in res) { bytes.addAll(chunk); }
  client.close();
  if (res.statusCode != 200) throw Exception('السيرفر رجع ${res.statusCode}');
  return utf8.decode(bytes, allowMalformed: true);
}

class HomeScreen extends StatefulWidget {
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Playlist> playlists = [];
  PlayerType selectedPlayer = PlayerType.vlc;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    String? s = prefs.getString('playlists');
    String? p = prefs.getString('player');
    if (s != null) {
      List list = jsonDecode(s);
      setState(() => playlists = list.map((e) => Playlist.fromJson(e)).toList());
    }
    if (p != null) {
      setState(() => selectedPlayer = PlayerType.values.firstWhere((e) => e.name == p, orElse: () => PlayerType.vlc));
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('playlists', jsonEncode(playlists.map((e) => e.toJson()).toList()));
    await prefs.setString('player', selectedPlayer.name);
  }

  void _addPlaylistDialog() {
    TextEditingController nameC = TextEditingController();
    TextEditingController hostC = TextEditingController(text: 'http://live.8kultra.org:80');
    TextEditingController userC = TextEditingController();
    TextEditingController passC = TextEditingController();
    TextEditingController m3uC = TextEditingController();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('إضافة قائمة جديدة'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nameC, decoration: InputDecoration(labelText: 'اسم القائمة')),
        SizedBox(height: 8),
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
            finalUrl = fixUrl(m3uC.text.trim());
          } else if (userC.text.trim().isNotEmpty) {
            String host = hostC.text.trim();
            if (host.endsWith('/')) host = host.substring(0, host.length - 1);
            String u = Uri.encodeComponent(userC.text.trim());
            String pw = Uri.encodeComponent(passC.text.trim());
            finalUrl = '$host/get.php?username=$u&password=$pw&type=m3u_plus&output=ts';
          } else {
            finalUrl = fixUrl(m3uC.text.trim());
          }
          if (finalUrl.isEmpty) return;
          String name = nameC.text.trim().isEmpty ? 'قائمة ${playlists.length + 1}' : nameC.text.trim();
          setState(() => playlists.add(Playlist(id: DateTime.now().millisecondsSinceEpoch.toString(), name: name, url: finalUrl)));
          await _save();
          Navigator.pop(ctx);
        }, child: Text('حفظ')),
      ],
    ));
  }

  Future<void> _deletePlaylist(Playlist pl) async {
    setState(() => playlists.removeWhere((e) => e.id == pl.id));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('العبدي TV'), actions: [IconButton(icon: Icon(Icons.add), onPressed: _addPlaylistDialog)]),
      body: Column(children: [
        Container(
          padding: EdgeInsets.all(12),
          color: Colors.grey[900],
          child: Row(children: [
            Text('المشغل: ', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(width: 8),
            Expanded(child: DropdownButton<PlayerType>(
              isExpanded: true,
              value: selectedPlayer,
              items: PlayerType.values.map((p) => DropdownMenuItem(value: p, child: Text(playerName(p)))).toList(),
              onChanged: (v) async { if (v != null) { setState(() => selectedPlayer = v); await _save(); } },
            )),
          ]),
        ),
        Expanded(
          child: playlists.isEmpty
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.playlist_add, size: 60, color: Colors.grey), SizedBox(height: 12), Text('ما فيه قوائم بعد'), SizedBox(height: 12), ElevatedButton(onPressed: _addPlaylistDialog, child: Text('إضافة أول قائمة'))]))
              : ListView.builder(
                  itemCount: playlists.length,
                  itemBuilder: (_, i) {
                    var pl = playlists[i];
                    return Card(
                      margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: CircleAvatar(child: Text('${i + 1}')),
                        title: Text(pl.name),
                        subtitle: Text(pl.url, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11)),
                        trailing: IconButton(icon: Icon(Icons.delete, color: Colors.red), onPressed: () => _deletePlaylist(pl)),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ChannelsScreen(playlist: pl, player: selectedPlayer))),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}

class ChannelsScreen extends StatefulWidget {
  final Playlist playlist;
  final PlayerType player;
  ChannelsScreen({required this.playlist, required this.player});
  @override
  State<ChannelsScreen> createState() => _ChannelsScreenState();
}

class _ChannelsScreenState extends State<ChannelsScreen> {
  List<Channel> all = [];
  List<Channel> filtered = [];
  bool isLoading = true;
  String? cachedIp;
  TextEditingController searchC = TextEditingController();

  @override
  void initState() { super.initState(); _loadChannels(); }

  Future<void> _loadChannels() async {
    setState(() => isLoading = true);
    try {
      String body = await fetchM3U(widget.playlist.url);
      try {
        Uri u = Uri.parse(fixUrl(widget.playlist.url));
        cachedIp = await resolveHost(u.host);
      } catch (_) {}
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
      setState(() { all = list; filtered = list; });
    } catch (e) {
      showDialog(context: context, builder: (_) => AlertDialog(title: Text('خطأ'), content: Text('$e'), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text('إغلاق'))]));
    }
    setState(() => isLoading = false);
  }

  void _search(String q) {
    setState(() => filtered = q.isEmpty ? all : all.where((c) => c.name.contains(q)).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.playlist.name), actions: [IconButton(icon: Icon(Icons.refresh), onPressed: _loadChannels)]),
      body: Column(children: [
        Padding(padding: EdgeInsets.all(8), child: TextField(controller: searchC, onChanged: _search, decoration: InputDecoration(hintText: 'ابحث عن قناة...', prefixIcon: Icon(Icons.search), border: OutlineInputBorder()))),
        Expanded(child: isLoading ? Center(child: CircularProgressIndicator()) : ListView.builder(
          itemCount: filtered.length,
          itemBuilder: (_, i) {
            var ch = filtered[i];
            return ListTile(
              leading: Icon(Icons.tv, color: Colors.orange),
              title: Text(ch.name),
              subtitle: Text('المشغل: ${playerName(widget.player)}', style: TextStyle(fontSize: 11, color: Colors.grey)),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(channel: ch, player: widget.player, cachedIp: cachedIp))),
            );
          },
        )),
      ]),
    );
  }
}

class PlayerScreen extends StatefulWidget {
  final Channel channel;
  final PlayerType player;
  final String? cachedIp;
  PlayerScreen({required this.channel, required this.player, this.cachedIp});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  VlcPlayerController? _vlc;
  VideoPlayerController? _exo;
  bool mxLaunched = false;

  @override
  void initState() { super.initState(); _start(); }

  Future<String> _playUrl() async {
    Uri uri = Uri.parse(fixUrl(widget.channel.url));
    String ip = widget.cachedIp ?? await resolveHost(uri.host);
    return ip != uri.host ? uri.replace(host: ip).toString() : widget.channel.url;
  }

  Future<void> _start() async {
    String url = await _playUrl();
    if (widget.player == PlayerType.vlc) {
      _vlc = VlcPlayerController.network(url, hwAcc: HwAcc.full, autoPlay: true, options: VlcPlayerOptions(
        advanced: VlcAdvancedOptions([VlcAdvancedOptions.networkCaching(1500)]),
        http: VlcHttpOptions([VlcHttpOptions.httpUserAgent('VLC/3.0.20 LibVLC/3.0.20')]),
      ));
    } else if (widget.player == PlayerType.exo) {
      _exo = VideoPlayerController.networkUrl(Uri.parse(url), httpHeaders: {'User-Agent': 'VLC/3.0.20'});
      await _exo!.initialize();
      _exo!.play();
    } else if (widget.player == PlayerType.mx) {
      try {
        final intent = AndroidIntent(action: 'action_view', data: widget.channel.url, package: 'com.mxtech.videoplayer.ad', type: 'video/*', flags: <int>[Flag.FLAG_ACTIVITY_NEW_TASK]);
        await intent.launch();
        setState(() => mxLaunched = true);
      } catch (_) {
        try {
          final intent2 = AndroidIntent(action: 'action_view', data: widget.channel.url, type: 'video/*', flags: <int>[Flag.FLAG_ACTIVITY_NEW_TASK]);
          await intent2.launch();
          setState(() => mxLaunched = true);
        } catch (e) {
          final u = Uri.parse(widget.channel.url);
          if (await canLaunchUrl(u)) await launchUrl(u, mode: LaunchMode.externalApplication);
        }
      }
    }
    setState(() {});
  }

  @override
  void dispose() { _vlc?.dispose(); _exo?.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (widget.player == PlayerType.vlc) {
      body = _vlc == null ? Center(child: CircularProgressIndicator()) : VlcPlayer(controller: _vlc!, aspectRatio: 16 / 9, placeholder: Center(child: CircularProgressIndicator()));
    } else if (widget.player == PlayerType.exo) {
      body = _exo == null || !_exo!.value.isInitialized ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [CircularProgressIndicator(), SizedBox(height: 12), Text('ExoPlayer يحمل...')])) : AspectRatio(aspectRatio: _exo!.value.aspectRatio, child: VideoPlayer(_exo!));
    } else {
      body = Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.open_in_new, size: 60), SizedBox(height: 12), Text('تم فتح القناة في MX Player'), SizedBox(height: 8), Text('إذا ما فتح، ثبت MX Player من المتجر', style: TextStyle(color: Colors.grey))]));
    }
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text('${widget.channel.name} - ${playerName(widget.player)}')),
      body: body,
      floatingActionButton: widget.player == PlayerType.exo && _exo != null && _exo!.value.isInitialized ? FloatingActionButton(onPressed: () => setState(() => _exo!.value.isPlaying ? _exo!.pause() : _exo!.play()), child: Icon(_exo!.value.isPlaying ? Icons.pause : Icons.play_arrow)) : null,
    );
  }
}
