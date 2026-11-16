import 'package:flutter/material.dart';

class PaymentMethodItem {
  final String id;
  final String name;
  final String description;
  final IconData icon;
  final Color brandColor;
  final bool isDefault;

  PaymentMethodItem({
    required this.id,
    required this.name,
    required this.description,
    required this.icon,
    required this.brandColor,
    this.isDefault = false,
  });

  PaymentMethodItem copyWith({
    String? id,
    String? name,
    String? description,
    IconData? icon,
    Color? brandColor,
    bool? isDefault,
  }) {
    return PaymentMethodItem(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      brandColor: brandColor ?? this.brandColor,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}

class PaymentMethodsSheet extends StatefulWidget {
  const PaymentMethodsSheet({super.key});

  @override
  State<PaymentMethodsSheet> createState() => _PaymentMethodsSheetState();
}

class _PaymentMethodsSheetState extends State<PaymentMethodsSheet> {
  late List<PaymentMethodItem> _methods;

  @override
  void initState() {
    super.initState();
    _methods = [
      PaymentMethodItem(
        id: 'PAY-1',
        name: 'GoPay',
        description: 'Terhubung • Saldo Rp 350.000',
        icon: Icons.account_balance_wallet_rounded,
        brandColor: const Color(0xFF00AED6),
        isDefault: true,
      ),
      PaymentMethodItem(
        id: 'PAY-2',
        name: 'BCA Virtual Account',
        description: 'Verifikasi instan otomatis 24 jam',
        icon: Icons.account_balance_rounded,
        brandColor: const Color(0xFF005BAA),
        isDefault: false,
      ),
      PaymentMethodItem(
        id: 'PAY-3',
        name: 'QRIS ACPair Pay',
        description: 'Scan bebas biaya admin dari bank/e-wallet',
        icon: Icons.qr_code_scanner_rounded,
        brandColor: const Color(0xFFEA1C24),
        isDefault: false,
      ),
    ];
  }

  void _setDefaultMethod(String id) {
    setState(() {
      for (int i = 0; i < _methods.length; i++) {
        _methods[i] = _methods[i].copyWith(isDefault: _methods[i].id == id);
      }
    });
    final selected = _methods.firstWhere((m) => m.id == id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${selected.name} dijadikan metode pembayaran utama.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showAddMethodDialog() {
    String selectedProvider = 'DANA';
    final accountCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Tambah Metode Pembayaran',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih Penyedia Pembayaran:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedProvider,
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(value: 'DANA', child: Text('DANA E-Wallet')),
                        DropdownMenuItem(value: 'OVO', child: Text('OVO Cash')),
                        DropdownMenuItem(value: 'ShopeePay', child: Text('ShopeePay')),
                        DropdownMenuItem(value: 'Bank Mandiri', child: Text('Mandiri Virtual Account')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedProvider = val);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: accountCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor HP / Rekening',
                    hintText: 'Contoh: 08123456789',
                    filled: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                final acc = accountCtrl.text.trim();
                final newMethod = PaymentMethodItem(
                  id: 'PAY-${DateTime.now().millisecondsSinceEpoch}',
                  name: selectedProvider,
                  description: acc.isEmpty ? 'Terhubung' : 'Terhubung • $acc',
                  icon: selectedProvider.contains('Bank')
                      ? Icons.account_balance_rounded
                      : Icons.account_balance_wallet_rounded,
                  brandColor: const Color(0xFF0077C8),
                  isDefault: false,
                );
                setState(() {
                  _methods.add(newMethod);
                });
                Navigator.pop(dialogCtx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('$selectedProvider berhasil ditambahkan!'),
                    behavior: SnackBarBehavior.floating,
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF005D9E),
                foregroundColor: Colors.white,
              ),
              child: const Text('Hubungkan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet_rounded,
                        color: Color(0xFF0284C7),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Metode Pembayaran',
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

          const SizedBox(height: 12),

          // List of payment methods
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _methods.length,
              separatorBuilder: (context, index) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = _methods[index];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: item.isDefault
                          ? const Color(0xFF0077C8)
                          : const Color(0xFFE2E8F0),
                      width: item.isDefault ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: item.brandColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(item.icon, color: item.brandColor, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    item.name,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F172A),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (item.isDefault) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFDCFCE7),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'Utama',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF15803D),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.description,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      if (!item.isDefault)
                        TextButton(
                          onPressed: () => _setDefaultMethod(item.id),
                          child: const Text(
                            'Jadikan Utama',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0077C8),
                            ),
                          ),
                        )
                      else
                        const Icon(
                          Icons.check_circle_rounded,
                          color: Color(0xFF0077C8),
                          size: 20,
                        ),
                    ],
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 14),

          // Add Method Button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _showAddMethodDialog,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Tambah Metode Pembayaran Baru'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF005D9E),
                side: const BorderSide(color: Color(0xFF93C5FD)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
