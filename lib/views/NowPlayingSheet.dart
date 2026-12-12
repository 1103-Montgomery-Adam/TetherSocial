// NowPlayingSheet.dart
// Author: Elijah 
// Date: 2026-12-08
//
// The full player that slides up when the mini player is tapped: large cover
// art, song name, artist name, genre, a scrub bar and play/pause.
import 'package:flutter/material.dart';
import 'package:tether_social/theme/TetherTheme.dart';
import 'package:tether_social/viewmodels/ViewPostsViewModel.dart';
import 'package:tether_social/views/CoverArt.dart';

class NowPlayingSheet extends StatelessWidget {
  final ViewPostsViewModel viewModel;
  const NowPlayingSheet({super.key, required this.viewModel});

  /// Opens the full player over the current screen. Swipe down to close.
  static Future<void> show(BuildContext context, ViewPostsViewModel viewModel) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true, // lets the sheet be nearly full height
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: TetherColors.surface,
      builder: (_) => NowPlayingSheet(viewModel: viewModel),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final post = viewModel.currentPost;
        if (post == null) {
          // The track ended or the feed refreshed while the sheet was open.
          return const SizedBox(
            height: 200,
            child: Center(child: Text('Nothing playing')),
          );
        }
        final playing = viewModel.isCurrentPlaying;

        return SingleChildScrollView(
          // Small side margins, like a phone's lock-screen player.
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Fills the width edge to edge (minus the 16px margins), but
                  // never taller than about half the screen, so the song name,
                  // artist and controls always fit below it.
                  LayoutBuilder(
                    builder: (context, c) {
                      final maxByHeight = MediaQuery.sizeOf(context).height * 0.5;
                      final side = c.maxWidth < maxByHeight ? c.maxWidth : maxByHeight;
                      return Center(
                        child: CoverArt(url: post.coverArtUrl, size: side, borderRadius: 20),
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Text(
                    post.title.isEmpty ? 'Untitled' : post.title,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    post.artistName.isEmpty ? 'Unknown artist' : post.artistName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(color: TetherColors.accent),
                  ),
                  if (post.genre.isNotEmpty)
                    Text(
                      post.genre,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: TetherColors.textSecondary),
                    ),
                  const SizedBox(height: 16),
                  ValueListenableBuilder<PlaybackProgress>(
                    valueListenable: viewModel.progress,
                    builder: (context, p, _) => _SheetScrubBar(
                      progress: p,
                      onSeek: (d) => viewModel.seek(post, d),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: IconButton(
                      onPressed: () => viewModel.togglePlayback(post),
                      tooltip: playing ? 'Pause' : 'Play',
                      iconSize: 40,
                      style: IconButton.styleFrom(
                        backgroundColor: TetherColors.accent,
                        foregroundColor: Colors.white,
                        fixedSize: const Size(72, 72),
                      ),
                      icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                    ),
                  ),
                  if (post.lookingFor.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        const Icon(Icons.handshake_rounded,
                            size: 18, color: TetherColors.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(post.lookingFor,
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: TetherColors.textSecondary)),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Seek bar with elapsed and total time.
class _SheetScrubBar extends StatefulWidget {
  final PlaybackProgress progress;
  final ValueChanged<Duration> onSeek;
  const _SheetScrubBar({required this.progress, required this.onSeek});

  @override
  State<_SheetScrubBar> createState() => _SheetScrubBarState();
}

class _SheetScrubBarState extends State<_SheetScrubBar> {
  double? _dragMs; // thumb position while dragging

  static String _format(Duration d) {
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '${d.inMinutes}:$s';
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.progress.duration;
    final maxMs = (duration?.inMilliseconds ?? 0).toDouble();
    final canSeek = maxMs > 0;
    final posMs = canSeek
        ? (_dragMs ?? widget.progress.position.inMilliseconds.toDouble()).clamp(0.0, maxMs)
        : 0.0;
    final timeStyle = Theme.of(context)
        .textTheme
        .labelSmall
        ?.copyWith(color: TetherColors.textSecondary);

    return Column(
      children: [
        Slider(
          value: posMs,
          max: canSeek ? maxMs : 1,
          activeColor: TetherColors.accent,
          inactiveColor: TetherColors.border,
          onChanged: canSeek ? (v) => setState(() => _dragMs = v) : null,
          onChangeEnd: canSeek
              ? (v) {
                  widget.onSeek(Duration(milliseconds: v.round()));
                  setState(() => _dragMs = null);
                }
              : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(_format(Duration(milliseconds: posMs.round())), style: timeStyle),
              Text(duration == null ? '--:--' : _format(duration), style: timeStyle),
            ],
          ),
        ),
      ],
    );
  }
}
