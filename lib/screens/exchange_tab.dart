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
  int _segmentIndex = 0; // 0: 환율 계산기, 1: 현금 지갑

  static const List<String> _expenseCategories = [
    '식비',
    '야시장/간식',
    '교통',
    '쇼핑',
    '입장료',
    '기타',
  ];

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

  String _formatTime(String iso) {
    try {
      final dt = DateTime.parse(iso);
      return '${dt.month}/${dt.day} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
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

  void _showSetCashDialog(
    BuildContext context,
    TripProvider provider,
    TravelCountry country, {
    required bool isAddMode,
  }) {
    final controller = TextEditingController(
      text: isAddMode
          ? ''
          : (provider.currentInitialCash > 0
              ? provider.currentInitialCash.toStringAsFixed(0)
              : ''),
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isAddMode
              ? '${country.flag} ${country.currencyCode} 현금 추가 환전'
              : '${country.flag} ${country.currencyCode} 보유 현금 설정',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAddMode
                  ? '추가로 환전하거나 인출한 ${country.currencyName}(${country.currencyCode}) 금액을 입력하세요.'
                  : '여행 시작 시 보유한 총 ${country.currencyName}(${country.currencyCode}) 현금을 입력하세요.',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: InputDecoration(
                labelText: '금액 (${country.currencyCode})',
                prefixText: '${country.currencySymbol} ',
                border: const OutlineInputBorder(),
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
              final val = double.tryParse(
                controller.text.replaceAll(',', '').trim(),
              );
              if (val != null && val >= 0) {
                if (isAddMode) {
                  provider.addInitialCash(val);
                } else {
                  provider.setInitialCash(val);
                }
                Navigator.pop(ctx);
              }
            },
            child: Text(isAddMode ? '추가하기' : '저장'),
          ),
        ],
      ),
    );
  }

  void _showAddExpenseSheet(
    BuildContext context,
    TripProvider provider,
    TravelCountry country, {
    double? presetAmount,
  }) {
    final amountController = TextEditingController(
      text: presetAmount != null && presetAmount > 0
          ? presetAmount.toStringAsFixed(0)
          : '',
    );
    final memoController = TextEditingController();
    String selectedCategory = _expenseCategories.first;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final parsed = double.tryParse(
                  amountController.text.replaceAll(',', '').trim(),
                ) ??
                0.0;
            final krwPreview = parsed * provider.currentLocalToKrwRate;

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${country.flag} ${country.currencyCode} 현금 지출 기록',
                          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _expenseCategories.map((cat) {
                        final isSelected = selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          onSelected: (_) =>
                              setModalState(() => selectedCategory = cat),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      autofocus: presetAmount == null,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        labelText: '지출 금액 (${country.currencyCode})',
                        prefixText: '${country.currencySymbol} ',
                        border: const OutlineInputBorder(),
                        helperText: parsed > 0
                            ? '약 ₩${_formatNumber(krwPreview)} (현재 환율 기준)'
                            : null,
                      ),
                      onChanged: (_) => setModalState(() {}),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: country.quickAmounts.map((amt) {
                        return ActionChip(
                          visualDensity: VisualDensity.compact,
                          label: Text(
                            '${country.currencySymbol}${_formatNumber(amt.toDouble())}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: () {
                            setModalState(() {
                              amountController.text = amt.toString();
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: memoController,
                      decoration: const InputDecoration(
                        labelText: '메모 (예: 스린 야시장 지파이, 이지카드 충전)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.notes_outlined),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: () {
                          final val = double.tryParse(
                            amountController.text.replaceAll(',', '').trim(),
                          );
                          if (val == null || val <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('올바른 지출 금액을 입력해 주세요.'),
                              ),
                            );
                            return;
                          }
                          provider.addCashExpense(
                            amount: val,
                            category: selectedCategory,
                            memo: memoController.text.trim().isEmpty
                                ? selectedCategory
                                : memoController.text.trim(),
                          );
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${country.currencySymbol}${_formatNumber(val)} 지출이 기록되었습니다.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.check),
                        label: const Text('지출 저장'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmResetWallet(
    BuildContext context,
    TripProvider provider,
    TravelCountry country,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${country.currencyCode} 현금 지갑 초기화'),
        content: Text(
          '${country.name}(${country.currencyCode})의 보유 현금과 지출 내역을 모두 초기화할까요?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () {
              provider.resetCurrentCashWallet();
              Navigator.pop(ctx);
            },
            child: const Text('초기화'),
          ),
        ],
      ),
    );
  }

  IconData _expenseIcon(String category) {
    switch (category) {
      case '식비':
        return Icons.restaurant_outlined;
      case '야시장/간식':
        return Icons.local_cafe_outlined;
      case '교통':
        return Icons.directions_transit_outlined;
      case '쇼핑':
        return Icons.shopping_bag_outlined;
      case '입장료':
        return Icons.confirmation_number_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TripProvider>();
    final country = provider.selectedCountry;
    final colorScheme = Theme.of(context).colorScheme;

    if (_lastCountryCode != country.code) {
      _lastCountryCode = country.code;
      if (_isLocalToKrw) {
        _inputController.text = country.defaultInputAmount;
      }
    }

    return Column(
      children: [
        // Top Segmented Switcher: 환율 계산기 vs 현금 지갑
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment<int>(
                  value: 0,
                  icon: Icon(Icons.calculate_outlined, size: 18),
                  label: Text('환율 계산기'),
                ),
                ButtonSegment<int>(
                  value: 1,
                  icon: Icon(Icons.account_balance_wallet_outlined, size: 18),
                  label: Text('현금 지갑'),
                ),
              ],
              selected: {_segmentIndex},
              onSelectionChanged: (set) {
                setState(() => _segmentIndex = set.first);
              },
            ),
          ),
        ),

        Expanded(
          child: _segmentIndex == 0
              ? _buildConverterView(context, provider, country, colorScheme)
              : _buildCashWalletView(context, provider, country, colorScheme),
        ),
      ],
    );
  }

  Widget _buildConverterView(
    BuildContext context,
    TripProvider provider,
    TravelCountry country,
    ColorScheme colorScheme,
  ) {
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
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
        const SizedBox(height: 14),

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
              const SizedBox(height: 12),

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
              const SizedBox(height: 12),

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
              if (_isLocalToKrw && inputAmount > 0) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _showAddExpenseSheet(
                      context,
                      provider,
                      country,
                      presetAmount: inputAmount,
                    ),
                    icon: const Icon(Icons.add_card_outlined, size: 18),
                    label: Text(
                      '${country.currencySymbol}${_formatNumber(inputAmount)} 바로 현금 지출 기록하기',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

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

  Widget _buildCashWalletView(
    BuildContext context,
    TripProvider provider,
    TravelCountry country,
    ColorScheme colorScheme,
  ) {
    final initial = provider.currentInitialCash;
    final spent = provider.currentTotalSpent;
    final remaining = provider.currentRemainingCash;
    final rate = provider.currentLocalToKrwRate;
    final expenses = provider.currentCurrencyExpenses;
    final spentRatio = initial > 0 ? (spent / initial).clamp(0.0, 1.0) : 0.0;
    final isNegative = remaining < 0;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddExpenseSheet(context, provider, country),
        icon: const Icon(Icons.remove_circle_outline),
        label: const Text('현금 지출'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // 1. Remaining Cash Hero Card
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isNegative
                    ? [const Color(0xFFC62828), const Color(0xFFE53935)]
                    : [const Color(0xFF3949AB), const Color(0xFF5C6BC0)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF3949AB).withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '${country.flag} ${country.name} 남은 현금 (${country.currencyCode})',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: '지갑 초기화',
                      visualDensity: VisualDensity.compact,
                      onPressed: (initial == 0 && expenses.isEmpty)
                          ? null
                          : () =>
                              _confirmResetWallet(context, provider, country),
                      icon: const Icon(
                        Icons.restart_alt,
                        color: Colors.white70,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${country.currencySymbol} ${_formatNumber(remaining)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '약 ₩ ${_formatNumber(remaining * rate)}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),

                // Usage Progress Bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: spentRatio,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.25),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.amberAccent,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Initial vs Spent Summary Row
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '보유했던 현금',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${country.currencySymbol} ${_formatNumber(initial)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            '지출한 현금',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '- ${country.currencySymbol} ${_formatNumber(spent)}',
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Action Buttons: 보유 현금 설정 / 환전 추가
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _showSetCashDialog(
                          context,
                          provider,
                          country,
                          isAddMode: false,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF3949AB),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text(
                          '보유 현금 설정',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showSetCashDialog(
                          context,
                          provider,
                          country,
                          isAddMode: true,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white60),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text(
                          '환전 추가',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 2. Expense History Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${country.currencyCode} 현금 지출 내역 (${expenses.length}건)',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (expenses.isNotEmpty)
                Text(
                  '총 ₩${_formatNumber(spent * rate)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // 3. Expense History List
          if (expenses.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 44,
                    color: colorScheme.primary.withValues(alpha: 0.35),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '아직 기록된 ${country.currencyCode} 현금 지출이 없어요',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '먼저 "보유 현금 설정" 후 지출할 때마다 기록해 보세요.',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else
            ...expenses.map((exp) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
                  leading: CircleAvatar(
                    backgroundColor: colorScheme.primaryContainer,
                    foregroundColor: colorScheme.primary,
                    child: Icon(_expenseIcon(exp.category), size: 20),
                  ),
                  title: Text(
                    exp.memo,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${exp.category} · ${_formatTime(exp.createdAtIso)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '- ${country.currencySymbol}${_formatNumber(exp.amount)}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFD32F2F),
                            ),
                          ),
                          Text(
                            '₩${_formatNumber(exp.amount * rate)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          size: 19,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        onPressed: () => provider.deleteCashExpense(exp.id),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}
