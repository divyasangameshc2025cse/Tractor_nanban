import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';
import '../backup_restore/backup_restore_screen.dart';
import 'about_screen.dart';
import 'notifications_screen.dart';
import 'payment_status_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBar(
        trailing: IconButton(
          icon: const Icon(Icons.receipt_long_rounded, color: Colors.white),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PaymentStatusScreen()),
            );
          },
        ),
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final s = provider.strings;
          final unread = provider.unreadNotificationsCount;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.moreTitle,
                  style: const TextStyle(
                    color: AppColors.primaryGreen,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                _MoreMenuCard(
                  icon: Icons.credit_card_rounded,
                  title: s.paymentStatus,
                  subtitle: s.paymentStatusSub,
                  highlight: true,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PaymentStatusScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _MoreMenuCard(
                  icon: Icons.notifications_rounded,
                  title: s.notifications,
                  subtitle: unread > 0
                      ? '$unread unread updates'
                      : s.notificationsSub,
                  badgeCount: unread,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationsScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _MoreMenuCard(
                  icon: Icons.person_rounded,
                  title: 'Profile',
                  subtitle: 'Name, company & photo for invoices',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  ),
                ),
                const SizedBox(height: 12),
                _MoreMenuCard(
                  icon: Icons.info_rounded,
                  title: s.aboutUs,
                  subtitle: s.aboutUsSub,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
                const SizedBox(height: 12),
                _MoreMenuCard(
                  icon: Icons.settings_rounded,
                  title: s.settingsTitle,
                  subtitle: s.settingsSub,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  ),
                ),
                const SizedBox(height: 12),
                _MoreMenuCard(
                  icon: Icons.backup_rounded,
                  title: s.backupRestore,
                  subtitle: s.backupRestoreSub,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const BackupRestoreScreen(),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _MoreMenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool highlight;
  final int badgeCount;
  final VoidCallback onTap;

  const _MoreMenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.highlight = false,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlight ? AppColors.lightGreen : Colors.white,
      elevation: 1.5,
      shadowColor: AppColors.shadowColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, color: AppColors.primaryGreen, size: 32),
                  if (badgeCount > 0)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: AppColors.pendingRed,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          badgeCount > 9 ? '9+' : '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.primaryText),
            ],
          ),
        ),
      ),
    );
  }
}
