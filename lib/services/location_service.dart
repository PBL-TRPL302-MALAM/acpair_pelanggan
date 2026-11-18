import 'dart:ui' show Locale;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocationServiceException implements Exception {
  final String message;

  const LocationServiceException(this.message);

  @override
  String toString() => message;
}

class SavedLocationData {
  final double lat;
  final double lng;
  final String alamat;

  const SavedLocationData({
    required this.lat,
    required this.lng,
    required this.alamat,
  });

  LatLng get latLng => LatLng(lat, lng);
}

class LocationService {
  static const double defaultBatamLat = 1.1189;
  static const double defaultBatamLng = 104.0041;
  static const LatLng defaultBatamCenter = LatLng(
    defaultBatamLat,
    defaultBatamLng,
  );

  static const String keySavedLat = 'saved_lat';
  static const String keySavedLng = 'saved_lng';
  static const String keySavedAlamat = 'saved_alamat';

  /// Ambil koordinat GPS perangkat saat ini via Geolocator.
  static Future<Position> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationServiceException(
        'Layanan GPS tidak aktif. Silakan aktifkan lokasi perangkat Anda.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const LocationServiceException(
          'Izin akses lokasi ditolak. Izinkan akses lokasi untuk deteksi GPS.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationServiceException(
        'Izin lokasi ditolak permanen. Silakan aktifkan melalui pengaturan aplikasi.',
      );
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  /// Ubah koordinat (lat, lng) menjadi alamat jalan asli via geocoding.
  static Future<String> getAddressFromCoordinates(
    double lat,
    double lng,
  ) async {
    try {
      final geocoder = Geocoding(locale: const Locale('id', 'ID'));
      final placemarks = await geocoder.placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final formatted = formatPlacemark(placemarks.first);
        if (formatted.isNotEmpty) {
          return formatted;
        }
      }
    } catch (_) {
      // Fallback ke koordinat jika layanan reverse geocoding tidak tersedia
    }

    return 'Koordinat (${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)})';
  }

  static String formatPlacemark(Placemark place) {
    final rawParts = <String?>[
      place.street,
      place.subLocality,
      place.locality,
      place.subAdministrativeArea,
      place.administrativeArea,
      place.postalCode,
    ];

    final parts = <String>[];
    for (final raw in rawParts) {
      final value = (raw ?? '').trim();
      if (value.isEmpty) continue;
      // Hindari duplikasi fragmen alamat yang sama persis atau sudah tercakup
      final alreadyIncluded = parts.any(
        (existing) => existing.toLowerCase() == value.toLowerCase(),
      );
      if (!alreadyIncluded) {
        parts.add(value);
      }
    }

    return parts.join(', ');
  }

  /// Simpan koordinat dan alamat terpilih ke SharedPreferences.
  static Future<void> saveLocation({
    required double lat,
    required double lng,
    required String alamat,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(keySavedLat, lat);
    await prefs.setDouble(keySavedLng, lng);
    await prefs.setString(keySavedAlamat, alamat.trim());
  }

  /// Baca koordinat dan alamat tersimpan dari SharedPreferences.
  static Future<SavedLocationData?> getSavedLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble(keySavedLat);
    final lng = prefs.getDouble(keySavedLng);
    final alamat = prefs.getString(keySavedAlamat);

    if (lat == null && lng == null && (alamat == null || alamat.trim().isEmpty)) {
      return null;
    }

    return SavedLocationData(
      lat: lat ?? defaultBatamLat,
      lng: lng ?? defaultBatamLng,
      alamat: (alamat ?? '').trim(),
    );
  }
}
