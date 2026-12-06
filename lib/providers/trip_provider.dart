import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../data/default_trip_data.dart';
import '../models/trip_models.dart';

class TripProvider extends ChangeNotifier {
  static const String _firestoreDocUrl =
      'https://firestore.googleapis.com/v1/projects/taiwan-travle/databases/(default)/documents/trips/shared_trip';

  static const String _keyCountryCode = 'utm_country_code_v2';
  static const String _keySchedules = 'utm_schedules_v2';
  static const String _keyPacking = 'utm_packing_v2';
  static const String _keyRatesMap = 'utm_rates_map_v2';
  static const String _keyRateUpdatedMap = 'utm_rate_updated_map_v2';
  static const String _keyManualMap = 'utm_manual_map_v2';
  static const String _keyTotalDays = 'utm_total_days_v2';
  static const String _keyInitialCashMap = 'utm_initial_cash_map_v2';
  static const String _keyCashExpenses = 'utm_cash_expenses_v2';
  static const String _keyUpdatedAtMs = 'utm_server_update_time_v3';
  static const String _keyTripStartDate = 'utm_trip_start_date_v3';
  static const String _keySavedTrips = 'utm_saved_trips_v3';

  TravelCountry _selectedCountry = DefaultTripData.countries.first;
  List<ScheduleItem> _schedules = [];
  List<PackingItem> _packingItems = [];
  int _totalDays = 3;
  int _selectedDay = 1;
  DateTime _tripStartDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  List<SavedTripRecord> _savedTrips = [];

  // Per-currency rate storage (currencyCode -> KRW per 1 local unit)
  final Map<String, double> _ratesByCurrency = {};
  final Map<String, String> _rateUpdatedByCurrency = {};
  final Map<String, bool> _isManualByCurrency = {};

  // Per-currency cash wallet storage
  final Map<String, double> _initialCashByCurrency = {};
  List<CashExpense> _cashExpenses = [];

  bool _isLoadingRate = false;
  String? _rateError;
  bool _isInitialized = false;

  // Cloud Sync state (uses Firestore server updateTime to avoid device clock skew)
  String _lastServerUpdateTime = '';
  bool _isSyncing = false;
  bool _isCloudConnected = false;
  Timer? _syncTimer;

  TravelCountry get selectedCountry => _selectedCountry;
  List<ScheduleItem> get schedules => _schedules;
  List<PackingItem> get packingItems => _packingItems;
  int get totalDays => _totalDays;
  int get selectedDay => _selectedDay;
  DateTime get tripStartDate => _tripStartDate;
  List<SavedTripRecord> get savedTrips => _savedTrips;
  bool get isLoadingRate => _isLoadingRate;
  String? get rateError => _rateError;
  bool get isInitialized => _isInitialized;
  bool get isSyncing => _isSyncing;
  bool get isCloudConnected => _isCloudConnected;

  double get currentLocalToKrwRate =>
      _ratesByCurrency[_selectedCountry.currencyCode] ??
      _selectedCountry.defaultKrwPer1Unit;

  String get currentRateUpdatedAt =>
      _rateUpdatedByCurrency[_selectedCountry.currencyCode] ?? '기본 환율';

  bool get isCurrentRateManual =>
      _isManualByCurrency[_selectedCountry.currencyCode] ?? false;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();

    // Load selected country
    final savedCode = prefs.getString(_keyCountryCode) ?? 'JP';
    _selectedCountry = DefaultTripData.countryByCode(savedCode);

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

