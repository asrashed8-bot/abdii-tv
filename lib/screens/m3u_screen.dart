import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import '../services/m3u_parser.dart';
import '../models/channel.dart';
import 'player_screen.dart';

class M3uScreen extends StatefulWidget {
  const M3uScreen({super.key});
  @override
  State<M3uScreen> createState() => _M3uScreenState();
}

class _M3uScreenState extends State<M3uScreen> {
  final _urlCtrl = TextEditingController();
  List<Channel> channels = [];
  List<String> groups = [];
  String selectedGroup = 'الكل';
  bool loading = false;

  Future<void> loadFromUrl() async {
    setState(() => loading = true);
    try {
      final res = await http.get(Uri.parse(_urlCtrl.text.trim()));
      final list = parseM3U(res.body);
      setState(() {
        channels = list;
        groups = ['الكل', ...{for (var c in list) c.group}];
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    }
  }

  Future<void> loadFromFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result != null && result.files.first.bytes != null) {
      final list = parseM3U(String.fromCharCodes(result.files.first.bytes!));
      setState(() {
        channels = list;
        groups = ['الكل', ...{for (var c in list) c.group}];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = selectedGroup == 'الكل' ? channels : channels.where((c) => c.group == selectedGroup).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('العبدي TV - M3U')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(child: TextField(controller: _urlCtrl, decoration: const InputDecoration(hintText: 'الصق رابط M3U هنا...', border: OutlineInputBorder()))),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: loadFromUrl, child: const Text('تحميل')),
                const SizedBox(width: 8),
                ElevatedButton(onPressed: loadFromFile, child: const Text('ملف')),
              ],
            ),
          ),
          if (groups.isNotEmpty)
            SizedBox(height: 45, child: ListView(scrollDirection: Axis.horizontal, children: groups.map((g) => Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: ChoiceChip(label: Text(g), selected: selectedGroup == g, onSelected: (_) => setState(() => selectedGroup = g)))).toList())),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : channels.isEmpty
                    ? const Center(child: Text('أضف رابط M3U أو اختر ملف من جهازك'))
                    : ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (c, i) {
                          final ch = filtered[i];
                          return ListTile(
                            leading: ch.logo.isNotEmpty ? Image.network(ch.logo, width: 45, errorBuilder: (_, __, ___) => const Icon(Icons.tv)) : const Icon(Icons.tv),
                            title: Text(ch.name),
                            subtitle: Text(ch.group),
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(channel: ch))),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
