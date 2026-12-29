import 'package:flutter/material.dart';
import '../../../models/customer_order_model.dart';
import '../../../services/api_service.dart';
import '../../../widgets/app_modal_sheet.dart';

class InvoiceHistorySheet extends StatefulWidget {
  const InvoiceHistorySheet({super.key});

  @override
  State<InvoiceHistorySheet> createState() => _InvoiceHistorySheetState();
}

class _InvoiceHistorySheetState extends State<InvoiceHistorySheet> {
  bool _isLoading = true;
  String? _errorMessage;
  List<CustomerOrderModel> _invoices = [];

  @override
  void initState() {
    super.initState();
    _loadInvoices();
  }

  Future<void> _loadInvoices() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }
    try {
      final userId = (await ApiService.getUserId() ?? '').trim();
      final orders = await ApiService.getPelangganOrders(userId);
      final filtered = orders
          .where((o) => o.isCompleted || o.isPaid)
          .toList()
        ..sort((a, b) => b.id.compareTo(a.id));
      if (!mounted) return;
      setState(() {
        _invoices = filtered;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  String _invoiceNumber(CustomerOrderModel order) {
    final parsed = DateTime.tryParse(
      (order.createdAt ?? order.jadwal).replaceFirst(' ', 'T'),
    );
    final year = parsed?.year ?? DateTime.now().year;
    final month = (parsed?.month ?? DateTime.now().month)
        .toString()
        .padLeft(2, '0');
    final paddedId = order.id.toString().padLeft(4, '0');
    return 'INV/$year/$month/$paddedId';
  }

  String _paymentStatusLabel(CustomerOrderModel order) {
    if (order.isPaid) return 'LUNAS';
    return 'MENUNGGU BAYAR';
  }

  String _paymentMethodLabel(CustomerOrderModel order) {
    final raw = (order.metodePembayaran ?? '').trim();
    if (raw.isEmpty) return 'QRIS / Tunai';
    return raw.toUpperCase();
  }

  void _showInvoiceDetail(BuildContext context, CustomerOrderModel order) {
    final invNo = _invoiceNumber(order);
    final title = order.unitAcLabel.isNotEmpty
        ? '${order.namaLayanan} • ${order.unitAcLabel}'
        : order.namaLayanan;
    final technician = (order.namaTeknisi ?? '').trim().isNotEmpty
        ? order.namaTeknisi!.trim()
        : 'Teknisi ACPair';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                color: Color(0xFF0077C8),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kuitansi Resmi ACPair',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    '$invNo (${order.orderCode})',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: [
                  _buildDetailRow('Jadwal', order.formattedJadwal),
                  const SizedBox(height: 6),
                  _buildDetailRow('Layanan', title),
                  const SizedBox(height: 6),
                  _buildDetailRow('Mitra Teknisi', technician),
                  const SizedBox(height: 6),
                  _buildDetailRow('Metode Bayar', _paymentMethodLabel(order)),
                  const SizedBox(height: 6),
                  _buildDetailRow('Status', _paymentStatusLabel(order)),
                  if (order.biayaTambahanTotal > 0) ...[
                    const SizedBox(height: 6),
                    _buildDetailRow('Biaya Utama', order.formattedBiayaUtama),
                    const SizedBox(height: 6),
                    _buildDetailRow(
                      'Biaya Tambahan',
                      order.formattedBiayaTambahan,
                    ),
                  ],
                  const Divider(height: 16, color: Color(0xFFE2E8F0)),
                  _buildDetailRow(
                    'Total Biaya',
                    order.formattedBiayaFinal,
                    isBold: true,
                    highlightColor: order.isPaid
                        ? const Color(0xFF15803D)
                        : const Color(0xFF0077C8),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Row(
              children: [
                Icon(Icons.verified_rounded, size: 14, color: Color(0xFF16A34A)),
                SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Data transaksi disinkronkan langsung dengan sistem ACPair.',
                    style: TextStyle(fontSize: 10.5, color: Color(0xFF64748B)),
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF005D9E),
              foregroundColor: Colors.white,
            ),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  static Widget _buildDetailRow(
    String label,
    String value, {
    bool isBold = false,
    Color? highlightColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
              color: highlightColor ?? const Color(0xFF0F172A),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.8;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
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
            const AppModalHeader(
              title: 'Riwayat E-Invoice & Kuitansi',
              subtitle: 'Bukti transaksi resmi servis AC Anda',
              icon: Icons.receipt_long_rounded,
              iconColor: Color(0xFF475569),
              iconBgColor: Color(0xFFF1F5F9),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: _buildBody(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 36),
        child: Center(
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
      );
    }

    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 36,
                color: Color(0xFF94A3B8),
              ),
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _loadInvoices,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Muat Ulang'),
              ),
            ],
          ),
        ),
      );
    }

    if (_invoices.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 40,
                color: Color(0xFF94A3B8),
              ),
              SizedBox(height: 10),
              Text(
                'Belum Ada E-Invoice',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Kuitansi transaksi akan muncul otomatis setelah pesanan servis selesai.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const BouncingScrollPhysics(),
      itemCount: _invoices.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final order = _invoices[index];
        final invNo = _invoiceNumber(order);
        final title = order.unitAcLabel.isNotEmpty
            ? '${order.namaLayanan} • ${order.unitAcLabel}'
            : order.namaLayanan;
        final isPaid = order.isPaid;

        return InkWell(
          onTap: () => _showInvoiceDetail(context, order),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.description_rounded,
                    color: Color(0xFF0077C8),
                    size: 20,
                  ),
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
                              invNo,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isPaid
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _paymentStatusLabel(order),
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: isPaid
                                    ? const Color(0xFF15803D)
                                    : const Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${order.formattedJadwal} • ${order.formattedBiayaFinal}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0077C8),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF94A3B8),
                  size: 20,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
