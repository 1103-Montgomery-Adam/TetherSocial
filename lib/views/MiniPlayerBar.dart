// MiniPlayerBar.dart
// Author: Elijah
// Date: 2026-12-08
//
// The bar above the tab bar while a track is loaded: small cover art, song
// name, artist, and play/pause. Tap it to open the full player.
// It reads the Explore feed's viewmodel, which owns the audio player.
import 'package:flutter/material.dart';
import 'package:tether_social/theme/TetherTheme.dart';
import 'package:tether_social/viewmodels/ViewPostsViewModel.dart';
import 'package:tether_social/views/CoverArt.dart';
import 'package:tether_social/views/NowPlayingSheet.dart';

class MiniPlayerBar extends StatelessWidget {
  final ViewPostsViewModel viewModel;
  const MiniPlayerBar({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final post = viewModel.currentPost;
        if (post == null) return const SizedBox.shrink(); // nothing loaded

        final playing = viewModel.isCurrentPlaying;
        return Material(
          color: TetherColors.surface,
          child: InkWell(
            onTap: () => NowPlayingSheet.show(context, viewModel),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Thin progress line along the top of the bar.
                ValueListenableBuilder<PlaybackProgress>(
                  valueListenable: viewModel.progress,
                  builder: (context, p, _) {
                    final total = p.duration?.inMilliseconds ?? 0;
                    return LinearProgressIndicator(
                      value: total > 0 ? p.position.inMilliseconds / total : 0,
                      minHeight: 2,
                      color: TetherColors.accent,
                      backgroundColor: TetherColors.border,
                    );
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                  child: Row(
                    children: [
                      CoverArt(url: post.coverArtUrl, size: 44, borderRadius: 6),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              post.title.isEmpty ? 'Untitled' : post.title,
                              style: theme.textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (post.artistName.isNotEmpty)
                              Text(
                                post.artistName,
                                style: theme.textTheme.bodySmall
                                    ?.copyWith(color: TetherColors.textSecondary),
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: playing ? 'Pause' : 'Play',
                        icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        color: TetherColors.textPrimary,
                        onPressed: () => viewModel.togglePlayback(post),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
