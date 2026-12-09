// CoverArt.dart
// Author: Elijah 
// Date: 2026-12-08
// Edited by Elijah 2026-12-08: optional cover art picker
//
// A track's cover image. Tracks without cover art (and covers that are still
// loading or fail to load) show the default: a grey generic music note. Used by the Explore feed,
// the mini player and the full player.
import 'package:flutter/material.dart';
import 'package:tether_social/theme/TetherTheme.dart';

class CoverArt extends StatelessWidget {
  final String url;

  /// Fixed width and height. Leave null to fill the space it's given.
  final double? size;
  final double borderRadius;

  const CoverArt({super.key, required this.url, this.size, this.borderRadius = 8});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: TetherColors.border,
      alignment: Alignment.center,
      child: LayoutBuilder(
        builder: (context, c) => Icon(
          Icons.music_note_rounded,
          color: Colors.grey,
          size: (c.biggest.shortestSide * 0.4).clamp(16.0, 96.0),
        ),
      ),
    );

    final Widget image = url.isEmpty
        ? placeholder
        : Image.network(
            url,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : placeholder,
            errorBuilder: (context, error, stack) => placeholder,
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(width: size, height: size, child: image),
    );
  }
}
