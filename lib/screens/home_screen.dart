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
