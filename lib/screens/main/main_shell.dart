import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/user_profile.dart';
import '../../widgets/app_navigation_frame.dart';
import '../leaderboard/leaderboard_screen.dart';
import 'home_screen.dart';
import 'room_list_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  UserProfile? _profile;
  void _select(int index) {
    if (_index == index) return;
    HapticFeedback.selectionClick();
    setState(() => _index = index);
  }

  void _profileChanged(UserProfile profile) =>
      setState(() => _profile = profile);
  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: AppNavigationFrame(
      selectedIndex: _index,
      onSelected: _select,
      child: IndexedStack(
        index: _index,
        children: [
          HomeScreen(
            sharedProfile: _profile,
            onProfileChanged: _profileChanged,
            onExplore: () => _select(1),
          ),
          RoomListScreen(
            userProfile: _profile,
            onProfileChanged: _profileChanged,
          ),
          const LeaderboardScreen(),
        ],
      ),
    ),
  );
}
