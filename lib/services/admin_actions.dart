import 'package:cloud_firestore/cloud_firestore.dart';

class AdminActions {
  /// Delete an owner and all their services
  static Future<void> deleteOwner(String ownerId) async {
    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();

      // Collect all services belonging to this owner
      var services = await firestore
          .collection('services')
          .where('providerId', isEqualTo: ownerId)
          .get();
      
      for (var doc in services.docs) {
        batch.delete(doc.reference);
      }

      // Collect all bookings for this owner
      var bookings = await firestore
          .collection('bookings')
          .where('providerId', isEqualTo: ownerId)
          .get();
      
      for (var doc in bookings.docs) {
        batch.delete(doc.reference);
      }

      // Add user account deletion to batch
      batch.delete(firestore.collection('users').doc(ownerId));

      // Commit all deletes in a single batch operation
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') {
        throw Exception(
          'Permission denied: You do not have the necessary permissions to delete owner accounts. '
          'Please ensure your admin role has delete permissions in Firestore security rules.'
        );
      } else if (e.code == 'not-found') {
        throw Exception('Owner account not found or already deleted');
      } else {
        throw Exception('Error deleting owner: ${e.message}');
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Disable an owner with a reason
  static Future<void> disableOwner(String ownerId, String reason) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
        'accountStatus': 'disabled',
        'disabledReason': reason,
        'disabledAt': Timestamp.now(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Re-enable an owner
  static Future<void> enableOwner(String ownerId) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
        'accountStatus': 'active',
        'disabledReason': null,
        'disabledAt': null,
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Extend payment due date
  static Future<void> extendPaymentDue(String ownerId, int monthsToAdd) async {
    try {
      DateTime nextDate = DateTime.now().add(Duration(days: 30 * monthsToAdd));
      await FirebaseFirestore.instance.collection('users').doc(ownerId).update({
        'nextPaymentDue': Timestamp.fromDate(nextDate),
        'accountStatus': 'active',
        'lastPaymentDate': Timestamp.now(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Approve an owner/customer request
  static Future<void> approveOwnerRequest(String userId, String requestId) async {
    try {
      final firestore = FirebaseFirestore.instance;
      
      // Determine which collection the request belongs to
      final ownerReq = await firestore.collection('owner_requests').doc(requestId).get();
      final isOwnerRequest = ownerReq.exists;
      final collection = isOwnerRequest ? 'owner_requests' : 'customer_requests';
      
      // Update user to active
      await firestore.collection('users').doc(userId).update({
        'accountStatus': 'active',
        'accountEnabled': true,
        'approvedAt': Timestamp.now(),
        'approvedBy': 'admin',
      });

      // Update request status to approved
      await firestore.collection(collection).doc(requestId).update({
        'status': 'approved',
        'approvedAt': Timestamp.now(),
        'reviewedBy': 'admin',
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Reject an owner/customer request
  static Future<void> rejectOwnerRequest(
    String userId,
    String requestId,
    String reason,
  ) async {
    try {
      final firestore = FirebaseFirestore.instance;

      // Determine which collection the request belongs to
      final ownerReq = await firestore.collection('owner_requests').doc(requestId).get();
      final isOwnerRequest = ownerReq.exists;
      final collection = isOwnerRequest ? 'owner_requests' : 'customer_requests';

      // Update request status to rejected
      await firestore.collection(collection).doc(requestId).update({
        'status': 'rejected',
        'rejectionReason': reason,
        'rejectedAt': Timestamp.now(),
        'reviewedBy': 'admin',
      });

      // Delete the user account since request was rejected
      await firestore.collection('users').doc(userId).delete();
    } catch (e) {
      rethrow;
    }
  }
}
