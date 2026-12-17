import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../models/customer_order_model.dart';
import '../../../services/api_service.dart';
import '../../../services/location_service.dart';

/// Kartu peta pelacakan lokasi teknisi real-time pada bottom sheet Detail Pesanan
/// saat pesanan berstatus `diterima` atau `menuju_lokasi`.
class OrderTrackingMapCard extends StatefulWidget {
  final CustomerOrderModel order;
  final Duration pollInterval;
  final ValueChanged<String>? onStatusChanged;

  const OrderTrackingMapCard({
    super.key,
    required this.order,
    this.pollInterval = const Duration(seconds: 30),
    this.onStatusChanged,
  });

  /// Polling pelacakan hanya aktif saat pesanan berstatus `diterima` atau `menuju_lokasi`,
  /// dan otomatis berhenti saat status menjadi `dikerjakan`, `selesai`, atau lainnya.
  static bool isPollingEligibleStatus(String? status) {
    final normalized = (status ?? '').trim().toLowerCase();
    return normalized == 'diterima' || normalized == 'menuju_lokasi';
  }

  @override
  State<OrderTrackingMapCard> createState() => _OrderTrackingMapCardState();
}

class _OrderTrackingMapCardState extends State<OrderTrackingMapCard> {
  final MapController _mapController = MapController();
  Timer? _pollTimer;
  late String _currentStatus;
  bool _isMapReady = false;
  bool _isFetching = false;
  bool _isFetchingRoute = false;
  bool _lastFetchFailed = false;

  double? _techLat;
  double? _techLng;
  double? _customerLat;
  double? _customerLng;
  double? _trackingJarakKm;
  String? _trackingEta;
  String? _lastUpdatedAt;

  List<LatLng> _osrmRoutePoints = const [];
  double? _osrmJarakKm;
  String? _osrmEta;
  double? _lastRouteTechLat;
  double? _lastRouteTechLng;
  double? _lastRouteCustLat;
  double? _lastRouteCustLng;

  @override
  void initState() {
    super.initState();
    _currentStatus = widget.order.normalizedStatus;
    if (_isValidCoord(widget.order.lokasiLat, widget.order.lokasiLng)) {
      _customerLat = widget.order.lokasiLat;
      _customerLng = widget.order.lokasiLng;
    }
    _trackingJarakKm = widget.order.jarakTerdekatKm;
    _trackingEta = widget.order.estimasiEta;

    _syncPollingWithStatus(fetchImmediately: true);
  }

