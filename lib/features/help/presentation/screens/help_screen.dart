import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/squircle_icon_button.dart';

/// Help & Support screen (M10, AdminMobile UIUX `#screen-help`).
class HelpScreen extends StatelessWidget {
  final VoidCallback? onBack;

  const HelpScreen({super.key, this.onBack});

  static const String supportPhone = '+91 9502662924';

  static const List<String> faqQuestions = [
    'How do I approve a seed request?',
    'How do I create a new visit slot?',
    'How do I mark a grain sale as paid?',
  ];

  static const List<String> faqAnswers = [
    'Open Seed Purchase, select a pending request, review its details, then choose Approve. Choose Reject to decline it.',
    'Open Farm Visits and tap Schedule a visit. Choose the crop, date, and staff member, then submit.',
    'Open Grain Sales, select the sale, and choose Mark Paid after confirming the payment.',
  ];

  void _back(BuildContext context) {
    if (onBack != null) {
      onBack!();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _callSupport(BuildContext context) async {
    final uri = Uri(scheme: 'tel', path: supportPhone.replaceAll(' ', ''));
    var launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      launched = false;
    } on MissingPluginException {
      launched = false;
    }

    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.couldNotOpenDialer),
          backgroundColor: AppColors.text,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final questions = [
      l10n.faqApproveSeedQ,
      l10n.faqCreateVisitQ,
      l10n.faqMarkPaidQ,
    ];
    final answers = [
      l10n.faqApproveSeedA,
      l10n.faqCreateVisitA,
      l10n.faqMarkPaidA,
    ];
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SquircleIconButton.back(onTap: () => _back(context)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.navHelp,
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.contactSupport,
                    style: AppTypography.titleSmall(color: AppColors.text),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    link: true,
                    child: InkWell(
                      key: const ValueKey('help-call-support'),
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _callSupport(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          l10n.callUsAt(supportPhone),
                          style: AppTypography.bodySmall(
                            color: AppColors.textMuted,
                          ).copyWith(decoration: TextDecoration.underline),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.frequentlyAsked,
                    style: AppTypography.titleSmall(color: AppColors.text),
                  ),
                  const SizedBox(height: 8),
                  for (var index = 0; index < questions.length; index++)
                    Material(
                      color: Colors.transparent,
                      child: ExpansionTile(
                        key: ValueKey('help-faq-$index'),
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.fromLTRB(
                          12,
                          0,
                          12,
                          12,
                        ),
                        title: Text(
                          questions[index],
                          style: AppTypography.bodySmall(color: AppColors.text),
                        ),
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              answers[index],
                              style: AppTypography.bodySmall(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
