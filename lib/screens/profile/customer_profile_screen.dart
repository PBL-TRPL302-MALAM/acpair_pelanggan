import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/order_manager.dart';
import '../../models/unit_ac_model.dart';
import '../../models/user_profile_model.dart';
import '../../services/api_service.dart';
import '../../services/auth_session_manager.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_modal_sheet.dart';
import '../order/order_booking_wizard_screen.dart';
import 'dialogs/logout_confirmation_dialog.dart';
import 'widgets/profile_header_card.dart';
import 'widgets/profile_menu_group.dart';
import 'widgets/profile_menu_tile.dart';
import 'widgets/profile_stats_row.dart';
import 'widgets/registered_ac_units_sheet.dart';
import 'widgets/saved_addresses_sheet.dart';
import 'widgets/invoice_history_sheet.dart';
import 'widgets/customer_care_sheet.dart';
import 'widgets/bnsp_standard_sheet.dart';
import 'widgets/profile_settings_sheet.dart';
import 'widgets/avatar_picker_sheet.dart';
import '../home/widgets/home_top_bar.dart';
import '../home/widgets/notifications_sheet.dart';

class CustomerProfileScreen extends StatefulWidget {
  final VoidCallback? onNavigateToActivity;
  final VoidCallback? onProfileUpdated;
  final VoidCallback? onOpenNotifications;
  final int notificationCount;

  /// Hook opsional untuk pengujian widget tanpa perlu channel kamera/galeri native.
  static Future<XFile?> Function(ImageSource source)? pickImageOverride;

  const CustomerProfileScreen({
    super.key,
    this.onNavigateToActivity,
    this.onProfileUpdated,
    this.onOpenNotifications,
    this.notificationCount = 0,
  });

  @override
  State<CustomerProfileScreen> createState() => CustomerProfileScreenState();
}

class CustomerProfileScreenState extends State<CustomerProfileScreen> {
  UserProfileModel _profile = const UserProfileModel();
  List<UnitAcModel> _acUnits = [];
  List<UserAddressModel> _addresses = [];
  bool _isLoadingProfile = false;
  bool _isUploadingPhoto = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> refreshProfile() => _loadProfile();

  List<UserAddressModel> _buildAddressList({
    required String alamatDetail,
    double? lat,
    double? lng,
  }) {
    final trimmed = alamatDetail.trim();
    if (trimmed.isEmpty) return [];
    return [
      UserAddressModel(
        id: 'PRIMARY',
        label: 'Alamat Utama',
        fullAddress: trimmed,
        latitude: lat,
        longitude: lng,
        isPrimary: true,
      ),
    ];
  }

