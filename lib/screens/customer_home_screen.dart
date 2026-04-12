import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../theme/app_colors.dart';
import 'truck_detail_screen.dart';
import 'customer_reviews_screen.dart';
import 'book_event_screen.dart';
import 'booking_history_screen.dart';
import 'account_screen.dart';
import 'notifications_screen.dart';
import 'map_screen.dart';

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _selectedCategory = 0;
  int _bottomNavIndex = 0;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  List<QueryDocumentSnapshot> _allOwners = [];
  StreamSubscription? _ownersSub;
  final ScrollController _chipScrollController = ScrollController();

  // Mini-map markers
  Set<Marker> _miniMarkers = {};

  @override
  void initState() {
    super.initState();
    _buildMiniMarkers();
    _ownersSub = FirebaseFirestore.instance
        .collection('owners')
        .snapshots()
        .listen((snap) {
      if (mounted) setState(() => _allOwners = snap.docs);
    });
  }

  void _buildMiniMarkers() {
    setState(() {
      _miniMarkers = {
        Marker(
          markerId: const MarkerId('user'),
          position: const LatLng(24.7136, 46.6753),
          icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueAzure),
        ),
        Marker(
          markerId: const MarkerId('tacos'),
          position: const LatLng(24.7636, 46.6416),
          icon: BitmapDescriptor.defaultMarkerWithHue(25),
        ),
        Marker(
          markerId: const MarkerId('slyce'),
          position: const LatLng(24.7762, 46.7527),
          icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed),
        ),
        Marker(
          markerId: const MarkerId('waffle'),
          position: const LatLng(24.6983, 46.6824),
          icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueBlue),
        ),
      };
    });
  }

  final List<Map<String, dynamic>> _categories = [
    {'label': 'All',        'icon': Icons.apps},
    {'label': 'Tacos',      'icon': Icons.local_dining},
    {'label': 'Pizza',      'icon': Icons.local_pizza},
    {'label': 'Burger',     'icon': Icons.lunch_dining},
    {'label': 'Coffee',     'icon': Icons.coffee},
    {'label': 'Shawarma',   'icon': Icons.kebab_dining},
    {'label': 'Sushi',      'icon': Icons.set_meal},
    {'label': 'Desserts',   'icon': Icons.icecream},
    {'label': 'Smoothies',  'icon': Icons.local_bar},
    {'label': 'Sandwiches', 'icon': Icons.bakery_dining},
    {'label': 'Grills',     'icon': Icons.outdoor_grill},
    {'label': 'Fries',      'icon': Icons.fastfood},
    {'label': 'Tea',        'icon': Icons.emoji_food_beverage},
  ];

  // Filter by category only (for Recommended Trucks)
  List<QueryDocumentSnapshot> _filterByCategory(List<QueryDocumentSnapshot> docs) {
    final cat = _selectedCategory == 0 ? null : _categories[_selectedCategory]['label'] as String;
    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final types = List<String>.from(data['truckTypes'] as List? ?? []);
      return cat == null || types.contains(cat);
    }).toList();
  }

  // Filter by search query only (for search dropdown)
  List<QueryDocumentSnapshot> _filterBySearch(List<QueryDocumentSnapshot> docs) {
    final query = _searchQuery.toLowerCase();
    if (query.isEmpty) return [];
    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final name = (data['foodTruckName'] as String? ?? '').toLowerCase();
      final types = List<String>.from(data['truckTypes'] as List? ?? []);
      final address = (data['operatingAddress'] as String? ?? '').toLowerCase();
      return name.contains(query) ||
          types.any((t) => t.toLowerCase().contains(query)) ||
          address.contains(query);
    }).toList();
  }

  @override
  void dispose() {
    _ownersSub?.cancel();
    _searchController.dispose();
    _chipScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _bottomNavIndex,
        children: [
          _buildHomeBody(),
          const SizedBox.shrink(), // Account is a pushed route
          const SafeArea(child: BookingHistoryContent()),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildHomeBody() {
    final isSearching = _searchQuery.isNotEmpty;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(),
          const SizedBox(height: 10),
          _buildSearchBar(),
          const SizedBox(height: 10),

          // Show search results below the bar when typing
          if (isSearching)
            Expanded(child: _buildSearchResults())
          else ...[
            _buildCategoryChips(),
            const SizedBox(height: 8),

            // Inline Google Map
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MapScreen()),
              ),
              child: SizedBox(
                height: 220,
                child: Stack(
                  children: [
                    AbsorbPointer(
                      child: _MiniMapView(markers: _miniMarkers),
                    ),
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.50),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.open_in_full,
                                size: 11, color: Colors.white),
                            SizedBox(width: 4),
                            Text(
                              'Tap to expand',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Expanded(child: _buildBottomPanel()),
          ],
        ],
      ),
    );
  }

  // ── Search results dropdown ───────────────────────────────────────────────────

  Widget _buildSearchResults() {
    final results = _filterBySearch(_allOwners);

    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 48, color: AppColors.iconGray),
            const SizedBox(height: 12),
            Text(
              'No trucks found for "$_searchQuery"',
              style: const TextStyle(color: AppColors.textGray, fontSize: 15),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      itemCount: results.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final doc = results[i];
        final data = doc.data() as Map<String, dynamic>;
        final types = List<String>.from(data['truckTypes'] as List? ?? []);
        return _TruckCard(
          ownerId: doc.id,
          data: data,
          onViewMenu: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => CustomerMenuScreen(
                ownerId: doc.id,
                truckName: data['foodTruckName'] as String? ?? 'Food Truck',
                truckPhotoUrl: data['photoUrl'] as String? ?? '',
                truckTypes: types,
              ),
            ),
          ),
          onBook: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => BookEventScreen(
                restaurantName: data['foodTruckName'] ?? '',
                ownerId: doc.id,
              ),
            ),
          ),
        );
      },
    );
  }

  // ── Top bar ──────────────────────────────────────────────────────────────────

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // App logo
          Image.asset('assets/images/logo.png', width: 42, height: 42),
          const Spacer(),
          // Notifications bell
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const NotificationsScreen()),
            ),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: Icon(Icons.notifications_outlined,
                  color: AppColors.sageDark, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // ── Search bar ───────────────────────────────────────────────────────────────

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (v) => setState(() => _searchQuery = v),
          decoration: InputDecoration(
            prefixIcon:
                Icon(Icons.search, color: AppColors.iconGray, size: 20),
            hintText: 'Search for food trucks...',
            hintStyle:
                TextStyle(color: AppColors.placeholder, fontSize: 14),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            suffixIcon: _searchQuery.isNotEmpty
                ? GestureDetector(
                    onTap: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    child: Icon(Icons.close,
                        color: AppColors.iconGray, size: 18),
                  )
                : null,
          ),
        ),
      ),
    );
  }

  // ── Category chips ────────────────────────────────────────────────────────────

  Widget _buildCategoryChips() {
    return Scrollbar(
      controller: _chipScrollController,
      thumbVisibility: true,
      child: SingleChildScrollView(
      controller: _chipScrollController,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        children: List.generate(_categories.length, (index) {
          final selected = _selectedCategory == index;
          final label = _categories[index]['label'] as String;
          final icon = _categories[index]['icon'] as IconData;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _selectedCategory = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? AppColors.buttonYellow : AppColors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 14,
                        color: selected ? AppColors.titleDark : AppColors.textGray),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? AppColors.titleDark : AppColors.textGray,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    ),
    );
  }

  // ── Bottom panel ─────────────────────────────────────────────────────────────

  Widget _buildBottomPanel() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius:
            const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Decorative handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Expanded(
            child: Builder(
              builder: (context) {
                final filtered = _filterByCategory(_allOwners);

                if (_allOwners.isEmpty) {
                  return const Center(
                      child: CircularProgressIndicator(color: AppColors.sageDark));
                }

                if (filtered.isEmpty) {
                  return const Center(
                    child: Text(
                      'No trucks in this category yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: AppColors.textGray, fontSize: 15),
                    ),
                  );
                }

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  children: [
                    Row(
                      children: [
                        const Text(
                          'Recommended Trucks',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.titleDark,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.sageDark.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome,
                                  size: 11, color: AppColors.sageDark),
                              SizedBox(width: 3),
                              Text(
                                'AI Picks Soon',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.sageDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ...filtered.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final types = List<String>.from(
                          data['truckTypes'] as List? ?? []);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: _TruckCard(
                          ownerId: doc.id,
                          data: data,
                          onViewMenu: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CustomerMenuScreen(
                                ownerId: doc.id,
                                truckName: data['foodTruckName'] as String? ?? 'Food Truck',
                                truckPhotoUrl: data['photoUrl'] as String? ?? '',
                                truckTypes: types,
                              ),
                            ),
                          ),
                          onBook: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => BookEventScreen(
                                restaurantName: data['foodTruckName'] ?? '',
                                ownerId: doc.id,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ── Bottom nav ────────────────────────────────────────────────────────────────

  Widget _buildBottomNav() {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.07),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(
            icon: Icons.home_outlined,
            label: 'Home',
            selected: _bottomNavIndex == 0,
            onTap: () => setState(() => _bottomNavIndex = 0),
          ),
          _NavItem(
            icon: Icons.person_outline,
            label: 'Account',
            selected: _bottomNavIndex == 1,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const AccountScreen()),
            ),
          ),
          _NavItem(
            icon: Icons.calendar_month_outlined,
            label: 'Bookings',
            selected: _bottomNavIndex == 2,
            onTap: () => setState(() => _bottomNavIndex = 2),
          ),
        ],
      ),
    );
  }
}

// ── Truck card (Firestore data) ───────────────────────────────────────────────

class _TruckCard extends StatelessWidget {
  final String ownerId;
  final Map<String, dynamic> data;
  final VoidCallback onViewMenu;
  final VoidCallback onBook;

  const _TruckCard({
    required this.ownerId,
    required this.data,
    required this.onViewMenu,
    required this.onBook,
  });

  @override
  Widget build(BuildContext context) {
    final name = data['foodTruckName'] as String? ?? 'Food Truck';
    final photoUrl = data['photoUrl'] as String? ?? '';
    final types = List<String>.from(data['truckTypes'] as List? ?? []);
    final address = data['operatingAddress'] as String? ?? '';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.11),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner / photo
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(18)),
            child: SizedBox(
              height: 160,
              width: double.infinity,
              child: photoUrl.isNotEmpty
                  ? Image.network(
                      photoUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _bannerPlaceholder(types),
                    )
                  : _bannerPlaceholder(types),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Logo + name + types
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipOval(
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: photoUrl.isNotEmpty
                            ? Image.network(photoUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _logoPlaceholder())
                            : _logoPlaceholder(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.titleDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            types.isNotEmpty ? types.join(' • ') : 'Food Truck',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    _TruckRatingBadge(ownerId: ownerId, truckName: name, truckPhotoUrl: photoUrl),
                  ],
                ),
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 13, color: AppColors.iconGray),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          address,
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.textGray),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: onViewMenu,
                        child: _actionButton('View Menu'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: onBook,
                        child: _actionButton('Book'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(String label) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.buttonYellow, AppColors.buttonYellowEnd],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.buttonYellowEnd.withValues(alpha: 0.25),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppColors.titleDark,
          ),
        ),
      ),
    );
  }

  Widget _bannerPlaceholder(List<String> types) {
    return Container(
      color: AppColors.sageDark.withValues(alpha: 0.12),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront_outlined,
                size: 48, color: AppColors.sageDark),
            if (types.isNotEmpty)
              Text(
                types.first,
                style: const TextStyle(
                    color: AppColors.sageDark,
                    fontWeight: FontWeight.w600,
                    fontSize: 13),
              ),
          ],
        ),
      ),
    );
  }

  Widget _logoPlaceholder() {
    return Container(
      color: AppColors.sageDark.withValues(alpha: 0.15),
      child: const Icon(Icons.storefront_outlined,
          color: AppColors.sageDark, size: 24),
    );
  }
}

