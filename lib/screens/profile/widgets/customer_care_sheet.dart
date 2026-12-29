import 'package:flutter/material.dart';
import '../../../widgets/app_modal_sheet.dart';

class CustomerCareSheet extends StatefulWidget {
  const CustomerCareSheet({super.key});

  @override
  State<CustomerCareSheet> createState() => _CustomerCareSheetState();
}

class _CustomerCareSheetState extends State<CustomerCareSheet> {
  String _selectedTopic = 'Tanya Jadwal Kedatangan Teknisi';
  final TextEditingController _msgCtrl = TextEditingController();

  final List<String> _topics = [
    'Tanya Jadwal Kedatangan Teknisi',
    'Komplain Masalah AC / Kurang Dingin',
    'Pertanyaan Tarif & Rincian Servis',
    'Bantuan Pembayaran & Kuitansi',
  ];

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  void _submitMessage() {
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Menghubungkan ke WhatsApp CS ACPair (+62 811-9876-5432) untuk "$_selectedTopic"...',
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppModalHeader(
              title: 'Pusat Bantuan WhatsApp',
              subtitle: 'Terhubung langsung dengan tim CS ACPair',
              icon: Icons.chat_bubble_rounded,
              iconColor: Color(0xFF16A34A),
              iconBgColor: Color(0xFFDCFCE7),
            ),

            const SizedBox(height: 14),

            // CS Status Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                children: const [
                  Icon(Icons.circle, size: 8, color: Color(0xFF16A34A)),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Customer Service Online • Respon rata-rata < 3 menit',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF15803D),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            const Text(
              'Pilih Topik Bantuan:',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 8),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _topics.map((t) {
                final isSelected = _selectedTopic == t;
                return ChoiceChip(
                  label: Text(
                    t,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? Colors.white : const Color(0xFF334155),
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: const Color(0xFF005D9E),
                  backgroundColor: Colors.white,
                  onSelected: (val) {
                    if (val) setState(() => _selectedTopic = t);
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 14),

            const Text(
              'Catatan Tambahan (Opsional):',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF334155),
              ),
            ),
            const SizedBox(height: 6),

            TextField(
              controller: _msgCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Tulis keluhan, nomor pesanan, atau catatan untuk tim CS...',
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                ),
              ),
            ),

            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _submitMessage,
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text('Mulai Chat WhatsApp Sekarang'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16A34A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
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
