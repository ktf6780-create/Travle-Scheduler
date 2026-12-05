import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/default_trip_data.dart';
import '../models/trip_models.dart';
import '../providers/trip_provider.dart';

class PackingTab extends StatelessWidget {
  const PackingTab({super.key});

  void _showItemEditor(BuildContext context, {PackingItem? existing}) {
    final provider = context.read<TripProvider>();
    final nameController = TextEditingController(text: existing?.name ?? '');
    String selectedCategory = existing != null &&
            DefaultTripData.packingCategories.contains(existing.category)
        ? existing.category
        : DefaultTripData.packingCategories.first;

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
            void save() {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              if (existing == null) {
                provider.addPackingItem(selectedCategory, name);
              } else {
                provider.updatePackingItem(
                  existing.copyWith(category: selectedCategory, name: name),
                );
              }
              Navigator.pop(ctx);
            }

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
                          existing == null ? '준비물 추가' : '준비물 수정',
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
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: '카테고리',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: DefaultTripData.packingCategories
                          .map(
                            (cat) => DropdownMenuItem(
                              value: cat,
                              child: Text(cat),
                            ),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => selectedCategory = val);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: '준비물 이름 (예: 멀티탭, 지퍼백)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.luggage_outlined),
                      ),
                      onSubmitted: (_) => save(),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: save,
                        icon: Icon(existing == null ? Icons.add_task : Icons.check),
                        label: Text(existing == null ? '체크리스트에 추가' : '수정 완료'),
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

  void _confirmDeleteItem(
    BuildContext context,
    TripProvider provider,
    PackingItem item,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('준비물 삭제'),
        content: Text('\'${item.name}\' 항목을 삭제하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              provider.deletePackingItem(item.id);
              Navigator.pop(ctx);
            },
            child: const Text('삭제'),
          ),
        ],
      ),
    );
  }

  void _confirmResetAll(BuildContext context, TripProvider provider) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('체크리스트 전체 초기화'),
        content: const Text(
          '다음 여행을 위해 모든 준비물의 체크 표시를 한 번에 해제할까요?\n(등록된 항목 자체는 삭제되지 않습니다.)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () {
              provider.resetAllPackingChecks();
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('모든 체크가 초기화되었습니다.')),
              );
            },
            child: const Text('전체 초기화'),
          ),
        ],
      ),
    );
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case '필수품':
        return Icons.badge_outlined;
      case '전자기기':
        return Icons.devices_outlined;
      case '의류':
        return Icons.checkroom_outlined;
      case '상비약':
        return Icons.medical_services_outlined;
      default:
        return Icons.inventory_2_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TripProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final total = provider.packingItems.length;
    final checked = provider.checkedPackingCount;
    final progress = provider.packingProgress;
    final percent = (progress * 100).round();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showItemEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('항목 추가'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          // Progress Summary Card
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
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
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '짐 싸기 진행률',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$checked / $total개 완료',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '$percent%',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: colorScheme.primary.withValues(alpha: 0.12),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: checked == 0
                        ? null
                        : () => _confirmResetAll(context, provider),
                    icon: const Icon(Icons.restart_alt, size: 18),
                    label: const Text(
                      '전체 초기화',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Category Sections
          ...DefaultTripData.packingCategories.map((category) {
            final items = provider.packingItems
                .where((item) => item.category == category)
                .toList();
            if (items.isEmpty) return const SizedBox.shrink();

            final catChecked = items.where((i) => i.isChecked).length;

            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                    child: Row(
                      children: [
                        Icon(
                          _categoryIcon(category),
                          size: 18,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          category,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '$catChecked/${items.length}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  ...items.map((item) {
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      leading: Checkbox(
                        value: item.isChecked,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(5),
                        ),
                        onChanged: (_) => provider.togglePackingItem(item.id),
                      ),
                      title: Text(
                        item.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          decoration: item.isChecked
                              ? TextDecoration.lineThrough
                              : null,
                          color: item.isChecked
                              ? colorScheme.onSurfaceVariant
                              : colorScheme.onSurface,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: '수정',
                            icon: Icon(
                              Icons.edit_outlined,
                              size: 19,
                              color: colorScheme.primary,
                            ),
                            onPressed: () =>
                                _showItemEditor(context, existing: item),
                          ),
                          IconButton(
                            tooltip: '삭제',
                            icon: Icon(
                              Icons.delete_outline,
                              size: 19,
                              color: colorScheme.onSurfaceVariant,
                            ),
                            onPressed: () =>
                                _confirmDeleteItem(context, provider, item),
                          ),
                        ],
                      ),
                      onTap: () => provider.togglePackingItem(item.id),
                    );
                  }),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
