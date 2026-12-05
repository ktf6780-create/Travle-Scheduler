class TravelCountry {
  final String code; // JP, TH, VN, EU, US, TW
  final String name; // 일본, 태국, ...
  final String flag; // 🇯🇵
  final String currencyCode; // JPY, THB, VND, EUR, USD, TWD
  final String currencySymbol; // ¥, ฿, ₫, €, $, NT$
  final String currencyName; // 엔, 바트, 동, 유로, 달러, 대만달러
  final int rateUnit; // 100 for JPY, 10000 for VND, 1 for USD/EUR/THB/TWD
  final double defaultKrwPer1Unit; // fallback 1 local unit -> KRW
  final String languageLabel; // 일본어, 태국어, ...
  final String speechLang; // ja-JP, th-TH, vi-VN, fr-FR, en-US, zh-TW
  final List<int> quickAmounts;
  final String defaultInputAmount;

  const TravelCountry({
    required this.code,
    required this.name,
    required this.flag,
    required this.currencyCode,
    required this.currencySymbol,
    required this.currencyName,
    required this.rateUnit,
    required this.defaultKrwPer1Unit,
    required this.languageLabel,
    required this.speechLang,
    required this.quickAmounts,
    required this.defaultInputAmount,
  });
}

class ScheduleItem {
  final String id;
  final int day;
  final int hour;
  final int minute;
  final String placeName;
  final String memo;
  final String mapUrl;

  const ScheduleItem({
    required this.id,
    required this.day,
    required this.hour,
    required this.minute,
    required this.placeName,
    required this.memo,
    this.mapUrl = '',
  });

  String get formattedTime =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  int get totalMinutes => hour * 60 + minute;

  ScheduleItem copyWith({
    String? id,
    int? day,
    int? hour,
    int? minute,
    String? placeName,
    String? memo,
    String? mapUrl,
  }) {
    return ScheduleItem(
      id: id ?? this.id,
      day: day ?? this.day,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      placeName: placeName ?? this.placeName,
      memo: memo ?? this.memo,
      mapUrl: mapUrl ?? this.mapUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'day': day,
        'hour': hour,
        'minute': minute,
        'placeName': placeName,
        'memo': memo,
        'mapUrl': mapUrl,
      };

  factory ScheduleItem.fromJson(Map<String, dynamic> json) {
    return ScheduleItem(
      id: json['id'] as String? ?? '',
      day: json['day'] as int? ?? 1,
      hour: json['hour'] as int? ?? 9,
      minute: json['minute'] as int? ?? 0,
      placeName: json['placeName'] as String? ?? '',
      memo: json['memo'] as String? ?? '',
      mapUrl: json['mapUrl'] as String? ?? '',
    );
  }
}

class PackingItem {
  final String id;
  final String category;
  final String name;
  final bool isChecked;

  const PackingItem({
    required this.id,
    required this.category,
    required this.name,
    this.isChecked = false,
  });

  PackingItem copyWith({
    String? id,
    String? category,
    String? name,
    bool? isChecked,
  }) {
    return PackingItem(
      id: id ?? this.id,
      category: category ?? this.category,
      name: name ?? this.name,
      isChecked: isChecked ?? this.isChecked,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'name': name,
        'isChecked': isChecked,
      };

  factory PackingItem.fromJson(Map<String, dynamic> json) {
    return PackingItem(
      id: json['id'] as String? ?? '',
      category: json['category'] as String? ?? '필수품',
      name: json['name'] as String? ?? '',
      isChecked: json['isChecked'] as bool? ?? false,
    );
  }
}

class PhraseItem {
  final String id;
  final String category;
  final String korean;
  final String localText;
  final String pronunciation;
  final String? speechLangOverride;

  const PhraseItem({
    required this.id,
    required this.category,
    required this.korean,
    required this.localText,
    required this.pronunciation,
    this.speechLangOverride,
  });
}

class CashExpense {
  final String id;
  final String currencyCode;
  final double amount;
  final String category;
  final String memo;
  final String createdAtIso;

  const CashExpense({
    required this.id,
    required this.currencyCode,
    required this.amount,
    required this.category,
    required this.memo,
    required this.createdAtIso,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'currencyCode': currencyCode,
        'amount': amount,
        'category': category,
        'memo': memo,
        'createdAtIso': createdAtIso,
      };

  factory CashExpense.fromJson(Map<String, dynamic> json) {
    return CashExpense(
      id: json['id'] as String? ?? '',
      currencyCode: json['currencyCode'] as String? ?? 'JPY',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      category: json['category'] as String? ?? '식비',
      memo: json['memo'] as String? ?? '',
      createdAtIso:
          json['createdAtIso'] as String? ?? DateTime.now().toIso8601String(),
    );
  }
}
