import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../../models/user_profile_model.dart';
import '../../../services/location_service.dart';
import '../../../widgets/interactive_map_preview.dart';

class SavedAddressesSheet extends StatefulWidget {
  final List<UserAddressModel> addresses;
  final Future<bool> Function(UserAddressModel) onSaveAddress;
  final ValueChanged<UserAddressModel> onSetPrimary;
  final ValueChanged<UserAddressModel>? onDeleteAddress;

  const SavedAddressesSheet({
    super.key,
    required this.addresses,
    required this.onSaveAddress,
    required this.onSetPrimary,
    this.onDeleteAddress,
  });

  @override
  State<SavedAddressesSheet> createState() => _SavedAddressesSheetState();
}

class _SavedAddressesSheetState extends State<SavedAddressesSheet> {
  late List<UserAddressModel> _currentAddresses;

  @override
  void initState() {
    super.initState();
    _currentAddresses = List.from(widget.addresses);
  }

  void _openEditAddressModal(UserAddressModel address) {
    final addressController = TextEditingController(text: address.fullAddress);
    final noteController = TextEditingController(text: address.detailNote);
    LatLng selectedPoint = LatLng(
      address.latitude ?? LocationService.defaultBatamLat,
      address.longitude ?? LocationService.defaultBatamLng,
    );
    bool isResolvingAddress = false;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalContext, setModalState) {
          Future<void> handlePinChanged(LatLng point) async {
            setModalState(() {
              selectedPoint = point;
              isResolvingAddress = true;
            });
            final resolved = await LocationService.getAddressFromCoordinates(
              point.latitude,
              point.longitude,
            );
            if (!ctx.mounted) return;
            setModalState(() {
              addressController.text = resolved;
              isResolvingAddress = false;
            });
          }

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
              left: 20,
              right: 20,
              top: 16,
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Modal Handle
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Title
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: const [
                            Icon(
                              Icons.edit_location_alt_rounded,
                              color: Color(0xFF0077C8),
                              size: 22,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Edit Alamat Layanan',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: isSaving ? null : () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Reusable Interactive OpenStreetMap Picker
                  InteractiveMapPreview(
                    initialLocation: selectedPoint,
                    selectedLocation: selectedPoint,
                    height: 190,
                    pinLabel: 'Titik Lokasi Rumah',
                    onLocationChanged: handlePinChanged,
                  ),
                  const SizedBox(height: 14),

                  // Alamat Lengkap Field
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Alamat Lengkap',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                      if (isResolvingAddress)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: addressController,
                    maxLines: 3,
                    enabled: !isSaving,
                    decoration: InputDecoration(
                      hintText:
                          'Nama jalan, nomor rumah, RT/RW, kelurahan, kecamatan',
                      prefixIcon: const Icon(
                        Icons.location_on_outlined,
                        size: 20,
                      ),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Catatan Patokan
                  const Text(
                    'Catatan Patokan Khusus (Opsional)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: noteController,
                    maxLines: 2,
                    enabled: !isSaving,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Pagar hitam, dekat masjid/pos satpam',
                      prefixIcon: const Icon(Icons.note_alt_outlined, size: 20),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: isSaving ? null : () => Navigator.pop(ctx),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text('Batal'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final rawAddress =
                                      addressController.text.trim();
                                  if (rawAddress.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Alamat lengkap tidak boleh kosong.',
                                        ),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                    return;
                                  }

                                  final note = noteController.text.trim();
                                  final combinedAddress = note.isNotEmpty &&
                                          !rawAddress.contains(note)
                                      ? '$rawAddress (Patokan: $note)'
                                      : rawAddress;

                                  final updated = address.copyWith(
                                    label: 'Alamat Utama',
                                    fullAddress: combinedAddress,
                                    detailNote: note,
                                    latitude: selectedPoint.latitude,
                                    longitude: selectedPoint.longitude,
                                    isPrimary: true,
                                  );

                                  setModalState(() => isSaving = true);
                                  final ok = await widget.onSaveAddress(updated);
                                  if (!ctx.mounted) return;
                                  setModalState(() => isSaving = false);

                                  if (ok) {
                                    if (mounted) {
                                      setState(() {
                                        final idx = _currentAddresses
                                            .indexWhere(
                                                (a) => a.id == updated.id);
                                        if (idx != -1) {
                                          _currentAddresses[idx] = updated;
                                        } else {
                                          _currentAddresses = [updated];
                                        }
                                      });
                                    }
                                    Navigator.pop(ctx);
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF005D9E),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Text('Simpan Perubahan'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
            ),
          );
        },
      ),
    );
  }

  void _openAddNewAddressModal() {
    final existing = _currentAddresses.isNotEmpty
        ? _currentAddresses.first
        : const UserAddressModel(
            id: 'PRIMARY',
            label: 'Alamat Utama',
            fullAddress: '',
            detailNote: '',
            latitude: LocationService.defaultBatamLat,
            longitude: LocationService.defaultBatamLng,
            isPrimary: true,
          );
    _openEditAddressModal(existing);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // Drag handle
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFF0077C8),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Daftar Alamat Tersimpan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Address List or Empty State
          if (_currentAddresses.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: const [
                  Icon(
                    Icons.location_off_outlined,
                    size: 32,
                    color: Color(0xFF94A3B8),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Belum ada alamat tersimpan',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tambahkan alamat utama Anda beserta titik koordinat GPS untuk mempermudah kedatangan teknisi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                itemCount: _currentAddresses.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final addr = _currentAddresses[index];
                  return _buildAddressCard(addr);
                },
              ),
            ),

          const SizedBox(height: 16),

          // Edit / Add Primary Address Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openAddNewAddressModal,
              icon: Icon(
                _currentAddresses.isEmpty
                    ? Icons.add_location_alt_outlined
                    : Icons.edit_location_alt_outlined,
                size: 18,
              ),
              label: Text(
                _currentAddresses.isEmpty
                    ? 'Atur Alamat Utama'
                    : 'Ubah Titik & Alamat Utama',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF0077C8),
                side: const BorderSide(color: Color(0xFF0077C8), width: 1.2),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildAddressCard(UserAddressModel addr) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: addr.isPrimary
              ? const Color(0xFF0077C8)
              : const Color(0xFFE2E8F0),
          width: addr.isPrimary ? 1.5 : 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(
                      addr.isPrimary
                          ? Icons.home_rounded
                          : Icons.apartment_rounded,
                      color: const Color(0xFF005D9E),
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        addr.label,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (addr.isPrimary)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Alamat Utama',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            addr.fullAddress,
            style: const TextStyle(
              fontSize: 12.5,
              color: Color(0xFF334155),
              height: 1.4,
            ),
          ),
          if (addr.latitude != null && addr.longitude != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.my_location_rounded,
                  size: 13,
                  color: Color(0xFF059669),
                ),
                const SizedBox(width: 5),
                Text(
                  'GPS: ${addr.latitude!.toStringAsFixed(5)}, ${addr.longitude!.toStringAsFixed(5)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                onPressed: () => _openEditAddressModal(addr),
                icon: const Icon(Icons.edit_rounded, size: 14),
                label: const Text('Edit Alamat'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEFF6FF),
                  foregroundColor: const Color(0xFF0077C8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 0,
                  textStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
