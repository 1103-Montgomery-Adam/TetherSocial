// ProfileService.dart
// Author: Elijah 
// Date: 2026-11-28
//
// Model layer for an artist's public profile and their app settings.
// The display name and email live in AuthService; everything else is here.
//
// THIS IS A TEMPORARY STUB: profiles are kept in memory and lost on refresh.
// When ready, swap each body for the Firestore call in its comment
// (collection 'users', one document per uid). The viewmodel won't change.

class UserProfile {
  final String uid;
  final String bio;
  final List<String> instruments; // e.g. ['Guitar', 'Vocals']
  final List<String> genres;
  final bool openToCollab; // shows a "Open to collabs" badge on the profile
  final bool privateProfile; // only people they follow can see their tracks
  final bool notificationsOn;

  const UserProfile({
    required this.uid,
    this.bio = '',
    this.instruments = const [],
    this.genres = const [],
    this.openToCollab = true,
    this.privateProfile = false,
    this.notificationsOn = true,
  });

  UserProfile copyWith({
    String? bio,
    List<String>? instruments,
    List<String>? genres,
    bool? openToCollab,
    bool? privateProfile,
    bool? notificationsOn,
  }) {
    return UserProfile(
      uid: uid,
      bio: bio ?? this.bio,
      instruments: instruments ?? this.instruments,
      genres: genres ?? this.genres,
      openToCollab: openToCollab ?? this.openToCollab,
      privateProfile: privateProfile ?? this.privateProfile,
      notificationsOn: notificationsOn ?? this.notificationsOn,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'bio': bio,
        'instruments': instruments,
        'genres': genres,
        'openToCollab': openToCollab,
        'privateProfile': privateProfile,
        'notificationsOn': notificationsOn,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        uid: json['uid'] ?? '',
        bio: json['bio'] ?? '',
        instruments: List<String>.from(json['instruments'] ?? const []),
        genres: List<String>.from(json['genres'] ?? const []),
        openToCollab: json['openToCollab'] ?? true,
        privateProfile: json['privateProfile'] ?? false,
        notificationsOn: json['notificationsOn'] ?? true,
      );
}

class ProfileService {
  // STUB storage: uid -> profile
  static final Map<String, UserProfile> _fakeDb = {};

  // Firebase: final snap = await FirebaseFirestore.instance.collection('users').doc(uid).get();
  //           return snap.exists ? UserProfile.fromJson(snap.data()!) : UserProfile(uid: uid);
  Future<UserProfile> getProfile(String uid) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _fakeDb[uid] ?? UserProfile(uid: uid);
  }

  // Firebase: await FirebaseFirestore.instance.collection('users').doc(profile.uid)
  //               .set(profile.toJson(), SetOptions(merge: true));
  Future<void> saveProfile(UserProfile profile) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _fakeDb[profile.uid] = profile;
  }

  // Firebase: await FirebaseFirestore.instance.collection('users').doc(uid).delete();
  Future<void> deleteProfile(String uid) async {
    _fakeDb.remove(uid);
  }
}
