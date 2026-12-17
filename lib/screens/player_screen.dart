import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import '../models/channel.dart';

class PlayerScreen extends StatefulWidget {
  final Channel channel;
  const PlayerScreen({super.key, required this.channel});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  VideoPlayerController? _vc;
  ChewieController? _chewie;
  @override
  void initState() {
    super.initState();
    _vc = VideoPlayerController.networkUrl(Uri.parse(widget.channel.url));
    _vc!.initialize().then((_) {
      _chewie = ChewieController(videoPlayerController: _vc!, autoPlay: true, isLive: true, allowFullScreen: true, showControls: true);
      setState(() {});
    }).catchError((e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('لا يمكن تشغيل القناة: $e')));
    });
  }
  @override
  void dispose() { _vc?.dispose(); _chewie?.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(title: Text(widget.channel.name)),
      body: Center(child: _chewie != null ? Chewie(controller: _chewie!) : const CircularProgressIndicator()),
    );
  }
}
