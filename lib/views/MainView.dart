//Adam Montgomery 11/28/2026
//This file was created with the help of Claude code!
// Edited by Elijah 2026-12-08: mini player above the tab bar

import 'package:flutter/material.dart';
import 'package:tether_social/services/DemoAudioService.dart';
import 'package:tether_social/services/PromptService.dart';
import 'package:tether_social/theme/TetherTheme.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/viewmodels/PromptPageViewModel.dart';
import 'package:tether_social/viewmodels/ViewPostsViewModel.dart';
import 'package:tether_social/views/CreatePostView.dart';
import 'package:tether_social/views/DiscoverPostsView.dart';
import 'package:tether_social/views/PromptPageView.dart';
import 'package:tether_social/views/MiniPlayerBar.dart';
import 'package:tether_social/views/UserAccountView.dart';

/// Root shell of the app: hosts the bottom navigation bar and swaps between
/// the Feed, Prompt, Upload and Profile tabs.
class MainView extends StatefulWidget {
  final AuthService auth;
  const MainView({super.key, required this.auth});

  @override
  State<MainView> createState() => _MainViewState();
}

class _MainViewState extends State<MainView> {
  int _selectedIndex = 0;

  // Created once and kept for the app's lifetime so the feed survives tab switches.
  final ViewPostsViewModel _viewPostsViewModel = ViewPostsViewModel(DemoAudioService());
  // `late` because it needs widget.auth, which isn't available until initState.
  late final PromptPageViewModel _promptPageViewModel;

  @override
  void initState() {
    super.initState();
    _promptPageViewModel = PromptPageViewModel(PromptService(), widget.auth);
  }

  @override
  void dispose() {
    _viewPostsViewModel.dispose();
    _promptPageViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DiscoverPostsView(viewModel: _viewPostsViewModel),
          PromptPageView(viewModel: _promptPageViewModel),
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
              icon: Icon(Icons.forum_rounded),
              label: 'Prompt',
            ),
            NavigationDestination(
              icon: _UploadIcon(selected: false),
              selectedIcon: _UploadIcon(selected: true),
              label: 'Upload',
      // Mini player (only while a track is loaded) sits above the tab bar, so
      // it stays visible on every tab.
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          MiniPlayerBar(viewModel: _viewPostsViewModel),
          // Colors and fonts come from TetherTheme.navigationBarTheme.
          DecoratedBox(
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
        ],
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