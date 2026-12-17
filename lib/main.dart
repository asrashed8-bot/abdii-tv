import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/m3u_screen.dart';
import 'screens/xtream_login_screen.dart';

void main() => runApp(const AlabdiApp());

class AlabdiApp extends StatelessWidget {
  const AlabdiApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'العبدي TV',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0B0F),
        primaryColor: const Color(0xFFE50914),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0B0B0F)),
      ),
      initialRoute: '/',
      routes: {
        '/': (c) => const HomeScreen(),
        '/m3u': (c) => const M3uScreen(),
        '/xtream': (c) => const XtreamLoginScreen(),
      },
    );
  }
}
