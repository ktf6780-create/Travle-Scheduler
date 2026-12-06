import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/trip_provider.dart';
import 'exchange_tab.dart';
import 'packing_tab.dart';
import 'phrases_tab.dart';
import 'schedule_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  static const List<Widget> _tabs = [
    ScheduleTab(),
    PackingTab(),
    ExchangeTab(),
    PhrasesTab(),
  ];

  static const List<String> _titles = [
    '대만 여행 일정',
    '여행 준비물',
    '실시간 환율 · 현금 지갑',
    '대만 필수 회화',
  ];

  void _showTripArchiveSheet(BuildContext context, TripProvider provider) {
    final titleController = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Consumer<TripProvider>(
          builder: (ctx, p, _) {
            final colorScheme = Theme.of(ctx).colorScheme;
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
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
                        const Text(
                          '📁 여행 기록 보관함',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                    Text(
                      '현재 여행(일정·날짜·현금 지출)을 저장해 두면 다음 여행 후에도 언제든 다시 꺼내볼 수 있습니다.',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: titleController,
                            decoration: const InputDecoration(
                              isDense: true,
                              labelText: '여행 제목 (예: 2026 대만 여행)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: () async {
                            await p.saveCurrentTripToArchive(
                              titleController.text,
                            );
                            titleController.clear();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('현재 여행이 보관함에 저장되었습니다.'),
                                ),
                              );
                            }
                          },
                          child: const Text('저장'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          showDialog<void>(
                            context: ctx,
                            builder: (dCtx) => AlertDialog(
                              title: const Text('새 여행 시작하기'),
                              content: const Text(
                                '현재 일정과 현금 내역을 비우고 새 여행을 시작할까요?\n(먼저 위에서 현재 여행을 저장해 두시면 안전합니다.)',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(dCtx),
                                  child: const Text('취소'),
                                ),
                                FilledButton(
                                  onPressed: () async {
                                    await p.startNewTrip();
                                    if (dCtx.mounted) Navigator.pop(dCtx);
                                    if (ctx.mounted) Navigator.pop(ctx);
                                  },
                                  child: const Text('새 여행 시작'),
                                ),
                              ],
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_circle_outline, size: 18),
                        label: const Text('새 여행 시작하기 (일정·지출 초기화)'),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '저장된 이전 여행 (${p.savedTrips.length}개)',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (p.savedTrips.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            '아직 저장된 여행 기록이 없습니다.',
                            style: TextStyle(
                              fontSize: 13,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    else
                      ...p.savedTrips.map((trip) {
                        final dt = DateTime.tryParse(trip.startDateIso);
                        final dateStr = dt != null
                            ? '${dt.year}.${dt.month}.${dt.day} 시작 · ${trip.totalDays}일 · 일정 ${trip.schedules.length}개'
                            : '${trip.totalDays}일 · 일정 ${trip.schedules.length}개';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: colorScheme.outlineVariant
                                  .withValues(alpha: 0.5),
                            ),
                          ),
                          child: ListTile(
                            title: Text(
                              trip.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              dateStr,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () async {
                                    await p.loadSavedTrip(trip.id);
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            '\'${trip.title}\' 기록을 불러왔습니다.',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  child: const Text('불러오기'),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 19,
                                  ),
                                  onPressed: () => p.deleteSavedTrip(trip.id),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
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
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '🇹🇼 대만 · TWD',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _titles[_currentIndex],
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              tooltip: '여행 기록 보관함 (저장/불러오기)',
              icon: Icon(
                Icons.folder_special_outlined,
                size: 22,
                color: colorScheme.primary,
              ),
              onPressed: () => _showTripArchiveSheet(context, provider),
            ),
            PopupMenuButton<String>(
              tooltip: '실시간 클라우드 동기화',
              icon: provider.isSyncing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      provider.isCloudConnected
                          ? Icons.cloud_done_outlined
                          : Icons.cloud_sync_outlined,
                      size: 22,
                      color: provider.isCloudConnected
                          ? Colors.green.shade700
                          : colorScheme.onSurfaceVariant,
                    ),
              onSelected: (val) async {
                if (val == 'pull') {
                  await provider.syncFromCloud(force: true);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('클라우드 최신 내용을 불러왔습니다.')),
                    );
                  }
                } else if (val == 'push') {
                  await provider.forceUploadToCloud();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('내 화면 내용을 클라우드에 저장했습니다.')),
                    );
                  }
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'pull',
                  child: Text('☁️ 최신 내용 불러오기'),
                ),
                PopupMenuItem(
                  value: 'push',
                  child: Text('⬆️ 내 내용으로 동기화하기'),
                ),
              ],
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
            height: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
      ),
      body: SafeArea(
        child: provider.isInitialized
            ? IndexedStack(
                index: _currentIndex,
                children: _tabs,
              )
            : const Center(child: CircularProgressIndicator()),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        backgroundColor: Colors.white,
        elevation: 3,
        indicatorColor: colorScheme.primaryContainer,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: '일정',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist_outlined),
            selectedIcon: Icon(Icons.checklist),
            label: '준비물',
          ),
          NavigationDestination(
            icon: Icon(Icons.currency_exchange_outlined),
            selectedIcon: Icon(Icons.currency_exchange),
            label: '환율·현금',
          ),
          NavigationDestination(
            icon: Icon(Icons.translate_outlined),
            selectedIcon: Icon(Icons.translate),
            label: '회화',
          ),
        ],
      ),
    );
  }
}