  Future<void> _loadProfile() async {
    if (mounted) {
      setState(() => _isLoadingProfile = true);
    }

    String userId = '';

    // 1. Muat cache lokal dari SharedPreferences terlebih dahulu
    try {
      final user = await ApiService.getUserData();
      final loc = await ApiService.getSavedLocationData();

      userId = (user['id'] ?? await ApiService.getUserId() ?? '').trim();
      final nama = (user['nama'] ?? '').trim();
      final noTelepon = (user['no_telepon'] ?? '').trim();
      final fotoProfil = (user['foto_profil'] ?? '').trim();
      final savedAlamat = (loc['saved_alamat'] as String? ?? '').trim();
      final savedLat = loc['saved_lat'] as double?;
      final savedLng = loc['saved_lng'] as double?;

      if (mounted) {
        setState(() {
          _profile = _profile.copyWith(
            id: userId,
            name: nama.isNotEmpty ? nama : _profile.name,
            phoneNumber:
                noTelepon.isNotEmpty ? noTelepon : _profile.phoneNumber,
            fotoProfil: fotoProfil.isNotEmpty ? fotoProfil : _profile.fotoProfil,
            alamatDetail:
                savedAlamat.isNotEmpty ? savedAlamat : _profile.alamatDetail,
            lokasiLat: savedLat ?? _profile.lokasiLat,
            lokasiLng: savedLng ?? _profile.lokasiLng,
          );
          _addresses = _buildAddressList(
            alamatDetail: _profile.alamatDetail,
            lat: _profile.lokasiLat,
            lng: _profile.lokasiLng,
          );
        });
      }
    } catch (_) {
      // Abaikan jika SharedPreferences belum tersedia
    }

    // 2. Panggil GET /pelanggan/{id}/profil & GET /pelanggan/{id}/unit-ac untuk data asli dari database
    if (userId.isNotEmpty) {
      final results = await Future.wait<dynamic>([
        ApiService.getPelangganProfil(userId),
        ApiService.getUnitAc(userId).catchError((_) => <UnitAcModel>[]),
      ]);
      final result = results[0] as Map<String, dynamic>;
      final fetchedUnits = results[1] as List<UnitAcModel>;

      if (mounted) {
        setState(() {
          _acUnits = fetchedUnits;
          if (result['success'] == true && result['data'] is Map) {
            final data = result['data'] as Map<String, dynamic>;
            final nama = (data['nama'] ?? '').toString().trim();
            final noTelepon = (data['no_telepon'] ?? '').toString().trim();
            final fotoProfil =
                (data['foto_profil'] ?? '').toString().trim();
            final rawAlamat =
                (data['alamat_detail'] ?? '').toString().trim();
            final rawLat = data['lokasi_lat'];
            final rawLng = data['lokasi_lng'];
            final apiLat = rawLat is num
                ? rawLat.toDouble()
                : (rawLat != null ? double.tryParse(rawLat.toString()) : null);
            final apiLng = rawLng is num
                ? rawLng.toDouble()
                : (rawLng != null ? double.tryParse(rawLng.toString()) : null);

            final effectiveAlamat = rawAlamat.isNotEmpty
                ? rawAlamat
                : _profile.alamatDetail;
            final effectiveLat = apiLat ?? _profile.lokasiLat;
            final effectiveLng = apiLng ?? _profile.lokasiLng;

            if (rawAlamat.isNotEmpty) {
              ApiService.saveLocationData(
                alamat: rawAlamat,
                lat: apiLat,
                lng: apiLng,
              );
            }

            final apiUnitCount = (data['total_unit_ac'] as int?) ?? 0;
            final totalUnitAc = fetchedUnits.isNotEmpty
                ? fetchedUnits.length
                : apiUnitCount;
            final totalServisSelesai =
                (data['total_servis_selesai'] as int?) ?? 0;

            _profile = _profile.copyWith(
              id: (data['id'] ?? userId).toString(),
              name: nama.isNotEmpty ? nama : _profile.name,
              phoneNumber:
                  noTelepon.isNotEmpty ? noTelepon : _profile.phoneNumber,
              fotoProfil: fotoProfil.isNotEmpty ? fotoProfil : _profile.fotoProfil,
              alamatDetail: effectiveAlamat,
              lokasiLat: effectiveLat,
              lokasiLng: effectiveLng,
              registeredUnitsCount: totalUnitAc,
              completedServicesCount: totalServisSelesai,
            );
            _addresses = _buildAddressList(
              alamatDetail: effectiveAlamat,
              lat: effectiveLat,
              lng: effectiveLng,
            );
          } else if (fetchedUnits.isNotEmpty) {
            _profile = _profile.copyWith(
              registeredUnitsCount: fetchedUnits.length,
            );
          }
        });
        if (result['success'] == true) {
          widget.onProfileUpdated?.call();
        }
      }
    }

    if (mounted) {
      setState(() => _isLoadingProfile = false);
    }
  }

