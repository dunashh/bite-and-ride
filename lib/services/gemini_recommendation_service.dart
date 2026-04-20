import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter/foundation.dart';

class GeminiRecommendationService {
  static const List<String> _validCategories = [
    'Tacos', 'Pizza', 'Burger', 'Coffee', 'Shawarma', 'Sushi',
    'Desserts', 'Smoothies', 'Sandwiches', 'Grills', 'Fries', 'Tea',
  ];

  Future<List<String>> getRecommendedCategories() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];

    try {
      // 1. Fetch all reviews this customer has written
      final reviewsSnap = await FirebaseFirestore.instance
          .collection('reviews')
          .where('customerId', isEqualTo: uid)
          .get();

      debugPrint('[GeminiRecommendation] Found ${reviewsSnap.docs.length} reviews for user $uid');
      if (reviewsSnap.docs.isEmpty) return [];

      // 2. Build a summary of what the customer has tried and rated
      final reviewLines = <String>[];

      for (final doc in reviewsSnap.docs) {
        final data = doc.data();
        final rating = (data['rating'] as num?)?.toInt() ?? 0;
        final comment = (data['comment'] as String?) ?? '';
        final truckName = (data['truckName'] as String?) ?? 'Unknown Truck';
        final ownerId = (data['ownerId'] as String?) ?? '';

        if (ownerId.isEmpty) continue;

        // Get the food truck's categories
        final ownerDoc = await FirebaseFirestore.instance
            .collection('owners')
            .doc(ownerId)
            .get();
        if (!ownerDoc.exists) continue;

        final types = List<String>.from(
            ownerDoc.data()?['truckTypes'] as List? ?? []);
        final categories = types
            .where((t) => _validCategories.contains(t))
            .join(', ');

        if (categories.isEmpty) continue;

        reviewLines.add(
          '- Truck: "$truckName" | Categories: $categories | '
          'Rating: $rating/5 | Comment: "$comment"',
        );
      }

      debugPrint('[GeminiRecommendation] Built ${reviewLines.length} review lines for prompt');
      if (reviewLines.isEmpty) return [];

      // 3. Build the prompt for Gemini
      final prompt = '''
You are a food recommendation AI for a food truck app in Riyadh, Saudi Arabia.

A customer has reviewed the following food trucks:
${reviewLines.join('\n')}

Based on their ratings and comments, recommend the top food categories they would enjoy most.

Only choose from this exact list: ${_validCategories.join(', ')}.

Reply with ONLY a comma-separated list of up to 5 category names, ordered from most to least recommended.
No explanations, no extra text — just the category names.

Example reply: Tacos, Burger, Grills, Fries, Coffee
''';

      // 4. Call Gemini via Firebase AI Logic
      final model = FirebaseAI.googleAI().generativeModel(
        model: 'gemini-2.5-flash',
      );

      final response = await model.generateContent([Content.text(prompt)]);
      final text = response.text?.trim() ?? '';

      if (text.isEmpty) return [];

      // 5. Parse the response — keep only valid category names
      final recommended = text
          .split(',')
          .map((s) => s.trim())
          .where((s) => _validCategories.contains(s))
          .take(5)
          .toList();

      debugPrint('[GeminiRecommendation] Gemini response: "$text"');
      debugPrint('[GeminiRecommendation] Parsed categories: $recommended');
      return recommended;
    } catch (e, st) {
      debugPrint('[GeminiRecommendation] ERROR: $e');
      debugPrint('[GeminiRecommendation] STACK: $st');
      return [];
    }
  }
}
