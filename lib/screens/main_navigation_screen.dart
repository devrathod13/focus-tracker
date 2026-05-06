import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'focus/focus_session_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'flows/flows_screen.dart';
import 'collab/collab_screen.dart';
import '../services/auth_service.dart';
import '../providers/focus_provider.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const FocusSessionScreen(),
    const FlowsScreen(),
    const CollabScreen(),
    const DashboardScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final focusProvider = Provider.of<FocusProvider>(context);
    final isFocusing = focusProvider.sessionState == SessionState.active ||
                       focusProvider.sessionState == SessionState.paused;

    return Scaffold(
      body: IndexedStack(
        index: isFocusing ? 0 : _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: isFocusing
          ? null
          : BottomNavigationBar(
              currentIndex: _currentIndex,
              onTap: (index) {
                setState(() {
                  _currentIndex = index;
                });
              },
              backgroundColor: const Color(0xFF121212),
              selectedItemColor: focusProvider.themeAccent,
              unselectedItemColor: Colors.grey,
              type: BottomNavigationBarType.fixed,
              items: const [
                BottomNavigationBarItem(
                  icon: Icon(Icons.timer_outlined),
                  activeIcon: Icon(Icons.timer),
                  label: 'Timer',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.offline_bolt_outlined),
                  activeIcon: Icon(Icons.offline_bolt),
                  label: 'Flows',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.groups_outlined),
                  activeIcon: Icon(Icons.groups),
                  label: 'Collab',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Icons.dashboard_outlined),
                  activeIcon: Icon(Icons.dashboard),
                  label: 'Dashboard',
                ),
              ],
            ),
    );
  }
}
