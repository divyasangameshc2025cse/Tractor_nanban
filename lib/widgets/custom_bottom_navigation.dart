import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_provider.dart';

class CustomBottomNavigation extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppProvider>().strings;
    final visual = Theme.of(context).extension<AppVisualStyle>() ?? AppVisualStyle.classicGreen;
    final primary = Theme.of(context).colorScheme.primary;
    final items = [
      (icon: Icons.home_rounded, label: s.navHome),
      (icon: Icons.agriculture_rounded, label: s.navImplement),
      (icon: Icons.groups_rounded, label: s.navParty),
      (icon: Icons.receipt_long_rounded, label: s.navInvoice),
      (icon: Icons.more_horiz_rounded, label: s.navMore),
    ];

    Widget nav = Container(
      decoration: BoxDecoration(
        color: visual.navBackground,
        border: (visual.enableGlassBlur || visual.enableSkeuoBevel)
            ? Border(
                top: BorderSide(
                  color: visual.enableGlassBlur
                      ? const Color(0xB3FFFFFF)
                      : const Color(0xFFFFFFFF),
                  width: 1.2,
                ),
              )
            : null,
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = index == currentIndex;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 3.5,
                        width: isSelected ? 42 : 0,
                        decoration: BoxDecoration(
                          color: isSelected ? primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Icon(
                        item.icon,
                        size: 24,
                        color: isSelected
                            ? visual.navSelectedColor
                            : visual.navUnselectedColor,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? visual.navSelectedColor
                              : AppColors.primaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );

    if (visual.enableGlassBlur) {
      nav = ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: nav,
        ),
      );
    }
    return nav;
  }
}
