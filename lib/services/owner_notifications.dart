import 'package:cloud_firestore/cloud_firestore.dart';

class OwnerNotif {
  static Future<void> send(
    String ownerId, {
    required String type,
    required String title,
    required String body,
    String? bookingId,
    String? contactMessageId,
    String? eventDate,
    String? location,
    String? imageUrl,
    String? subtitle,
  }) async {
    final ownerDoc = await FirebaseFirestore.instance
        .collection('owners')
        .doc(ownerId)
        .get();
    final data = ownerDoc.data() ?? {};

    final ref = FirebaseFirestore.instance
        .collection('owner_notifications')
        .doc(ownerId);

    await ref.set({
      'ownerName': data['fullName'] ?? '',
      'truckName': data['foodTruckName'] ?? '',
      'ownerEmail': data['email'] ?? '',
    }, SetOptions(merge: true));

    await ref.collection('items').add({
      'type': type,
      'title': title,
      'body': body,
      'isRead': false,
      'issuedAt': FieldValue.serverTimestamp(),
      'bookingId': ?bookingId,
      'contactMessageId': ?contactMessageId,
      'eventDate': ?eventDate,
      'location': ?location,
      'imageUrl': ?imageUrl,
      'subtitle': ?subtitle,
    });
  }
}
