class UserModel {
  final String uid;
  final String email;
  final String username;
  final String? photoUrl;
  final String bio;
  final String location;
  final List<String> skills;
  final List<String> interests;
  final double rating;
  final List<String> followers;
  final List<String> following;
  final bool isVerified;

  UserModel({
    required this.uid,
    required this.email,
    required this.username,
    this.photoUrl,
    this.bio = '',
    required this.location,
    this.skills = const [],
    this.interests = const [],
    this.rating = 0.0,
    this.followers = const [],
    this.following = const [],
    this.isVerified = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'username': username,
      'photoUrl': photoUrl,
      'bio': bio,
      'location': location,
      'skills': skills,
      'interests': interests,
      'rating': rating,
      'followers': followers,
      'following': following,
      'isVerified': isVerified,
    };
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      username: map['username'] ?? '',
      photoUrl: map['photoUrl'],
      bio: map['bio'] ?? '',
      location: map['location'] ?? '',
      skills: List<String>.from(map['skills'] ?? []),
      interests: List<String>.from(map['interests'] ?? []),
      rating: map['rating']?.toDouble() ?? 0.0,
      followers: List<String>.from(map['followers'] ?? []),
      following: List<String>.from(map['following'] ?? []),
      isVerified: map['isVerified'] ?? false,
    );
  }
}
