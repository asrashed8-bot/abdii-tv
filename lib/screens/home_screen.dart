import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A1A2E), Color(0xFF0B0B0F)],
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Icon(Icons.live_tv, size: 90, color: Colors.red),
              const SizedBox(height: 16),
              const Text('العبدي TV', style: TextStyle(fontSize: 38, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 8),
              const Text('Welcome to the World of\nEntertainment', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, color: Colors.white70)),
              const SizedBox(height: 40),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 2.8,
                  children: [
                    _btn(context, 'XTREAM API', '/xtream', Icons.api),
                    _btn(context, 'M3U LINK', '/m3u', Icons.link),
                    _btn(context, 'LOCAL MEDIA', '/m3u', Icons.folder),
                    _btn(context, 'FAVORITES', '/m3u', Icons.favorite),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              const Text('V 1.0.0', style: TextStyle(color: Colors.white38)),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _btn(BuildContext ctx, String t, String r, IconData icon) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      onPressed: () => Navigator.pushNamed(ctx, r),
      icon: Icon(icon, size: 20),
      label: Text(t, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}
