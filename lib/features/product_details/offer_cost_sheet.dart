import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/utils/price_utils.dart';
import '../../models/product.dart';
import 'offer_cost.dart';

class OfferCostButton extends StatelessWidget {
  const OfferCostButton({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final cents =
        product.currency == 'EUR' &&
            product.isOnline &&
            !product.isMonthlyPrice &&
            !product.isExpired &&
            !product.finalPriceInStore &&
            product.priceAccuracy != 'estimated'
        ? OfferCost.listedCents(product.newPrice)
        : null;
    if (cents == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: OutlinedButton.icon(
        icon: const Icon(Icons.calculate_outlined, size: 19),
        label: Text('offerCost.title'.tr()),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          useSafeArea: true,
          builder: (_) => OfferCostSheet(listedCents: cents),
        ),
      ),
    );
  }
}

class OfferCostSheet extends StatefulWidget {
  const OfferCostSheet({super.key, required this.listedCents});

  final int listedCents;

  @override
  State<OfferCostSheet> createState() => _OfferCostSheetState();
}

class _OfferCostSheetState extends State<OfferCostSheet> {
  String _extras = '';
  String _other = '';

  String _money(int cents) => PriceUtils.formatPrice(
    cents / 100,
    'EUR',
    languageCode: context.locale.languageCode,
  );

  Widget _amountField({
    required String id,
    required String label,
    required String raw,
    required bool valid,
    required ValueChanged<String> onChanged,
    String? help,
  }) => TextField(
    key: ValueKey(id),
    textDirection: ui.TextDirection.ltr,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    onChanged: onChanged,
    decoration: InputDecoration(
      border: const OutlineInputBorder(),
      labelText: label,
      suffixText: 'EUR',
      helperText: help,
      helperMaxLines: 3,
      errorText: raw.trim().isNotEmpty && !valid
          ? 'offerCost.invalid'.tr()
          : null,
      errorMaxLines: 3,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final extras = OfferCost.parseCents(_extras, allowZero: true);
    final other = OfferCost.parseCents(_other);
    final total = extras == null ? null : widget.listedCents + extras;
    final difference = total == null || other == null ? null : other - total;
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Align(
          alignment: Alignment.bottomCenter,
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'offerCost.title'.tr(),
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonTooltip,
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  Text('offerCost.instructions'.tr()),
                  const SizedBox(height: 12),
                  Text(
                    'offerCost.listed'.tr(args: [_money(widget.listedCents)]),
                  ),
                  const SizedBox(height: 14),
                  _amountField(
                    id: 'offer-cost-extras',
                    label: 'offerCost.extras'.tr(),
                    help: 'offerCost.extrasHelp'.tr(),
                    raw: _extras,
                    valid: extras != null,
                    onChanged: (value) => setState(() => _extras = value),
                  ),
                  const SizedBox(height: 12),
                  _amountField(
                    id: 'offer-cost-other',
                    label: 'offerCost.other'.tr(),
                    raw: _other,
                    valid: other != null,
                    onChanged: (value) => setState(() => _other = value),
                  ),
                  const SizedBox(height: 14),
                  Semantics(
                    liveRegion: true,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            total == null
                                ? 'offerCost.pending'.tr()
                                : 'offerCost.total'.tr(args: [_money(total)]),
                          ),
                          if (difference != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              difference == 0
                                  ? 'offerCost.equal'.tr()
                                  : (difference > 0
                                            ? 'offerCost.thisLess'
                                            : 'offerCost.otherLess')
                                        .tr(args: [_money(difference.abs())]),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
