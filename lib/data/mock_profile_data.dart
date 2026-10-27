import '../models/user_profile_model.dart';

class MockProfileRepository {
  static const UserProfileModel defaultProfile = UserProfileModel(
    name: 'Fauzi Saputra',
    phoneNumber: '+62 812-8821-9902',
    email: 'fauzi.saputra@example.com',
    avatarAsset: 'icon/customer_avatar.jpg',
    memberTier: 'ACPair Prioritas • Gold Member',
    isPhoneVerified: true,
    registeredUnitsCount: 3,
    completedServicesCount: 14,
    warrantyDaysLeft: 30,
  );

  static final List<RegisteredAcUnitModel> initialUnits = [
    const RegisteredAcUnitModel(
      id: 'UNIT-01',
      roomName: 'AC Kamar Utama',
      brand: 'Daikin Inverter',
      pk: '1 PK',
      lastServiceDate: '12 Feb 2025 (Steam Evaporator)',
      nextServiceSchedule: '12 Mei 2025 (Sisa 24 Hari)',
      healthStatus: '98% Prima • Sejuk & Hemat Daya',
      isDueForService: false,
    ),
    const RegisteredAcUnitModel(
      id: 'UNIT-02',
      roomName: 'AC Ruang Tamu',
      brand: 'Panasonic Eco-Navi',
      pk: '1.5 PK',
      lastServiceDate: '05 Jan 2025 (Cuci Reguler & Freon)',
      nextServiceSchedule: '05 Apr 2025 (Mendekati Jadwal)',
      healthStatus: '91% Baik • Tekanan Freon 78 PSI',
      isDueForService: false,
    ),
    const RegisteredAcUnitModel(
      id: 'UNIT-03',
      roomName: 'AC Kamar Anak',
      brand: 'LG Dual Cool Inverter',
      pk: '0.5 PK',
      lastServiceDate: '20 Des 2024 (Cuci Reguler)',
      nextServiceSchedule: 'Jadwal Terlewat (Perlu Servis Rutin)',
      healthStatus: 'Filter Berdebu • Waktunya Servis!',
      isDueForService: true,
    ),
  ];

  static final List<UserAddressModel> initialAddresses = [
    const UserAddressModel(
      id: 'ADDR-01',
      label: 'Rumah Utama',
      fullAddress:
          'Jl. Sudirman No. 42, RT 04/RW 02, Menteng, Jakarta Pusat, DKI Jakarta 10220',
      detailNote:
          'Pagar hitam dorong, rumah cat putih dua lantai seberang taman cluster. Lapor pos satpam nama Fauzi.',
      isPrimary: true,
    ),
    const UserAddressModel(
      id: 'ADDR-02',
      label: 'Apartemen Thamrin',
      fullAddress:
          'Thamrin Residence Tower Bougainville Lt. 12 No. 12A, Jl. Kebon Kacang Raya, Jakarta Pusat 10230',
      detailNote:
          'Lobi barat, akses lift menggunakan kartu tamu dari resepsionis lobi.',
      isPrimary: false,
    ),
  ];
}
