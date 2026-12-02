import 'package:flutter/material.dart';
import '../../ModeView/preferences_model.dart';
import '../../datasource/preferences_mock_datasource.dart';
import '../../common/basewidget/simple_app_bar.dart';
import '../../localization/app_localizations.dart';
import '../../utils/app_colors.dart';
import '../../utils/app_dimensions.dart';
import '../../utils/currency_manager.dart';
import '../../datasource/api_service.dart';
import 'widgets/preference_row.dart';

/// Écran "Préférences" — Langue (branchée en direct sur
/// AppLocalizations, fonctionnelle), Apparence/Devise/Format régional
/// (affichage pour l'instant, actions vers un placeholder).
///
/// Sous-page poussée par-dessus le shell : la bottom nav visible ici
/// est purement pour rester fidèle à la maquette — n'importe quel tap
/// dessus ramène simplement au shell.
class PreferencesPage extends StatelessWidget {
  const PreferencesPage({
    super.key,
    required this.onBack,
    required this.onOpenAppearance,
    required this.onOpenCurrency,
    required this.onOpenRegionalFormat,
  });

  final VoidCallback onBack;
  final VoidCallback onOpenAppearance;
  final VoidCallback onOpenCurrency;
  final VoidCallback onOpenRegionalFormat;

  static const _languageItem = PreferenceItem(
    icon: Icons.language,
    iconBg: AppColors.tagMintBg,
    iconColor: AppColors.primaryDark,
    titleKey: 'language_title',
    subtitleKey: 'language_subtitle',
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: SimpleAppBar(
        title: AppLocalizations.t('preferences_title'),
        onBack: onBack,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: AppDimensions.screenPaddingH.w,
            vertical: AppDimensions.spaceSm.h,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ValueListenableBuilder<String>(
                valueListenable: AppLocalizations.locale,
                builder:
                    (context, languageCode, _) => PreferenceRow(
                      item: _languageItem,
                      onTap: () {},
                      trailing: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: languageCode,
                          isDense: true,
                          borderRadius: BorderRadius.circular(8),
                          items: [
                            DropdownMenuItem(
                              value: 'fr',
                              child: Text(
                                AppLocalizations.t('language_fr_label'),
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'en',
                              child: Text(
                                AppLocalizations.t('language_en_label'),
                              ),
                            ),
                          ],
                          onChanged: (code) async {
                            if (code != null) {
                              AppLocalizations.setLocale(code);
                              try {
                                await ApiService.dio.patch(
                                  'user/langue',
                                  data: {'langue': code},
                                );
                              } catch (error) {
                                debugPrint(
                                  '[PREFERENCE] Impossible de synchroniser la langue: $error',
                                );
                              }
                            }
                          },
                        ),
                      ),
                    ),
              ),
              SizedBox(height: AppDimensions.spaceSm.h),
              PreferenceRow(
                item: PreferencesMockDatasource.appearance,
                onTap: onOpenAppearance,
              ),
              SizedBox(height: AppDimensions.spaceSm.h),
              ValueListenableBuilder<String>(
                valueListenable: CurrencyManager.currency,
                builder:
                    (context, currencyCode, _) => PreferenceRow(
                      item: PreferenceItem(
                        icon: PreferencesMockDatasource.currency.icon,
                        iconBg: PreferencesMockDatasource.currency.iconBg,
                        iconColor: PreferencesMockDatasource.currency.iconColor,
                        titleKey: PreferencesMockDatasource.currency.titleKey,
                        subtitleKey:
                            PreferencesMockDatasource.currency.subtitleKey,
                        valueLabel:
                            currencyCode == 'XAF' ? 'FCFA (XAF)' : currencyCode,
                      ),
                      onTap: () async {
                        await showModalBottomSheet<void>(
                          context: context,
                          showDragHandle: true,
                          builder:
                              (sheetContext) => SafeArea(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (final code in const ['XAF'])
                                      ListTile(
                                        leading: const Icon(
                                          Icons.payments_outlined,
                                        ),
                                        title: Text(
                                          code == 'XAF' ? 'FCFA (XAF)' : code,
                                        ),
                                        trailing:
                                            CurrencyManager.currency.value ==
                                                    code
                                                ? const Icon(Icons.check_circle)
                                                : null,
                                        onTap: () async {
                                          await CurrencyManager.save(code);
                                          if (sheetContext.mounted) {
                                            Navigator.of(sheetContext).pop();
                                          }
                                        },
                                      ),
                                  ],
                                ),
                              ),
                        );
                      },
                    ),
              ),
              SizedBox(height: AppDimensions.spaceSm.h),
              PreferenceRow(
                item: PreferencesMockDatasource.regionalFormat,
                onTap: onOpenRegionalFormat,
              ),
              SizedBox(height: AppDimensions.spaceMd.h),
            ],
          ),
        ),
      ),
    );
  }
}