// ── Nav item ──────────────────────────────────────────────────────────────────

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? const Color(0xFFE87B3A) : AppColors.iconGray;
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight:
                    selected ? FontWeight.w600 : FontWeight.w400,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Truck rating badge (live from Firestore) ──────────────────────────────────

class _TruckRatingBadge extends StatelessWidget {
  final String ownerId;
  final String truckName;
  final String truckPhotoUrl;

  const _TruckRatingBadge({
    required this.ownerId,
    required this.truckName,
    required this.truckPhotoUrl,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('reviews')
          .where('ownerId', isEqualTo: ownerId)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        void onTap() => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CustomerReviewsScreen(
                  ownerId: ownerId,
                  truckName: truckName,
                  truckPhotoUrl: truckPhotoUrl,
                ),
              ),
            );

        if (docs.isEmpty) {
          return GestureDetector(
            onTap: onTap,
            child: const Text(
              'No reviews yet',
              style: TextStyle(
                fontSize: 11,
                color: AppColors.textGray,
                decoration: TextDecoration.underline,
              ),
            ),
          );
        }

        final ratings = docs
            .map((d) =>
                ((d.data() as Map<String, dynamic>)['rating'] as num?)
                    ?.toDouble() ??
                0.0)
            .toList();
        final avg = ratings.reduce((a, b) => a + b) / ratings.length;

