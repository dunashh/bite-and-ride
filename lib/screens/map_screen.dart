import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';

const _kApiKey = 'AIzaSyDwldh6JfetyNwPomWk3Co2OeCvkAYZ0sI';

// ── Data model ────────────────────────────────────────────────────────────────

class _TruckPin {
  final String name;
  final String cuisine;
  final String logoPath;
  final Color color;
  final LatLng location;

  const _TruckPin({
    required this.name,
    required this.cuisine,
    required this.logoPath,
    required this.color,
    required this.location,
  });
}

// ── Screen ────────────────────────────────────────────────────────────────────

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const LatLng _userLocation = LatLng(24.7136, 46.6753);

  static const List<_TruckPin> _trucks = [
    _TruckPin(
      name: 'LOS TACOS',
      cuisine: 'Mexican • Every day is taco day',
      logoPath: 'assets/images/taco_logo_new.png',
      color: Color(0xFFE87B3A),
      location: LatLng(24.7636, 46.6416),
    ),
    _TruckPin(
      name: 'Slyce',
      cuisine: 'Pizza • Slyce to meet you',
      logoPath: 'assets/images/slyce_logo_new.png',
      color: Color(0xFFCC0000),
      location: LatLng(24.7762, 46.7527),
    ),
    _TruckPin(
      name: 'Waffle Cart',
      cuisine: 'Dessert • Crispy & irresistible',
      logoPath: 'assets/images/waffle_logo_new.png',
      color: Color(0xFF1B3F72),
      location: LatLng(24.6983, 46.6824),
    ),
  ];

  GoogleMapController? _mapController;
  _TruckPin? _selected;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  bool _loadingRoute = false;

  @override
  void initState() {
    super.initState();
    _buildMarkers();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  // ── Marker building ──────────────────────────────────────────────────────────

  Future<void> _buildMarkers() async {
    final Set<Marker> markers = {};

    // User location — blue dot
    final userIcon = await _createUserMarker();
    markers.add(Marker(
      markerId: const MarkerId('user'),
      position: _userLocation,
      icon: userIcon,
      zIndexInt: 1,
    ));

    // Food truck markers — custom logo pins
    for (final truck in _trucks) {
      final icon = await _createTruckMarker(truck.logoPath, truck.color);
      markers.add(Marker(
        markerId: MarkerId(truck.name),
        position: truck.location,
        icon: icon,
        onTap: () => _onTruckTap(truck),
        zIndexInt: 2,
      ));
    }

    if (mounted) setState(() => _markers = markers);
  }

  /// Renders a blue pulsing dot for user location.
  Future<BitmapDescriptor> _createUserMarker() async {
    const double size = 60;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, size, size));

    // Pulse ring
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      26,
      Paint()..color = const Color(0x334A90D9),
    );
    // White border
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      14,
      Paint()..color = Colors.white,
    );
    // Blue fill
    canvas.drawCircle(
      const Offset(size / 2, size / 2),
      11,
      Paint()..color = const Color(0xFF4A90D9),
    );

    final picture = recorder.endRecording();
    final img = await picture.toImage(size.toInt(), size.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(byteData!.buffer.asUint8List());
  }

  /// Renders a pin-shaped marker: circular logo + brand-colored pointer.
  Future<BitmapDescriptor> _createTruckMarker(
      String logoPath, Color brandColor) async {
    const double canvasW = 110;
    const double canvasH = 130;
    const double cx = canvasW / 2;
    const double cy = 52;
    const double radius = 44;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
        recorder, const Rect.fromLTWH(0, 0, canvasW, canvasH));

    // Drop shadow
    canvas.drawCircle(
      const Offset(cx + 2, cy + 3),
      radius,
      Paint()
        ..color = Colors.black26
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // White circle
    canvas.drawCircle(
      const Offset(cx, cy),
      radius,
      Paint()..color = Colors.white,
    );

    // Brand-colour border
    canvas.drawCircle(
      const Offset(cx, cy),
      radius,
      Paint()
        ..color = brandColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );

    // Triangular pointer
    final pointer = Path()
      ..moveTo(cx - 10, cy + radius - 6)
      ..lineTo(cx + 10, cy + radius - 6)
      ..lineTo(cx, cy + radius + 22)
      ..close();
    canvas.drawPath(pointer, Paint()..color = brandColor);

    // Logo image clipped to circle
    try {
      final data = await rootBundle.load(logoPath);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: (radius * 1.7).toInt(),
        targetHeight: (radius * 1.7).toInt(),
      );
      final frame = await codec.getNextFrame();
      final logoImg = frame.image;

      final clipPath = Path()
        ..addOval(Rect.fromCircle(
          center: const Offset(cx, cy),
          radius: radius - 5,
        ));

      canvas
        ..save()
        ..clipPath(clipPath)
        ..drawImageRect(
          logoImg,
          Rect.fromLTWH(
              0, 0, logoImg.width.toDouble(), logoImg.height.toDouble()),
          Rect.fromCenter(
            center: const Offset(cx, cy),
            width: (radius * 1.7),
            height: (radius * 1.7),
          ),
          Paint(),
        )
        ..restore();
    } catch (_) {
      // Fallback: draw a food-truck emoji / icon shape
      final textPainter = TextPainter(
        text: const TextSpan(text: '🚚', style: TextStyle(fontSize: 38)),
        textDirection: TextDirection.ltr,
      )..layout();
      textPainter.paint(
          canvas, Offset(cx - textPainter.width / 2, cy - textPainter.height / 2));
    }

    final picture = recorder.endRecording();
    final img =
        await picture.toImage(canvasW.toInt(), canvasH.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return BitmapDescriptor.bytes(byteData!.buffer.asUint8List());
  }

  // ── Truck tap → fetch route ───────────────────────────────────────────────

  Future<void> _onTruckTap(_TruckPin truck) async {
    setState(() {
      _selected = truck;
      _polylines = {};
      _loadingRoute = true;
    });

    // Fit camera to show both points
    final bounds = LatLngBounds(
      southwest: LatLng(
        min(_userLocation.latitude, truck.location.latitude) - 0.018,
        min(_userLocation.longitude, truck.location.longitude) - 0.018,
      ),
      northeast: LatLng(
        max(_userLocation.latitude, truck.location.latitude) + 0.018,
        max(_userLocation.longitude, truck.location.longitude) + 0.018,
      ),
    );
    _mapController?.animateCamera(
        CameraUpdate.newLatLngBounds(bounds, 80));

    // Fetch driving route from Google Directions API
    try {
      final result = await PolylinePoints().getRouteBetweenCoordinates(
        googleApiKey: _kApiKey,
        request: PolylineRequest(
          origin:
              PointLatLng(_userLocation.latitude, _userLocation.longitude),
          destination: PointLatLng(
              truck.location.latitude, truck.location.longitude),
          mode: TravelMode.driving,
        ),
      );

      if (!mounted) return;

      if (result.points.isNotEmpty) {
        setState(() {
          _polylines = {
            Polyline(
              polylineId: const PolylineId('route'),
              points: result.points
                  .map((p) => LatLng(p.latitude, p.longitude))
                  .toList(),
              color: truck.color,
              width: 5,
              startCap: Cap.roundCap,
              endCap: Cap.roundCap,
              jointType: JointType.round,
            ),
          };
          _loadingRoute = false;
        });
      } else {
        if (mounted) setState(() => _loadingRoute = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loadingRoute = false);
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  double _distanceKm(_TruckPin truck) {
    const r = 6371.0;
    final lat1 = _userLocation.latitude * pi / 180;
    final lat2 = truck.location.latitude * pi / 180;
    final dLat =
        (truck.location.latitude - _userLocation.latitude) * pi / 180;
    final dLon =
        (truck.location.longitude - _userLocation.longitude) * pi / 180;
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2);
    return r * 2 * atan2(sqrt(a), sqrt(1 - a));
  }

  Future<void> _openNavigation(double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=driving',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Full-screen Google Map
          GoogleMap(
            initialCameraPosition: const CameraPosition(
              target: LatLng(24.7380, 46.6880),
              zoom: 11,
            ),
            onMapCreated: (c) => setState(() => _mapController = c),
            markers: _markers,
            polylines: _polylines,
            onTap: (_) => setState(() {
              _selected = null;
              _polylines = {};
            }),
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),

          // Back button
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Icon(Icons.arrow_back,
                      size: 20, color: AppColors.titleDark),
                ),
              ),
            ),
          ),

          // "Your Location" label
          SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.my_location,
                          size: 14, color: Color(0xFF4A90D9)),
                      const SizedBox(width: 6),
                      Text(
                        'Your Location',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.titleDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Route loading spinner
          if (_loadingRoute)
            Positioned(
              top: 80,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF1A73E8),
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Getting directions…',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF1A73E8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Tap hint (nothing selected)
          if (_selected == null && !_loadingRoute)
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.touch_app_outlined,
                          size: 16, color: AppColors.textGray),
                      const SizedBox(width: 6),
                      Text(
                        'Tap a food truck to see directions',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textGray,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Info card (truck selected)
          if (_selected != null)
            Positioned(
              bottom: 24,
              left: 16,
              right: 16,
              child: _buildInfoCard(_selected!),
            ),
        ],
      ),
    );
  }

  // ── Info card ─────────────────────────────────────────────────────────────

  Widget _buildInfoCard(_TruckPin truck) {
    final km = _distanceKm(truck);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.13),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Circular logo
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: truck.color, width: 2.5),
                ),
                child: ClipOval(
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Image.asset(truck.logoPath,
                        fit: BoxFit.contain),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Name + cuisine + distance
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      truck.name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.titleDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(truck.cuisine,
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textGray)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: truck.color.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.directions_car,
                              size: 13, color: truck.color),
                          const SizedBox(width: 4),
                          Text(
                            '${km.toStringAsFixed(1)} km away',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: truck.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Close
              GestureDetector(
                onTap: () => setState(() {
                  _selected = null;
                  _polylines = {};
                }),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.close,
                      size: 16, color: AppColors.iconGray),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Start Navigation button
          GestureDetector(
            onTap: () => _openNavigation(
              truck.location.latitude,
              truck.location.longitude,
            ),
            child: Container(
              width: double.infinity,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFF1A73E8),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.navigation, size: 18, color: Colors.white),
                  SizedBox(width: 8),
                  Text(
                    'Start Navigation',
                    style: TextStyle(
                      fontSize: 14,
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
}
