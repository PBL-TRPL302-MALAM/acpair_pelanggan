import 'package:flutter/material.dart';
import '../../../models/notification_model.dart';
import '../../../services/api_service.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/app_modal_sheet.dart';

class NotificationsSheet extends StatefulWidget {
  final List<NotificationModel> notifications;
  final bool isLoading;
  final Future<void> Function()? onRefresh;
  final ValueChanged<NotificationModel>? onNotificationTap;
  final VoidCallback? onMarkAllAsRead;

  const NotificationsSheet({
    super.key,
    required this.notifications,
    this.isLoading = false,
    this.onRefresh,
    this.onNotificationTap,
    this.onMarkAllAsRead,
  });

  /// Membuka modal sheet notifikasi secara mandiri dari tab mana pun.
  static Future<void> showModal(
    BuildContext context, {
    ValueChanged<NotificationModel>? onNotificationTap,
  }) async {
    List<NotificationModel> items = [];
    bool isLoading = true;
    bool initialized = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          Future<void> loadNotifications() async {
            try {
              final fetched = await ApiService.getNotifications();
              final ids = fetched.map((n) => n.id).toList();
              if (ids.isNotEmpty) {
                await ApiService.markNotificationsAsRead(ids);
              } else {
                ApiService.unreadNotificationCount.value = 0;
              }
              if (!sheetCtx.mounted) return;
              setSheetState(() {
                items = fetched;
                isLoading = false;
              });
            } catch (_) {
              if (!sheetCtx.mounted) return;
              setSheetState(() => isLoading = false);
            }
          }

          if (!initialized) {
            initialized = true;
            loadNotifications();
          }

          return NotificationsSheet(
            notifications: items,
            isLoading: isLoading,
            onRefresh: loadNotifications,
            onMarkAllAsRead: () {
              final ids = items.map((n) => n.id).toList();
              if (ids.isNotEmpty) {
                ApiService.markNotificationsAsRead(ids);
              } else {
                ApiService.unreadNotificationCount.value = 0;
              }
            },
            onNotificationTap: onNotificationTap ??
                (notif) => Navigator.of(ctx).pop(),
          );
        },
      ),
    );
  }

  @override
  State<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<NotificationsSheet> {
  late List<NotificationModel> _items;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _items = widget.notifications;
    widget.onMarkAllAsRead?.call();
  }

  @override
  void didUpdateWidget(covariant NotificationsSheet oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.notifications != widget.notifications) {
      _items = widget.notifications;
    }
  }

  Future<void> _handleRefresh() async {
    if (widget.onRefresh == null) return;
    setState(() => _isRefreshing = true);
    try {
      await widget.onRefresh!();
      widget.onMarkAllAsRead?.call();
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final maxHeight = mediaQuery.size.height * 0.85;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 20,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: AppModalHeader(
                title: 'Notifikasi',
                icon: Icons.notifications_rounded,
                trailing: _items.isNotEmpty
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.badgeRedBg,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          '${_items.length} Baru',
                          style: const TextStyle(
                            color: AppColors.badgeRedText,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      )
                    : null,
              ),
            ),

            // Notification List or Empty State with Pull-To-Refresh
            Expanded(
              child: (widget.isLoading && _items.isEmpty)
                  ? const Center(
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.primaryBlue,
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _handleRefresh,
                      color: AppColors.primaryBlue,
                      child: _items.isEmpty
                          ? _buildEmptyState()
                          : _buildNotificationsList(),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      children: [
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  color: Color(0xFF94A3B8),
                  size: 36,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Belum Ada Notifikasi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textHeadline,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Pemberitahuan status pesanan, temuan servis, dan info pembayaran akan muncul di sini.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textSubtitle,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationsList() {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
      itemCount: _items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = _items[index];
        final hasOrder = item.orderId != null && item.orderId! > 0;

        return InkWell(
          onTap: hasOrder ? () => widget.onNotificationTap?.call(item) : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x04000000),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon Avatar
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: item.iconBgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      item.iconData,
                      color: item.iconColor,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Judul & Waktu
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.judul,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            item.displayWaktu,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Pesan
                      Text(
                        item.pesan,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF334155),
                          height: 1.35,
                        ),
                      ),

                      // Action button if has order_id
                      if (hasOrder) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Lihat Pesanan #${item.orderId}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0284C7),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 12,
                                color: Color(0xFF0284C7),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
