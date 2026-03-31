import 'package:flutter/material.dart';

import 'package:eios/presentation/screens/attendance_code/attendance_code_screen.dart';
import 'package:eios/presentation/screens/discipline/discipline_screen.dart';
import 'package:eios/presentation/screens/tests/tests_screen.dart';
import 'package:eios/presentation/screens/timetable/timetable_screen.dart';

import 'profile/profile_screen.dart';

class TabsScreen extends StatefulWidget {
  const TabsScreen({super.key});

  @override
  State<TabsScreen> createState() => _TabsScreenState();
}

class _TabsScreenState extends State<TabsScreen> {
  static const _attendanceIndex = 0;
  static const _testsIndex = 1;
  static const _timetableIndex = 2;
  static const _disciplineIndex = 3;
  static const _profileIndex = 4;

  int _currentIndex = _timetableIndex;
  final Map<int, Widget> _loadedPages = {};

  @override
  void initState() {
    super.initState();
    _loadPage(_currentIndex);
  }

  void _loadPage(int index) {
    if (_loadedPages.containsKey(index)) return;

    switch (index) {
      case _testsIndex:
        _loadedPages[_testsIndex] = const TestsScreen();
        break;
      case _timetableIndex:
        _loadedPages[_timetableIndex] = const TimeTableScreen();
        break;
      case _disciplineIndex:
        _loadedPages[_disciplineIndex] = const DisciplineListScreen();
        break;
      case _profileIndex:
        _loadedPages[_profileIndex] = const ProfileScreen();
        break;
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
      _loadPage(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).primaryColor;

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          AttendanceCodeScreen(isActive: _currentIndex == _attendanceIndex),
          _loadedPages[_testsIndex] ??
              const Center(child: CircularProgressIndicator()),
          _loadedPages[_timetableIndex] ??
              const Center(child: CircularProgressIndicator()),
          _loadedPages[_disciplineIndex] ??
              const Center(child: CircularProgressIndicator()),
          _loadedPages[_profileIndex] ??
              const Center(child: CircularProgressIndicator()),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        showSelectedLabels: false,
        showUnselectedLabels: false,
        onTap: _onTabTapped,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.qr_code_scanner),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.fact_check_outlined),
            label: '',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.event_note_rounded),
            label: '',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.book), label: ''),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: ''),
        ],
      ),
    );
  }
}
