import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/trip_provider.dart';

class ExchangeTab extends StatefulWidget {
  const ExchangeTab({super.key});

  @override
  State<ExchangeTab> createState() => _ExchangeTabState();
}

class _ExchangeTabState extends State<ExchangeTab> {
  final TextEditingController _inputController =
      TextEditingController(text: '1000');
  bool _isJpyToKrw = true;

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

  void _showManualRateDialog(BuildContext context, TripProvider provider) {
    final rateController = TextEditingController(
      text: (provider.jpyToKrwRate * 100).toStringAsFixed(1),
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('환율 수동 설정'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '오프라인 상태이거나 원하는 기준 환율(100엔당 원화)을 직접 입력할 수 있습니다.',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: rateController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              decoration: const InputDecoration(
                labelText: '100 JPY 당 KRW (예: 920.5)',
                border: OutlineInputBorder(),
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
    final colorScheme = Theme.of(context).colorScheme;

    final rawText = _inputController.text.replaceAll(',', '').trim();
    final inputAmount = double.tryParse(rawText) ?? 0.0;
    final rate = provider.jpyToKrwRate;
    final converted =
        _isJpyToKrw ? inputAmount * rate : (rate > 0 ? inputAmount / rate : 0.0);

    final quickAmounts = _isJpyToKrw
        ? const [500, 1000, 3000, 5000, 10000]
        : const [10000, 30000, 50000, 100000];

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
                      color: provider.isManualRate
                          ? Colors.orange.withValues(alpha: 0.14)
                          : colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      provider.isManualRate ? '수동 환율' : '실시간 환율',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: provider.isManualRate
                            ? Colors.orange.shade800
                            : colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      provider.rateUpdatedAt,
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
                  const Text(
                    '100 JPY = ',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    '${(rate * 100).toStringAsFixed(1)} KRW',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: colorScheme.primary,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => _showManualRateDialog(context, provider),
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
                    _isJpyToKrw ? '🇯🇵 일본 엔화 (JPY)' : '🇰🇷 대한민국 원화 (KRW)',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _inputController.clear());
                    },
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
                  prefixText: _isJpyToKrw ? '¥ ' : '₩ ',
                  prefixStyle: TextStyle(
                    fontSize: 26,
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
                      _isJpyToKrw = !_isJpyToKrw;
                    });
                  },
                  icon: const Icon(Icons.swap_vert),
                  label: Text(
                    _isJpyToKrw ? 'JPY → KRW (방향 바꾸기)' : 'KRW → JPY (방향 바꾸기)',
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
                      _isJpyToKrw ? '🇰🇷 원화 환산 금액 (KRW)' : '🇯🇵 엔화 환산 금액 (JPY)',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isJpyToKrw
                          ? '₩ ${_formatNumber(converted)}'
                          : '¥ ${_formatNumber(converted)}',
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

        // 3. Quick Amount Buttons
        Text(
          '자주 쓰는 금액 빠른 입력',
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
            final label = _isJpyToKrw
                ? '¥${_formatNumber(amount.toDouble())}'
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
