import 'package:flutter/material.dart';
import 'package:prayer_reminder/models/sunnah_catalog.dart';

class SunnahSelectorSection extends StatelessWidget {
  final Set<String> selectedIds;
  final int taubatIntervalDays;
  final ValueChanged<String> onToggleItem;
  final ValueChanged<int> onTaubatIntervalChanged;

  const SunnahSelectorSection({
    super.key,
    required this.selectedIds,
    required this.taubatIntervalDays,
    required this.onToggleItem,
    required this.onTaubatIntervalChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isEn ? 'Sunnah Worship (Multi-select)' : 'Ibadah Sunnah (Pilih Sendiri)',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kSunnahCatalog.map((item) {
            final selected = selectedIds.contains(item.id);
            return FilterChip(
              label: Text(item.label(isEn: isEn)),
              selected: selected,
              onSelected: (_) => onToggleItem(item.id),
            );
          }).toList(),
        ),
        if (selectedIds.contains('sholat_taubat')) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  isEn
                      ? 'Taubah Prayer interval (days)'
                      : 'Interval Sholat Taubat (hari)',
                ),
              ),
              DropdownButton<int>(
                value: taubatIntervalDays,
                items: const [1, 3, 7, 14, 30]
                    .map(
                      (d) => DropdownMenuItem(
                        value: d,
                        child: Text(isEn ? '$d d' : '$d hari'),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) onTaubatIntervalChanged(v);
                },
              ),
            ],
          ),
        ],
      ],
    );
  }
}