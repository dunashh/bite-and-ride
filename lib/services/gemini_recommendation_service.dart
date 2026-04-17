import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class GeminiRecommendationService {
  static const List<String> _validCategories = [
    'Tacos', 'Pizza', 'Burger', 'Coffee', 'Shawarma', 'Sushi',
    'Desserts', 'Smoothies', 'Sandwiches', 'Grills', 'Fries', 'Tea',
  ];

  /// Reads the current customer's reviews from Firestore and returns
  /// a ranked list of food categories they prefer most — highest rated first.
  /// Reviews with low ratings (1-2 stars) are excluded.
  Future<List<String>> getRecommendedCategories() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];

    try {
      final reviewsSnap = await FirebaseFirestore.instance
          .collection('reviews')
          .where('customerId', isEqualTo: uid)
          .get();

      if (reviewsSnap.docs.isEmpty) return [];

      // Build a score map: category → total rating points
      final scores = <String, double>{};

      for (final reviewDoc in reviewsSnap.docs) {
        final data = reviewDoc.data();
        final ownerId = data['ownerId'] as String? ?? '';
        final rating = (data['rating'] as num?)?.toDouble() ?? 0;

        // Skip low-rated reviews
        if (rating < 3) continue;
        if (ownerId.isEmpty) continue;

        final ownerDoc = await FirebaseFirestore.instance
            .collection('owners')
            .doc(ownerId)
            .get();
        if (!ownerDoc.exists) continue;

        final types = List<String>.from(
            ownerDoc.data()?['truckTypes'] as List? ?? []);

        for (final type in types) {
          if (_validCategories.contains(type)) {
            scores[type] = (scores[type] ?? 0) + rating;
          }
        }
      }

      if (scores.isEmpty) return [];

      // Sort by score descending, return top 5
      final sorted = scores.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      return sorted.take(5).map((e) => e.key).toList();
    } catch (_) {
      return [];
    }
  }
}
