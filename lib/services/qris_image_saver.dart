import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../models/customer_order_model.dart';

class QrisSaveResult {
  final bool success;
  final String message;
  final String? savedPath;
  final bool isFallback;

  const QrisSaveResult({
    required this.success,
    required this.message,
    this.savedPath,
    this.isFallback = false,
  });
}

/// Widget khusus offscreen yang di-render ke gambar PNG untuk disimpan ke galeri.
/// Terpisah dari layout kartu utama agar tampilan di layar tetap bersih.
class QrisOrderExportCard extends StatelessWidget {
  final CustomerOrderModel order;
  final String? qrisUrl;

  const QrisOrderExportCard({
    super.key,
    required this.order,
    this.qrisUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 340,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header atas: kode pesanan & nominal
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'QRIS Pembayaran AcPair',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.orderCode,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Text(
                  order.formattedBiayaFinal,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF006699),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Quiet zone putih yang cukup di sekeliling gambar QRIS agar mudah di-scan
          Container(
            width: 260,
            height: 260,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFCBD5E1)),
            ),
            child: (qrisUrl != null && qrisUrl!.trim().isNotEmpty)
                ? Image.network(
                    qrisUrl!.trim(),
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.qr_code_2_rounded,
                            size: 96,
                            color: Color(0xFF94A3B8),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'QRIS belum tersedia, silakan hubungi admin',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.qr_code_2_rounded,
                          size: 96,
                          color: Color(0xFF94A3B8),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'QRIS belum tersedia, silakan hubungi admin',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
          ),
          const SizedBox(height: 14),
          // Footer kecil
          const Text(
            'Input nominal manual saat bayar • Konfirmasi oleh teknisi',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF475569),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class QrisImageSaver {
  static const MethodChannel _channel = MethodChannel(
    'com.example.acpair_pelanggan/qris_saver',
  );

  /// Override opsional untuk pengujian widget/unit test.
  @visibleForTesting
  static Future<QrisSaveResult> Function(Uint8List bytes, String fileName)?
      debugSaveHandler;

  static Future<QrisSaveResult> captureAndSaveOrderQris(
    BuildContext context,
    CustomerOrderModel order, {
    String? qrisUrl,
  }) async {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return const QrisSaveResult(
        success: false,
        message: 'Gagal menyiapkan tampilan QRIS untuk disimpan.',
      );
    }

    final resolvedQrisUrl = qrisUrl?.trim();
    if (resolvedQrisUrl != null && resolvedQrisUrl.isNotEmpty) {
      try {
        await precacheImage(
          NetworkImage(resolvedQrisUrl),
          context,
        );
      } catch (_) {
        // Tetap lanjutkan dengan errorBuilder fallback jika gambar gagal dimuat
      }
    }

    final GlobalKey boundaryKey = GlobalKey();
    final OverlayEntry entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -10000,
        top: 0,
        child: IgnorePointer(
          child: Material(
            type: MaterialType.transparency,
            child: RepaintBoundary(
              key: boundaryKey,
              child: QrisOrderExportCard(
                order: order,
                qrisUrl: resolvedQrisUrl,
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    try {
      // Pastikan frame selesai dirender dan dicat sebelum toImage dipanggil
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 30));

      final renderObj = boundaryKey.currentContext?.findRenderObject();
      if (renderObj is! RenderRepaintBoundary) {
        return const QrisSaveResult(
          success: false,
          message: 'Gagal menangkap gambar QRIS.',
        );
      }

      final ui.Image image = await renderObj.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      image.dispose();

      if (byteData == null) {
        return const QrisSaveResult(
          success: false,
          message: 'Gagal mengonversi gambar QRIS ke PNG.',
        );
      }

      final Uint8List pngBytes = byteData.buffer.asUint8List();
      final String safeOrderCode = order.orderCode.replaceAll(
        RegExp(r'[^A-Za-z0-9_-]'),
        '',
      );
      final String fileName =
          'QRIS_${safeOrderCode}_${DateTime.now().millisecondsSinceEpoch}.png';

      return await _saveBytes(pngBytes, fileName);
    } catch (e) {
      return QrisSaveResult(
        success: false,
        message: 'Gagal menyimpan gambar QRIS: $e',
      );
    } finally {
      entry.remove();
    }
  }

  static Future<QrisSaveResult> _saveBytes(
    Uint8List bytes,
    String fileName,
  ) async {
    final override = debugSaveHandler;
    if (override != null) {
      return override(bytes, fileName);
    }

    if (kIsWeb) {
      return const QrisSaveResult(
        success: false,
        message: 'Simpan ke galeri hanya didukung pada perangkat mobile.',
      );
    }

    if (Platform.isAndroid) {
      try {
        final raw = await _channel.invokeMapMethod<String, dynamic>(
          'saveQrisImage',
          <String, dynamic>{
            'bytes': bytes,
            'fileName': fileName,
          },
        );
        final bool isSuccess = raw?['success'] == true;
        final bool isFallback = raw?['isFallback'] == true;
        final String? savedPath = raw?['path']?.toString();

        if (isSuccess) {
          return QrisSaveResult(
            success: true,
            savedPath: savedPath,
            isFallback: isFallback,
            message: isFallback
                ? 'Izin galeri terbatas. QRIS disimpan ke folder aplikasi ($savedPath).'
                : 'Gambar QRIS berhasil disimpan ke galeri perangkat.',
          );
        }
        return const QrisSaveResult(
          success: false,
          message: 'Gagal menyimpan gambar QRIS ke galeri.',
        );
      } on PlatformException catch (e) {
        return QrisSaveResult(
          success: false,
          message: e.message ?? 'Izin penyimpanan ditolak atau gagal menyimpan.',
        );
      } on MissingPluginException {
        return _saveToTempFallback(bytes, fileName);
      }
    }

    return _saveToTempFallback(bytes, fileName);
  }

  static Future<QrisSaveResult> _saveToTempFallback(
    Uint8List bytes,
    String fileName,
  ) async {
    try {
      final file = File('${Directory.systemTemp.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(bytes, flush: true);
      return QrisSaveResult(
        success: true,
        savedPath: file.path,
        isFallback: true,
        message: 'Gambar QRIS disimpan ke folder sementara (${file.path}).',
      );
    } catch (_) {
      return const QrisSaveResult(
        success: false,
        message: 'Tidak dapat menyimpan gambar QRIS di perangkat ini.',
      );
    }
  }
}
