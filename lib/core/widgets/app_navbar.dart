import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';
import '../localization/locale_controller.dart';
import '../models/user_role.dart';
import 'squircle_icon_button.dart';

class AppNavbar extends StatelessWidget implements PreferredSizeWidget {
  final UserRole role;
  final VoidCallback onOpenDrawer;
  final VoidCallback onOpenNotifications;
  final VoidCallback onLogoTap;
  final bool hasUnreadNotifications;

  const AppNavbar({
    super.key,
    required this.role,
    required this.onOpenDrawer,
    required this.onOpenNotifications,
    required this.onLogoTap,
    this.hasUnreadNotifications = false,
  });

  @override
  Size get preferredSize => const Size.fromHeight(74);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.paddingOf(context).top + 8,
        left: 20,
        right: 20,
        bottom: 12,
      ),
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.line, width: 1.5)),
        boxShadow: [
          BoxShadow(
            color: Color.fromRGBO(21, 48, 42, 0.07),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SquircleIconButton(
            onTap: onOpenDrawer,
            icon: const Icon(
              Icons.menu_rounded,
              size: 20,
              color: AppColors.forest,
            ),
            tooltip: l10n.openMenu,
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: onLogoTap,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                border: Border.all(color: AppColors.adminNavyLight, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color.fromRGBO(21, 48, 42, 0.12),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: ClipOval(
                child: Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(2),
                  alignment: Alignment.center,
                  child: Image.asset(
                    'assets/images/sri_siva_sai_seeds_logo.png',
                    fit: BoxFit.cover,
                    filterQuality: FilterQuality.high,
                    semanticLabel: 'Sri Siva Sai Seeds Logo',
                    errorBuilder: (_, _, _) => Container(
                      color: AppColors.surfaceAlt,
                      alignment: Alignment.center,
                      child: Text(
                        'S',
                        style: GoogleFonts.fraunces(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: AppColors.adminNavyDeep,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: onLogoTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.appTitle,
                    style: GoogleFonts.manrope(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    (role.isAdmin ? l10n.adminConsole : l10n.managerConsole)
                        .toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.manrope(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.08 * 10,
                      color: AppColors.adminNavy,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          const _LanguageGlobeButton(),
          const SizedBox(width: 2),
          SquircleIconButton(
            onTap: onOpenNotifications,
            hasBadge: hasUnreadNotifications,
            icon: const Icon(
              Icons.notifications_none_rounded,
              size: 20,
              color: AppColors.forest,
            ),
            tooltip: l10n.notificationsTitle,
          ),
        ],
      ),
    );
  }
}

class _LanguageGlobeButton extends StatelessWidget {
  const _LanguageGlobeButton();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeController = LocaleScope.maybeOf(context);
    final currentLang = localeController?.currentLanguage ?? AppLanguage.en;

    return SizedBox(
      width: kMinTouchTargetSize,
      height: kMinTouchTargetSize,
      child: Center(
        child: PopupMenuButton<AppLanguage>(
          key: const Key('navbar_language_globe'),
          tooltip: l10n.switchLanguage,
          initialValue: currentLang,
          position: PopupMenuPosition.under,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: AppColors.line),
          ),
          color: AppColors.surface,
          onSelected: (lang) {
            localeController?.setLocale(lang);
          },
          itemBuilder: (ctx) {
            return AppLanguage.values.map((lang) {
              final selected = lang == currentLang;
              return PopupMenuItem<AppLanguage>(
                value: lang,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 20,
                      child: selected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: AppColors.adminNavy,
                            )
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      lang.nativeLabel,
                      style: GoogleFonts.manrope(
                        fontSize: 13.5,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        color: selected ? AppColors.adminNavy : AppColors.text,
                      ),
                    ),
                  ],
                ),
              );
            }).toList();
          },
          child: Semantics(
            button: true,
            label: l10n.switchLanguage,
            child: Container(
              width: 38.0,
              height: 38.0,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: AppColors.line, width: 1.0),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.language_rounded,
                size: 20,
                color: AppColors.forest,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
