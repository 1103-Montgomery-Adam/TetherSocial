//Adam Montgomery 11/28/2026
//This file was created with the help of Claude code!

import 'package:flutter/material.dart';
import 'package:tether_social/models/Post.dart';
import 'package:tether_social/theme/TetherTheme.dart';
import 'package:tether_social/viewmodels/ViewPostsViewModel.dart';

/// Explore/feed tab: shows published posts with a play/pause button each.
/// Posts come from [viewModel]; this view only displays them.
class DiscoverPostsView extends StatefulWidget {
  final ViewPostsViewModel viewModel;
  const DiscoverPostsView({super.key, required this.viewModel});

  @override
  State<DiscoverPostsView> createState() => _DiscoverPostsViewState();
}

class _DiscoverPostsViewState extends State<DiscoverPostsView> {
  /// Start loading the next page when the user is this close to the bottom.
  static const double _loadMoreThreshold = 300;

  ViewPostsViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    // Load the first page when the view first appears.
    if (_viewModel.posts.isEmpty) _viewModel.loadMorePosts();
  }

  /// Infinite scroll: request the next page as the user nears the bottom.
  bool _onScroll(ScrollNotification notification) {
    if (notification.metrics.extentAfter < _loadMoreThreshold) {
      _viewModel.loadMorePosts(); // no-op if already loading or at the end
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              'Explore',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            // Rebuilds whenever the view model calls notifyListeners().
            child: ListenableBuilder(
              listenable: _viewModel,
              builder: (context, _) => RefreshIndicator(
                onRefresh: _viewModel.refresh,
                color: TetherColors.accent,
                backgroundColor: TetherColors.surface,
                child: _buildFeed(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeed() {
    final posts = _viewModel.posts;

    // Nothing loaded yet: show a full-screen state instead of a list.
    // These are scrollable so pull-to-refresh still works on them.
    if (posts.isEmpty) {
      final Widget message;
      if (_viewModel.isLoading) {
        message = const CircularProgressIndicator(color: TetherColors.accent);
      } else if (_viewModel.errorMessage != null) {
        message = _ErrorMessage(
          message: _viewModel.errorMessage!,
          onRetry: _viewModel.loadMorePosts,
        );
      } else {
        message = const _EmptyFeed();
      }
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: constraints.maxHeight,
            child: Center(child: message),
          ),
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        // One extra row at the end for the loading spinner / error footer.
        itemCount: posts.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          if (index == posts.length) return _buildFooter();
          final post = posts[index];
          return _PostCard(
            post: post,
            isPlaying: _viewModel.isPlaying(post),
            isAudioLoading: _viewModel.isAudioLoading(post),
            hasAudioError: _viewModel.hasAudioError(post),
            onPlayPressed: () => _viewModel.togglePlayback(post),
          );
        },
      ),
    );
  }

  /// Bottom of the list: spinner while loading more, retry on error.
  Widget _buildFooter() {
    if (_viewModel.isLoading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: CircularProgressIndicator(color: TetherColors.accent),
        ),
      );
    }
    if (_viewModel.errorMessage != null) {
      return _ErrorMessage(
        message: _viewModel.errorMessage!,
        onRetry: _viewModel.loadMorePosts,
      );
    }
    return const SizedBox.shrink();
  }
}

/// Error text with a Retry button.
class _ErrorMessage extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorMessage({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: TetherColors.textSecondary),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(foregroundColor: TetherColors.accent),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

/// One post in the feed: poster name and a play/pause button.
class _PostCard extends StatelessWidget {
  final Post post;
  final bool isPlaying;
  final bool isAudioLoading;
  final bool hasAudioError;
  final VoidCallback onPlayPressed;

  const _PostCard({
    required this.post,
    required this.isPlaying,
    required this.isAudioLoading,
    required this.hasAudioError,
    required this.onPlayPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: TetherColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _PlayButton(
            isPlaying: isPlaying,
            isLoading: isAudioLoading,
            onPressed: onPlayPressed,
          ),
          const SizedBox(width: 12),
                    Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  post.title.isEmpty ? 'Untitled' : post.title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis,
                ),
                if (post.genre.isNotEmpty)
                  Text(
                    post.genre,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: TetherColors.textSecondary),
                    overflow: TextOverflow.ellipsis,
                  ),
                if (hasAudioError)
                  Text(
                    "Couldn't load audio. Tap play to retry.",
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: TetherColors.error),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Round play/pause button from the mockup: coral with a pause icon while
/// playing, dark gray with a play icon while paused, and a spinner while the
/// audio downloads (tapping the spinner cancels).
class _PlayButton extends StatelessWidget {
  final bool isPlaying;
  final bool isLoading;
  final VoidCallback onPressed;

  const _PlayButton({
    required this.isPlaying,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final bool active = isPlaying || isLoading;
    return IconButton(
      onPressed: onPressed,
      tooltip: isLoading ? 'Cancel' : (isPlaying ? 'Pause' : 'Play'),
      style: IconButton.styleFrom(
        backgroundColor: active ? TetherColors.accent : TetherColors.border,
        foregroundColor: active ? Colors.white : TetherColors.textPrimary,
        fixedSize: const Size(44, 44),
      ),
      icon: isLoading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
            )
          : Icon(isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
    );
  }
}

/// Shown when there are no posts to display.
class _EmptyFeed extends StatelessWidget {
  const _EmptyFeed();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        'No posts yet',
        style: Theme.of(context)
            .textTheme
            .bodyLarge
            ?.copyWith(color: TetherColors.textSecondary),
      ),
    );
  }
}