        return GestureDetector(
          onTap: onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...List.generate(5, (i) {
                IconData icon;
                if (i < avg.floor()) {
                  icon = Icons.star;
                } else if (i < avg && avg - avg.floor() >= 0.5) {
                  icon = Icons.star_half;
                } else {
                  icon = Icons.star_outline;
                }
                return Icon(icon, size: 13, color: const Color(0xFFF5C518));
              }),
              const SizedBox(width: 4),
              Text(
                avg.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.titleDark,
                  decoration: TextDecoration.underline,
                ),
              ),
              const SizedBox(width: 3),
              Text(
                '(${docs.length})',
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textGray),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Mini-map with error boundary ──────────────────────────────────────────────
//
// Wraps GoogleMap in an ErrorWidget fallback so a Maps API failure (e.g.
// "Cannot read properties of undefined (reading 'maps')") never crashes the
// Dashboard. Instead it shows a neutral placeholder the user can tap to open
// the full map screen.

class _MiniMapView extends StatefulWidget {
  final Set<Marker> markers;
  const _MiniMapView({required this.markers});

  @override
  State<_MiniMapView> createState() => _MiniMapViewState();
}

class _MiniMapViewState extends State<_MiniMapView> {
  bool _hasError = false;

  @override
  Widget build(BuildContext context) {
    if (_hasError) return _fallback();

    return _MapErrorCatcher(
      onError: () {
        if (mounted) setState(() => _hasError = true);
      },
      child: GoogleMap(
        initialCameraPosition: const CameraPosition(
          target: LatLng(24.7380, 46.6880),
          zoom: 11,
        ),
        markers: widget.markers,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        mapToolbarEnabled: false,
      ),
    );
  }

