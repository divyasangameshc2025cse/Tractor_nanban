import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_provider.dart';
import '../../widgets/custom_app_bar.dart';

class ThemeScreen extends StatelessWidget {
  const ThemeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(showBackButton: true),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          final current = provider.themePreset;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Theme',
                style: TextStyle(
                  color: AppColors.primaryGreen,
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Choose your preferred app appearance. Tractor Green is the default.',
                style: TextStyle(color: AppColors.secondaryText, fontSize: 13.5),
              ),
              const SizedBox(height: 16),
              ...AppThemePreset.values.map((preset) {
                final isSelected = preset == current;
                final preview = _previewColors(preset);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Material(
                    color: isSelected
                        ? preview.primary.withValues(alpha: 0.1)
                        : Theme.of(context).cardTheme.color ?? Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: isSelected ? preview.primary : AppColors.borderLight,
                        width: isSelected ? 1.8 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => provider.setThemePreset(preset),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: preview.bg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.borderLight),
                              ),
                              child: Center(
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: preview.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    preset.title,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    preset.subtitle,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.secondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_unchecked,
                              color: isSelected ? preview.primary : AppColors.secondaryText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  ({Color primary, Color bg}) _previewColors(AppThemePreset preset) {
    switch (preset) {
      case AppThemePreset.classicGreen:
        return (primary: AppColors.primaryGreen, bg: Colors.white);
      case AppThemePreset.liquidGlass:
        return (primary: const Color(0xFF1E6F5C), bg: const Color(0xFFE7F3FA));
      case AppThemePreset.skeuomorphic:
        return (primary: const Color(0xFF262C34), bg: const Color(0xFFDCE2E8));
    }
  }
}
