import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acpair_pelanggan/main.dart';
import 'package:acpair_pelanggan/widgets/otp_modal_sheet.dart';
import 'package:acpair_pelanggan/screens/auth/account_not_found_screen.dart';
import 'package:acpair_pelanggan/screens/auth/customer_register_screen.dart';
import 'package:acpair_pelanggan/screens/auth/location_confirmation_screen.dart';
import 'package:acpair_pelanggan/screens/main_navigation_shell.dart';

void main() {
  testWidgets('ACPair login screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ACPairApp());
    expect(find.text('ACPair'), findsWidgets);
    expect(find.text('Masuk ke Akun Anda'), findsOneWidget);
  });

  testWidgets('Alur 1: Nomor Terdaftar -> Langsung Buka Modal OTP Instan',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ACPairApp());

    // Default nomor pada login screen adalah 812-8823-9014 (terdaftar)
    final otpButton = find.widgetWithText(ElevatedButton, 'Kirim Kode Masuk (OTP)');
    expect(otpButton, findsOneWidget);

    await tester.ensureVisible(otpButton);
    await tester.tap(otpButton);
    await tester.pump(); // Start loading
    await tester.pump(const Duration(milliseconds: 500)); // Complete delay
    await tester.pumpAndSettle();

    // Harus langsung membuka OtpModalSheet tanpa page perantara
    expect(find.byType(OtpModalSheet), findsOneWidget);
    expect(find.text('Verifikasi Kode Masuk'), findsOneWidget);
    expect(find.text('Isi Cepat Demo OTP (1234)'), findsOneWidget);
  });

  testWidgets(
      'Alur 2: Nomor Baru -> AccountNotFoundScreen -> Registrasi -> Lokasi',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const ACPairApp());

    // Ganti nomor ke nomor yang belum terdaftar
    final phoneField = find.byType(TextField).first;
    await tester.enterText(phoneField, '813-9912-7721');
    await tester.pump();

    final otpButton = find.widgetWithText(ElevatedButton, 'Kirim Kode Masuk (OTP)');
    await tester.ensureVisible(otpButton);
    await tester.tap(otpButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // Harus berada di AccountNotFoundScreen
    expect(find.byType(AccountNotFoundScreen), findsOneWidget);
    expect(find.textContaining('Yuk, Daftarkan Rumah'), findsOneWidget);

    // Klik tombol Daftar Akun Pelanggan Sekarang
    final registerButton = find.widgetWithText(
        ElevatedButton, 'Daftar Akun Pelanggan Sekarang');
    expect(registerButton, findsOneWidget);
    await tester.ensureVisible(registerButton);
    await tester.tap(registerButton);
    await tester.pumpAndSettle();

    // Harus berada di CustomerRegisterScreen
    expect(find.byType(CustomerRegisterScreen), findsOneWidget);
    expect(find.text('Registrasi Pelanggan'), findsOneWidget);

    // Klik tombol Daftar & Verifikasi Nomor WhatsApp
    final submitRegister = find.widgetWithText(
        ElevatedButton, 'Daftar & Verifikasi Nomor WhatsApp');
    expect(submitRegister, findsOneWidget);
    await tester.ensureVisible(submitRegister);
    await tester.tap(submitRegister);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Harus berada di LocationConfirmationScreen
    expect(find.byType(LocationConfirmationScreen), findsOneWidget);
    expect(find.textContaining('Konfirmasi Titik Lokasi'), findsOneWidget);
    expect(find.text('ALAMAT GPS OTOMATIS'), findsOneWidget);
  });

  testWidgets('Alur 3: Tampilan Beranda Pelanggan (CustomerHomeScreen)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigationShell(),
      ),
    );
    await tester.pumpAndSettle();

    // Verifikasi Top Bar
    expect(find.text('ACPair'), findsOneWidget);
    expect(find.text('Servis Terpercaya'), findsOneWidget);

    // Verifikasi Search & Katalog
    expect(find.text('Cari layanan AC, cuci, freon...'), findsOneWidget);
    expect(find.text('Katalog'), findsOneWidget);

    // Verifikasi Banner Hero
    expect(find.text('Service AC Terpercaya'), findsOneWidget);
    expect(find.text('Pesan Sekarang'), findsOneWidget);

    // Verifikasi 4 Kategori Layanan
    expect(find.text('Cuci Reguler'), findsOneWidget);
    expect(find.text('Tambah Freon'), findsOneWidget);
    expect(find.text('Perbaikan AC'), findsOneWidget);
    expect(find.text('Bongkar Pasang'), findsOneWidget);

    // Verifikasi Guarantee Standard
    expect(find.text('ACPair Guarantee Standard'), findsOneWidget);
    expect(find.text('Garansi 30 Hari'), findsOneWidget);
    expect(find.text('Mitra BNSP'), findsOneWidget);
    expect(find.text('Tarif Pasti'), findsOneWidget);

    // Verifikasi Tips Perawatan AC
    expect(find.text('Tips Perawatan AC'), findsOneWidget);

    // Verifikasi Bottom Navigation Bar
    expect(find.text('Beranda'), findsOneWidget);
    expect(find.text('Aktivitas'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);

    // Verifikasi Top Bar tetap berada di posisi atas saat di-scroll ke bawah
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // Top Bar tetap visible di viewport (Position Fixed)
    expect(find.text('ACPair'), findsOneWidget);
    expect(find.text('Servis Terpercaya'), findsOneWidget);
  });

  testWidgets(
      'Alur 4: Alur Pemesanan 3-Step Wizard -> Radar Dispatch -> Kembali ke Beranda Berstatus Pesanan Berjalan',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: MainNavigationShell(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Klik tombol "Pesan Sekarang" pada Hero Banner
    final pesanButton = find.text('Pesan Sekarang');
    expect(pesanButton, findsOneWidget);
    await tester.tap(pesanButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // 2. Verifikasi Step 1: Detail Unit AC
    expect(find.text('Detail Unit AC'), findsOneWidget);
    expect(find.text('Langkah 1'), findsOneWidget);
    expect(find.text('Split Wall'), findsOneWidget);
    expect(find.text('1 PK'), findsOneWidget);
    expect(find.text('Panasonic'), findsOneWidget);
    expect(find.text('Lanjut ke Keluhan'), findsOneWidget);

    // 3. Klik "Lanjut ke Keluhan" menuju Step 2
    await tester.tap(find.text('Lanjut ke Keluhan'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // 4. Verifikasi Step 2: Detail Keluhan & Diagnosis
    expect(find.text('Detail Keluhan & Diagnosis'), findsOneWidget);
    expect(find.text('Bantu teknisi siapkan suku cadang'), findsOneWidget);
    expect(find.text('Kurang Dingin / Hangat'), findsOneWidget);
    expect(find.text('Panggilan Darurat Cepat'), findsOneWidget);
    expect(find.text('Lanjut ke Rincian'), findsOneWidget);

    // 5. Klik "Lanjut ke Rincian" menuju Step 3
    await tester.tap(find.text('Lanjut ke Rincian'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // 6. Verifikasi Step 3: Ringkasan Servis & Rincian Biaya
    expect(find.text('Ringkasan Servis'), findsOneWidget);
    expect(find.text('Lokasi Servis'), findsOneWidget);
    expect(find.text('Rincian Biaya Transparan'), findsOneWidget);
    expect(find.text('Lakukan Pencarian Teknisi'), findsOneWidget);

    // 7. Klik "Lakukan Pencarian Teknisi" menuju Radar Dispatch
    await tester.tap(find.text('Lakukan Pencarian Teknisi'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // 8. Verifikasi Layar Radar Dispatch (TechnicianMatchingScreen)
    expect(find.text('#KT-88421'), findsOneWidget);
    expect(find.text('Menghubungkan ke Teknisi'), findsOneWidget);
    expect(find.text('Prioritas Cepat'), findsOneWidget);

    // 9. Klik "Kembali ke Beranda" untuk melihat state Pesanan Berjalan di Homepage
    final backToHomeBtn = find.text('Kembali ke Beranda (Cek Status Pesanan)');
    expect(backToHomeBtn, findsOneWidget);
    await tester.tap(backToHomeBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // 10. Verifikasi Homepage sekarang menampilkan Pesanan Berjalan (Active Order State)
    expect(find.text('PESANAN BERJALAN'), findsOneWidget);
    expect(find.text('Lihat Peta'), findsOneWidget);
    expect(find.text('Mas Adi Nugroho'), findsOneWidget);
    expect(find.text('SEDANG BERJALAN'), findsOneWidget);
  });
}
