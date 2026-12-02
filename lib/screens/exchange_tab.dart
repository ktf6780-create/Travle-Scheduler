import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/trip_models.dart';
import '../providers/trip_provider.dart';

class ExchangeTab extends StatefulWidget {
  const ExchangeTab({super.key});

  @override
  State<ExchangeTab> createState() => _ExchangeTabState();
}

class _ExchangeTabState extends State<ExchangeTab> {
  final TextEditingController _inputController =
      TextEditingController(text: '1000');
  bool _isLocalToKrw = true;
  String? _lastCountryCode;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  String _formatNumber(double value, {int decimals = 0}) {
    final fixed = value.toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0 && intPart[i - 1] != '-') {
        buffer.write(',');
      }
      buffer.write(intPart[i]);
    }
    if (parts.length > 1) {
      return '${buffer.toString()}.${parts[1]}';
    }
    return buffer.toString();
  }

  void _applyQuickAmount(int amount) {
    setState(() {
      _inputController.text = amount.toString();
      _inputController.selection = TextSelection.fromPosition(
        TextPosition(offset: _inputController.text.length),
      );
    });
  }

  void _showManualRateDialog(
    BuildContext context,
    TripProvider provider,
    TravelCountry country,
  ) {
    final currentUnitKrw = provider.currentLocalToKrwRate * country.rateUnit;
    final rateController = TextEditingController(
      text: currentUnitKrw.toStringAsFixed(1),
    );
    final unitStr = _formatNumber(country.rateUnit.toDouble());

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('환율 수동 설정'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '오프라인 상태이거나 원하는 기준 환율($unitStr ${country.currencyCode}당 원화)을 직접 입력할 수 있습니다.',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: rateController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: InputDecoration(
                labelText: '$unitStr ${country.currencyCode} 당 KRW',
                border: const OutlineInputBorder(),
                suffixText: '원',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () {
              final val = double.tryParse(rateController.text.trim());
              if (val != null && val > 0) {
                provider.setManualExchangeRate(val);
                Navigator.pop(ctx);
              }
            },
            child: const Text('적용'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TripProvider>();
    final country = provider.selectedCountry;
    final colorScheme = Theme.of(context).colorScheme;

    // Update default input amount when user switches country
    if (_lastCountryCode != country.code) {
      _lastCountryCode = country.code;
      if (_isLocalToKrw) {
        _inputController.text = country.defaultInputAmount;
      }
    }

    final rawText = _inputController.text.replaceAll(',', '').trim();
    final inputAmount = double.tryParse(rawText) ?? 0.0;
    final rate = provider.currentLocalToKrwRate;
    final converted = _isLocalToKrw
        ? inputAmount * rate
        : (rate > 0 ? inputAmount / rate : 0.0);

    final quickAmounts = _isLocalToKrw
        ? country.quickAmounts
        : const [10000, 30000, 50000, 100000];

    final unitLabel = _formatNumber(country.rateUnit.toDouble());
    final unitKrw = rate * country.rateUnit;
    final resultDecimals =
        (!_isLocalToKrw && country.rateUnit == 1 && country.defaultKrwPer1Unit > 500)
            ? 2
            : 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        // 1. Live Rate Info Card
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: provider.isCurrentRateManual
                          ? Colors.orange.withValues(alpha: 0.14)
                          : colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      provider.isCurrentRateManual ? '수동 환율' : '실시간 환율',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: provider.isCurrentRateManual
                            ? Colors.orange.shade800
                            : colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      provider.currentRateUpdatedAt,
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    tooltip: '최신 환율 불러오기',
                    onPressed: provider.isLoadingRate
                        ? null
                        : () => provider.fetchLiveExchangeRate(),
                    icon: provider.isLoadingRate
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '$unitLabel ${country.currencyCode} = ',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${_formatNumber(unitKrw, decimals: 1)} KRW',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.primary,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () =>
                        _showManualRateDialog(context, provider, country),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('수동 입력'),
                  ),
                ],
              ),
              if (provider.rateError != null) ...[
                const SizedBox(height: 6),
                Text(
                  provider.rateError!,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.orange.shade800,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 2. Converter Card
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isLocalToKrw
                        ? '${country.flag} ${country.name} ${country.currencyName} (${country.currencyCode})'
                        : '🇰🇷 대한민국 원화 (KRW)',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _inputController.clear()),
                    child: const Text('초기화'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _inputController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
                decoration: InputDecoration(
                  prefixText:
                      _isLocalToKrw ? '${country.currencySymbol} ' : '₩ ',
                  prefixStyle: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                  filled: true,
                  fillColor: colorScheme.surfaceContainerLowest,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  hintText: '금액 입력',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),

              // Swap Direction Button
              Center(
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    setState(() {
                      _isLocalToKrw = !_isLocalToKrw;
                      _inputController.text =
                          _isLocalToKrw ? country.defaultInputAmount : '50000';
                    });
                  },
                  icon: const Icon(Icons.swap_vert),
                  label: Text(
                    _isLocalToKrw
                        ? '${country.currencyCode} → KRW (방향 바꾸기)'
                        : 'KRW → ${country.currencyCode} (방향 바꾸기)',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Result Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF3949AB), Color(0xFF5C6BC0)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isLocalToKrw
                          ? '🇰🇷 원화 환산 금액 (KRW)'
                          : '${country.flag} ${country.currencyName} 환산 금액 (${country.currencyCode})',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isLocalToKrw
                          ? '₩ ${_formatNumber(converted)}'
                          : '${country.currencySymbol} ${_formatNumber(converted, decimals: resultDecimals)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 3. Dynamic Quick Amount Buttons
        Text(
          '자주 쓰는 금액 빠른 입력 (${_isLocalToKrw ? country.currencyCode : 'KRW'})',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: quickAmounts.map((amount) {
            final label = _isLocalToKrw
                ? '${country.currencySymbol}${_formatNumber(amount.toDouble())}'
                : '₩${_formatNumber(amount.toDouble())}';
            return ActionChip(
              label: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: colorScheme.primary,
                ),
              ),
              backgroundColor: Colors.white,
              side: BorderSide(
                color: colorScheme.primary.withValues(alpha: 0.35),
              ),
              onPressed: () => _applyQuickAmount(amount),
            );
          }).toList(),
        ),
      ],
    );
  }
}
