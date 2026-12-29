import 'package:flutter/material.dart';
import '../../../models/unit_ac_model.dart';
import '../../../services/api_service.dart';
import '../../../widgets/app_modal_sheet.dart';

class RegisteredAcUnitsSheet extends StatefulWidget {
  final String pelangganId;
  final List<UnitAcModel> initialUnits;
  final ValueChanged<List<UnitAcModel>>? onUnitsChanged;
  final VoidCallback onAddNewUnit;
  final ValueChanged<UnitAcModel> onOrderForUnit;

  const RegisteredAcUnitsSheet({
    super.key,
    required this.pelangganId,
    this.initialUnits = const [],
    this.onUnitsChanged,
    required this.onAddNewUnit,
    required this.onOrderForUnit,
  });

  @override
  State<RegisteredAcUnitsSheet> createState() => _RegisteredAcUnitsSheetState();
}

class _RegisteredAcUnitsSheetState extends State<RegisteredAcUnitsSheet> {
  late List<UnitAcModel> _units;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _units = List.from(widget.initialUnits);
    _fetchUnits();
  }

  Future<void> _fetchUnits() async {
    if (widget.pelangganId.trim().isEmpty) return;

    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final fetched = await ApiService.getUnitAc(widget.pelangganId);
      if (!mounted) return;
      setState(() {
        _units = fetched;
        _isLoading = false;
        _errorMessage = null;
      });
      widget.onUnitsChanged?.call(fetched);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          AppModalHeader(
            title: 'Unit AC Saya',
            subtitle: '${_units.length} Unit AC Terdaftar',
            icon: Icons.ac_unit_rounded,
            trailing: InkWell(
              onTap: _isLoading ? null : _fetchUnits,
              borderRadius: BorderRadius.circular(99),
              child: Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: _isLoading
                    ? const Padding(
                        padding: EdgeInsets.all(9),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF0073B7),
                        ),
                      )
                    : const Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: Color(0xFF475569),
                      ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Body: Loading / Error / Empty / List
          if (_isLoading && _units.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Color(0xFF0077C8),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Memuat daftar unit AC...',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (_errorMessage != null && _units.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 28,
                    color: Color(0xFFDC2626),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF991B1B),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: _fetchUnits,
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Coba Lagi'),
                  ),
                ],
              ),
            )
          else if (_units.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.ac_unit_rounded,
                    size: 32,
                    color: Color(0xFF94A3B8),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Belum ada unit AC yang terdaftar.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Tambahkan unit AC Anda agar pemesanan servis lebih cepat.',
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
                itemCount: _units.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final unit = _units[index];
                  return _buildUnitCard(context, unit);
                },
              ),
            ),

          const SizedBox(height: 16),

          // Add New Unit Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: widget.onAddNewUnit,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Daftarkan Unit AC Baru'),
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

  Widget _buildUnitCard(BuildContext context, UnitAcModel unit) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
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
                    const Icon(
                      Icons.ac_unit_rounded,
                      color: Color(0xFF005D9E),
                      size: 17,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        unit.jenisAc,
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Text(
                  unit.kapasitasPk,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF005D9E),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Merek: ${unit.merek}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
          if (unit.catatan.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.notes_rounded,
                    size: 13,
                    color: Color(0xFF64748B),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      unit.catatan,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF475569),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (unit.totalServis > 0 || unit.riwayatPerawatan.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F9FF),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFBAE6FD)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Riwayat Perawatan (${unit.totalServis}x Selesai)',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0369A1),
                        ),
                      ),
                      if (unit.terakhirServis != null &&
                          unit.terakhirServis!.trim().isNotEmpty)
                        Flexible(
                          child: Text(
                            'Terakhir: ${unit.terakhirServis!.split(' ').first}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF64748B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                  ),
                  if (unit.riwayatPerawatan.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    ...unit.riwayatPerawatan.take(2).map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          '• ${item.namaLayanan} (${item.status})'
                          '${item.namaTeknisi != null && item.namaTeknisi!.isNotEmpty ? ' - ${item.namaTeknisi}' : ''}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF334155),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: () => widget.onOrderForUnit(unit),
              icon: const Icon(Icons.build_circle_outlined, size: 15),
              label: const Text('Pesan Servis'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF005D9E),
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
          ),
        ],
      ),
    );
  }
}
