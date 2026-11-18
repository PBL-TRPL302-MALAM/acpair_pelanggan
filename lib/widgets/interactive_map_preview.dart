import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/location_service.dart';

/// Widget peta interaktif berbasis OpenStreetMap (`flutter_map`) yang dapat
/// dipakai ulang di layar Registrasi Langkah 2, Profil (Edit Alamat),
/// maupun halaman Pemesanan.
class InteractiveMapPreview extends StatefulWidget {
  final LatLng initialLocation;
  final LatLng? selectedLocation;
  final double initialZoom;
  final double height;
  final MapController? mapController;
  final ValueChanged<LatLng>? onLocationChanged;
  final VoidCallback? onGpsPressed;
  final VoidCallback? onFullscreenTap;
  final ValueChanged<String>? onGpsError;
  final bool showGpsButton;
  final bool showFullscreenButton;
  final bool isLoadingGps;
  final String pinLabel;
  final bool interactive;

  const InteractiveMapPreview({
    super.key,
    this.initialLocation = LocationService.defaultBatamCenter,
    this.selectedLocation,
    this.initialZoom = 16.0,
    this.height = 240,
    this.mapController,
    this.onLocationChanged,
    this.onGpsPressed,
    this.onFullscreenTap,
    this.onGpsError,
    this.showGpsButton = true,
    this.showFullscreenButton = true,
    this.isLoadingGps = false,
    this.pinLabel = 'Titik Lokasi Rumah',
    this.interactive = true,
  });

  @override
  State<InteractiveMapPreview> createState() => _InteractiveMapPreviewState();
}

