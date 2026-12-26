class UserModel {
  final String uid;
  final String username;

  UserModel({required this.uid, required this.username});

  Map<String, dynamic> toMap() {
    return {'uid': uid, 'username': username};
  }

  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      username: map['username'] ?? 'Utilisateur',
    );
  }
}
