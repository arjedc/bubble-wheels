import 'package:cloud_firestore/cloud_firestore.dart';

class Booking {
  final String id;
  final String userId;
  final String providerId;
  final String serviceName;
  final DateTime dateTime;
  final String status; // pending, accepted, completed
  final double waterUsed; // Amount of water used in the booking

  Booking({
    required this.id,
    required this.userId,
    required this.providerId,
    required this.serviceName,
    required this.dateTime,
    required this.status,
    required this.waterUsed,
  });

  // Convert Firestore Document to Booking Object
  factory Booking.fromMap(Map<String, dynamic> data, String documentId) {
    return Booking(
      id: documentId,
      userId: data['userId'] ?? '',
      providerId: data['providerId'] ?? '',
      serviceName: data['serviceName'] ?? '',
      dateTime: (data['dateTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
      status: data['status'] ?? 'pending',
      waterUsed: (data['waterUsed'] as num?)?.toDouble() ?? 0.0,
    );
  }

  // Convert Booking Object to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'providerId': providerId,
      'serviceName': serviceName,
      'dateTime': dateTime,
      'status': status,
      'waterUsed': waterUsed,
    };
  }
}