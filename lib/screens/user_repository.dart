import 'package:cloud_firestore/cloud_firestore.dart';

class UserRepository {
  final CollectionReference _users =
      FirebaseFirestore.instance.collection('users');

  Future<void> saveUserData({
    required String uid,
    required String email,
    required String fullName,
    required String imageUrl,
  }) async {
    await _users.doc(uid).set({
      'uid': uid,
      'email': email,
      'fullName': fullName,
      'imageUrl': imageUrl,
    });
  }

  Future<DocumentSnapshot> getUserData(String uid) async {
    return await _users.doc(uid).get();
  }
}
