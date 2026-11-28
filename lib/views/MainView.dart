//Adam Montgomery 11/28/2026
//This file was created with the help of Claude code!

import 'package:flutter/material.dart';
import 'package:tether_social/theme/TetherTheme.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/views/CreatePostView.dart';
import 'package:tether_social/views/UserAccountView.dart';
/// Root shell of the app: hosts the bottom navigation bar and swaps between
/// the Feed, Upload and Profile tabs.
class MainView extends StatefulWidget {
  final AuthService auth;
  const MainView({super.key, required this.auth});

  @override
  State<MainView> createState() => _MainViewState();
}

class _MainViewState extends State<MainView> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        // TODO: replace placeholders with DiscoverPostsView, CreatePostView
        // and UserAccountView as they are built.
        children: [ 
          const _PlaceholderTab(label: 'Explore'),
          CreatePostView(auth: widget.auth),
          UserAccountView(auth: widget.auth),

        ],
      ),
      // Colors and fonts come from TetherTheme.navigationBarTheme.
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: TetherColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_rounded),
              label: 'Explore',
            ),
            NavigationDestination(
              icon: _UploadIcon(selected: false),
              selectedIcon: _UploadIcon(selected: true),
              label: 'Upload',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_rounded),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

/// The "+" in a rounded square from the mockup: gray when idle, coral when selected.
class _UploadIcon extends StatelessWidget {
  final bool selected;
  const _UploadIcon({required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 28,
      decoration: BoxDecoration(
        color: selected ? TetherColors.accent : TetherColors.border,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.add_rounded,
        size: 22,
        color: selected ? Colors.white : TetherColors.textPrimary,
      ),
    );
  }
}

/// Temporary stand-in until each tab's real view exists.
class _PlaceholderTab extends StatelessWidget {
  final String label;
  const _PlaceholderTab({required this.label});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Text(label, style: Theme.of(context).textTheme.headlineMedium),
      ),
    );
  }
}
