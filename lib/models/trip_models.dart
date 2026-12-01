class ScheduleItem {
  final String id;
  final int day; // 1 = Day 1, 2 = Day 2, ...
  final int hour;
  final int minute;
  final String placeName;
  final String memo;

  const ScheduleItem({
    required this.id,
    required this.day,
    required this.hour,
    required this.minute,
    required this.placeName,
    required this.memo,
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
  }) {
    return ScheduleItem(
      id: id ?? this.id,
      day: day ?? this.day,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      placeName: placeName ?? this.placeName,
      memo: memo ?? this.memo,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'day': day,
        'hour': hour,
        'minute': minute,
        'placeName': placeName,
        'memo': memo,
      };

  factory ScheduleItem.fromJson(Map<String, dynamic> json) {
    return ScheduleItem(
      id: json['id'] as String? ?? '',
      day: json['day'] as int? ?? 1,
      hour: json['hour'] as int? ?? 9,
      minute: json['minute'] as int? ?? 0,
      placeName: json['placeName'] as String? ?? '',
      memo: json['memo'] as String? ?? '',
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
  final String japanese;
  final String pronunciation;

  const PhraseItem({
    required this.id,
    required this.category,
    required this.korean,
    required this.japanese,
    required this.pronunciation,
  });
}
