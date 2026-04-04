import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class CustomerReviewsScreen extends StatefulWidget {
  final String restaurantType; // 'slyce' | 'taco' | 'waffle'

  const CustomerReviewsScreen({super.key, this.restaurantType = 'slyce'});

  @override
  State<CustomerReviewsScreen> createState() => _CustomerReviewsScreenState();
}

class _CustomerReviewsScreenState extends State<CustomerReviewsScreen> {
  bool _showWriteReview = false;
  int _reviewRating = 3;
  final TextEditingController _reviewController = TextEditingController();

  static const Map<String, List<_Review>> _allReviews = {
    'slyce': [
      _Review(
        name: 'Shuruq',
        rating: 5,
        text:
            'The pizza slices are incredible — crispy crust, fresh toppings, and the arugula & balsamic is a total game-changer. My go-to spot!',
        avatarColor: Color(0xFF5BB274),
        reply: _Reply(
          name: 'Slyce',
          text: 'Thank you Shuruq for your review!',
          avatarColor: Color(0xFFCC0000),
          logoPath: 'assets/images/slyce_logo_new.png',
        ),
      ),
      _Review(
        name: 'Abdullah',
        rating: 4,
        text:
            'The Truffle Ricotta Slice was fresh and delicious. Knocked off one star because the wait was a bit long, but definitely worth it!',
        avatarColor: Color(0xFF8B9B6B),
      ),
      _Review(
        name: 'Reema',
        rating: 5,
        text:
            'The Classic Pepperoni was loaded with premium pepperoni and the cheese pull was perfect. Best pizza in town!',
        avatarColor: Color(0xFF5BB274),
      ),
      _Review(
        name: 'Fahad',
        rating: 4,
        text:
            'French fries were crispy and seasoned just right. Great side to go with any slice. Will definitely be back!',
        avatarColor: Color(0xFF5BB274),
      ),
    ],
    'taco': [
      _Review(
        name: 'Noura',
        rating: 5,
        text:
            'The Spicy Chorizo Tacos are absolutely amazing — perfectly seasoned with fresh pico de gallo. Hands down the best tacos in Riyadh!',
        avatarColor: Color(0xFF5BB274),
        reply: _Reply(
          name: 'LOS TACOS',
          text:
              'Thank you Noura! Every day is a taco day, and we\'re so happy you enjoyed it!',
          avatarColor: Color(0xFFE87B3A),
          logoPath: 'assets/images/taco_logo_new.png',
        ),
      ),
      _Review(
        name: 'Khalid',
        rating: 4,
        text:
            'Grilled Fish Tacos were fresh and flavorful. A little busy during peak hours, but totally worth the wait.',
        avatarColor: Color(0xFF8B9B6B),
      ),
      _Review(
        name: 'Hessa',
        rating: 5,
        text:
            'The Brisket Fries are out of this world — crispy, cheesy, and loaded with flavor. Ordering again next week!',
        avatarColor: Color(0xFF5BB274),
      ),
      _Review(
        name: 'Omar',
        rating: 4,
        text:
            'Great food truck vibes. The drinks selection is solid too. Wish they had more taco varieties!',
        avatarColor: Color(0xFF5BB274),
      ),
    ],
    'waffle': [
      _Review(
        name: 'Sara',
        rating: 5,
        text:
            'The Chocolate Hazelnut Waffle is literally the best thing I\'ve ever eaten from a food truck. Rich, crispy, and perfectly balanced!',
        avatarColor: Color(0xFF5BB274),
        reply: _Reply(
          name: 'Food Truck',
          text:
              'Thank you Sara! We put love into every waffle — so glad you enjoyed it!',
          avatarColor: Color(0xFF1B3F72),
          logoPath: 'assets/images/waffle_logo_new.png',
        ),
      ),
      _Review(
        name: 'Reem',
        rating: 4,
        text:
            'The Salted Caramel Waffle was dreamy! The caramel sauce is housemade and you can taste the difference.',
        avatarColor: Color(0xFF8B9B6B),
      ),
      _Review(
        name: 'Layan',
        rating: 5,
        text:
            'Perfect spot for dessert cravings! The Iced Coffee paired with a waffle is an unbeatable combo.',
        avatarColor: Color(0xFF5BB274),
      ),
      _Review(
        name: 'Faisal',
        rating: 4,
        text:
            'Great food truck experience. Friendly staff and delicious waffles. Would love to see seasonal flavors added!',
        avatarColor: Color(0xFF5BB274),
      ),
    ],
  };

  late List<_Review> _reviews;

  String get _title {
    switch (widget.restaurantType) {
      case 'taco':
        return 'LOS TACOS';
      case 'waffle':
        return 'Waffle Cart';
      default:
        return 'Slyce';
    }
  }

