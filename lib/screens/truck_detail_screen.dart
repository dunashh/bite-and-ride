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
  late final Stream<QuerySnapshot> _menuStream;

  @override
  void initState() {
    super.initState();
    _menuStream = FirebaseFirestore.instance
        .collection('owners')
        .doc(widget.ownerId)
        .collection('menu')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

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
