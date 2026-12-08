import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final items = provider.notifications;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Notifications',
                      style: TextStyle(
                        color: AppColors.primaryGreen,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (items.isNotEmpty)
                      Row(
                        children: [
                          TextButton(
                            onPressed: provider.markAllNotificationsRead,
                            child: const Text('Mark read'),
                          ),
                          TextButton(
                            onPressed: provider.clearNotifications,
                            child: const Text('Clear',
                                style: TextStyle(color: AppColors.pendingRed)),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: items.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.notifications_none,
                                  size: 52, color: AppColors.secondaryText),
                              SizedBox(height: 8),
                              Text(
                                'No notifications yet.\nActivity like invoices, payments & backups appear here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.secondaryText),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          itemCount: items.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final n = items[index];
                            final dt = DateTime.tryParse(n.createdAt) ?? DateTime.now();
                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: n.isRead ? Colors.white : AppColors.softGreenTint,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.borderLight),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    _iconForCategory(n.category),
                                    color: AppColors.primaryGreen,
                                    size: 24,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          n.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          n.message,
                                          style: const TextStyle(fontSize: 13.5),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          Formatters.formatDateTime(
                                            dt,
                                            use24Hour: provider.use24Hour,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: AppColors.secondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  IconData _iconForCategory(String category) {
    switch (category) {
      case 'payment':
        return Icons.payments_outlined;
      case 'invoice':
        return Icons.receipt_long_outlined;
      case 'backup':
        return Icons.backup_outlined;
      default:
        return Icons.notifications_active_outlined;
    }
  }
}

