enum SunnahCategory { prayer, fasting, dhikr }

class SunnahItem {
  final String id;
  final String labelId;
  final String labelEn;
  final SunnahCategory category;
  final bool requiresRakaat;
  final int defaultIntervalDays;

  const SunnahItem({
    required this.id,
    required this.labelId,
    required this.labelEn,
    required this.category,
    this.requiresRakaat = false,
    this.defaultIntervalDays = 1,
  });

  String label({required bool isEn}) => isEn ? labelEn : labelId;
}

const List<SunnahItem> kSunnahCatalog = [
  SunnahItem(
    id: 'dhuha',
    labelId: 'Sholat Dhuha',
    labelEn: 'Dhuha Prayer',
    category: SunnahCategory.prayer,
    requiresRakaat: true,
  ),
  SunnahItem(
    id: 'tahajud',
    labelId: 'Sholat Tahajud',
    labelEn: 'Tahajud Prayer',
    category: SunnahCategory.prayer,
    requiresRakaat: true,
  ),
  SunnahItem(
    id: 'witir',
    labelId: 'Sholat Witir',
    labelEn: 'Witr Prayer',
    category: SunnahCategory.prayer,
  ),
  SunnahItem(
    id: 'rawatib_qabliyah',
    labelId: 'Rawatib Qabliyah',
    labelEn: 'Rawatib Qabliyah',
    category: SunnahCategory.prayer,
  ),
  SunnahItem(
    id: 'rawatib_badiyah',
    labelId: "Rawatib Ba'diyah",
    labelEn: "Rawatib Ba'diyah",
    category: SunnahCategory.prayer,
  ),
  SunnahItem(
    id: 'sholat_taubat',
    labelId: 'Sholat Taubat',
    labelEn: 'Taubah Prayer',
    category: SunnahCategory.prayer,
    defaultIntervalDays: 7,
  ),
  SunnahItem(
    id: 'dzikir_pagi',
    labelId: 'Dzikir Pagi',
    labelEn: 'Morning Dhikr',
    category: SunnahCategory.dhikr,
  ),
  SunnahItem(
    id: 'dzikir_petang',
    labelId: 'Dzikir Petang',
    labelEn: 'Evening Dhikr',
    category: SunnahCategory.dhikr,
  ),
  SunnahItem(
    id: 'shalawat',
    labelId: 'Shalawat Harian',
    labelEn: 'Daily Salawat',
    category: SunnahCategory.dhikr,
  ),
  SunnahItem(
    id: 'sedekah_harian',
    labelId: 'Sedekah Harian',
    labelEn: 'Daily Charity',
    category: SunnahCategory.dhikr,
  ),
  SunnahItem(
    id: 'puasa_senin_kamis',
    labelId: 'Puasa Senin–Kamis',
    labelEn: 'Monday–Thursday Fasting',
    category: SunnahCategory.fasting,
  ),
  SunnahItem(
    id: 'puasa_ayyamul_bidh',
    labelId: 'Puasa Ayyamul Bidh',
    labelEn: 'Ayyamul Bidh Fasting',
    category: SunnahCategory.fasting,
  ),
  SunnahItem(
    id: 'puasa_daud',
    labelId: 'Puasa Daud',
    labelEn: 'David Fasting',
    category: SunnahCategory.fasting,
  ),
  SunnahItem(
    id: 'puasa_asyura',
    labelId: 'Puasa Asyura',
    labelEn: 'Ashura Fasting',
    category: SunnahCategory.fasting,
  ),
  SunnahItem(
    id: 'puasa_arafah',
    labelId: 'Puasa Arafah',
    labelEn: 'Arafah Fasting',
    category: SunnahCategory.fasting,
  ),
  SunnahItem(
    id: 'puasa_syawal',
    labelId: 'Puasa Syawal',
    labelEn: 'Shawwal Fasting',
    category: SunnahCategory.fasting,
  ),
  SunnahItem(
    id: 'puasa_syaban',
    labelId: "Puasa Sya'ban",
    labelEn: "Sha'ban Fasting",
    category: SunnahCategory.fasting,
  ),
];

final Map<String, SunnahItem> kSunnahById = {
  for (final item in kSunnahCatalog) item.id: item,
};