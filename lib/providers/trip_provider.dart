import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/default_trip_data.dart';
import '../models/trip_models.dart';

class TripProvider extends ChangeNotifier {
  static const String _keySchedules = 'jtm_schedules_v1';
  static const String _keyPacking = 'jtm_packing_v1';
  static const String _keyExchangeRate = 'jtm_exchange_rate_v1';
  static const String _keyRateUpdatedAt = 'jtm_rate_updated_at_v1';
  static const String _keyIsManualRate = 'jtm_is_manual_rate_v1';
  static const String _keyTotalDays = 'jtm_total_days_v1';

  List<ScheduleItem> _schedules = [];
  List<PackingItem> _packingItems = [];
  int _totalDays = 3;
  int _selectedDay = 1;

  // 1 JPY -> KRW rate (default fallback: ~9.2 KRW per 1 JPY)
  double _jpyToKrwRate = 9.20;
  String _rateUpdatedAt = '기본 환율';
  bool _isManualRate = false;
  bool _isLoadingRate = false;
  String? _rateError;

  bool _isInitialized = false;

  List<ScheduleItem> get schedules => _schedules;
  List<PackingItem> get packingItems => _packingItems;
  int get totalDays => _totalDays;
  int get selectedDay => _selectedDay;
  double get jpyToKrwRate => _jpyToKrwRate;
  String get rateUpdatedAt => _rateUpdatedAt;
  bool get isManualRate => _isManualRate;
  bool get isLoadingRate => _isLoadingRate;
  String? get rateError => _rateError;
  bool get isInitialized => _isInitialized;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    // Load schedules
    final schedulesStr = prefs.getString(_keySchedules);
    if (schedulesStr != null) {
      try {
        final List<dynamic> decoded = jsonDecode(schedulesStr) as List<dynamic>;
        _schedules = decoded
            .map((e) => ScheduleItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _schedules = List.from(DefaultTripData.initialSchedules);
      }
    } else {
      _schedules = List.from(DefaultTripData.initialSchedules);
    }

    // Load total days
    _totalDays = prefs.getInt(_keyTotalDays) ?? 3;
    if (_totalDays < 1) _totalDays = 3;

    // Load packing items
    final packingStr = prefs.getString(_keyPacking);
    if (packingStr != null) {
      try {
        final List<dynamic> decoded = jsonDecode(packingStr) as List<dynamic>;
        _packingItems = decoded
            .map((e) => PackingItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _packingItems = List.from(DefaultTripData.initialPackingItems);
      }
    } else {
      _packingItems = List.from(DefaultTripData.initialPackingItems);
    }

    // Load exchange rate
    _jpyToKrwRate = prefs.getDouble(_keyExchangeRate) ?? 9.20;
    _rateUpdatedAt = prefs.getString(_keyRateUpdatedAt) ?? '기본 환율';
    _isManualRate = prefs.getBool(_keyIsManualRate) ?? false;

    _isInitialized = true;
    notifyListeners();

    // Auto-fetch live exchange rate if not manual
    if (!_isManualRate) {
      fetchLiveExchangeRate();
    }
  }

  // ==================== Schedule Logic ====================

  void selectDay(int day) {
    _selectedDay = day;
    notifyListeners();
  }

  Future<void> addDay() async {
    _totalDays += 1;
    _selectedDay = _totalDays;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyTotalDays, _totalDays);
  }

  List<ScheduleItem> schedulesForDay(int day) {
    final items = _schedules.where((s) => s.day == day).toList();
    items.sort((a, b) => a.totalMinutes.compareTo(b.totalMinutes));
    return items;
  }

  /// Returns the immediate next scheduled item based on current local time.
  /// Checks the selected day first; if none remain today, checks the earliest upcoming item.
  ScheduleItem? get nextUpcomingSchedule {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;

    final todayItems = schedulesForDay(_selectedDay);
    for (final item in todayItems) {
      if (item.totalMinutes >= nowMinutes) {
        return item;
      }
    }

    // If all items on selectedDay have passed, return first item of next day (or first item of selectedDay)
    for (int d = _selectedDay + 1; d <= _totalDays; d++) {
      final nextDayItems = schedulesForDay(d);
      if (nextDayItems.isNotEmpty) {
        return nextDayItems.first;
      }
    }

    if (todayItems.isNotEmpty) {
      return todayItems.first;
    }
    return null;
  }

