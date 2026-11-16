import 'package:flutter/material.dart';
import '../../data/mock_profile_data.dart';
import '../../models/user_profile_model.dart';
import '../login_screen.dart';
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

class CustomerProfileScreen extends StatefulWidget {
  final VoidCallback? onNavigateToActivity;

  const CustomerProfileScreen({
    super.key,
    this.onNavigateToActivity,
  });

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  late UserProfileModel _profile;
  late List<RegisteredAcUnitModel> _acUnits;
  late List<UserAddressModel> _addresses;

  @override
  void initState() {
    super.initState();
    _profile = MockProfileRepository.defaultProfile;
    _acUnits = List.from(MockProfileRepository.initialUnits);
    _addresses = List.from(MockProfileRepository.initialAddresses);
  }

  void _showFeedback(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openRegisteredUnitsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => RegisteredAcUnitsSheet(
        units: _acUnits,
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
                initialCategoryTitle: 'Cuci ${unit.roomName}',
              ),
            ),
          );
        },
      ),
    );
  }

  void _openAddUnitDialog() {
    final nameCtrl = TextEditingController();
    final brandCtrl = TextEditingController(text: 'Daikin');
    final pkCtrl = TextEditingController(text: '1 PK');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Daftarkan Unit AC Baru',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Ruangan',
                  hintText: 'Contoh: AC Ruang Kerja',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: brandCtrl,
                decoration: const InputDecoration(
                  labelText: 'Merk AC',
                  hintText: 'Daikin / Panasonic / Sharp',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pkCtrl,
                decoration: const InputDecoration(
                  labelText: 'Kapasitas PK',
                  hintText: '0.5 PK / 1 PK / 1.5 PK / 2 PK',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) {
                final newUnit = RegisteredAcUnitModel(
                  id: 'UNIT-${DateTime.now().millisecondsSinceEpoch}',
                  roomName: nameCtrl.text.trim(),
                  brand: brandCtrl.text.trim(),
                  pk: pkCtrl.text.trim(),
                  lastServiceDate: 'Baru Didaftarkan',
                  nextServiceSchedule: 'Siap Dijadwalkan',
                  healthStatus: 'Belum Ada Riwayat',
                  isDueForService: false,
                );
                setState(() {
                  _acUnits.add(newUnit);
                  _profile = _profile.copyWith(
                    registeredUnitsCount: _acUnits.length,
                  );
                });
                Navigator.pop(ctx);
                _showFeedback('Unit "${newUnit.roomName}" berhasil didaftarkan!');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF005D9E),
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  void _openSavedAddressesSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => SavedAddressesSheet(
        addresses: _addresses,
        onSaveAddress: (updated) {
          setState(() {
            final idx = _addresses.indexWhere((a) => a.id == updated.id);
            if (idx != -1) {
              if (updated.isPrimary) {
                for (int i = 0; i < _addresses.length; i++) {
                  _addresses[i] = _addresses[i].copyWith(isPrimary: false);
                }
              }
              _addresses[idx] = updated;
            } else {
              _addresses.add(updated);
            }
          });
        },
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
    final emailCtrl = TextEditingController(text: _profile.email);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Ubah Profil Pelanggan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Lengkap',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nomor WhatsApp',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _profile = _profile.copyWith(
                  name: nameCtrl.text.trim(),
                  phoneNumber: phoneCtrl.text.trim(),
                  email: emailCtrl.text.trim(),
                );
              });
              Navigator.pop(ctx);
              _showFeedback('Profil berhasil diperbarui!');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF005D9E),
              foregroundColor: Colors.white,
            ),
            child: const Text('Simpan'),
          ),
        ],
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

  void _openAvatarPickerSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AvatarPickerSheet(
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
        onConfirmLogout: () {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (c) => const LoginScreen()),
            (route) => false,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Consistent Top App Bar
                HomeTopBar(
                  backgroundColor: Colors.white,
                  avatarAsset: _profile.avatarAsset,
                  onNotificationTap: () => _showFeedback('Tidak ada notifikasi baru.'),
                  onProfileTap: _openAvatarPickerSheet,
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFDBEAFE)),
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
                ),

                const Divider(height: 1, color: Color(0xFFE2E8F0)),

                // Scrollable Content
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                    children: [
                      // 1. Profile Header Card
                      ProfileHeaderCard(
                        profile: _profile,
                        onEditProfileTap: _openEditProfileDialog,
                        onAvatarTap: _openAvatarPickerSheet,
                      ),

                      const SizedBox(height: 14),

                      // 2. Stats Row (AC Terdaftar & Servis Selesai)
                      ProfileStatsRow(
                        unitCount: _acUnits.length,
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
                                '${_acUnits.length} pendingin ruangan terdaftar',
                            trailingBadge: '${_acUnits.length} Unit',
                            onTap: _openRegisteredUnitsSheet,
                          ),
                          ProfileMenuTile(
                            icon: Icons.location_on_rounded,
                            iconColor: const Color(0xFF059669),
                            iconBgColor: const Color(0xFFECFDF5),
                            title: 'Daftar Alamat Tersimpan',
                            subtitle:
                                'Edit alamat, koordinat & catatan gerbang',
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
                            subtitle: 'Unduh kuitansi resmi bertanda tangan digital',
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
                            subtitle: 'Respon cepat keluhan teknisi & jadwal',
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
                            subtitle: 'Preferensi push notification & bahasa',
                            onTap: _openSettingsSheet,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // 6. Tombol Logout
                      InkWell(
                        onTap: _confirmLogout,
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: const Color(0xFFFECACA),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(
                                Icons.logout_rounded,
                                color: Color(0xFFDC2626),
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Keluar dari Akun',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFDC2626),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Version & Credits
                      Center(
                        child: Column(
                          children: const [
                            Text(
                              'ACPair Indonesia • Versi 2.4.0',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Servis & Cuci AC Nyaman, Dingin, Bergaransi Resmi',
                              style: TextStyle(
                                fontSize: 10,
                                color: Color(0xFFCBD5E1),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
