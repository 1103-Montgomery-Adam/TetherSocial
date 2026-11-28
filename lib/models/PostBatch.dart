//Adam Montgomery 11/28/2026
//This file was created with the help of Claude code!

import 'Post.dart';

/// One page of fully downloaded posts, plus what's needed to fetch the next page.
class PostBatch {
  /// Posts whose metadata, audio and key were all retrieved successfully.
  /// May contain fewer posts than requested if some failed to download.
  final List<Post> posts;

  /// Pass this as `startAfterPostId` to fetch the next page.
  /// Null when nothing was fetched.
  final String? nextCursor;

  /// False once the end of the feed has been reached.
  final bool hasMore;

  const PostBatch({
    required this.posts,
    required this.nextCursor,
    required this.hasMore,
  });
}
