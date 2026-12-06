import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/trip_models.dart';
import '../providers/trip_provider.dart';

class ScheduleTab extends StatelessWidget {
  const ScheduleTab({super.key});

  Future<void> _openGoogleMaps(BuildContext context, ScheduleItem item) async {
    final customUrl = item.mapUrl.trim();
    Uri? uri;

    if (customUrl.isNotEmpty &&
        (customUrl.startsWith('http://') || customUrl.startsWith('https://'))) {
      uri = Uri.tryParse(customUrl);
    }

    if (uri == null) {
      final trimmed = item.placeName.trim();
      if (trimmed.isEmpty) return;
      final lower = trimmed.toLowerCase();
      final hasTaiwan = trimmed.contains('대만') ||
          trimmed.contains('타이베이') ||
          trimmed.contains('타이페이') ||
          lower.contains('taiwan') ||
          lower.contains('taipei');
      final searchQuery = hasTaiwan ? trimmed : '$trimmed Taiwan';
      uri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(searchQuery)}',
      );
    }

    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('구글 지도를 열 수 없습니다.')),
      );
    }
  }

  String _formatPlaceForMaps(String placeName) {
    final trimmed = placeName.trim();
    final lower = trimmed.toLowerCase();
    final hasTaiwan = trimmed.contains('대만') ||
        trimmed.contains('타이베이') ||
        trimmed.contains('타이페이') ||
        lower.contains('taiwan') ||
        lower.contains('taipei');
    return hasTaiwan ? trimmed : '$trimmed Taiwan';
  }

  Future<void> _openDayRouteOnGoogleMaps(
    BuildContext context,
    List<ScheduleItem> daySchedules,
  ) async {
    if (daySchedules.length < 2) return;

    final origin = _formatPlaceForMaps(daySchedules.first.placeName);
    final destination = _formatPlaceForMaps(daySchedules.last.placeName);
    final middle = daySchedules.length > 2
        ? daySchedules
            .sublist(1, daySchedules.length - 1)
            .map((e) => _formatPlaceForMaps(e.placeName))
            .join('|')
        : '';

    final params = <String, String>{
      'api': '1',
      'origin': origin,
      'destination': destination,
      'travelmode': 'transit',
    };
    if (middle.isNotEmpty) {
      params['waypoints'] = middle;
    }

    final uri = Uri.https('www.google.com', '/maps/dir/', params);
    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
      webOnlyWindowName: '_blank',
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('구글 지도 루트를 열 수 없습니다.')),
      );
    }
  }

  void _showScheduleEditor(
    BuildContext context, {
    ScheduleItem? existing,
  }) {
    final provider = context.read<TripProvider>();
    final placeController =
        TextEditingController(text: existing?.placeName ?? '');
    final mapUrlController =
        TextEditingController(text: existing?.mapUrl ?? '');
    final memoController = TextEditingController(text: existing?.memo ?? '');
    TimeOfDay selectedTime = existing != null
        ? TimeOfDay(hour: existing.hour, minute: existing.minute)
        : const TimeOfDay(hour: 12, minute: 0);
    int selectedDay = existing?.day ?? provider.selectedDay;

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
                          existing == null ? '새 일정 추가' : '일정 수정',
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
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedDay,
                            decoration: const InputDecoration(
                              labelText: '여행 일차',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.calendar_today_outlined),
                            ),
                            items: List.generate(
                              provider.totalDays,
                              (i) => DropdownMenuItem(
                                value: i + 1,
                                child: Text('Day ${i + 1}'),
                              ),
                            ),
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() => selectedDay = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: ctx,
                                initialTime: selectedTime,
                              );
                              if (picked != null) {
                                setModalState(() => selectedTime = picked);
                              }
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: '시간',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.access_time),
                              ),
                              child: Text(
                                '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: placeController,
                      decoration: const InputDecoration(
                        labelText: '장소명 또는 호텔명 (예: 타오위안 공항, 시먼딩 호텔)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: mapUrlController,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: '구글 지도 공유 링크 (선택 · 정확한 위치 바로 연동)',
                        hintText: 'https://maps.app.goo.gl/...',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.link),
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: memoController,
                      decoration: const InputDecoration(
                        labelText: '메모 (예약 시간, 이동 방법 등)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.notes_outlined),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: () {
                          final place = placeController.text.trim();
                          if (place.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('장소명을 입력해 주세요.')),
                            );
                            return;
                          }
                          if (existing == null) {
                            provider.addSchedule(
                              ScheduleItem(
                                id: 'sch_${DateTime.now().millisecondsSinceEpoch}',
                                day: selectedDay,
                                hour: selectedTime.hour,
                                minute: selectedTime.minute,
                                placeName: place,
                                memo: memoController.text.trim(),
                                mapUrl: mapUrlController.text.trim(),
                              ),
                            );
                          } else {
                            provider.updateSchedule(
                              existing.copyWith(
                                day: selectedDay,
                                hour: selectedTime.hour,
                                minute: selectedTime.minute,
                                placeName: place,
                                memo: memoController.text.trim(),
                                mapUrl: mapUrlController.text.trim(),
                              ),
                            );
                          }
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.check),
                        label: Text(existing == null ? '일정 저장' : '수정 완료'),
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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<TripProvider>();
    final nextSchedule = provider.nextUpcomingSchedule;
    final daySchedules = provider.schedulesForDay(provider.selectedDay);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showScheduleEditor(context),
        icon: const Icon(Icons.add),
        label: const Text('일정 추가'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          // 1. Next Schedule Hero Card (Real Date + Time based)
          _NextScheduleHeroCard(
            item: nextSchedule,
            dayLabel: nextSchedule != null
                ? 'Day ${nextSchedule.day} · ${provider.formatDayShort(nextSchedule.day)}'
                : '',
            onOpenMaps: nextSchedule != null
                ? () => _openGoogleMaps(context, nextSchedule)
                : null,
          ),
          const SizedBox(height: 14),

          // 1.5 Trip Start Date Selector Bar
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_month_outlined,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  '여행 시작일: ${provider.formatStartDateFull()}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: provider.tripStartDate,
                      firstDate: DateTime(2024),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      provider.setTripStartDate(picked);
                    }
                  },
                  child: const Text(
                    '날짜 변경',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Day Selector Chips (with auto Date + Weekday)
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: provider.totalDays + (provider.totalDays > 1 ? 2 : 1),
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == provider.totalDays) {
                  return ActionChip(
                    avatar: Icon(Icons.add, size: 18, color: colorScheme.primary),
                    label: const Text('일차 추가'),
                    onPressed: () => provider.addDay(),
                  );
                }
                if (index == provider.totalDays + 1) {
                  return ActionChip(
                    avatar: const Icon(
                      Icons.remove_circle_outline,
                      size: 18,
                      color: Colors.redAccent,
                    ),
                    label: const Text(
                      '일차 삭제',
                      style: TextStyle(color: Colors.redAccent),
                    ),
                    onPressed: () {
                      showDialog<void>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('일차 삭제'),
                          content: Text(
                            'Day ${provider.totalDays} (${provider.formatDayShort(provider.totalDays)})와 해당 날짜의 일정을 삭제하시겠습니까?',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx),
                              child: const Text('취소'),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.red,
                              ),
                              onPressed: () {
                                provider.removeLastDay();
                                Navigator.pop(ctx);
                              },
                              child: const Text('삭제'),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                }
                final dayNum = index + 1;
                final isSelected = provider.selectedDay == dayNum;
                return ChoiceChip(
                  label: Text(
                    'Day $dayNum · ${provider.formatDayShort(dayNum)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected ? Colors.white : colorScheme.onSurface,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: colorScheme.primary,
                  showCheckmark: false,
                  onSelected: (_) => provider.selectDay(dayNum),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // 2.5 Day Full Route Button (when 2+ schedules exist on selected day)
          if (daySchedules.length >= 2) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: () =>
                    _openDayRouteOnGoogleMaps(context, daySchedules),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.alt_route_rounded, size: 20),
                label: Text(
                  'Day ${provider.selectedDay} 전체 이동 루트 보기 (${daySchedules.length}곳 연결)',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // 3. Timeline List
          if (daySchedules.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.event_note_outlined,
                    size: 48,
                    color: colorScheme.primary.withValues(alpha: 0.4),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Day ${provider.selectedDay} 일정이 비어 있어요',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '아래 "일정 추가" 버튼을 눌러 여행 계획을 채워보세요.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            )
          else
            ...List.generate(daySchedules.length, (index) {
              final item = daySchedules[index];
              final isLast = index == daySchedules.length - 1;
              return _TimelineScheduleCard(
                item: item,
                isLast: isLast,
                onOpenMaps: () => _openGoogleMaps(context, item),
                onEdit: () => _showScheduleEditor(context, existing: item),
                onDelete: () => provider.deleteSchedule(item.id),
              );
            }),
        ],
      ),
    );
  }
}

