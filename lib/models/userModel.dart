import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String name;
  final String username;
  final String phoneNumber;
  final String userID;

  UserModel({
    required this.name,
    required this.username,
    required this.phoneNumber,
    required this.userID,
  });

  // Factory constructor to create UserModel from Firestore document
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return UserModel(
      name: data['fullName'] ?? '',
      username: data['username'] ?? '',
      phoneNumber: data['phoneNumber'] ?? '',
      userID: doc.id,
    );
  }

  // Factory constructor to create UserModel from Map
  factory UserModel.fromMap(Map<String, dynamic> map, String docId) {
    return UserModel(
      name: map['fullName'] ?? '',
      username: map['username'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      userID: docId,
    );
  }

  // Convert UserModel to Map (useful if you need to update data)
  Map<String, dynamic> toMap() {
    return {'name': name, 'username': username, 'phoneNumber': phoneNumber};
  }
}
