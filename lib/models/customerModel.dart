import 'package:cloud_firestore/cloud_firestore.dart';

class CustomerModel {
  final String outletName;
  final String address;
  final String mobileNumber;
  final String type;
  final String ownerName;
  final String photoUrl;
  final GeoPoint coordinates;
  final String routeName;
  final String routeID;
  final String repID;
  final String repName;
  final String customerID;
  final DateTime createdAt;

  CustomerModel({
    required this.outletName,
    required this.address,
    required this.mobileNumber,
    required this.type,
    required this.ownerName,
    required this.photoUrl,
    required this.coordinates,
    required this.routeName,
    required this.routeID,
    required this.repID,
    required this.repName,
    required this.customerID,
    required this.createdAt,
  });

  // Factory constructor to create CustomerModel from Firestore document
  factory CustomerModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return CustomerModel(
      outletName: data['outletName'] ?? '',
      address: data['address'] ?? '',
      mobileNumber: data['mobileNumber'] ?? '',
      type: data['type'] ?? '',
      ownerName: data['ownerName'] ?? '',
      photoUrl: data['photoUrl'] ?? '',
      coordinates: data['coordinates'] ?? const GeoPoint(0, 0),
      routeName: data['routeName'] ?? '',
      routeID: data['routeID'] ?? '',
      repID: data['repID'] ?? '',
      repName: data['repName'] ?? '',
      customerID: doc.id,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  // Convert CustomerModel to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'outletName': outletName,
      'address': address,
      'mobileNumber': mobileNumber,
      'type': type,
      'ownerName': ownerName,
      'photoUrl': photoUrl,
      'coordinates': coordinates,
      'routeName': routeName,
      'routeID': routeID,
      'repID': repID,
      'repName': repName,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
