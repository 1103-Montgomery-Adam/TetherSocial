// UserAccountView.dart
// Author: Elijah 
// Date: 2026-11-28
//
// The Profile tab in MainView: profile header, the user's tracks, and settings.
import 'package:flutter/material.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/viewmodels/UserAccountViewModel.dart';
import 'package:tether_social/views/EditProfileView.dart';

class UserAccountView extends StatefulWidget {
  final AuthService auth;
  const UserAccountView({super.key, required this.auth});

  @override
  State<UserAccountView> createState() => _UserAccountViewState();
}

class _UserAccountViewState extends State<UserAccountView> {
  late final UserAccountViewModel _viewModel = UserAccountViewModel(widget.auth);

  @override
  void initState() {
    super.initState();
    _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _openEditProfile() {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => EditProfileView(viewModel: _viewModel),
    ));
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your account?'),
        content: const Text(
            'This removes your profile and signs you out. It can\'t be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) await _viewModel.deleteAccount();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, child) {
        final profile = _viewModel.profile;

        if (profile == null) {
          return SafeArea(
            child: Center(
              child: _viewModel.isLoading
                  ? const CircularProgressIndicator()
                  : TextButton(onPressed: _viewModel.load, child: const Text('Retry')),
            ),
          );
        }

        return SafeArea(
          child: RefreshIndicator(
            onRefresh: _viewModel.load, // pull down to refresh
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    // ----- Profile header -----
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          child: Text(_viewModel.initial,
                              style: theme.textTheme.headlineMedium),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_viewModel.displayName,
                                  style: theme.textTheme.headlineSmall),
                              Text(_viewModel.email, style: theme.textTheme.bodySmall),
                              if (profile.openToCollab)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Chip(
                                    avatar: const Icon(Icons.handshake_rounded, size: 16),
                                    label: const Text('Open to collabs'),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh',
                          icon: const Icon(Icons.refresh_rounded),
                          onPressed: _viewModel.isLoading ? null : _viewModel.load,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(profile.bio.isEmpty ? 'No bio yet.' : profile.bio),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final i in profile.instruments)
                          Chip(avatar: const Icon(Icons.piano_rounded, size: 16), label: Text(i)),
                        for (final g in profile.genres) Chip(label: Text(g)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _openEditProfile,
                      icon: const Icon(Icons.edit_rounded),
                      label: const Text('Edit profile'),
                    ),

                    // ----- My tracks -----
                    const SizedBox(height: 28),
                    Text('My tracks', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 8),
                    if (_viewModel.tracks.isEmpty)
                      const Text('Nothing posted yet. Share a track from the Upload tab.')
                    else
                      for (final t in _viewModel.tracks)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.music_note_rounded),
                            title: Text(t.title),
                            subtitle: Text(t.lookingFor.isEmpty
                                ? t.genre
                                : '${t.genre} · ${t.lookingFor}'),
                          ),
                        ),

                    // ----- Settings -----
                    const SizedBox(height: 28),
                    Text('Settings', style: theme.textTheme.titleLarge),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Open to collaborations'),
                      subtitle: const Text('Show other artists you\'re up for working together.'),
                      value: profile.openToCollab,
                      onChanged: _viewModel.setOpenToCollab,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Private profile'),
                      subtitle: const Text('Only people you follow can see your tracks.'),
                      value: profile.privateProfile,
                      onChanged: _viewModel.setPrivateProfile,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Notifications'),
                      value: profile.notificationsOn,
                      onChanged: _viewModel.setNotifications,
                    ),
                    const ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.shield_rounded),
                      title: Text('AI protection is always on'),
                      subtitle: Text('Your tracks are never shared for AI training or scraping.'),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.lock_reset_rounded),
                      title: const Text('Change password'),
                      subtitle: const Text('We\'ll email you a reset link.'),
                      onTap: _viewModel.sendPasswordReset,
                    ),

                    // ----- Status -----
                    if (_viewModel.error != null)
                      Text(_viewModel.error!, style: TextStyle(color: theme.colorScheme.error)),
                    if (_viewModel.info != null)
                      Text(_viewModel.info!, style: TextStyle(color: theme.colorScheme.primary)),

                    // ----- Account -----
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _viewModel.isSaving ? null : _viewModel.signOut,
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Sign out'),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _viewModel.isSaving ? null : _confirmDelete,
                      style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                      child: const Text('Delete account'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
