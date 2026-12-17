import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/channel.dart';

class XtreamService {
  final String host;
  final String username;
  final String password;

  XtreamService({required this.host, required this.username, required this.password});

  String get base => '$host/player_api.php?username=$username&password=$password';

  Future<List<Channel>> getLiveStreams() async {
    final res = await http.get(Uri.parse('$base&action=get_live_streams'));
    final data = json.decode(res.body) as List;
    return data.map((e) {
      return Channel(
        name: e['name'] ?? 'قناة',
        url: '$host/$username/$password/${e['stream_id']}',
        logo: e['stream_icon'] ?? '',
        group: e['category_id']?.toString() ?? 'عام',
      );
    }).toList();
  }

  Future<List<Channel>> getVodStreams() async {
    final res = await http.get(Uri.parse('$base&action=get_vod_streams'));
    final data = json.decode(res.body) as List;
    return data.map((e) {
      return Channel(
        name: e['name'] ?? 'فيلم',
        url: '$host/movie/$username/$password/${e['stream_id']}.${e['container_extension'] ?? 'mp4'}',
        logo: e['stream_icon'] ?? '',
        group: 'أفلام',
      );
    }).toList();
  }

  Future<List<Channel>> getSeriesStreams() async {
    final res = await http.get(Uri.parse('$base&action=get_series'));
    final data = json.decode(res.body) as List;
    return data.map((e) {
      return Channel(
        name: e['name'] ?? 'مسلسل',
        url: '$host/series/$username/$password/${e['series_id']}',
        logo: e['cover'] ?? '',
        group: 'مسلسلات',
      );
    }).toList();
  }
}