  @override
  void initState() {
    super.initState();
    _reviews = List.from(
      _allReviews[widget.restaurantType] ?? _allReviews['slyce']!,
    );
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.titleDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _title,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.titleDark,
          ),
        ),
      ),
      body: Stack(
        children: [
          // Reviews list
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
            children: [
              Text(
                'Customer Reviews',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.titleDark,
                ),
              ),
              const SizedBox(height: 16),
              ..._reviews.map((r) => _buildReviewCard(r)),
            ],
          ),

          // Dim overlay when write review is open
          if (_showWriteReview)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _showWriteReview = false),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.35),
                ),
              ),
            ),

          // Write review card
          if (_showWriteReview)
            Positioned(
              left: 16,
              right: 16,
              top: MediaQuery.of(context).size.height * 0.18,
              child: _buildWriteReviewCard(),
            ),

          // Add review floating button
          if (!_showWriteReview)
            Positioned(
              bottom: 24,
              right: 16,
              child: GestureDetector(
                onTap: () => setState(() {
                  _showWriteReview = true;
                  _reviewRating = 3;
                  _reviewController.clear();
                }),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        AppColors.buttonYellow,
                        AppColors.buttonYellowEnd,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.buttonYellowEnd.withValues(alpha: 0.4),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Add review',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.titleDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.star_border,
                        size: 16,
                        color: AppColors.titleDark,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(_Review review) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Reviewer header
          Row(
            children: [
              _Avatar(color: review.avatarColor),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    review.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.titleDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _StarRow(rating: review.rating),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            review.text,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textGray,
              height: 1.5,
            ),
          ),

          // Owner reply
          if (review.reply != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Show logo image if available, otherwise colored avatar
                  if (review.reply!.logoPath != null)
                    ClipOval(
                      child: SizedBox(
                        width: 32,
                        height: 32,
                        child: Image.asset(
                          review.reply!.logoPath!,
                          fit: BoxFit.contain,
                        ),
                      ),
                    )
                  else
                    _Avatar(color: review.reply!.avatarColor, size: 32),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          review.reply!.name,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.titleDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          review.reply!.text,
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textGray,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWriteReviewCard() {
    return Material(
      elevation: 0,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Write A Review!',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.titleDark,
              ),
            ),
            const SizedBox(height: 18),

            // Star selector
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                return GestureDetector(
                  onTap: () => setState(() => _reviewRating = index + 1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      index < _reviewRating
                          ? Icons.star
                          : Icons.star_outline,
                      size: 38,
                      color: const Color(0xFFF5C518),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 16),

            // Text input
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.inputBorder),
                borderRadius: BorderRadius.circular(10),
              ),
              child: TextField(
                controller: _reviewController,
                maxLines: 4,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.titleDark,
                ),
                decoration: InputDecoration(
                  hintText: 'Write your review here...',
                  hintStyle: TextStyle(
                    color: AppColors.placeholder,
                    fontSize: 13,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(12),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Cancel / Submit buttons
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () =>
                        setState(() => _showWriteReview = false),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6B6B6B),
                        borderRadius: BorderRadius.circular(23),
                      ),
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      if (_reviewController.text.trim().isNotEmpty) {
                        setState(() {
                          _reviews.add(_Review(
                            name: 'You',
                            rating: _reviewRating,
                            text: _reviewController.text.trim(),
                            avatarColor: AppColors.sageDark,
                          ));
                          _showWriteReview = false;
                        });
                      }
                    },
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(
                        color: const Color(0xFF3D9142),
                        borderRadius: BorderRadius.circular(23),
                      ),
                      child: const Center(
                        child: Text(
                          'Submit',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Data models ───────────────────────────────────────────────────────────────

class _Review {
  final String name;
  final int rating;
  final String text;
  final Color avatarColor;
  final _Reply? reply;

  const _Review({
    required this.name,
    required this.rating,
    required this.text,
    required this.avatarColor,
    this.reply,
  });
}

class _Reply {
  final String name;
  final String text;
  final Color avatarColor;
  final String? logoPath;

  const _Reply({
    required this.name,
    required this.text,
    required this.avatarColor,
    this.logoPath,
  });
}

// ── Shared widgets ────────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  final Color color;
  final double size;

  const _Avatar({required this.color, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(
        Icons.person,
        color: Colors.white,
        size: size * 0.55,
      ),
    );
  }
}

class _StarRow extends StatelessWidget {
  final int rating;

  const _StarRow({required this.rating});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(
        5,
        (i) => Icon(
          i < rating ? Icons.star : Icons.star_outline,
          size: 14,
          color: const Color(0xFFF5C518),
        ),
      ),
    );
  }
}
