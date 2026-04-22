import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_colors.dart';
import 'customer_reviews_screen.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// CUSTOMER MENU SCREEN — reads live from Firestore owner menu
// ═══════════════════════════════════════════════════════════════════════════════

class CustomerMenuScreen extends StatefulWidget {
  final String ownerId;
  final String truckName;
  final String truckPhotoUrl;
  final List<String> truckTypes;
  final String phone;

  const CustomerMenuScreen({
    super.key,
    required this.ownerId,
    required this.truckName,
    required this.truckPhotoUrl,
    this.truckTypes = const [],
    this.phone = '',
  });

  @override
  State<CustomerMenuScreen> createState() => _CustomerMenuScreenState();
}

class _CustomerMenuScreenState extends State<CustomerMenuScreen> {
  int _selectedTab = 0;

  Stream<QuerySnapshot> get _menuStream => FirebaseFirestore.instance
      .collection('owners')
      .doc(widget.ownerId)
      .collection('menu')
      .orderBy('createdAt', descending: false)
      .snapshots();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: StreamBuilder<QuerySnapshot>(
        stream: _menuStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: AppColors.sageDark));
          }

          final docs = snapshot.data?.docs ?? [];
          final available =
              docs.where((d) => (d.data() as Map)['available'] == true).toList();

          // Group by category
          final Map<String, List<Map<String, dynamic>>> grouped = {};
          for (final doc in available) {
            final data = doc.data() as Map<String, dynamic>;
            final cat = (data['category'] as String?)?.trim();
            final key = (cat != null && cat.isNotEmpty) ? cat : 'Other';
            grouped.putIfAbsent(key, () => []).add(data);
          }

          final tabs = grouped.keys.toList();

          return Column(
            children: [
              _buildHero(context),
              _buildTruckInfo(),
              if (tabs.isNotEmpty)
                Container(
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: List.generate(tabs.length, (i) {
                        final selected = _selectedTab == i;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedTab = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.sageDark
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              tabs[i],
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? Colors.white
                                    : AppColors.titleDark,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              Expanded(
                child: available.isEmpty
                    ? const Center(
                        child: Text(
                          'No menu items available.',
                          style: TextStyle(
                              color: AppColors.textGray, fontSize: 15),
                        ),
                      )
                    : tabs.isEmpty
                        ? const SizedBox()
                        : _buildMenuList(
                            tabs[_selectedTab.clamp(0, tabs.length - 1)],
                            grouped,
                          ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return SizedBox(
      height: 220,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(
              child: widget.truckPhotoUrl.isNotEmpty
                  ? Image.network(
                      widget.truckPhotoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _heroBg(),
                    )
                  : _heroBg(),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 100,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.65),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 12,
              left: 16,
              right: 16,
              child: Text(
                widget.truckName.toUpperCase(),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroBg() {
    return Container(
      color: AppColors.sageDark.withValues(alpha: 0.15),
      child: const Center(
        child: Icon(Icons.storefront_outlined,
            size: 64, color: AppColors.sageDark),
      ),
    );
  }

  Widget _buildTruckInfo() {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ClipOval(
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: widget.truckPhotoUrl.isNotEmpty
                      ? Image.network(
                          widget.truckPhotoUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            color: AppColors.sageDark.withValues(alpha: 0.15),
                            child: const Icon(Icons.storefront_outlined,
                                color: AppColors.sageDark, size: 24),
                          ),
                        )
                      : Container(
                          color: AppColors.sageDark.withValues(alpha: 0.15),
                          child: const Icon(Icons.storefront_outlined,
                              color: AppColors.sageDark, size: 24),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.truckName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.titleDark,
                      ),
                    ),
                    if (widget.truckTypes.isNotEmpty)
                      Text(
                        widget.truckTypes.join(' • '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textGray,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 80),
            ],
          ),
          if (widget.phone.isNotEmpty)
            Positioned(
              top: 0,
              right: 0,
              child: GestureDetector(
                onTap: () async {
                  final number = widget.phone.replaceAll(RegExp(r'[^0-9]'), '');
                  final uri = Uri.parse('https://wa.me/$number');
                  if (await canLaunchUrl(uri)) launchUrl(uri, mode: LaunchMode.externalApplication);
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/whatsapp-icon.png',
                      width: 16,
                      height: 16,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      widget.phone,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMenuList(
      String category, Map<String, List<Map<String, dynamic>>> grouped) {
    final items = grouped[category] ?? [];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: items.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              category,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.titleDark,
              ),
            ),
          );
        }
        final item = items[index - 1];
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _CustomerMenuItemCard(
            name: item['name'] as String? ?? '',
            price: (item['price'] as num?)?.toDouble() ?? 0,
            imageUrl: item['imageUrl'] as String? ?? '',
          ),
        );
      },
    );
  }
}

class _CustomerMenuItemCard extends StatelessWidget {
  final String name;
  final double price;
  final String imageUrl;

  const _CustomerMenuItemCard({
    required this.name,
    required this.price,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl.isNotEmpty)
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(14)),
              child: SizedBox(
                height: 150,
                width: double.infinity,
                child: Image.network(
                  imageUrl,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const SizedBox(),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                if (imageUrl.isEmpty)
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.sageDark.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.fastfood_outlined,
                        color: AppColors.sageDark, size: 22),
                  ),
                if (imageUrl.isEmpty) const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.titleDark,
                    ),
                  ),
                ),
                Text(
                  '${price.toStringAsFixed(2)} SAR',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFD94F1C),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// LOS TACOS — restored exactly as original
// ═══════════════════════════════════════════════════════════════════════════════

class TruckDetailScreen extends StatefulWidget {
  const TruckDetailScreen({super.key});

  @override
  State<TruckDetailScreen> createState() => _TruckDetailScreenState();
}

class _TruckDetailScreenState extends State<TruckDetailScreen> {
  int _selectedTab = 0;

  final List<String> _tabs = ['Tacos', 'Drinks'];

  static final Map<String, List<_MenuItem>> _menu = {
    'Tacos': [
      _MenuItem(
        name: 'Spicy Chorizo Tacos',
        description:
            'Three corn tortillas filled with perfectly seasoned chorizo, fresh pico de gallo, and avocado crema.',
        price: 48.50,
        imagePath: 'assets/images/taco.webp',
      ),
      _MenuItem(
        name: 'Grilled Fish Tacos',
        description:
            'Fresh grilled fish with cabbage slaw, chipotle mayo, and pickled jalapeños.',
        price: 52.00,
        imagePath: 'assets/images/grilled_fish.webp',
      ),
      _MenuItem(
        name: 'Brisket Fries',
        description:
            'Crispy crinkle fries loaded with slow-smoked brisket, cheddar sauce, and a dollop of sour cream.',
        price: 28.00,
        imagePath: 'assets/images/brisket_fries.webp',
      ),
    ],
    'Drinks': [
      _MenuItem(
        name: 'Coca-Cola',
        description: 'Classic Coca-Cola, ice cold and refreshing.',
        price: 4.00,
        imagePath: 'assets/images/cola.webp',
      ),
      _MenuItem(
        name: 'Coca-Cola Light',
        description: 'Zero sugar, same great Coca-Cola taste.',
        price: 4.00,
        imagePath: 'assets/images/cola_light.jpg',
      ),
      _MenuItem(
        name: 'Coconut Red Bull',
        description: 'Red Bull White Edition — Coconut & Berry energy drink.',
        price: 15.00,
        imagePath: 'assets/images/coconut_redbull.jpeg',
      ),
    ],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildHero(context),
          _buildTruckInfo(context),
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: List.generate(_tabs.length, (i) {
                  final selected = _selectedTab == i;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedTab = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFE87B3A)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _tabs[i],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : AppColors.titleDark,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          Expanded(
            child: _buildMenuList(_tabs[_selectedTab]),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return SizedBox(
      height: 260,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/taco_long.jpg',
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 110,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.65),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 12,
              left: 16,
              right: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'LOS TACOS',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      ...List.generate(
                        4,
                        (_) => const Icon(Icons.star,
                            size: 14, color: Color(0xFFE87B3A)),
                      ),
                      const Icon(Icons.star_half,
                          size: 14, color: Color(0xFFE87B3A)),
                      const SizedBox(width: 5),
                      const Text(
                        '4.8',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Every day is a taco day',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 20),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  'LOS TACOS',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.90),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTruckInfo(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Circular logo — Logo Display Method
          ClipOval(
            child: SizedBox(
              width: 48,
              height: 48,
              child: Image.asset(
                'assets/images/taco_logo_new.png',
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'LOS TACOS',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.titleDark,
                  ),
                ),
                Text(
                  'Tacos • 0.5 mi away',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CustomerReviewsScreen(ownerId: '', truckName: 'LOS TACOS'),
              ),
            ),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.buttonYellow, AppColors.buttonYellowEnd],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star, size: 13, color: Color(0xFF6B5A00)),
                  const SizedBox(width: 4),
                  Text(
                    'Reviews',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.titleDark,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuList(String category) {
    final items = _menu[category] ?? [];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: items.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              'Menu: $category',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.titleDark,
              ),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _MenuItemCard(item: items[index - 1]),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// WAFFLE CART — menu page (Logo Display Method applied)
// ═══════════════════════════════════════════════════════════════════════════════

class WaffleCartScreen extends StatefulWidget {
  const WaffleCartScreen({super.key});

  @override
  State<WaffleCartScreen> createState() => _WaffleCartScreenState();
}

class _WaffleCartScreenState extends State<WaffleCartScreen> {
  int _selectedTab = 0;

  final List<String> _tabs = ['Waffles', 'Drinks'];

  static final Map<String, List<_MenuItem>> _menu = {
    'Waffles': [
      _MenuItem(
        name: 'Chocolate Hazelnut Waffle',
        description:
            'Crispy golden waffle filled with rich chocolate hazelnut cream, topped with crushed almonds.',
        price: 32.00,
        imagePath: 'assets/images/waffle_food2.jpg',
      ),
      _MenuItem(
        name: 'Salted Caramel Waffle',
        description:
            'Light crispy waffle drizzled with housemade salted caramel sauce and a sprinkle of sea salt.',
        price: 30.00,
        imagePath: 'assets/images/waffle_food3.jpg',
      ),
    ],
    'Drinks': [
      _MenuItem(
        name: 'Hot Latte',
        description:
            'Smooth espresso with steamed milk, served in a Waffle Cart signature cup.',
        price: 18.00,
        imagePath: 'assets/images/waffle_food1.jpg',
      ),
      _MenuItem(
        name: 'Iced Coffee',
        description: 'Cold brew over ice — bold, smooth, and refreshing.',
        price: 20.00,
        imagePath: 'assets/images/waffle_food4.jpg',
      ),
    ],
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _buildHero(context),
          _buildBrandInfo(context),
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: List.generate(_tabs.length, (i) {
                  final selected = _selectedTab == i;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedTab = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF1B3F72)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _tabs[i],
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : AppColors.titleDark,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          Expanded(
            child: _buildMenuList(_tabs[_selectedTab]),
          ),
        ],
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return SizedBox(
      height: 260,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/waffle_long.jpg',
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.75),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 14,
              left: 16,
              right: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'WAFFLE CART',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      ...List.generate(
                        4,
                        (_) => const Icon(Icons.star,
                            size: 14, color: Color(0xFF4A90D9)),
                      ),
                      const Icon(Icons.star_half,
                          size: 14, color: Color(0xFF4A90D9)),
                      const SizedBox(width: 5),
                      const Text(
                        '4.7',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Where crispy waffles meet irresistible flavors',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 8,
              left: 8,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.30),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 20),
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  'WAFFLE CART',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withValues(alpha: 0.90),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandInfo(BuildContext context) {
    return Container(
      color: AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Circular logo — Logo Display Method
          ClipOval(
            child: SizedBox(
              width: 48,
              height: 48,
              child: Image.asset(
                'assets/images/waffle_logo_new.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Waffle Cart',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.titleDark,
                  ),
                ),
                Text(
                  'Waffles • 0.6 mi away',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CustomerReviewsScreen(ownerId: '', truckName: 'Waffle Cart'),
              ),
            ),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1B3F72),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.star, size: 13, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Reviews',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuList(String category) {
    final items = _menu[category] ?? [];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: items.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text(
              'Menu: $category',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.titleDark,
              ),
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _MenuItemCard(item: items[index - 1]),
        );
      },
    );
  }
}

// ── Shared data model ──────────────────────────────────────────────────────────

class _MenuItem {
  final String name;
  final String description;
  final double price;
  final String? imagePath;

  const _MenuItem({
    required this.name,
    required this.description,
    required this.price,
    this.imagePath,
  });
}

// ── Shared menu item card ──────────────────────────────────────────────────────

class _MenuItemCard extends StatelessWidget {
  final _MenuItem item;

  const _MenuItemCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(14)),
            child: item.imagePath != null
                ? Container(
                    height: 110,
                    width: double.infinity,
                    color: AppColors.background,
                    child: Image.asset(
                      item.imagePath!,
                      height: 110,
                      width: double.infinity,
                      fit: BoxFit.contain,
                    ),
                  )
                : Container(
                    height: 110,
                    color: const Color(0xFFE87040),
                    child: Center(
                      child: Icon(
                        Icons.fastfood,
                        size: 64,
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.titleDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.description,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${item.price.toStringAsFixed(2)} SAR',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFD94F1C),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
