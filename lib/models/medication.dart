class Medication {
  final int? id;
  final String name;
  final String form; // Tablet, Kapsul, Sirup, Tetes, Puyer / Sachet
  final double dose;
  final String unit;
  final int stock;
  final String instruction;
  final String timeStr; // format "HH:mm"
  final String startDate; // format "yyyy-MM-dd"
  final int totalDoses;

  Medication({
    this.id,
    required this.name,
    required this.form,
    required this.dose,
    required this.unit,
    required this.stock,
    required this.instruction,
    required this.timeStr,
    required this.startDate,
    required this.totalDoses,
  });

  bool get isLiquid => form == 'Sirup' || form == 'Tetes';

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'form': form,
        'dose': dose,
        'unit': unit,
        'stock': stock,
        'instruction': instruction,
        'time_str': timeStr,
        'start_date': startDate,
        'total_doses': totalDoses,
      };

  factory Medication.fromMap(Map<String, dynamic> map) => Medication(
        id: map['id'] as int?,
        name: map['name'] as String,
        form: map['form'] as String,
        dose: (map['dose'] as num).toDouble(),
        unit: map['unit'] as String,
        stock: map['stock'] as int,
        instruction: map['instruction'] as String,
        timeStr: map['time_str'] as String,
        startDate: map['start_date'] as String,
        totalDoses: map['total_doses'] as int,
      );
}

class DoseSchedule {
  final int? id;
  final int medicationId;
  final String dateStr; // "yyyy-MM-dd"
  final String timeStr; // "HH:mm"
  final String status; // PENDING, TAKEN, SKIPPED
  final String? takenAt; // "HH:mm"
  final Medication? medication;

  DoseSchedule({
    this.id,
    required this.medicationId,
    required this.dateStr,
    required this.timeStr,
    required this.status,
    this.takenAt,
    this.medication,
  });

  factory DoseSchedule.fromJoinedMap(Map<String, dynamic> map) {
    return DoseSchedule(
      id: map['schedule_id'] as int?,
      medicationId: map['medication_id'] as int,
      dateStr: map['date_str'] as String,
      timeStr: map['schedule_time'] as String,
      status: map['status'] as String,
      takenAt: map['taken_at'] as String?,
      medication: Medication(
        id: map['medication_id'] as int,
        name: map['name'] as String,
        form: map['form'] as String,
        dose: (map['dose'] as num).toDouble(),
        unit: map['unit'] as String,
        stock: map['stock'] as int,
        instruction: map['instruction'] as String,
        timeStr: map['med_time'] as String,
        startDate: map['start_date'] as String,
        totalDoses: map['total_doses'] as int,
      ),
    );
  }
}
