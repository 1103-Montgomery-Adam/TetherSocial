// HomeViewModel.dart
// Author: Elijah Gutierrez
// Date: 2026-11-18
// Home feed plus the community rule: a new member must interact with other
// artists' posts (like or comment) before they can post their own work.
// The feed is SAMPLE DATA until there's a posts service to read from.
import 'package:flutter/foundation.dart';
import 'package:tether_social/services/AuthService.dart';

class FeedPost {
  final String id;
  final String artistName;
  final String title;
  final String genre;
  final String lookingFor; // collaboration ask, e.g. "Need a bassist"
  int likes;
  bool likedByMe = false;
  final List<String> comments = [];

  FeedPost({
    required this.id,
    required this.artistName,
    required this.title,
    required this.genre,
    required this.lookingFor,
    this.likes = 0,
  });
}

class HomeViewModel extends ChangeNotifier {
  final AuthService _auth;
  HomeViewModel(this._auth);

  /// How many posts a new member has to engage with before posting.
  static const int interactionsToUnlock = 3;

  // Posts this member has liked or commented on (each post counts once).
  final Set<String> _engagedPostIds = {};

  final List<FeedPost> posts = [
    FeedPost(id: 'p1', artistName: 'Maya Torres', title: 'Desert Lights (demo)', genre: 'Indie folk', lookingFor: 'Looking for a cellist', likes: 12),
    FeedPost(id: 'p2', artistName: 'DJ Okafor', title: 'Late Shift', genre: 'House', lookingFor: 'Want vocals on the hook', likes: 30),
    FeedPost(id: 'p3', artistName: 'The Low Tides', title: 'Harbor Song', genre: 'Surf rock', lookingFor: 'Feedback on the mix', likes: 7),
    FeedPost(id: 'p4', artistName: 'Ren Ishikawa', title: 'Paper Cranes', genre: 'Lo-fi piano', lookingFor: 'Open to remixes', likes: 18),
  ];

  String get displayName => _auth.currentUser?.displayName ?? 'Artist';

  int get interactionCount => _engagedPostIds.length;
  bool get canPost => interactionCount >= interactionsToUnlock;
  int get interactionsLeft =>
      canPost ? 0 : interactionsToUnlock - interactionCount;
  double get unlockProgress =>
      (interactionCount / interactionsToUnlock).clamp(0.0, 1.0);

  void toggleLike(FeedPost post) {
    post.likedByMe = !post.likedByMe;
    post.likes += post.likedByMe ? 1 : -1;
    if (post.likedByMe) _engagedPostIds.add(post.id);
    notifyListeners();
  }

  void addComment(FeedPost post, String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    post.comments.add(t);
    _engagedPostIds.add(post.id);
    notifyListeners();
  }

  Future<void> signOut() => _auth.signOut();
}
