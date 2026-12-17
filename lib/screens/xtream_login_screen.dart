import 'package:flutter/material.dart';
import '../services/xtream_service.dart';
import 'player_screen.dart';
import '../models/channel.dart';

class XtreamLoginScreen extends StatefulWidget {
  const XtreamLoginScreen({super.key});
  @override
  State<XtreamLoginScreen> createState() => _XtreamLoginScreenState();
}

class _XtreamLoginScreenState extends State<XtreamLoginScreen> {
  final hostCtrl = TextEditingController();
  final userCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  List<Channel> channels = [];
  bool loading = false;

  Future<void> login() async {
    setState(() => loading = true);
    try {
      String host = hostCtrl.text.trim();
      if (!host.startsWith('http')) host = 'http://$host';
      if (host.endsWith('/')) host = host.substring(0, host.length - 1);
      final api = XtreamService(host: host, username: userCtrl.text.trim(), password: passCtrl.text.trim());
      final list = await api.getLiveStreams();
      setState(() { channels = list; loading = false; });
      if (list.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا توجد قنوات، تأكد من البيانات')));
      }
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('العبدي TV - Xtream')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: hostCtrl, decoration: const InputDecoration(labelText: 'السيرفر Host مثال: myserver.com:8080', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: userCtrl, decoration: const InputDecoration(labelText: 'اسم المستخدم Username', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'كلمة المرور Password', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, height: 50, child: ElevatedButton(onPressed: login, child: loading ? const CircularProgressIndicator(color: Colors.white) : const Text('دخول', style: TextStyle(fontSize: 18)))),
            const SizedBox(height: 16),
            Expanded(
              child: ListView.builder(
                itemCount: channels.length,
                itemBuilder: (c, i) {
                  final ch = channels[i];
                  return ListTile(
                    leading: ch.logo.isNotEmpty ? Image.network(ch.logo, width: 45, errorBuilder: (_, __, ___) => const Icon(Icons.tv)) : const Icon(Icons.tv),
                    title: Text(ch.name),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(channel: ch))),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
