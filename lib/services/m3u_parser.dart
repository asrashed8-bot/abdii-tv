import '../models/channel.dart';

List<Channel> parseM3U(String content) {
  List<Channel> channels = [];
  final lines = content.split('\n');
  String name = '', logo = '', group = 'عام';

  for (int i = 0; i < lines.length; i++) {
    final line = lines[i].trim();
    if (line.startsWith('#EXTINF')) {
      final logoMatch = RegExp(r'tvg-logo="([^"]*)"').firstMatch(line);
      final groupMatch = RegExp(r'group-title="([^"]*)"').firstMatch(line);
      logo = logoMatch?.group(1) ?? '';
      group = groupMatch?.group(1) ?? 'عام';
      name = line.split(',').last.trim();
    } else if (line.startsWith('http') && name.isNotEmpty) {
      channels.add(Channel(name: name, url: line, logo: logo, group: group));
      name = '';
    }
  }
  return channels;
}
