import 'package:flutter/material.dart';
import 'views/staff_view.dart';
import 'views/quiz_view.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const ModeSwitcher(),
    );
  }
}

// Mode switcher widget to toggle between drawing mode and quiz mode.
enum AppMode { draw, quiz }

class ModeSwitcher extends StatefulWidget {
  const ModeSwitcher({super.key});

  @override
  State<ModeSwitcher> createState() => _ModeSwitcherState();
}

class _ModeSwitcherState extends State<ModeSwitcher> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const Center(child: StaffView()),
    const Center(child: QuizView()),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: _pages,
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.brush), label: 'Draw'),
          BottomNavigationBarItem(icon: Icon(Icons.quiz), label: 'Quiz'),
        ],
      ),
    );
  }
}

// QuizView is implemented in lib/views/quiz_view.dart