    // Load saved exchange rates map
    final ratesStr = prefs.getString(_keyRatesMap);
    if (ratesStr != null) {
      try {
        final Map<String, dynamic> decoded =
            jsonDecode(ratesStr) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is num) _ratesByCurrency[k] = v.toDouble();
        });
      } catch (_) {}
    }

    final updatedStr = prefs.getString(_keyRateUpdatedMap);
    if (updatedStr != null) {
      try {
        final Map<String, dynamic> decoded =
            jsonDecode(updatedStr) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is String) _rateUpdatedByCurrency[k] = v;
        });
      } catch (_) {}
    }

    final manualStr = prefs.getString(_keyManualMap);
    if (manualStr != null) {
      try {
        final Map<String, dynamic> decoded =
            jsonDecode(manualStr) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is bool) _isManualByCurrency[k] = v;
        });
      } catch (_) {}
    }

    // Load saved cash wallet data
    final initialCashStr = prefs.getString(_keyInitialCashMap);
    if (initialCashStr != null) {
      try {
        final Map<String, dynamic> decoded =
            jsonDecode(initialCashStr) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          if (v is num) _initialCashByCurrency[k] = v.toDouble();
        });
      } catch (_) {}
    }

    final expensesStr = prefs.getString(_keyCashExpenses);
    if (expensesStr != null) {
      try {
        final List<dynamic> decoded = jsonDecode(expensesStr) as List<dynamic>;
        _cashExpenses = decoded
            .map((e) => CashExpense.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _cashExpenses = [];
      }
    }

    _lastServerUpdateTime = prefs.getString(_keyUpdatedAtMs) ?? '';

    final startStr = prefs.getString(_keyTripStartDate);
    if (startStr != null) {
      final parsed = DateTime.tryParse(startStr);
      if (parsed != null) {
        _tripStartDate = DateTime(parsed.year, parsed.month, parsed.day);
      }
    }

    final savedTripsStr = prefs.getString(_keySavedTrips);
    if (savedTripsStr != null) {
      try {
        final List<dynamic> decoded = jsonDecode(savedTripsStr) as List<dynamic>;
        _savedTrips = decoded
            .map((e) => SavedTripRecord.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {
        _savedTrips = [];
      }
    }

    _isInitialized = true;
    notifyListeners();

    if (!isCurrentRateManual) {
      fetchLiveExchangeRate();
    }

    // Pull latest shared trip data from Firestore & start 4-second auto-sync
    await syncFromCloud();
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(
      const Duration(seconds: 4),
      (_) => syncFromCloud(silent: true),
    );
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  // ==================== Firestore Cloud Sync (Android <-> iPhone) ====================

  Future<void> syncFromCloud({bool silent = false, bool force = false}) async {
    if (_isSyncing) return;
    _isSyncing = true;
    if (!silent) notifyListeners();

    try {
      final res = await http
          .get(Uri.parse(_firestoreDocUrl))
          .timeout(const Duration(seconds: 6));

      if (res.statusCode == 200) {
        _isCloudConnected = true;
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final serverUpdateTime = body['updateTime'] as String? ?? '';
        final fields = body['fields'] as Map<String, dynamic>?;
        if (fields != null &&
            (force ||
                (serverUpdateTime.isNotEmpty &&
                    serverUpdateTime != _lastServerUpdateTime))) {
          final payloadStr =
              (fields['payload'] as Map<String, dynamic>?)?['stringValue']
                  as String?;
          if (payloadStr != null && payloadStr.isNotEmpty) {
            await _applyRemotePayload(payloadStr, serverUpdateTime);
          }
        }
      } else if (res.statusCode == 404) {
        _isCloudConnected = true;
        await _pushToCloud();
      }
    } catch (_) {
      // Offline: keep using local data seamlessly
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> forceUploadToCloud() async {
    await _pushToCloud();
  }

  Future<void> _applyRemotePayload(
    String payloadStr,
    String serverUpdateTime,
  ) async {
    try {
      final data = jsonDecode(payloadStr) as Map<String, dynamic>;
      final schList = data['schedules'] as List<dynamic>?;
      if (schList != null) {
        _schedules = schList
            .map((e) => ScheduleItem.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      final days = data['totalDays'] as int?;
      if (days != null && days >= 1) {
        _totalDays = days;
        if (_selectedDay > _totalDays) _selectedDay = _totalDays;
      }
      final cashMap = data['initialCash'] as Map<String, dynamic>?;
      if (cashMap != null) {
        _initialCashByCurrency.clear();
        cashMap.forEach((k, v) {
          if (v is num) _initialCashByCurrency[k] = v.toDouble();
        });
      }
      final expList = data['cashExpenses'] as List<dynamic>?;
      if (expList != null) {
        _cashExpenses = expList
            .map((e) => CashExpense.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      final remoteStartStr = data['tripStartDate'] as String?;
      if (remoteStartStr != null) {
        final parsed = DateTime.tryParse(remoteStartStr);
        if (parsed != null) {
          _tripStartDate = DateTime(parsed.year, parsed.month, parsed.day);
        }
      }
      final savedList = data['savedTrips'] as List<dynamic>?;
      if (savedList != null) {
        _savedTrips = savedList
            .map((e) => SavedTripRecord.fromJson(e as Map<String, dynamic>))
            .toList();
      }

      _lastServerUpdateTime = serverUpdateTime;
      await _saveAllLocalOnly();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _pushToCloud() async {
    final payload = jsonEncode({
      'schedules': _schedules.map((e) => e.toJson()).toList(),
      'totalDays': _totalDays,
      'tripStartDate': _tripStartDate.toIso8601String(),
      'initialCash': _initialCashByCurrency,
      'cashExpenses': _cashExpenses.map((e) => e.toJson()).toList(),
      'savedTrips': _savedTrips.map((e) => e.toJson()).toList(),
    });

    try {
      final res = await http
          .patch(
            Uri.parse(_firestoreDocUrl),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'fields': {
                'payload': {'stringValue': payload},
              },
            }),
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        _lastServerUpdateTime = body['updateTime'] as String? ?? '';
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_keyUpdatedAtMs, _lastServerUpdateTime);
        _isCloudConnected = true;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> _saveAllLocalOnly() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keySchedules,
      jsonEncode(_schedules.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(
      _keyPacking,
      jsonEncode(_packingItems.map((e) => e.toJson()).toList()),
    );
    await prefs.setInt(_keyTotalDays, _totalDays);
    await prefs.setString(
      _keyInitialCashMap,
      jsonEncode(_initialCashByCurrency),
    );
    await prefs.setString(
      _keyCashExpenses,
      jsonEncode(_cashExpenses.map((e) => e.toJson()).toList()),
    );
    await prefs.setString(_keyUpdatedAtMs, _lastServerUpdateTime);
    await prefs.setString(_keyTripStartDate, _tripStartDate.toIso8601String());
    await prefs.setString(
      _keySavedTrips,
      jsonEncode(_savedTrips.map((e) => e.toJson()).toList()),
    );
  }

  // ==================== Country Selection ====================

  Future<void> selectCountry(String countryCode) async {
    final next = DefaultTripData.countryByCode(countryCode);
    if (next.code == _selectedCountry.code) return;
    _selectedCountry = next;
    _rateError = null;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCountryCode, _selectedCountry.code);

    if (!isCurrentRateManual) {
      await fetchLiveExchangeRate();
    }
  }

  // ==================== Schedule & Date Logic ====================

  static const List<String> _weekdaysKo = ['월', '화', '수', '목', '금', '토', '일'];

  DateTime dateForDay(int day) {
    return _tripStartDate.add(Duration(days: day - 1));
  }

  String weekdayKo(DateTime dt) => _weekdaysKo[dt.weekday - 1];

  String formatDayShort(int day) {
    final dt = dateForDay(day);
    return '${dt.month}/${dt.day}(${weekdayKo(dt)})';
  }

  String formatStartDateFull() {
    final dt = _tripStartDate;
    return '${dt.year}.${dt.month.toString().padLeft(2, '0')}.${dt.day.toString().padLeft(2, '0')} (${weekdayKo(dt)})';
  }

  Future<void> setTripStartDate(DateTime date) async {
    _tripStartDate = DateTime(date.year, date.month, date.day);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyTripStartDate, _tripStartDate.toIso8601String());
    await _pushToCloud();
  }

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
    await _pushToCloud();
  }

  Future<void> removeLastDay() async {
    if (_totalDays <= 1) return;
    final removedDay = _totalDays;
    _schedules.removeWhere((s) => s.day == removedDay);
    _totalDays -= 1;
    if (_selectedDay > _totalDays) {
      _selectedDay = _totalDays;
    }
    notifyListeners();
    await _saveAllLocalOnly();
    await _pushToCloud();
  }

  List<ScheduleItem> schedulesForDay(int day) {
    final items = _schedules.where((s) => s.day == day).toList();
    items.sort((a, b) => a.totalMinutes.compareTo(b.totalMinutes));
    return items;
  }

  /// Actual real-date & real-time (minute precision) based next upcoming schedule
  ScheduleItem? get nextUpcomingSchedule {
    if (_schedules.isEmpty) return null;
    final now = DateTime.now();
    final nowMinute = DateTime(now.year, now.month, now.day, now.hour, now.minute);

    final sorted = List<ScheduleItem>.from(_schedules);
    sorted.sort((a, b) {
      final dtA = _scheduleDateTime(a);
      final dtB = _scheduleDateTime(b);
      return dtA.compareTo(dtB);
    });

    for (final item in sorted) {
      if (!_scheduleDateTime(item).isBefore(nowMinute)) {
        return item;
      }
    }
    return sorted.last;
  }

  DateTime _scheduleDateTime(ScheduleItem item) {
    final d = dateForDay(item.day);
    return DateTime(d.year, d.month, d.day, item.hour, item.minute);
  }

  // ==================== Trip Archive (Save / Load Past Trips) ====================

  Future<void> saveCurrentTripToArchive(String title) async {
    final cleanTitle = title.trim().isEmpty
        ? '${_tripStartDate.year}.${_tripStartDate.month}.${_tripStartDate.day} 여행'
        : title.trim();
    final record = SavedTripRecord(
      id: 'trip_${DateTime.now().millisecondsSinceEpoch}',
      title: cleanTitle,
      savedAtIso: DateTime.now().toIso8601String(),
      startDateIso: _tripStartDate.toIso8601String(),
      totalDays: _totalDays,
      schedules: List<ScheduleItem>.from(_schedules),
      initialCash: Map<String, double>.from(_initialCashByCurrency),
      cashExpenses: List<CashExpense>.from(_cashExpenses),
    );
    _savedTrips.insert(0, record);
    notifyListeners();
    await _saveAllLocalOnly();
    await _pushToCloud();
  }

  Future<void> loadSavedTrip(String id) async {
    final idx = _savedTrips.indexWhere((t) => t.id == id);
    if (idx == -1) return;
    final record = _savedTrips[idx];
    final parsed = DateTime.tryParse(record.startDateIso);
    if (parsed != null) {
      _tripStartDate = DateTime(parsed.year, parsed.month, parsed.day);
    }
    _totalDays = record.totalDays < 1 ? 3 : record.totalDays;
    _selectedDay = 1;
    _schedules = List<ScheduleItem>.from(record.schedules);
    _initialCashByCurrency
      ..clear()
      ..addAll(record.initialCash);
    _cashExpenses = List<CashExpense>.from(record.cashExpenses);
    notifyListeners();
    await _saveAllLocalOnly();
    await _pushToCloud();
  }

  Future<void> deleteSavedTrip(String id) async {
    _savedTrips.removeWhere((t) => t.id == id);
    notifyListeners();
    await _saveAllLocalOnly();
    await _pushToCloud();
  }

  Future<void> startNewTrip() async {
    final now = DateTime.now();
    _tripStartDate = DateTime(now.year, now.month, now.day);
    _totalDays = 3;
    _selectedDay = 1;
    _schedules = [];
    _initialCashByCurrency.clear();
    _cashExpenses = [];
    notifyListeners();
    await _saveAllLocalOnly();
    await _pushToCloud();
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
    await _pushToCloud();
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

  Future<void> updatePackingItem(PackingItem updated) async {
    final idx = _packingItems.indexWhere((i) => i.id == updated.id);
    if (idx != -1) {
      _packingItems[idx] = updated;
      notifyListeners();
      await _savePacking();
    }
  }

  Future<void> deletePackingItem(String id) async {
    _packingItems.removeWhere((i) => i.id == id);
    notifyListeners();
    await _savePacking();
  }

  Future<void> resetAllPackingChecks() async {
    _packingItems = _packingItems
        .map((item) => item.copyWith(isChecked: false))
        .toList();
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
    final currency = _selectedCountry.currencyCode;
    _isLoadingRate = true;
    _rateError = null;
    notifyListeners();

    try {
      final uri = Uri.parse('https://open.er-api.com/v6/latest/$currency');
      final response = await http.get(uri).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final rates = data['rates'] as Map<String, dynamic>?;
        final krwRate = rates?['KRW'];
        if (krwRate != null) {
          _ratesByCurrency[currency] = (krwRate as num).toDouble();
          _isManualByCurrency[currency] = false;
          final now = DateTime.now();
          _rateUpdatedByCurrency[currency] =
              '${now.month}/${now.day} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} 실시간';
          await _saveExchangeRates();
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

  Future<void> setManualExchangeRate(double krwPerRateUnit) async {
    if (krwPerRateUnit <= 0) return;
    final currency = _selectedCountry.currencyCode;
    _ratesByCurrency[currency] = krwPerRateUnit / _selectedCountry.rateUnit;
    _isManualByCurrency[currency] = true;
    _rateError = null;
    final now = DateTime.now();
    _rateUpdatedByCurrency[currency] =
        '${now.month}/${now.day} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')} 수동 설정';
    notifyListeners();
    await _saveExchangeRates();
  }

  Future<void> _saveExchangeRates() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyRatesMap, jsonEncode(_ratesByCurrency));
    await prefs.setString(_keyRateUpdatedMap, jsonEncode(_rateUpdatedByCurrency));
    await prefs.setString(_keyManualMap, jsonEncode(_isManualByCurrency));
  }

  // ==================== Cash Wallet Logic (Per Currency) ====================

  double get currentInitialCash =>
      _initialCashByCurrency[_selectedCountry.currencyCode] ?? 0.0;

  List<CashExpense> get currentCurrencyExpenses {
    final currency = _selectedCountry.currencyCode;
    final list =
        _cashExpenses.where((e) => e.currencyCode == currency).toList();
    list.sort((a, b) => b.createdAtIso.compareTo(a.createdAtIso));
    return list;
  }

  double get currentTotalSpent =>
      currentCurrencyExpenses.fold(0.0, (sum, e) => sum + e.amount);

  double get currentRemainingCash => currentInitialCash - currentTotalSpent;

  Future<void> setInitialCash(double amount) async {
    if (amount < 0) return;
    _initialCashByCurrency[_selectedCountry.currencyCode] = amount;
    notifyListeners();
    await _saveCashWallet();
  }

  Future<void> addInitialCash(double additionalAmount) async {
    if (additionalAmount <= 0) return;
    final currency = _selectedCountry.currencyCode;
    _initialCashByCurrency[currency] =
        (_initialCashByCurrency[currency] ?? 0.0) + additionalAmount;
    notifyListeners();
    await _saveCashWallet();
  }

  Future<void> addCashExpense({
    required double amount,
    required String category,
    required String memo,
  }) async {
    if (amount <= 0) return;
    final item = CashExpense(
      id: 'exp_${DateTime.now().millisecondsSinceEpoch}',
      currencyCode: _selectedCountry.currencyCode,
      amount: amount,
      category: category,
      memo: memo,
      createdAtIso: DateTime.now().toIso8601String(),
    );
    _cashExpenses.insert(0, item);
    notifyListeners();
    await _saveCashWallet();
  }

  Future<void> deleteCashExpense(String id) async {
    _cashExpenses.removeWhere((e) => e.id == id);
    notifyListeners();
    await _saveCashWallet();
  }

  Future<void> resetCurrentCashWallet() async {
    final currency = _selectedCountry.currencyCode;
    _initialCashByCurrency[currency] = 0.0;
    _cashExpenses.removeWhere((e) => e.currencyCode == currency);
    notifyListeners();
    await _saveCashWallet();
  }

  Future<void> _saveCashWallet() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyInitialCashMap,
      jsonEncode(_initialCashByCurrency),
    );
    await prefs.setString(
      _keyCashExpenses,
      jsonEncode(_cashExpenses.map((e) => e.toJson()).toList()),
    );
    await _pushToCloud();
  }
}
