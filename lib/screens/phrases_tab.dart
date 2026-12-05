import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/default_trip_data.dart';
import '../models/trip_models.dart';
import '../providers/trip_provider.dart';
import '../services/speech_service.dart';

class PhrasesTab extends StatefulWidget {
  const PhrasesTab({super.key});

  @override
  State<PhrasesTab> createState() => _PhrasesTabState();
}

class _PhrasesTabState extends State<PhrasesTab> {
  String _selectedCategory = '전체';
  String? _speakingId;

  Future<void> _speak(PhraseItem item, String defaultLang) async {
    final lang = item.speechLangOverride ?? defaultLang;
    setState(() => _speakingId = item.id);
    final ok = await SpeechService.speak(item.localText, lang: lang);

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && _speakingId == item.id) {
        setState(() => _speakingId = null);
      }
    });

    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('기기에서 해당 언어의 음성 데이터를 찾을 수 없습니다. (설정 > TTS 확인)'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final country = context.watch<TripProvider>().selectedCountry;
    final colorScheme = Theme.of(context).colorScheme;
    final allPhrases = DefaultTripData.phrasesForCountry(country.code);
    final filtered = _selectedCategory == '전체'
        ? allPhrases
        : allPhrases.where((p) => p.category == _selectedCategory).toList();

    return Column(
      children: [
        // Language Banner
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 2),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Text(country.flag, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${country.name} 필수 회화 (${country.languageLabel} · ${allPhrases.length}문장)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.primary,
                  ),
                ),
              ),
              Icon(
                Icons.record_voice_over_outlined,
                size: 18,
                color: colorScheme.primary,
              ),
            ],
          ),
        ),

        // Category Filter Chips
        SizedBox(
          height: 52,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            scrollDirection: Axis.horizontal,
            itemCount: DefaultTripData.phraseCategories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final cat = DefaultTripData.phraseCategories[index];
              final isSelected = _selectedCategory == cat;
              return ChoiceChip(
                label: Text(
                  cat,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? Colors.white : colorScheme.onSurface,
                  ),
                ),
                selected: isSelected,
                selectedColor: colorScheme.primary,
                showCheckmark: false,
                onSelected: (_) => setState(() => _selectedCategory = cat),
              );
            },
          ),
        ),

        // Phrase Cards List
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = filtered[index];
              final isSpeaking = _speakingId == item.id;

              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isSpeaking
                        ? colorScheme.primary
                        : colorScheme.outlineVariant.withValues(alpha: 0.45),
                    width: isSpeaking ? 1.5 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            item.category,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item.korean,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.localText,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.primary,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '[ ${item.pronunciation} ]',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () => _speak(item, country.speechLang),
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                          ),
                          icon: Icon(
                            isSpeaking
                                ? Icons.volume_up
                                : Icons.volume_up_outlined,
                            size: 18,
                          ),
                          label: Text(
                            isSpeaking ? '재생 중' : '음성 듣기',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
