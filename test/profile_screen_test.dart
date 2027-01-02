import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acpair_pelanggan/data/order_manager.dart';
import 'package:acpair_pelanggan/screens/home/customer_home_screen.dart';
import 'package:acpair_pelanggan/screens/home/widgets/home_top_bar.dart';
import 'package:acpair_pelanggan/screens/activity/customer_activity_screen.dart';
import 'package:acpair_pelanggan/screens/profile/customer_profile_screen.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/registered_ac_units_sheet.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/saved_addresses_sheet.dart';
import 'package:acpair_pelanggan/screens/profile/dialogs/logout_confirmation_dialog.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/invoice_history_sheet.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/customer_care_sheet.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/bnsp_standard_sheet.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/change_pin_sheet.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/edit_profile_sheet.dart';
import 'package:acpair_pelanggan/screens/profile/widgets/avatar_picker_sheet.dart';
import 'package:acpair_pelanggan/screens/main_navigation_shell.dart';

void main() {
  setUp(() {
    OrderManager.cancelOrder();
  });

  group('Halaman Profil Pelanggan & Alur Navigasi', () {
    testWidgets('1. Navigasi ke Profil via Bottom Navigation Bar (Label "Profil")',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: MainNavigationShell(initialIndex: 0),
        ),
      );
      await tester.pumpAndSettle();

      // Memastikan ada tab Beranda, Aktivitas, dan Profil (bukan Akun)
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Aktivitas'), findsOneWidget);
      expect(find.text('Profil'), findsOneWidget);
      expect(find.text('Akun'), findsNothing);

      // Ketuk tab 'Profil'
      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();

      // Memastikan layar CustomerProfileScreen tampil
      expect(find.byType(CustomerProfileScreen), findsOneWidget);
      expect(find.text('Profil Saya'), findsOneWidget);
      expect(find.text('Fauzi Saputra'), findsOneWidget);
    });

    testWidgets('2. Navigasi ke Profil via Foto Profil pada Top Navbar Beranda',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: MainNavigationShell(initialIndex: 0),
        ),
      );
      await tester.pumpAndSettle();

      // Berada di Beranda awalnya
      expect(find.byType(CustomerHomeScreen), findsOneWidget);

      // Cari avatar di HomeTopBar
      final avatarFinder = find.descendant(
        of: find.byType(HomeTopBar),
        matching: find.image(const AssetImage('icon/customer_avatar.jpg')),
      );
      expect(avatarFinder, findsOneWidget);
      await tester.tap(avatarFinder);
      await tester.pumpAndSettle();

      // Harus berpindah ke CustomerProfileScreen
      expect(find.byType(CustomerProfileScreen), findsOneWidget);
      expect(find.text('Profil Saya'), findsOneWidget);
    });

    testWidgets('3. Navigasi ke Profil via Foto Profil pada Top Navbar Aktivitas',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: MainNavigationShell(initialIndex: 1),
        ),
      );
      await tester.pumpAndSettle();

      // Berada di Aktivitas awalnya
      expect(find.byType(CustomerActivityScreen), findsOneWidget);

      // Ketuk avatar pelanggan di top bar Aktivitas
      final avatarImage = find.image(const AssetImage('icon/customer_avatar.jpg')).first;
      await tester.tap(avatarImage);
      await tester.pumpAndSettle();

      // Harus berpindah ke CustomerProfileScreen
      expect(find.byType(CustomerProfileScreen), findsOneWidget);
      expect(find.text('Profil Saya'), findsOneWidget);
    });

    testWidgets('4. Fitur Daftar Alamat & Edit Alamat Lengkap',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Temukan menu 'Daftar Alamat Tersimpan'
      expect(find.text('Daftar Alamat Tersimpan'), findsOneWidget);
      await tester.tap(find.text('Daftar Alamat Tersimpan'));
      await tester.pumpAndSettle();

      // Bottom sheet alamat harus terbuka
      expect(find.byType(SavedAddressesSheet), findsOneWidget);
      expect(find.text('Rumah Utama'), findsOneWidget);
      // Tekan tombol 'Edit Alamat' pertama di dalam sheet alamat
      final editBtn = find.descendant(
        of: find.byType(SavedAddressesSheet),
        matching: find.widgetWithText(ElevatedButton, 'Edit Alamat'),
      ).first;
      await tester.tap(editBtn);
      await tester.pumpAndSettle();

      // Modal form edit alamat harus tampil
      expect(find.text('Edit Alamat Layanan'), findsOneWidget);
      expect(find.text('Nama / Label Alamat'), findsOneWidget);
      expect(find.text('Catatan untuk Teknisi (Pagar / Satpam / Parkir)'), findsOneWidget);
      expect(find.text('Jadikan Alamat Utama'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);

      // Tekan simpan perubahan
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      // Memastikan kembali dan menampilkan snackbar berhasil
      expect(find.text('Alamat "Rumah Utama" berhasil diperbarui!'), findsOneWidget);
    });

    testWidgets('5. Fitur Unit AC Saya & Dialog Logout',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Buka Unit AC Saya
      await tester.tap(find.text('Unit AC Saya'));
      await tester.pumpAndSettle();

      expect(find.byType(RegisteredAcUnitsSheet), findsOneWidget);
      expect(find.text('AC Kamar Utama'), findsOneWidget);
      expect(find.text('AC Ruang Tamu'), findsOneWidget);
      expect(find.text('AC Kamar Anak'), findsOneWidget);
      expect(find.text('Daftarkan Unit AC Baru'), findsOneWidget);

      // Tutup sheet
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Scroll ListView ke bawah untuk menemukan tombol Keluar dari Akun
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await tester.pumpAndSettle();

      expect(find.text('Keluar dari Akun'), findsOneWidget);
      await tester.tap(find.text('Keluar dari Akun'));
      await tester.pumpAndSettle();

      // Dialog logout harus muncul
      expect(find.byType(LogoutConfirmationDialog), findsOneWidget);
      expect(find.text('Keluar dari Akun?'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Ya, Keluar'), findsOneWidget);

      // Batal logout
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();

      expect(find.byType(LogoutConfirmationDialog), findsNothing);
    });

    testWidgets('6. Verifikasi Member, Kupon, Pengingat Servis, dan Garansi sudah Dihapus',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Memastikan item yang diminta dihapus benar-benar tidak tampil
      expect(find.text('ACPair Prioritas • Gold Member'), findsNothing);
      expect(find.text('Pengingat Servis Rutin'), findsNothing);
      expect(find.text('Voucher & Kupon Saya'), findsNothing);
      expect(find.text('Klaim Garansi 30 Hari'), findsNothing);
      expect(find.text('Garansi Aktif'), findsNothing);
    });

    testWidgets('7. Menu Metode Pembayaran Dihapus & Uji Riwayat E-Invoice',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Memastikan menu 'Metode Pembayaran' telah dihapus dari profil
      expect(find.text('Metode Pembayaran'), findsNothing);

      // 2. Uji Riwayat E-Invoice
      expect(find.text('Riwayat E-Invoice & Kuitansi'), findsOneWidget);
      await tester.tap(find.text('Riwayat E-Invoice & Kuitansi'));
      await tester.pumpAndSettle();

      expect(find.byType(InvoiceHistorySheet), findsOneWidget);
      expect(find.text('INV/2025/02/1201'), findsOneWidget);

      // Buka detail kuitansi
      await tester.tap(find.text('INV/2025/02/1201'));
      await tester.pumpAndSettle();

      expect(find.text('Kuitansi Resmi ACPair'), findsOneWidget);
      expect(find.text('Unduh PDF'), findsOneWidget);

      // Klik Unduh PDF
      await tester.tap(find.text('Unduh PDF'));
      await tester.pumpAndSettle();

      // Tutup sheet invoice
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();
    });

    testWidgets('8. Interaktivitas Customer Care, SOP BNSP, dan Pengaturan',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Uji Customer Care WhatsApp
      expect(find.text('Customer Care WhatsApp 24/7'), findsOneWidget);
      await tester.tap(find.text('Customer Care WhatsApp 24/7'));
      await tester.pumpAndSettle();

      expect(find.byType(CustomerCareSheet), findsOneWidget);
      expect(find.text('Pusat Bantuan WhatsApp'), findsOneWidget);
      expect(find.text('Mulai Chat WhatsApp Sekarang'), findsOneWidget);

      await tester.tap(find.text('Mulai Chat WhatsApp Sekarang'));
      await tester.pumpAndSettle();

      // Scroll ListView agar menu SOP dan Pengaturan terlihat di layar
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();

      // 2. Uji Standar SOP Teknisi BNSP
      expect(find.text('Standar SOP Teknisi BNSP'), findsOneWidget);
      await tester.tap(find.text('Standar SOP Teknisi BNSP'));
      await tester.pumpAndSettle();

      expect(find.byType(BnspStandardSheet), findsOneWidget);
      expect(find.text('Mitra Teknisi Bersertifikat BNSP'), findsOneWidget);
      expect(find.text('Mengerti, Terima Kasih'), findsOneWidget);

      await tester.tap(find.text('Mengerti, Terima Kasih'));
      await tester.pumpAndSettle();

      // 3. Uji Edit Profil & Ubah PIN
      expect(find.text('Edit Profil'), findsOneWidget);
      expect(find.text('Ubah PIN'), findsOneWidget);
      expect(find.text('Pengaturan Notifikasi & Akun'), findsNothing);

      await tester.tap(find.text('Edit Profil'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileSheet), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      Navigator.of(tester.element(find.byType(EditProfileSheet))).pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ubah PIN'));
      await tester.pumpAndSettle();

      expect(find.byType(ChangePinSheet), findsOneWidget);
      expect(find.text('Ubah PIN Keamanan'), findsOneWidget);
      expect(find.text('Simpan PIN Baru'), findsOneWidget);
      Navigator.of(tester.element(find.byType(ChangePinSheet))).pop();
      await tester.pumpAndSettle();
    });

    testWidgets('9. Interaktivitas Ubah Foto Profil via Avatar Picker Sheet',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(440, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: CustomerProfileScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Ketuk avatar di ProfileHeaderCard (GestureDetector dengan Icon camera_alt_rounded)
      final avatarIcon = find.byIcon(Icons.camera_alt_rounded);
      expect(avatarIcon, findsOneWidget);
      await tester.tap(avatarIcon);
      await tester.pumpAndSettle();

      expect(find.byType(AvatarPickerSheet), findsOneWidget);
      expect(find.text('Pilih Foto Profil'), findsOneWidget);
      expect(find.text('Ambil Foto dari Kamera'), findsOneWidget);
      expect(find.text('Pilih dari Galeri'), findsOneWidget);

      // Pilih dari Galeri
      await tester.tap(find.text('Pilih dari Galeri'));
      await tester.pumpAndSettle();

      expect(find.byType(AvatarPickerSheet), findsNothing);
    });
  });
}
