import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/error_sanitizer.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/squircle_icon_button.dart';
import '../../data/notification_preferences.dart';

/// Settings & preferences screen (M10, AdminMobile UIUX `#screen-settings`).
///
/// Push/email preferences are device-local; low-stock SMS opt-in is saved to
/// the authenticated account. Legal rows push static documents.
class SettingsScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final ApiClient? apiClient;

  const SettingsScreen({super.key, this.onBack, this.apiClient});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, bool>? _values;
  bool _smsLoaded = false;
  bool _smsAvailable = false;
  bool _smsSaving = false;
  String? _smsError;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final localValues = await NotificationPreferences.load();
    if (!mounted) return;
    setState(
      () => _values = {...localValues, NotificationPreferences.smsKey: false},
    );

    final apiClient = widget.apiClient;
    if (apiClient == null) {
      setState(
        () => _smsError =
            'SMS settings are unavailable because the server connection is not initialized.',
      );
      return;
    }

    try {
      final preference = await NotificationPreferences.loadSmsLowStock(
        apiClient,
      );
      if (!mounted) return;
      setState(() {
        _values = {
          ...?_values,
          NotificationPreferences.smsKey: preference.enabled,
        };
        _smsAvailable = preference.available;
        _smsLoaded = true;
        _smsError = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _smsError = _smsErrorMessage(error, 'Loading'));
    }
  }

  String _smsErrorMessage(Object error, String action) {
    if (error is NotificationPreferenceException && error.statusCode == 503) {
      return error.message;
    }
    return ErrorSanitizer.sanitize(
      error,
      defaultAction: '$action SMS alert settings',
    );
  }

  Future<void> _onToggle(String key, bool value) async {
    if (key == NotificationPreferences.smsKey) {
      final apiClient = widget.apiClient;
      if (apiClient == null || !_smsLoaded || _smsSaving) return;
      final previousValue = _values?[key] ?? false;
      setState(() {
        _values = {...?_values, key: value};
        _smsSaving = true;
        _smsError = null;
      });
      try {
        final preference = await NotificationPreferences.saveSmsLowStock(
          apiClient,
          enabled: value,
        );
        if (!mounted) return;
        setState(() {
          _values = {...?_values, key: preference.enabled};
          _smsAvailable = preference.available;
        });
      } catch (error) {
        if (!mounted) return;
        setState(() {
          _values = {...?_values, key: previousValue};
          _smsError = _smsErrorMessage(error, 'Saving');
        });
      } finally {
        if (mounted) setState(() => _smsSaving = false);
      }
      return;
    }

    setState(() => _values = {...?_values, key: value});
    await NotificationPreferences.save(key, value);
  }

  void _openLegal(String title, String body) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LegalDocumentScreen(title: title, body: body),
      ),
    );
  }

  void _back() {
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final localeController = LocaleScope.maybeOf(context);
    final currentLang = localeController?.currentLanguage ?? AppLanguage.en;
    final values = _values;
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SquircleIconButton.back(onTap: _back),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.settingsTitle,
                    style: AppTypography.titleLarge(
                      color: AppColors.adminNavyDeep,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.language_rounded, size: 20, color: AppColors.adminNavy),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.languageTitle,
                              style: AppTypography.titleSmall(color: AppColors.text),
                            ),
                            Text(
                              l10n.languageSubtitle,
                              style: AppTypography.bodySmall(color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AppLanguage.values.map((lang) {
                      final selected = lang == currentLang;
                      return ChoiceChip(
                        label: Text(lang.nativeLabel),
                        selected: selected,
                        selectedColor: AppColors.adminNavy.withValues(alpha: 0.14),
                        labelStyle: AppTypography.bodySmall(
                          color: selected ? AppColors.adminNavy : AppColors.text,
                        ),
                        onSelected: (_) async {
                          await localeController?.setLocale(
                            lang,
                            apiClient: widget.apiClient,
                          );
                          if (!context.mounted) return;
                          AppToast.show(
                            context,
                            context.l10n.languageUpdated(lang.nativeLabel),
                          );
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (values == null)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else ...[
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Column(
                  children: [
                    _ToggleRow(
                      label: l10n.pushNotifications,
                      value: values[NotificationPreferences.pushKey]!,
                      onChanged: (v) =>
                          _onToggle(NotificationPreferences.pushKey, v),
                    ),
                    const Divider(
                      height: 1,
                      color: AppColors.line,
                      indent: 14,
                      endIndent: 14,
                    ),
                    _ToggleRow(
                      label: l10n.emailAlerts,
                      value: values[NotificationPreferences.emailKey]!,
                      onChanged: (v) =>
                          _onToggle(NotificationPreferences.emailKey, v),
                    ),
                    const Divider(
                      height: 1,
                      color: AppColors.line,
                      indent: 14,
                      endIndent: 14,
                    ),
                    _ToggleRow(
                      label: l10n.smsLowStockAlerts,
                      value: values[NotificationPreferences.smsKey]!,
                      onChanged:
                          _smsLoaded &&
                              !_smsSaving &&
                              (_smsAvailable ||
                                  values[NotificationPreferences.smsKey]!)
                          ? (v) => _onToggle(NotificationPreferences.smsKey, v)
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _smsError ??
                              (_smsLoaded && _smsAvailable
                                  ? 'Notifies you when active seed stock drops below 500 kg.'
                                  : _smsLoaded
                                  ? 'SMS delivery is not configured on the server yet.'
                                  : 'Loading SMS preference...'),
                          style: AppTypography.bodySmall(
                            color: _smsError == null
                                ? AppColors.textMuted
                                : AppColors.bad,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              _LegalRow(
                label: l10n.termsOfService,
                onTap: () => _openLegal(
                  'Terms of Service',
                  'This Admin console is for authorized personnel of Sri Siva Sai Seeds '
                      'only. All actions taken (approvals, payments, bookings) are logged '
                      'and auditable.',
                ),
              ),
              const SizedBox(height: 12),
              _LegalRow(
                label: l10n.privacyPolicy,
                onTap: () => _openLegal(
                  'Privacy Policy',
                  'Farmer and transaction data accessed through this console is '
                      'confidential and must not be shared outside authorized business use.',
                ),
              ),
            ],

            const SizedBox(height: 24),
            Center(
              child: Text(
                'Sri Siva Sai Seeds Admin Console v1.0.0',
                style: AppTypography.bodySmall(color: AppColors.textFaint),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            label,
            style: AppTypography.titleSmall(color: AppColors.text),
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: AppColors.canopy,
        ),
        const SizedBox(width: 10),
      ],
    );
  }
}

class _LegalRow extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LegalRow({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.titleSmall(color: AppColors.text),
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textFaint,
            size: 20,
          ),
        ],
      ),
    );
  }
}

/// Static legal document screen (Terms of Service / Privacy Policy) with
/// verbatim copy from the approved HTML design.
class LegalDocumentScreen extends StatelessWidget {
  final String title;
  final String body;

  const LegalDocumentScreen({
    super.key,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SquircleIconButton.back(
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.titleLarge(
                      color: AppColors.adminNavyDeep,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Text(
                body,
                style: AppTypography.bodySmall(color: AppColors.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
