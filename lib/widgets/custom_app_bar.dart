import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_provider.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final bool showBackButton;
  final String? title;
  final Widget? trailing;

  const CustomAppBar({
    super.key,
    this.showBackButton = false,
    this.title,
    this.trailing,
  });

  @override
  Size get preferredSize => const Size.fromHeight(58);

  @override
  Widget build(BuildContext context) {
    final displayTitle = title ?? context.watch<AppProvider>().strings.appName;
    final visual = Theme.of(context).extension<AppVisualStyle>();

    Widget bar = AppBar(
      backgroundColor: (visual?.appBarGradient != null)
          ? Colors.transparent
          : Theme.of(context).colorScheme.primary,
      foregroundColor: Colors.white,
      automaticallyImplyLeading: false,
      elevation: 0,
      titleSpacing: showBackButton ? 4 : 14,
      leading: showBackButton
          ? IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () {
                FocusManager.instance.primaryFocus?.unfocus();
                Navigator.of(context).maybePop();
              },
            )
          : null,
      title: Row(
        children: [
          if (!showBackButton) ...[
            Container(
              width: 34,
              height: 34,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset(
                  'assets/images/logo.jpg',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              displayTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      actions: trailing != null ? [trailing!, const SizedBox(width: 8)] : null,
    );

    if (visual?.appBarGradient != null) {
      bar = Container(
        decoration: BoxDecoration(
          gradient: visual!.appBarGradient,
          boxShadow: visual.enableSkeuoBevel
              ? const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: visual.enableGlassBlur
            ? ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: bar,
                ),
              )
            : bar,
      );
    }
    return bar;
  }
}

