class MaintenanceItem {
  final int id;
  final String name;
  final String spokenNameEn;
  int lastServiceKm;
  final int intervalKm;
  DateTime lastServiceDate;
  final int intervalDays;

  MaintenanceItem({
    required this.id,
    required this.name,
    required this.spokenNameEn,
    required this.lastServiceKm,
    required this.intervalKm,
    required this.lastServiceDate,
    required this.intervalDays,
  });

  int get nextDueKm => lastServiceKm + intervalKm;
  DateTime get nextDueDate => lastServiceDate.add(Duration(days: intervalDays));

  double calculateProgress(int currentKm) {
    final kmDriven = (currentKm - lastServiceKm).clamp(0, intervalKm * 2);
    final kmRatio = kmDriven / intervalKm;

    final daysPassed = DateTime.now().difference(lastServiceDate).inDays;
    final timeRatio = daysPassed / intervalDays;

    return (kmRatio > timeRatio ? kmRatio : timeRatio).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'spokenNameEn': spokenNameEn,
        'lastServiceKm': lastServiceKm,
        'intervalKm': intervalKm,
        'lastServiceDate': lastServiceDate.toIso8601String(),
        'intervalDays': intervalDays,
      };

  factory MaintenanceItem.fromJson(Map<String, dynamic> json) => MaintenanceItem(
        id: json['id'],
        name: json['name'],
        spokenNameEn: json['spokenNameEn'] ?? 'car part',
        lastServiceKm: json['lastServiceKm'],
        intervalKm: json['intervalKm'],
        lastServiceDate: DateTime.parse(json['lastServiceDate']),
        intervalDays: json['intervalDays'],
      );
}