class _InteractiveMapPreviewState extends State<InteractiveMapPreview>
    with SingleTickerProviderStateMixin {
  late final MapController _internalController;
  late final AnimationController _pulseController;
  late LatLng _currentCenter;

  bool _isDragging = false;
  bool _internalLoadingGps = false;
  bool _isMapReady = false;
  bool _suppressNextMoveEnd = false;
  Timer? _debounceTimer;

  MapController get _controller => widget.mapController ?? _internalController;
  bool get _isGpsBusy => widget.isLoadingGps || _internalLoadingGps;

  @override
  void initState() {
    super.initState();
    _internalController = MapController();
    _currentCenter = widget.selectedLocation ?? widget.initialLocation;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant InteractiveMapPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.selectedLocation;
    if (incoming != null &&
        (incoming.latitude != _currentCenter.latitude ||
            incoming.longitude != _currentCenter.longitude)) {
      _currentCenter = incoming;
      if (_isMapReady) {
        _moveMapProgrammatically(incoming);
      }
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _pulseController.dispose();
    if (widget.mapController == null) {
      _internalController.dispose();
    }
    super.dispose();
  }

  void _moveMapProgrammatically(LatLng target, {double? zoom}) {
    _suppressNextMoveEnd = true;
    final targetZoom = zoom ?? (_isMapReady ? _controller.camera.zoom : widget.initialZoom);
    _controller.move(target, targetZoom);
  }

  void _emitLocationChanged(LatLng point) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      widget.onLocationChanged?.call(point);
    });
  }

  void _handleMapTap(TapPosition tapPosition, LatLng point) {
    if (!widget.interactive) return;
    setState(() {
      _currentCenter = point;
      _isDragging = false;
    });
    _moveMapProgrammatically(point);
    widget.onLocationChanged?.call(point);
  }

  void _handleMapEvent(MapEvent event) {
    if (!widget.interactive) return;

    if (event is MapEventMoveStart) {
      if (!_isDragging && mounted) {
        setState(() => _isDragging = true);
      }
    } else if (event is MapEventMove) {
      if (mounted) {
        setState(() => _currentCenter = event.camera.center);
      }
    } else if (event is MapEventMoveEnd ||
        event is MapEventFlingAnimationEnd ||
        event is MapEventDoubleTapZoomEnd) {
      final center = event.camera.center;
      if (mounted) {
        setState(() {
          _currentCenter = center;
          _isDragging = false;
        });
      }
      if (_suppressNextMoveEnd) {
        _suppressNextMoveEnd = false;
        return;
      }
      _emitLocationChanged(center);
    }
  }

  Future<void> _handleGpsButtonTap() async {
    if (_isGpsBusy) return;

    if (widget.onGpsPressed != null) {
      widget.onGpsPressed!();
      return;
    }

    setState(() => _internalLoadingGps = true);
    try {
      final pos = await LocationService.getCurrentPosition();
      final target = LatLng(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() => _currentCenter = target);
      if (_isMapReady) {
        _moveMapProgrammatically(target, zoom: 17.0);
      }
      widget.onLocationChanged?.call(target);
    } catch (e) {
      final msg = e is LocationServiceException
          ? e.message
          : 'Gagal mengambil lokasi GPS perangkat.';
      if (widget.onGpsError != null) {
        widget.onGpsError!(msg);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _internalLoadingGps = false);
      }
    }
  }

  Future<void> _handleFullscreenTap() async {
    if (widget.onFullscreenTap != null) {
      widget.onFullscreenTap!();
      return;
    }

    final result = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => FullscreenMapPickerScreen(
          initialLocation: _currentCenter,
          pinLabel: widget.pinLabel,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() => _currentCenter = result);
      if (_isMapReady) {
        _moveMapProgrammatically(result, zoom: 17.0);
      }
      widget.onLocationChanged?.call(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFE5EDF0),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(19),
        child: Stack(
          children: [
            // Interactive OpenStreetMap via flutter_map
            Positioned.fill(
              child: FlutterMap(
                mapController: _controller,
                options: MapOptions(
                  initialCenter: _currentCenter,
                  initialZoom: widget.initialZoom,
                  minZoom: 5.0,
                  maxZoom: 19.0,
                  interactionOptions: InteractionOptions(
                    flags: widget.interactive
                        ? InteractiveFlag.all & ~InteractiveFlag.rotate
                        : InteractiveFlag.none,
                  ),
                  onMapReady: () {
                    _isMapReady = true;
                  },
                  onTap: _handleMapTap,
                  onMapEvent: _handleMapEvent,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.acpair_pelanggan',
                  ),
                ],
              ),
            ),

            // Radar Pulse around Center Pin (non-blocking)
            IgnorePointer(
              child: Center(
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, child) {
                    return Container(
                      width: 54 + (_pulseController.value * 28),
                      height: 54 + (_pulseController.value * 28),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF0284C7).withValues(
                          alpha: (1.0 - _pulseController.value) * 0.25,
                        ),
                        border: Border.all(
                          color: const Color(0xFF0284C7).withValues(
                            alpha: (1.0 - _pulseController.value) * 0.45,
                          ),
                          width: 1.5,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Center Pin Marker with Floating Label Pill (non-blocking)
            IgnorePointer(
              child: Center(
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 160),
                  offset: _isDragging ? const Offset(0, -0.14) : Offset.zero,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x26000000),
                              blurRadius: 8,
                              offset: Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.circle,
                              size: 7,
                              color: _isDragging
                                  ? const Color(0xFFF59E0B)
                                  : const Color(0xFF059669),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _isDragging
                                  ? 'Lepas untuk memilih titik'
                                  : widget.pinLabel,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0284C7),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x38000000),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.home_filled,
                            color: Colors.white,
                            size: 19,
                          ),
                        ),
                      ),
                      // Small pin tip dot
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(top: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.45),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),

            // Top Right GPS Locate Button
            if (widget.showGpsButton)
              Positioned(
                top: 12,
                right: 12,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.96),
                  shape: const CircleBorder(),
                  elevation: 3,
                  shadowColor: const Color(0x22000000),
                  child: InkWell(
                    onTap: _isGpsBusy ? null : _handleGpsButtonTap,
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 38,
                      height: 38,
                      child: Center(
                        child: _isGpsBusy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFF0284C7),
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.my_location_rounded,
                                size: 20,
                                color: Color(0xFF0284C7),
                              ),
                      ),
                    ),
                  ),
                ),
              ),

            // Bottom Left Live Coordinate Pill
            Positioned(
              bottom: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.pin_drop_rounded,
                      size: 14,
                      color: Color(0xFF059669),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${_currentCenter.latitude.toStringAsFixed(5)}, ${_currentCenter.longitude.toStringAsFixed(5)}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Right Fullscreen Action Button
            if (widget.showFullscreenButton)
              Positioned(
                bottom: 12,
                right: 12,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.95),
                  shape: const CircleBorder(),
                  elevation: 2,
                  shadowColor: const Color(0x1F000000),
                  child: InkWell(
                    onTap: _handleFullscreenTap,
                    customBorder: const CircleBorder(),
                    child: const SizedBox(
                      width: 34,
                      height: 34,
                      child: Center(
                        child: Icon(
                          Icons.fullscreen_rounded,
                          size: 19,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Layar peta layar penuh yang dapat dipakai ulang untuk memilih titik lokasi
/// lebih presisi dengan ketuk, geser, atau tombol GPS.
class FullscreenMapPickerScreen extends StatefulWidget {
  final LatLng initialLocation;
  final String pinLabel;

  const FullscreenMapPickerScreen({
    super.key,
    required this.initialLocation,
    this.pinLabel = 'Titik Lokasi Rumah',
  });

  @override
  State<FullscreenMapPickerScreen> createState() =>
      _FullscreenMapPickerScreenState();
}

class _FullscreenMapPickerScreenState extends State<FullscreenMapPickerScreen> {
  final MapController _mapController = MapController();
  late LatLng _selectedLocation;
  String _addressText = 'Memuat alamat jalan...';
  bool _isResolvingAddress = false;
  bool _isLocatingGps = false;

  @override
  void initState() {
    super.initState();
    _selectedLocation = widget.initialLocation;
    _resolveAddress(_selectedLocation);
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _resolveAddress(LatLng point) async {
    setState(() => _isResolvingAddress = true);
    final address = await LocationService.getAddressFromCoordinates(
      point.latitude,
      point.longitude,
    );
    if (!mounted) return;
    setState(() {
      _addressText = address;
      _isResolvingAddress = false;
    });
  }

  Future<void> _locateCurrentGps() async {
    if (_isLocatingGps) return;
    setState(() => _isLocatingGps = true);
    try {
      final pos = await LocationService.getCurrentPosition();
      final target = LatLng(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() => _selectedLocation = target);
      _mapController.move(target, 17.0);
      await _resolveAddress(target);
    } catch (e) {
      if (!mounted) return;
      final msg = e is LocationServiceException
          ? e.message
          : 'Gagal mendeteksi lokasi GPS.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLocatingGps = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Pilih Titik Lokasi',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        elevation: 0.5,
      ),
      body: Column(
        children: [
          Expanded(
            child: InteractiveMapPreview(
              initialLocation: widget.initialLocation,
              selectedLocation: _selectedLocation,
              height: double.infinity,
              mapController: _mapController,
              showFullscreenButton: false,
              showGpsButton: true,
              isLoadingGps: _isLocatingGps,
              pinLabel: widget.pinLabel,
              onGpsPressed: _locateCurrentGps,
              onLocationChanged: (point) {
                setState(() => _selectedLocation = point);
                _resolveAddress(point);
              },
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 12,
                  offset: Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 18,
                        color: Color(0xFF0284C7),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'ALAMAT TERPILIH',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF64748B),
                          letterSpacing: 0.6,
                        ),
                      ),
                      const Spacer(),
                      if (_isResolvingAddress)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _addressText,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                      height: 1.35,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () =>
                          Navigator.of(context).pop(_selectedLocation),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF005D9E),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Gunakan Titik Lokasi Ini',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