class _NextScheduleHeroCard extends StatelessWidget {
  final ScheduleItem? item;
  final String dayLabel;
  final VoidCallback? onOpenMaps;

  const _NextScheduleHeroCard({
    required this.item,
    required this.dayLabel,
    required this.onOpenMaps,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3949AB), Color(0xFF5C6BC0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF3949AB).withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: item == null
          ? const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '다음 예정 스케줄',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  '등록된 일정이 없습니다',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            )
          : Column(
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
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.bolt,
                            size: 14,
                            color: Colors.amberAccent,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '바로 다음 · $dayLabel',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      item!.formattedTime,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  item!.placeName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                if (item!.memo.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    item!.memo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.88),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: onOpenMaps,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF3949AB),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text(
                      '구글 지도 열기',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _TimelineScheduleCard extends StatelessWidget {
  final ScheduleItem item;
  final bool isLast;
  final VoidCallback onOpenMaps;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TimelineScheduleCard({
    required this.item,
    required this.isLast,
    required this.onOpenMaps,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline indicator column
          SizedBox(
            width: 56,
            child: Column(
              children: [
                const SizedBox(height: 6),
                Text(
                  item.formattedTime,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: colorScheme.primary,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colorScheme.primaryContainer,
                      width: 3,
                    ),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: colorScheme.primary.withValues(alpha: 0.2),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Content card
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.45),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.placeName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        icon: Icon(
                          Icons.more_vert,
                          size: 20,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        onSelected: (val) {
                          if (val == 'edit') onEdit();
                          if (val == 'delete') onDelete();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('수정')),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              '삭제',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (item.memo.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        item.memo,
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton.icon(
                      onPressed: onOpenMaps,
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        side: BorderSide(
                          color: colorScheme.primary.withValues(alpha: 0.35),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.location_on_outlined, size: 16),
                      label: const Text(
                        '구글 지도 열기',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