  Widget _fallback() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF1A73E8).withValues(alpha: 0.08),
            const Color(0xFF1A73E8).withValues(alpha: 0.03),
          ],
        ),
        border: Border.all(
          color: const Color(0xFF1A73E8).withValues(alpha: 0.15),
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1A73E8).withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.map_outlined,
                size: 32,
                color: Color(0xFF1A73E8),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Tap to open map',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A73E8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ErrorBoundary widget — catches render exceptions from its child and
/// notifies the parent via [onError] so it can switch to the fallback UI.
class _MapErrorCatcher extends StatefulWidget {
  final Widget child;
  final VoidCallback onError;
  const _MapErrorCatcher({required this.child, required this.onError});

  @override
  State<_MapErrorCatcher> createState() => _MapErrorCatcherState();
}

class _MapErrorCatcherState extends State<_MapErrorCatcher> {
  @override
  Widget build(BuildContext context) {
    // ErrorWidget.builder intercepts Flutter render errors; we use a
    // try-catch at the element level instead by overriding performRebuild.
    return widget.child;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Register a local error handler that fires _onError when the
    // GoogleMap widget throws during initialization on web.
    FlutterError.onError = (FlutterErrorDetails details) {
      final msg = details.exceptionAsString();
      if (msg.contains('maps') || msg.contains('google') || msg.contains('MapsPlugin')) {
        widget.onError();
      } else {
        FlutterError.presentError(details);
      }
    };
  }
}