  Future<void> addSchedule(ScheduleItem item) async {
    _schedules.add(item);
    notifyListeners();
    await _saveSchedules();
  }

  Future<void> updateSchedule(ScheduleItem updated) async {
    final idx = _schedules.indexWhere((s) => s.id == updated.id);
    if (idx != -1) {
      _schedules[idx] = updated;
      notifyListeners();
      await _saveSchedules();
    }
  }

  Future<void> deleteSchedule(String id) async {
    _schedules.removeWhere((s) => s.id == id);
    notifyListeners();
    await _saveSchedules();
  }

  Future<void> _saveSchedules() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_schedules.map((e) => e.toJson()).toList());
    await prefs.setString(_keySchedules, encoded);
  }

  // ==================== Packing Logic ====================

  int get checkedPackingCount =>
      _packingItems.where((item) => item.isChecked).length;

  double get packingProgress => _packingItems.isEmpty
      ? 0.0
      : checkedPackingCount / _packingItems.length;

  Future<void> togglePackingItem(String id) async {
    final idx = _packingItems.indexWhere((i) => i.id == id);
    if (idx != -1) {
      _packingItems[idx] = _packingItems[idx].copyWith(
        isChecked: !_packingItems[idx].isChecked,
      );
      notifyListeners();
      await _savePacking();
    }
  }

  Future<void> addPackingItem(String category, String name) async {
    final newItem = PackingItem(
      id: 'pack_${DateTime.now().millisecondsSinceEpoch}',
      category: category,
      name: name,
    );
    _packingItems.add(newItem);
    notifyListeners();
    await _savePacking();
  }

  Future<void> deletePackingItem(String id) async {
    _packingItems.removeWhere((i) => i.id == id);
    notifyListeners();
    await _savePacking();
  }

  Future<void> _savePacking() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_packingItems.map((e) => e.toJson()).toList());
    await prefs.setString(_keyPacking, encoded);
  }

  // ==================== Exchange Rate Logic ====================

  Future<void> fetchLiveExchangeRate() async {
    _isLoadingRate = true;
    _rateError = null;
    notifyListeners();

    try {
      // Free public exchange rate API (no API key required, CORS enabled)
      final uri = Uri.parse('https://open.er-api.com/v6/latest/JPY');
      final response = await http.get(uri).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final rates = data['rates'] as Map<String, dynamic>?;
        final krwRate = rates?['KRW'];
        if (krwRate != null) {
          _jpyToKrwRate = (krwRate as num).toDouble();
          _isManualRate = false;
          final now = DateTime.now();
          _rateUpdatedAt =
              '${now.month}/${now.day} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} 실시간';
          await _saveExchangeRate();
        } else {
          _rateError = '환율 데이터를 파싱하지 못했습니다.';
        }
      } else {
        _rateError = '환율 서버 응답 오류 (${response.statusCode})';
      }
    } catch (_) {
      _rateError = '오프라인 상태입니다. 마지막 저장 환율을 사용합니다.';
    } finally {
      _isLoadingRate = false;
      notifyListeners();
    }
  }

  Future<void> setManualExchangeRate(double krwPer100Jpy) async {
    if (krwPer100Jpy <= 0) return;
    _jpyToKrwRate = krwPer100Jpy / 100.0;
    _isManualRate = true;
    _rateError = null;
    final now = DateTime.now();
    _rateUpdatedAt =
        '${now.month}/${now.day} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} 수동 설정';
    notifyListeners();
    await _saveExchangeRate();
  }

  Future<void> _saveExchangeRate() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyExchangeRate, _jpyToKrwRate);
    await prefs.setString(_keyRateUpdatedAt, _rateUpdatedAt);
    await prefs.setBool(_keyIsManualRate, _isManualRate);
  }
}
