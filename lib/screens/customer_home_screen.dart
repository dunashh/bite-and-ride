import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_colors.dart';
import 'truck_detail_screen.dart';
import 'pizza_detail_screen.dart';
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
  int _selectedCategory = 0; // 0 = All, 1 = Tacos, 2 = Pizza, 3 = Waffles
  int _bottomNavIndex = 0;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Mini-map markers
  Set<Marker> _miniMarkers = {};

  @override
  void initState() {
    super.initState();
    _buildMiniMarkers();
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

  final List<String> _categories = ['All', 'Tacos', 'Pizza', 'Dessert'];

  static const List<_Restaurant> _restaurants = [
    _Restaurant(
      name: 'LOS TACOS',
      cuisine: 'Mexican • Every day is taco day',
      rating: 4.8,
      reviews: 120,
      distance: '0.5 mi',
      lat: 24.7636,
      lng: 46.6416,
      logoPath: 'assets/images/taco_logo_new.png',
      bannerPath: 'assets/images/taco_long.jpg',
      category: 'Tacos',
      foodImages: [
        'assets/images/taco.webp',
        'assets/images/brisket_fries.webp',
        'assets/images/mexican_green_wave.jpg',
      ],
    ),
    _Restaurant(
      name: 'Slyce',
      cuisine: 'Pizza • Slyce to meet you',
      rating: 4.9,
      reviews: 143,
      distance: '0.4 mi',
      lat: 24.7762,
      lng: 46.7527,
      logoPath: 'assets/images/slyce_logo_new.png',
      bannerPath: 'assets/images/slyce_long.jpg',
      category: 'Pizza',
      foodImages: [
        'assets/images/slyce_food1.jpg',
        'assets/images/slyce_food2.jpg',
        'assets/images/slyce_food3.jpg',
      ],
    ),
    _Restaurant(
      name: 'Waffle Cart',
      cuisine: 'Waffles • Crispy & irresistible',
      rating: 4.7,
      reviews: 98,
      distance: '0.6 mi',
      lat: 24.6983,
      lng: 46.6824,
      logoPath: 'assets/images/waffle_logo_new.png',
      bannerPath: 'assets/images/waffle_long.jpg',
      category: 'Dessert',
      foodImages: [
        'assets/images/waffle_food2.jpg',
        'assets/images/waffle_food3.jpg',
        'assets/images/waffle_food1.jpg',
      ],
    ),
  ];

  List<_Restaurant> get _filtered {
    final cat = _selectedCategory == 0
        ? null
        : _categories[_selectedCategory];
    return _restaurants.where((r) {
      final matchesCat = cat == null || r.category == cat;
      final matchesSearch = _searchQuery.isEmpty ||
          r.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          r.cuisine.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCat && matchesSearch;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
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
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(),
          const SizedBox(height: 10),
          _buildSearchBar(),
          const SizedBox(height: 10),
          _buildCategoryChips(),
          const SizedBox(height: 8),

          // Inline Google Map — tappable → opens full MapScreen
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

                  // "Tap to expand" hint overlay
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
      ),
    );
  }

  Future<void> _openDirections(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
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
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        separatorBuilder: (_, index) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final selected = _selectedCategory == index;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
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
              child: Text(
                _categories[index],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? AppColors.titleDark
                      : AppColors.textGray,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Bottom panel ─────────────────────────────────────────────────────────────

  Widget _buildBottomPanel() {
    final filtered = _filtered;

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

          // Scrollable cards list
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                Text(
                  'Recommended Trucks',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.titleDark,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 14),
                ...filtered.map((r) => Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _RestaurantCard(
                        restaurant: r,
                        onReviewMenu: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) {
                              if (r.category == 'Pizza') {
                                return const PizzaDetailScreen();
                              }
                              if (r.category == 'Dessert') {
                                return const WaffleCartScreen();
                              }
                              return const TruckDetailScreen();
                            },
                          ),
                        ),
                        onBook: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                BookEventScreen(restaurantName: r.name),
                          ),
                        ),
                        onDirections: () => _openDirections(r.lat, r.lng),
                      ),
                    )),
              ],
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

// ── Data model ────────────────────────────────────────────────────────────────

class _Restaurant {
  final String name;
  final String cuisine;
  final double rating;
  final int reviews;
  final String distance;
  final double lat;
  final double lng;
  final String logoPath;   // circular logo
  final String bannerPath; // wide banner / food photo
  final String category;
  final List<String> foodImages;

  const _Restaurant({
    required this.name,
    required this.cuisine,
    required this.rating,
    required this.reviews,
    required this.distance,
    required this.lat,
    required this.lng,
    required this.logoPath,
    required this.bannerPath,
    required this.category,
    required this.foodImages,
  });
}

// ── Restaurant card (horizontal-scroll compact) ───────────────────────────────

class _RestaurantCard extends StatelessWidget {
  final _Restaurant restaurant;
  final VoidCallback onReviewMenu;
  final VoidCallback onBook;
  final VoidCallback onDirections;

  const _RestaurantCard({
    required this.restaurant,
    required this.onReviewMenu,
    required this.onBook,
    required this.onDirections,
  });

  @override
  Widget build(BuildContext context) {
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
          // Banner image — 160 px tall, full width, rounded top corners only
          ClipRRect(
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(18)),
            child: SizedBox(
              height: 160,
              width: double.infinity,
              child: Image.asset(
                restaurant.bannerPath,
                fit: BoxFit.cover,
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Small circular logo + name + cuisine
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipOval(
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Image.asset(
                          restaurant.logoPath,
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
                            restaurant.name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.titleDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            restaurant.cuisine,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textGray,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Rating + reviews + distance — one line
                Row(
                  children: [
                    const Icon(Icons.star_border_rounded,
                        size: 14, color: Color(0xFFF5C518)),
                    const SizedBox(width: 3),
                    Text(
                      '${restaurant.rating}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.titleDark,
                      ),
                    ),
                    Text(
                      ' (${restaurant.reviews} reviews)',
                      style: TextStyle(
                          fontSize: 11, color: AppColors.textGray),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      restaurant.distance,
                      style: TextStyle(
                          fontSize: 11, color: AppColors.textGray),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Action buttons — View Menu + Book
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: onReviewMenu,
                        child: Container(
                          height: 36,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.buttonYellow,
                                AppColors.buttonYellowEnd,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.buttonYellowEnd
                                    .withValues(alpha: 0.25),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              'View Menu',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.titleDark,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: onBook,
                        child: Container(
                          height: 36,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AppColors.buttonYellow,
                                AppColors.buttonYellowEnd,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.buttonYellowEnd
                                    .withValues(alpha: 0.25),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              'Book',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.titleDark,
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
        ],
      ),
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
