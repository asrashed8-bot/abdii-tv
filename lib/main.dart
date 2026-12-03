import 'package:flutter/material.dart';

void main() => runApp(AlabdiTV());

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
  String selectedCategory = 'الكل';
  List<String> categories = ['الكل', 'بث مباشر', 'افلام', 'مسلسلات'];
  List<String> channels = ['قناة الجزيرة', 'MBC 1', 'beIN Sports', 'قناة العربية', 'Netflix', 'Shahid'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.black, title: Text('العبدي TV')),
      body: Column(children: [
        Container(
          height: 50,
          child: ListView(scrollDirection: Axis.horizontal, children: categories.map((cat) => Padding(
            padding: EdgeInsets.all(4),
            child: ChoiceChip(label: Text(cat), selected: selectedCategory == cat, selectedColor: Colors.orange, onSelected: (_) => setState(() => selectedCategory = cat)),
          )).toList()),
        ),
        Expanded(child: GridView.builder(
          padding: EdgeInsets.all(12),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 0.7, crossAxisSpacing: 10, mainAxisSpacing: 10),
          itemCount: channels.length,
          itemBuilder: (_, i) => Column(children: [
            Expanded(child: Container(decoration: BoxDecoration(color: Colors.grey[800], borderRadius: BorderRadius.circular(12)), child: Center(child: Icon(Icons.tv, size: 40, color: Colors.orange)))),
            SizedBox(height: 5),
            Text(channels[i], style: TextStyle(fontSize: 12)),
          ]),
        )),
      ]),
      bottomNavigationBar: BottomNavigationBar(backgroundColor: Colors.black, selectedItemColor: Colors.orange, unselectedItemColor: Colors.grey, items: [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'مسكن'),
        BottomNavigationBarItem(icon: Icon(Icons.tv), label: 'بث مباشر'),
        BottomNavigationBarItem(icon: Icon(Icons.movie), label: 'افلام'),
      ]),
    );
  }
}
