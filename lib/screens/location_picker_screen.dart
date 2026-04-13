import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../theme/app_colors.dart';

// Result returned from the picker
class LocationPickerResult {
  final LatLng location;
  final String address;
  const LocationPickerResult({required this.location, required this.address});
}

class LocationPickerScreen extends StatefulWidget {
  final LatLng? initialLocation;

  const LocationPickerScreen({super.key, this.initialLocation});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const LatLng _defaultCenter = LatLng(24.7136, 46.6753);

  GoogleMapController? _mapController;
  LatLng? _picked;
  bool _locating = false;
  bool _confirming = false;

  @override
  void initState() {
    super.initState();
    _picked = widget.initialLocation;
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _goToMyLocation() async {
    setState(() => _locating = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        if (mounted) setState(() => _locating = false);
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      final myPos = LatLng(position.latitude, position.longitude);
      if (mounted) {
        setState(() {
          _picked = myPos;
          _locating = false;
        });
        _mapController?.animateCamera(CameraUpdate.newLatLngZoom(myPos, 15));
      }
    } catch (_) {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<String> _reverseGeocode(LatLng pos) async {
    // Use Nominatim with English language preference
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse'
        '?lat=${pos.latitude}&lon=${pos.longitude}'
        '&format=json&zoom=16&addressdetails=1&namedetails=1',
      );
      final response = await http.get(uri, headers: {
        'User-Agent': 'BiteAndRide/1.0',
        'Accept-Language': 'en-US,en;q=0.9',
      });
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final addr = data['address'] as Map<String, dynamic>?;
        final nameDetails = data['namedetails'] as Map<String, dynamic>?;

        if (addr != null) {
          final suburb = addr['suburb'] as String? ??
              addr['neighbourhood'] as String? ??
              addr['quarter'] as String? ??
              addr['city_district'] as String?;
          final city = addr['city'] as String? ??
              addr['town'] as String? ??
              addr['village'] as String?;
          final parts = [suburb, city]
              .where((e) => e != null && e.isNotEmpty)
              .toList();
          if (parts.isNotEmpty) return parts.join(', ');
        }
      }
    } catch (_) {}

    return '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}';
  }

  Future<void> _confirm() async {
    if (_picked == null) return;
    setState(() => _confirming = true);
    final address = await _reverseGeocode(_picked!);
    if (mounted) {
      Navigator.pop(
        context,
        LocationPickerResult(location: _picked!, address: address),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Full-screen map
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: widget.initialLocation ?? _defaultCenter,
              zoom: 13,
            ),
            onMapCreated: (c) => _mapController = c,
            onTap: (pos) => setState(() => _picked = pos),
            markers: _picked == null
                ? {}
                : {
                    Marker(
                      markerId: const MarkerId('picked'),
                      position: _picked!,
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                          BitmapDescriptor.hueOrange),
                    ),
                  },
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
          ),

          // Top bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  GestureDetector(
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
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.10),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Text(
                        _picked == null
                            ? 'Tap on the map to set your location'
                            : 'Location selected — tap Confirm',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: _picked == null
                              ? AppColors.textGray
                              : AppColors.sageDark,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // My Location button (blue arrow)
          Positioned(
            bottom: _picked != null ? 108 : 32,
            right: 20,
            child: GestureDetector(
              onTap: _locating ? null : _goToMyLocation,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF1A73E8),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF1A73E8).withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: _locating
                    ? const Padding(
                        padding: EdgeInsets.all(13),
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Icon(Icons.navigation,
                        color: Colors.white, size: 24),
              ),
            ),
          ),

          // Confirm button
          if (_picked != null)
            Positioned(
              bottom: 32,
              left: 24,
              right: 24,
              child: GestureDetector(
                onTap: _confirming ? null : _confirm,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.sageDark,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.sageDark.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _confirming
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.check_circle_outline,
                              color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        _confirming ? 'Getting address…' : 'Confirm Location',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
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
}
