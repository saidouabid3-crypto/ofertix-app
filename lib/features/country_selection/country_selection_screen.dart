import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';

import 'country_selection_provider.dart';
import '../../widgets/alvenook_app_bar.dart';

class CountrySelectionScreen extends StatelessWidget {
  const CountrySelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => CountrySelectionProvider(),

      child: Consumer<CountrySelectionProvider>(
        builder: (context, provider, child) {
          return Scaffold(
            backgroundColor: AppThemeColors.background(context),

            appBar: AlvenookAppBar(
              backgroundColor: Colors.transparent,
              foregroundColor: AppThemeColors.text(context),
              elevation: 0,
              centerTitle: false,
              title: Text('country.title'.tr()),
            ),

            body: Padding(
              padding: const EdgeInsets.all(20),

              child: Column(
                children: [
                  const SizedBox(height: 10),

                  Text(
                    'country.headline'.tr(),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: AppThemeColors.text(context),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    'country.subtitle'.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppThemeColors.muted(context),
                      height: 1.45,
                    ),
                  ),

                  const SizedBox(height: 30),

                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 12),
                      itemCount: provider.countries.length,

                      itemBuilder: (context, index) {
                        final item = provider.countries[index];

                        final selected =
                            provider.selectedCountry == item['country'];

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),

                          child: InkWell(
                            borderRadius: BorderRadius.circular(16),

                            onTap: () {
                              provider.select(
                                country: item['country']!,

                                currency: item['currency']!,
                              );
                            },

                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),

                              padding: const EdgeInsets.all(18),

                              decoration: BoxDecoration(
                                color: AppThemeColors.surface(context),

                                borderRadius: BorderRadius.circular(16),

                                border: Border.all(
                                  color: selected
                                      ? AppColors.brand
                                      : AppThemeColors.border(context),
                                ),
                              ),

                              child: Row(
                                children: [
                                  Text(
                                    item['flag']!,

                                    style: const TextStyle(fontSize: 30),
                                  ),

                                  const SizedBox(width: 16),

                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,

                                      children: [
                                        Text(
                                          'country.name.${item['country']}'.tr(),

                                          style: TextStyle(
                                            color: AppThemeColors.text(context),
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),

                                        const SizedBox(height: 4),

                                        Text(
                                          '${item['country']} • ${item['currency']}',

                                          style: TextStyle(
                                            color: AppThemeColors.muted(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  if (selected)
                                    const Icon(
                                      Icons.check_circle,
                                      color: AppColors.brand,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  SizedBox(
                    width: double.infinity,

                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.orange,

                        foregroundColor: Colors.white,

                        padding: const EdgeInsets.symmetric(vertical: 16),

                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),

                      onPressed: () async {
                        await provider.save();

                        if (!context.mounted) {
                          return;
                        }

                        Navigator.pushReplacementNamed(context, '/home');
                      },

                      child: Text('country.continue'.tr()),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