  void _showFeedback(String message, {Color? backgroundColor}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openRegisteredUnitsSheet() async {
    final userId = _profile.id.isNotEmpty
        ? _profile.id
        : (await ApiService.getUserId() ?? '');
    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => RegisteredAcUnitsSheet(
        pelangganId: userId,
        initialUnits: _acUnits,
        onUnitsChanged: (units) {
          if (!mounted) return;
          setState(() {
            _acUnits = units;
            _profile = _profile.copyWith(registeredUnitsCount: units.length);
          });
        },
        onAddNewUnit: () {
          Navigator.pop(ctx);
          _openAddUnitDialog();
        },
        onOrderForUnit: (unit) {
          Navigator.pop(ctx);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (c) => OrderBookingWizardScreen(
                initialStep: 1,
                initialUnitAcId: unit.id,
              ),
            ),
          );
        },
      ),
    );
  }

  void _openAddUnitDialog() {
    const jenisOptions = [
      'Split Wall',
      'Cassette',
      'Floor Standing',
      'Inverter Smart',
    ];
    const pkOptions = ['0.5 PK', '0.75 PK', '1 PK', '1.5 PK', '2 PK'];

    String selectedJenis = jenisOptions.first;
    String selectedPk = '1 PK';
    final brandCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          title: const AppDialogTitle(
            title: 'Daftarkan Unit AC Baru',
            subtitle: 'Simpan unit AC agar pemesanan lebih praktis',
            icon: Icons.ac_unit_rounded,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedJenis,
                  decoration: appDialogInputDecoration(
                    labelText: 'Jenis AC *',
                    prefixIcon: Icons.ac_unit_rounded,
                  ),
                  items: jenisOptions
                      .map((j) => DropdownMenuItem(value: j, child: Text(j)))
                      .toList(),
                  onChanged: isSaving
                      ? null
                      : (val) {
                          if (val != null) {
                            setDialogState(() => selectedJenis = val);
                          }
                        },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: brandCtrl,
                  enabled: !isSaving,
                  decoration: appDialogInputDecoration(
                    labelText: 'Merek AC *',
                    hintText: 'Contoh: Daikin, Panasonic, Sharp, LG',
                    prefixIcon: Icons.branding_watermark_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedPk,
                  decoration: appDialogInputDecoration(
                    labelText: 'Kapasitas PK *',
                    prefixIcon: Icons.speed_rounded,
                  ),
                  items: pkOptions
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: isSaving
                      ? null
                      : (val) {
                          if (val != null) {
                            setDialogState(() => selectedPk = val);
                          }
                        },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  enabled: !isSaving,
                  maxLines: 2,
                  decoration: appDialogInputDecoration(
                    labelText: 'Catatan (Opsional)',
                    hintText: 'Contoh: Kamar Utama Lantai 2',
                    prefixIcon: Icons.notes_rounded,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final merek = brandCtrl.text.trim();
                      if (merek.isEmpty) {
                        _showFeedback(
                          'Silakan masukkan merek AC terlebih dahulu.',
                          backgroundColor: AppColors.error,
                        );
                        return;
                      }

                      final userId = _profile.id.isNotEmpty
                          ? _profile.id
                          : (await ApiService.getUserId() ?? '');
                      if (userId.isEmpty) {
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showFeedback(
                          'Sesi pengguna tidak ditemukan. Silakan masuk kembali.',
                          backgroundColor: AppColors.error,
                        );
                        return;
                      }

                      setDialogState(() => isSaving = true);
                      final result = await ApiService.createUnitAc(
                        pelangganId: userId,
                        jenisAc: selectedJenis,
                        merek: merek,
                        kapasitasPk: selectedPk,
                        catatan: noteCtrl.text.trim(),
                      );
                      if (!ctx.mounted) return;
                      setDialogState(() => isSaving = false);

                      final message = (result['message'] ?? '').toString();
                      if (result['success'] == true) {
                        final createdUnit = result['data'] as UnitAcModel?;
                        if (mounted) {
                          setState(() {
                            if (createdUnit != null) {
                              _acUnits = [createdUnit, ..._acUnits];
                            }
                            _profile = _profile.copyWith(
                              registeredUnitsCount: _acUnits.isNotEmpty
                                  ? _acUnits.length
                                  : _profile.registeredUnitsCount + 1,
                            );
                          });
                        }
                        Navigator.pop(ctx);
                        if (mounted) {
                          _showFeedback(
                            message.isNotEmpty
                                ? message
                                : 'Unit AC berhasil ditambahkan!',
                            backgroundColor: AppColors.success,
                          );
                        }
                      } else {
                        if (mounted) {
                          _showFeedback(
                            message.isNotEmpty
                                ? message
                                : 'Gagal menambahkan unit AC.',
                            backgroundColor: AppColors.error,
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF005D9E),
                foregroundColor: Colors.white,
              ),
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _handleUpdateAddress(UserAddressModel updated) async {
    final userId = _profile.id.isNotEmpty
        ? _profile.id
        : (await ApiService.getUserId() ?? '');

    if (userId.isEmpty) {
      if (mounted) {
        _showFeedback(
          'Sesi pengguna tidak ditemukan. Silakan masuk kembali.',
          backgroundColor: AppColors.error,
        );
      }
      return false;
    }

    final result = await ApiService.updatePelangganProfil(
      id: userId,
      alamatDetail: updated.fullAddress,
      lokasiLat: updated.latitude,
      lokasiLng: updated.longitude,
    );

    if (!mounted) return false;

    final message = (result['message'] ?? '').toString();
    if (result['success'] == true) {
      setState(() {
        _profile = _profile.copyWith(
          alamatDetail: updated.fullAddress,
          lokasiLat: updated.latitude,
          lokasiLng: updated.longitude,
        );
        _addresses = _buildAddressList(
          alamatDetail: updated.fullAddress,
          lat: updated.latitude,
          lng: updated.longitude,
        );
      });
      _showFeedback(
        message.isNotEmpty ? message : 'Alamat berhasil disimpan ke database!',
        backgroundColor: AppColors.success,
      );
      return true;
    } else {
      _showFeedback(
        message.isNotEmpty ? message : 'Gagal menyimpan perubahan alamat.',
        backgroundColor: AppColors.error,
      );
      return false;
    }
  }

  void _openSavedAddressesSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SavedAddressesSheet(
        addresses: _addresses,
        onSaveAddress: _handleUpdateAddress,
        onSetPrimary: (primary) {
          setState(() {
            for (int i = 0; i < _addresses.length; i++) {
              _addresses[i] = _addresses[i]
                  .copyWith(isPrimary: _addresses[i].id == primary.id);
            }
          });
        },
      ),
    );
  }

  void _openEditProfileDialog() {
    final nameCtrl = TextEditingController(text: _profile.name);
    final phoneCtrl = TextEditingController(text: _profile.phoneNumber);
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          title: const AppDialogTitle(
            title: 'Ubah Profil Pelanggan',
            subtitle: 'Perbarui nama tampilan akun Anda',
            icon: Icons.person_outline_rounded,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  enabled: !isSaving,
                  decoration: appDialogInputDecoration(
                    labelText: 'Nama Lengkap',
                    prefixIcon: Icons.person_outline_rounded,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phoneCtrl,
                  enabled: false,
                  decoration: appDialogInputDecoration(
                    labelText: 'Nomor WhatsApp',
                    prefixIcon: Icons.phone_outlined,
                    helperText: 'Nomor WhatsApp terikat dengan akun login',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final newName = nameCtrl.text.trim();
                      if (newName.isEmpty) {
                        _showFeedback(
                          'Nama lengkap tidak boleh kosong.',
                          backgroundColor: AppColors.error,
                        );
                        return;
                      }

                      final userId = _profile.id.isNotEmpty
                          ? _profile.id
                          : (await ApiService.getUserId() ?? '');

                      if (userId.isEmpty) {
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showFeedback(
                          'Sesi pengguna tidak ditemukan. Silakan masuk kembali.',
                          backgroundColor: AppColors.error,
                        );
                        return;
                      }

                      setDialogState(() => isSaving = true);
                      final result = await ApiService.updatePelangganProfil(
                        id: userId,
                        nama: newName,
                      );
                      if (!ctx.mounted) return;
                      setDialogState(() => isSaving = false);

                      final message = (result['message'] ?? '').toString();
                      if (result['success'] == true) {
                        if (mounted) {
                          setState(() {
                            _profile = _profile.copyWith(name: newName);
                          });
                        }
                        Navigator.pop(ctx);
                        if (mounted) {
                          _showFeedback(
                            message.isNotEmpty
                                ? message
                                : 'Profil berhasil diperbarui!',
                            backgroundColor: AppColors.success,
                          );
                        }
                      } else {
                        if (mounted) {
                          _showFeedback(
                            message.isNotEmpty
                                ? message
                                : 'Gagal memperbarui profil.',
                            backgroundColor: AppColors.error,
                          );
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF005D9E),
                foregroundColor: Colors.white,
              ),
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _openInvoiceHistorySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const InvoiceHistorySheet(),
    );
  }

  void _openCustomerCareSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const CustomerCareSheet(),
    );
  }

  void _openBnspStandardSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const BnspStandardSheet(),
    );
  }

  void _openSettingsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const ProfileSettingsSheet(),
    );
  }

  Future<void> _handlePickAndUploadAvatar(ImageSource source) async {
    if (_isUploadingPhoto) return;

    final userId = _profile.id.isNotEmpty
        ? _profile.id
        : (await ApiService.getUserId() ?? '');
    if (!mounted) return;

    if (userId.trim().isEmpty) {
      _showFeedback(
        'Sesi pengguna tidak ditemukan. Silakan masuk kembali.',
        backgroundColor: AppColors.error,
      );
      return;
    }

    XFile? pickedFile;
    try {
      if (CustomerProfileScreen.pickImageOverride != null) {
        pickedFile = await CustomerProfileScreen.pickImageOverride!(source);
      } else {
        pickedFile = await ImagePicker().pickImage(
          source: source,
          maxWidth: 1280,
          maxHeight: 1280,
          imageQuality: 85,
        );
      }
    } on PlatformException catch (e) {
      if (!mounted) return;
      final code = e.code.toLowerCase();
      if (code.contains('access_denied') || code.contains('permission')) {
        _showFeedback(
          'Izin akses kamera atau galeri ditolak. Silakan izinkan di pengaturan perangkat.',
          backgroundColor: AppColors.error,
        );
      } else if (code.contains('camera') || code.contains('no_available')) {
        _showFeedback(
          'Kamera tidak tersedia pada perangkat ini. Silakan pilih dari galeri.',
          backgroundColor: AppColors.error,
        );
      } else {
        _showFeedback(
          'Gagal membuka ${source == ImageSource.camera ? 'kamera' : 'galeri'}. Silakan coba lagi.',
          backgroundColor: AppColors.error,
        );
      }
      return;
    } catch (_) {
      if (!mounted) return;
      _showFeedback(
        'Gagal membuka ${source == ImageSource.camera ? 'kamera' : 'galeri'} pada perangkat ini.',
        backgroundColor: AppColors.error,
      );
      return;
    }

    if (!mounted) return;

    if (pickedFile == null) {
      _showFeedback('Pemilihan foto profil dibatalkan.');
      return;
    }

    Uint8List bytes;
    try {
      bytes = await pickedFile.readAsBytes();
    } catch (_) {
      if (!mounted) return;
      _showFeedback(
        'File foto tidak dapat dibaca. Silakan pilih gambar lain.',
        backgroundColor: AppColors.error,
      );
      return;
    }

    if (!mounted) return;
    setState(() {
      _isUploadingPhoto = true;
      _isLoadingProfile = true;
    });

    final result = await ApiService.uploadPelangganFotoProfil(
      id: userId,
      bytes: bytes,
      fileName: pickedFile.name,
      mimeType: pickedFile.mimeType,
    );

    if (!mounted) return;
    setState(() {
      _isUploadingPhoto = false;
      _isLoadingProfile = false;
    });

    final message = (result['message'] ?? '').toString().trim();
    if (result['success'] == true) {
      final newFotoUrl = (result['foto_profil'] ?? '').toString().trim();
      final previousUrl = _profile.fotoProfil?.trim();
      if (previousUrl != null && previousUrl.isNotEmpty) {
        PaintingBinding.instance.imageCache.evict(NetworkImage(previousUrl));
      }
      if (newFotoUrl.isNotEmpty) {
        PaintingBinding.instance.imageCache.evict(NetworkImage(newFotoUrl));
      }

      setState(() {
        _profile = _profile.copyWith(
          fotoProfil: newFotoUrl.isNotEmpty ? newFotoUrl : _profile.fotoProfil,
        );
      });
      widget.onProfileUpdated?.call();

      _showFeedback(
        message.isNotEmpty ? message : 'Foto profil berhasil diperbarui!',
        backgroundColor: AppColors.success,
      );
    } else {
      _showFeedback(
        message.isNotEmpty
            ? message
            : 'Gagal mengunggah foto profil. Periksa koneksi Anda.',
        backgroundColor: AppColors.error,
      );
    }
  }

  Future<void> _openFallbackNotificationsSheet() async {
    try {
      final items = await ApiService.getNotifications();
      if (!mounted) return;
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => NotificationsSheet(
          notifications: items,
          onRefresh: () async {
            await ApiService.getNotifications();
          },
          onNotificationTap: (notif) {
            Navigator.of(ctx).pop();
            if (notif.orderId != null && notif.orderId! > 0) {
              widget.onNavigateToActivity?.call();
            }
          },
        ),
      );
    } catch (_) {
      if (!mounted) return;
      _showFeedback('Gagal memuat notifikasi.', backgroundColor: AppColors.error);
    }
  }

  void _openAvatarPickerSheet() {
    if (_isUploadingPhoto) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AvatarPickerSheet(
        onPickImageSource: _handlePickAndUploadAvatar,
        onSelectAvatar: (newAsset) {
          setState(() {
            _profile = _profile.copyWith(avatarAsset: newAsset);
          });
        },
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => LogoutConfirmationDialog(
        onConfirmLogout: () async {
          try {
            await ApiService.logout();
          } finally {
            OrderManager.cancelOrder();
            if (mounted) {
              Navigator.of(context).pushNamedAndRemoveUntil(
                '/login',
                (route) => false,
              );
            } else {
              AuthSessionManager.navigatorKey.currentState
                  ?.pushNamedAndRemoveUntil('/login', (route) => false);
            }
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final addressSubtitle = _profile.alamatDetail.trim().isNotEmpty
        ? _profile.alamatDetail.trim()
        : 'Belum ada alamat tersimpan — ketuk untuk mengatur';

    return Scaffold(
      backgroundColor: AppColors.pageBackground,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Consistent Top App Bar
                ValueListenableBuilder<int>(
                  valueListenable: ApiService.unreadNotificationCount,
                  builder: (context, unreadCount, _) => HomeTopBar(
                    backgroundColor: Colors.white,
                    customerName: _profile.name,
                    fotoProfil: _profile.fotoProfil,
                    avatarAsset: _profile.avatarAsset,
                    notificationCount: unreadCount > 0
                        ? unreadCount
                        : widget.notificationCount,
                    onNotificationTap: () {
                      if (widget.onOpenNotifications != null) {
                        widget.onOpenNotifications!();
                        return;
                      }
                      _openFallbackNotificationsSheet();
                    },
                    onProfileTap: _openAvatarPickerSheet,
                  ),
                ),

                // 2. Sub-Header Section
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                  color: Colors.white,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'AKUN PELANGGAN',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF64748B),
                              letterSpacing: 0.8,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Profil Saya',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.4,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_isLoadingProfile)
                            const Padding(
                              padding: EdgeInsets.only(right: 10),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF0077C8),
                                ),
                              ),
                            ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFDBEAFE),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(
                                  Icons.verified_user_rounded,
                                  size: 14,
                                  color: Color(0xFF0077C8),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Verified',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0077C8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const Divider(height: 1, color: Color(0xFFE2E8F0)),

                // Scrollable Content with Pull-to-Refresh
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.pageBackgroundGradientStart,
                          AppColors.pageBackgroundGradientMid,
                          AppColors.pageBackgroundGradientEnd,
                        ],
                        stops: [0.0, 0.45, 1.0],
                      ),
                    ),
                    child: RefreshIndicator(
                      onRefresh: _loadProfile,
                      color: AppColors.primary,
                      child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                      children: [
                        // 1. Profile Header Card
                        ProfileHeaderCard(
                          profile: _profile,
                          onEditProfileTap: _openEditProfileDialog,
                          onAvatarTap: _openAvatarPickerSheet,
                        ),

                        const SizedBox(height: 14),

                        // 2. Stats Row (AC Terdaftar & Riwayat Servis dari API)
                        ProfileStatsRow(
                          unitCount: _profile.registeredUnitsCount,
                          completedCount: _profile.completedServicesCount,
                          onUnitsTap: _openRegisteredUnitsSheet,
                          onServicesTap: () {
                            if (widget.onNavigateToActivity != null) {
                              widget.onNavigateToActivity!();
                            }
                          },
                        ),

                        const SizedBox(height: 20),

                        // 3. Grup Manajemen Aset AC & Lokasi
                        ProfileMenuGroup(
                          title: 'Manajemen Aset & Lokasi',
                          children: [
                            ProfileMenuTile(
                              icon: Icons.ac_unit_rounded,
                              iconColor: const Color(0xFF0077C8),
                              iconBgColor: const Color(0xFFEFF6FF),
                              title: 'Unit AC Saya',
                              subtitle:
                                  '${_profile.registeredUnitsCount} pendingin ruangan terdaftar',
                              trailingBadge:
                                  '${_profile.registeredUnitsCount} Unit',
                              onTap: _openRegisteredUnitsSheet,
                            ),
                            ProfileMenuTile(
                              icon: Icons.location_on_rounded,
                              iconColor: const Color(0xFF059669),
                              iconBgColor: const Color(0xFFECFDF5),
                              title: 'Daftar Alamat Tersimpan',
                              subtitle: addressSubtitle,
                              trailingBadge: 'Edit Alamat',
                              trailingBadgeColor: const Color(0xFFDCFCE7),
                              trailingBadgeTextColor: const Color(0xFF15803D),
                              onTap: _openSavedAddressesSheet,
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // 4. Grup Pembayaran & Keuangan
                        ProfileMenuGroup(
                          title: 'Pembayaran & Transaksi',
                          children: [
                            ProfileMenuTile(
                              icon: Icons.receipt_long_rounded,
                              iconColor: const Color(0xFF475569),
                              iconBgColor: const Color(0xFFF1F5F9),
                              title: 'Riwayat E-Invoice & Kuitansi',
                              subtitle:
                                  'Unduh kuitansi resmi bertanda tangan digital',
                              trailingBadge: 'PDF',
                              onTap: _openInvoiceHistorySheet,
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // 5. Grup Bantuan & Pengaturan
                        ProfileMenuGroup(
                          title: 'Pusat Bantuan & Aplikasi',
                          children: [
                            ProfileMenuTile(
                              icon: Icons.chat_bubble_rounded,
                              iconColor: const Color(0xFF25D366),
                              iconBgColor: const Color(0xFFDCFCE7),
                              title: 'Customer Care WhatsApp 24/7',
                              subtitle:
                                  'Respon cepat keluhan teknisi & jadwal',
                              trailingBadge: 'Online',
                              trailingBadgeColor: const Color(0xFFDCFCE7),
                              trailingBadgeTextColor: const Color(0xFF16A34A),
                              onTap: _openCustomerCareSheet,
                            ),
                            ProfileMenuTile(
                              icon: Icons.verified_rounded,
                              iconColor: const Color(0xFF0077C8),
                              iconBgColor: const Color(0xFFEFF6FF),
                              title: 'Standar SOP Teknisi BNSP',
                              subtitle:
                                  'Mitra terverifikasi & tarif tanpa siluman',
                              onTap: _openBnspStandardSheet,
                            ),
                            ProfileMenuTile(
                              icon: Icons.settings_rounded,
                              iconColor: const Color(0xFF64748B),
                              iconBgColor: const Color(0xFFF8FAFC),
                              title: 'Pengaturan Notifikasi & Akun',
                              subtitle:
                                  'Preferensi push notification & bahasa',
                              onTap: _openSettingsSheet,
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // 6. Tombol Logout
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: OutlinedButton.icon(
                            onPressed: _confirmLogout,
                            icon: const Icon(
                              Icons.logout_rounded,
                              size: 19,
                              color: Color(0xFFDC2626),
                            ),
                            label: const Text(
                              'Keluar dari Akun',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: Color(0xFFFCA5A5),
                                width: 1.3,
                              ),
                              backgroundColor: const Color(0xFFFEF2F2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Version & Credits
                        Center(
                          child: Column(
                            children: const [
                              Text(
                                'AcPair • Versi 1.0.1',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                '© 2026 AcPair • Servis & Cuci AC Nyaman, Dingin, Bergaransi Resmi',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFFCBD5E1),
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