  void _startPolling() {
    if (_pollTimer != null && _pollTimer!.isActive) return;
    _pollTimer = Timer.periodic(widget.pollInterval, (_) {
      _fetchTracking();
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  void _syncPollingWithStatus({bool fetchImmediately = false}) {
    if (OrderTrackingMapCard.isPollingEligibleStatus(_currentStatus)) {
      if (fetchImmediately) {
        _fetchTracking();
      }
      _startPolling();
    } else {
      _stopPolling();
    }
  }

  @override
  void didUpdateWidget(covariant OrderTrackingMapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.order.id != oldWidget.order.id) {
      _currentStatus = widget.order.normalizedStatus;
      _techLat = null;
      _techLng = null;
      _osrmRoutePoints = const [];
      _osrmJarakKm = null;
      _osrmEta = null;
      _lastRouteTechLat = null;
      _lastRouteTechLng = null;
      _lastRouteCustLat = null;
      _lastRouteCustLng = null;
      _customerLat =
          _isValidCoord(widget.order.lokasiLat, widget.order.lokasiLng)
              ? widget.order.lokasiLat
              : null;
      _customerLng =
          _isValidCoord(widget.order.lokasiLat, widget.order.lokasiLng)
              ? widget.order.lokasiLng
              : null;
      _trackingJarakKm = widget.order.jarakTerdekatKm;
      _trackingEta = widget.order.estimasiEta;
      _syncPollingWithStatus(fetchImmediately: true);
    } else {
      if (widget.order.normalizedStatus != oldWidget.order.normalizedStatus) {
        _currentStatus = widget.order.normalizedStatus;
        _syncPollingWithStatus();
      }
      if (_customerLat == null &&
          _isValidCoord(widget.order.lokasiLat, widget.order.lokasiLng)) {
        _customerLat = widget.order.lokasiLat;
        _customerLng = widget.order.lokasiLng;
      }
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  bool _isValidCoord(double? lat, double? lng) {
    if (lat == null || lng == null) return false;
    if (lat.isNaN || lng.isNaN || lat.isInfinite || lng.isInfinite) {
      return false;
    }
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return false;
    return !(lat.abs() <= 0.0001 && lng.abs() <= 0.0001);
  }

  Future<void> _fetchTracking() async {
    if (!OrderTrackingMapCard.isPollingEligibleStatus(_currentStatus)) {
      _stopPolling();
      return;
    }
    if (_isFetching || !mounted) return;
    setState(() => _isFetching = true);

    final res = await ApiService.getOrderTracking(widget.order.id);
    if (!mounted) return;

    if (res['success'] == true) {
      final fetchedTechLat = res['teknisi_lat'] as double?;
      final fetchedTechLng = res['teknisi_lng'] as double?;
      final fetchedCustLat = res['pelanggan_lat'] as double?;
      final fetchedCustLng = res['pelanggan_lng'] as double?;
      final fetchedJarak = res['jarak_km'] as double?;
      final fetchedEta = res['estimasi_eta'] as String?;
      final fetchedUpdated = res['updated_at'] as String?;
      final fetchedStatus = res['status']?.toString().trim().toLowerCase();

      setState(() {
        _isFetching = false;
        _lastFetchFailed = false;
        if (_isValidCoord(fetchedTechLat, fetchedTechLng)) {
          _techLat = fetchedTechLat;
          _techLng = fetchedTechLng;
        }
        if (_isValidCoord(fetchedCustLat, fetchedCustLng)) {
          _customerLat = fetchedCustLat;
          _customerLng = fetchedCustLng;
        }
        if (fetchedJarak != null && fetchedJarak >= 0) {
          _trackingJarakKm = fetchedJarak;
        }
        if (fetchedEta != null && fetchedEta.isNotEmpty) {
          _trackingEta = fetchedEta;
        }
        if (fetchedUpdated != null && fetchedUpdated.isNotEmpty) {
          _lastUpdatedAt = _formatTimeLabel(fetchedUpdated);
        } else if (_isValidCoord(_techLat, _techLng)) {
          _lastUpdatedAt = _formatNowLabel();
        }
      });

      _fitMapToMarkers();
      if (_isValidCoord(_techLat, _techLng) &&
          _isValidCoord(_customerLat, _customerLng)) {
        _maybeFetchOsrmRoute(
          _techLat!,
          _techLng!,
          _customerLat!,
          _customerLng!,
        );
      }
      if (fetchedStatus != null && fetchedStatus.isNotEmpty) {
        final bool statusChanged = fetchedStatus != _currentStatus;
        _currentStatus = fetchedStatus;
        if (!OrderTrackingMapCard.isPollingEligibleStatus(_currentStatus)) {
          _stopPolling();
        }
        if (statusChanged || fetchedStatus != widget.order.normalizedStatus) {
          widget.onStatusChanged?.call(fetchedStatus);
        }
      }
    } else {
      // Tetap pertahankan posisi terakhir yang tersimpan tanpa error/crash
      setState(() {
        _isFetching = false;
        _lastFetchFailed = true;
      });
    }
  }

  String _formatNowLabel() {
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss WIB';
  }

  String _formatTimeLabel(String raw) {
    final parsed = DateTime.tryParse(raw.trim());
    if (parsed == null) return raw.trim();
    final local = parsed.isUtc ? parsed.toLocal() : parsed;
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final ss = local.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss WIB';
  }

  bool _coordsDiffer(
    double? aLat,
    double? aLng,
    double bLat,
    double bLng,
  ) {
    if (aLat == null || aLng == null) return true;
    const double eps = 0.00001;
    return (aLat - bLat).abs() > eps || (aLng - bLng).abs() > eps;
  }

  Future<void> _maybeFetchOsrmRoute(
    double techLat,
    double techLng,
    double custLat,
    double custLng,
  ) async {
    if (_isFetchingRoute || !mounted) return;

    final bool coordsChanged =
        _coordsDiffer(_lastRouteTechLat, _lastRouteTechLng, techLat, techLng) ||
        _coordsDiffer(_lastRouteCustLat, _lastRouteCustLng, custLat, custLng);

    if (!coordsChanged && _osrmRoutePoints.isNotEmpty) return;

    _isFetchingRoute = true;
    final routeRes = await ApiService.getOsrmRoute(
      originLat: techLat,
      originLng: techLng,
      destLat: custLat,
      destLng: custLng,
    );
    _isFetchingRoute = false;
    if (!mounted) return;

    if (routeRes != null && routeRes['points'] is List<LatLng>) {
      final points = routeRes['points'] as List<LatLng>;
      final routeDistanceKm = routeRes['distance_km'] as double?;
      final routeDurationMin = routeRes['duration_minutes'] as int?;

      setState(() {
        _osrmRoutePoints = points;
        _osrmJarakKm = routeDistanceKm;
        _osrmEta =
            routeDurationMin != null ? '±$routeDurationMin mnt' : null;
        _lastRouteTechLat = techLat;
        _lastRouteTechLng = techLng;
        _lastRouteCustLat = custLat;
        _lastRouteCustLng = custLng;
      });
      _fitMapToMarkers();
    } else if (coordsChanged) {
      // Fallback ke garis penghubung langsung dan jarak/ETA yang sudah ada
      setState(() {
        _osrmRoutePoints = const [];
        _osrmJarakKm = null;
        _osrmEta = null;
      });
    }
  }

  bool _isTechFacingWest() {
    if (!_isValidCoord(_techLat, _techLng)) return false;
    LatLng? targetPt;
    if (_osrmRoutePoints.length >= 2) {
      for (final pt in _osrmRoutePoints) {
        if ((pt.latitude - _techLat!).abs() > 0.00001 ||
            (pt.longitude - _techLng!).abs() > 0.00001) {
          targetPt = pt;
          break;
        }
      }
    }
    if (targetPt == null && _isValidCoord(_customerLat, _customerLng)) {
      targetPt = LatLng(_customerLat!, _customerLng!);
    }
    if (targetPt == null) return false;
    return targetPt.longitude < _techLng!;
  }

  void _fitMapToMarkers() {
    if (!_isMapReady || !mounted) return;
    final hasTech = _isValidCoord(_techLat, _techLng);
    final hasCust = _isValidCoord(_customerLat, _customerLng);

    try {
      if (hasTech && hasCust) {
        final techPt = LatLng(_techLat!, _techLng!);
        final custPt = LatLng(_customerLat!, _customerLng!);
        final boundsPoints = <LatLng>[
          if (_osrmRoutePoints.isNotEmpty) ..._osrmRoutePoints,
          techPt,
          custPt,
        ];
        final bounds = LatLngBounds.fromPoints(boundsPoints);
        if ((bounds.north - bounds.south).abs() < 0.0002 &&
            (bounds.east - bounds.west).abs() < 0.0002) {
          _mapController.move(techPt, 15.5);
        } else {
          _mapController.fitCamera(
            CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.all(38),
            ),
          );
        }
      } else if (hasTech) {
        _mapController.move(LatLng(_techLat!, _techLng!), 15.0);
      } else if (hasCust) {
        _mapController.move(LatLng(_customerLat!, _customerLng!), 15.0);
      }
    } catch (_) {
      // Abaikan jika map controller belum siap menerima pergerakan kamera
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasTech = _isValidCoord(_techLat, _techLng);
    final hasCust = _isValidCoord(_customerLat, _customerLng);

    final LatLng initialCenter = hasTech
        ? LatLng(_techLat!, _techLng!)
        : (hasCust
            ? LatLng(_customerLat!, _customerLng!)
            : LocationService.defaultBatamCenter);

    final List<Marker> markers = [];
    if (hasCust) {
      markers.add(
        Marker(
          point: LatLng(_customerLat!, _customerLng!),
          width: 36,
          height: 36,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF0077C8),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330F172A),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: const Icon(
              Icons.home_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
        ),
      );
    }

    if (hasTech) {
      markers.add(
        Marker(
          point: LatLng(_techLat!, _techLng!),
          width: 38,
          height: 38,
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF059669),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x330F172A),
                  blurRadius: 6,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Transform.flip(
              flipX: _isTechFacingWest(),
              child: const Icon(
                Icons.two_wheeler_rounded,
                color: Colors.white,
                size: 19,
              ),
            ),
          ),
        ),
      );
    }

    final List<LatLng> routePoints =
        (hasTech && hasCust)
            ? (_osrmRoutePoints.isNotEmpty
                ? _osrmRoutePoints
                : [
                    LatLng(_techLat!, _techLng!),
                    LatLng(_customerLat!, _customerLng!),
                  ])
            : const [];

    final double? effectiveJarakKm = _osrmJarakKm ?? _trackingJarakKm;
    final String? effectiveEta = _osrmEta ?? _trackingEta;

    String? distanceEtaBadge;
    if (effectiveJarakKm != null) {
      final jarakStr = '${effectiveJarakKm.toStringAsFixed(1)} km';
      distanceEtaBadge =
          (effectiveEta != null && effectiveEta.isNotEmpty)
              ? '$jarakStr • $effectiveEta'
              : jarakStr;
    }

    final String footerText;
    if (_lastUpdatedAt != null && _lastUpdatedAt!.isNotEmpty) {
      footerText = _lastFetchFailed
          ? 'Posisi terakhir: $_lastUpdatedAt (menunggu pembaruan)'
          : 'Pembaruan terakhir: $_lastUpdatedAt';
    } else if (_lastFetchFailed) {
      footerText = 'Menunggu koneksi pembaruan lokasi teknisi...';
    } else {
      footerText = 'Menunggu sinyal GPS teknisi...';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBAE6FD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.near_me_rounded,
                size: 16,
                color: Color(0xFF0077C8),
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Pelacakan Lokasi Teknisi',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0A3B72),
                  ),
                ),
              ),
              if (distanceEtaBadge != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDBEAFE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    distanceEtaBadge,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF005D9E),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 165,
              width: double.infinity,
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: initialCenter,
                  initialZoom: 14.5,
                  minZoom: 5.0,
                  maxZoom: 18.0,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onMapReady: () {
                    _isMapReady = true;
                    _fitMapToMarkers();
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.acpair_pelanggan',
                  ),
                  if (routePoints.isNotEmpty)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: routePoints,
                          strokeWidth: 3.5,
                          color: const Color(0xFF0077C8),
                        ),
                      ],
                    ),
                  if (markers.isNotEmpty) MarkerLayer(markers: markers),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.access_time_rounded,
                size: 13,
                color: Color(0xFF64748B),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  footerText,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_isFetching)
                const SizedBox(
                  width: 11,
                  height: 11,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: Color(0xFF0077C8),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
