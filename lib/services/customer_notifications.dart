import 'package:cloud_firestore/cloud_firestore.dart';

class CustomerNotif {
  static Future<void> send(
    String customerId, {
    required String type,
    required String title,
    required String body,
    String? bookingId,
    String? ownerId,
    String? truckName,
    String? truckPhotoUrl,
    String? contactMessageId,
    String? eventDate,
    String? location,
    String? imageUrl,
    String? subtitle,
  }) async {
    final customerDoc = await FirebaseFirestore.instance
        .collection('customers')
        .doc(customerId)
        .get();
    final data = customerDoc.data() ?? {};

    final ref = FirebaseFirestore.instance
        .collection('customer_notifications')
        .doc(customerId);

    await ref.set({
      'customerName': data['name'] ?? '',
      'customerEmail': data['email'] ?? '',
    }, SetOptions(merge: true));

    await ref.collection('items').add({
      'type': type,
      'title': title,
      'body': body,
      'isRead': false,
      'isDismissed': false,
      'issuedAt': FieldValue.serverTimestamp(),
      'bookingId': ?bookingId,
      'ownerId': ?ownerId,
      'truckName': ?truckName,
      'truckPhotoUrl': ?truckPhotoUrl,
      'contactMessageId': ?contactMessageId,
      'eventDate': ?eventDate,
      'location': ?location,
      'imageUrl': ?imageUrl,
      'subtitle': ?subtitle,
    });
  }
}
