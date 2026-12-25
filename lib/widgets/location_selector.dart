import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:prayer_reminder/services/city_service.dart';
import 'package:prayer_reminder/services/prayer_service.dart';

class LocationSelector extends StatefulWidget {
  final Function(String name, double lat, double lon) onLocationSelected;

  const LocationSelector({super.key, required this.onLocationSelected});

  @override
  State<LocationSelector> createState() => _LocationSelectorState();
}

class _LocationSelectorState extends State<LocationSelector> {
  final TextEditingController _searchController = TextEditingController();
  final CityService _cityService = CityService();
  List<City> _allCities = [];
  List<City> _filteredCities = [];
  String _currentCityName = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await _cityService.loadCities();
    final savedLoc = await PrayerService.getLocation();
    final savedCity = (savedLoc['city_name'] ?? '').toString();

    if (!mounted) return;
    setState(() {
      _allCities = _cityService.searchCities('');
      _filteredCities = _allCities;
      _currentCityName = PrayerService.formatCityDisplayName(savedCity);
      _isLoading = false;
    });
  }

  bool _isSameLocation(String listCityName) {
    if (_currentCityName.isEmpty) return false;
    final a = PrayerService.formatCityDisplayName(listCityName).toLowerCase();
    final b = PrayerService.formatCityDisplayName(_currentCityName).toLowerCase();
    return a == b;
  }

  Future<void> _handleAutoGps() async {
    LocationPermission permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) return;

    Position position = await Geolocator.getCurrentPosition();
    City closest =
        _cityService.findNearestCity(position.latitude, position.longitude);

    widget.onLocationSelected(closest.name, closest.lat, closest.lon);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Column(
        children: [
          const Text(
            'Pilih Kota/Kabupaten',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          // Kotak indikator lokasi lengkap yang sedang dipilih saat ini
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF081C14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD4AF37).withAlpha(140)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.location_on,
                  color: Color(0xFF4FD1C5),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Lokasi saat ini:',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _currentCityName,
                        style: const TextStyle(
                          color: Color(0xFF4FD1C5),
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            onPressed: _handleAutoGps,
            icon: const Icon(Icons.my_location),
            label: const Text('Deteksi Lokasi Terdekat'),
          ),
          const Divider(),
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              hintText: 'Cari kota...',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (val) =>
                setState(() => _filteredCities = _cityService.searchCities(val)),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: _filteredCities.length,
              itemBuilder: (context, i) {
                final city = _filteredCities[i];
                final displayName =
                    PrayerService.formatCityDisplayName(city.name);
                final isSelected = _isSameLocation(city.name);

                return ListTile(
                  title: Text(
                    displayName,
                    style: TextStyle(
                      color: isSelected
                          ? const Color(0xFF4FD1C5)
                          : Colors.white,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check_circle,
                          color: Color(0xFF4FD1C5), size: 20)
                      : null,
                  onTap: () {
                    widget.onLocationSelected(city.name, city.lat, city.lon);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}