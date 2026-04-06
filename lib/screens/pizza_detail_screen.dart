import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'customer_reviews_screen.dart';

class PizzaDetailScreen extends StatefulWidget {
  const PizzaDetailScreen({super.key});

  @override
  State<PizzaDetailScreen> createState() => _PizzaDetailScreenState();
}

class _PizzaDetailScreenState extends State<PizzaDetailScreen> {
  int _selectedTab = 0;

  final List<String> _tabs = ['Pizza', 'Sides', 'Drinks'];

  static final Map<String, List<_MenuItem>> _menu = {
    'Pizza': [
      _MenuItem(
        name: 'Arugula & Balsamic Slice',
        description:
            'Thin crispy base with tomato sauce, fresh arugula, shaved parmesan, and a drizzle of aged balsamic.',
        price: 42.00,
        imagePath: 'assets/images/slyce_food1.jpg',
      ),
      _MenuItem(
        name: 'Truffle Ricotta Slice',
        description:
            'Creamy ricotta, truffle oil, roasted mushrooms, and mozzarella on a golden crust.',
        price: 48.00,
        imagePath: 'assets/images/slyce_food2.jpg',
      ),
      _MenuItem(
        name: 'Classic Pepperoni Slice',
        description:
            'Generous layers of premium pepperoni over rich tomato sauce and melted mozzarella.',
        price: 38.00,
        imagePath: 'assets/images/slyce_food3.jpg',
      ),
    ],
    'Sides': [
      _MenuItem(
        name: 'French Fries',
        description:
            'Golden crispy fries seasoned with sea salt, served hot.',
        price: 18.00,
        imagePath: 'assets/images/french_fries.jpg',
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
          // Pill tab bar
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
                            ? const Color(0xFFCC0000)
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
            // Full-width banner photo
            Positioned.fill(
              child: Image.asset(
                'assets/images/slyce_long.jpg',
                fit: BoxFit.cover,
              ),
            ),

            // Bottom gradient overlay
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

            // Name + rating at bottom-left
            Positioned(
              bottom: 14,
              left: 16,
              right: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'SLYCE',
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
                            size: 14, color: Color(0xFFCC0000)),
                      ),
                      const Icon(Icons.star,
                          size: 14, color: Color(0xFFCC0000)),
                      const SizedBox(width: 5),
                      const Text(
                        '4.9',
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
                    'Slyce to meet you',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),

            // Back button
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

            // Screen title
            Positioned(
              top: 12,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  'SLYCE',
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
          // Circular logo
          ClipOval(
            child: SizedBox(
              width: 48,
              height: 48,
              child: Image.asset(
                'assets/images/slyce_logo_new.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
          const SizedBox(width: 10),
          // Name + tagline
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Slyce',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.titleDark,
                  ),
                ),
                Text(
                  'Pizza • 0.4 mi away',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textGray,
                  ),
                ),
              ],
            ),
          ),
          // Reviews button
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CustomerReviewsScreen(ownerId: '', truckName: 'Slyce'),
              ),
            ),
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFCC0000),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.star, size: 13, color: Colors.white),
                  const SizedBox(width: 4),
                  const Text(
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

// ── Data model ─────────────────────────────────────────────────────────────────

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

// ── Menu item card ─────────────────────────────────────────────────────────────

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
                ? Image.asset(
                    item.imagePath!,
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  )
                : Container(
                    height: 150,
                    color: const Color(0xFFCC0000),
                    child: Center(
                      child: Icon(
                        Icons.local_pizza_outlined,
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
                    color: Color(0xFFCC0000),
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
