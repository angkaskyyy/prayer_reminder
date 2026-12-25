import 'dart:convert';
import 'package:flutter/services.dart';
import 'dart:math';

class City {
  final String id;
  final String name;
  final double lat;
  final double lon;

  City({required this.id, required this.name, required this.lat, required this.lon});

  factory City.fromJson(Map<String, dynamic> json) {
    return City(
      id: json['id'],
      name: json['name']['local'],
      lat: double.parse(json['geo']['lat']),
      lon: double.parse(json['geo']['lon']),
    );
  }
}

class CityService {
  List<City> _cities = [];

  Future<void> loadCities() async {
    final String response = await rootBundle.loadString('assets/data/all-regency.json');
    final List<dynamic> data = json.decode(response);
    _cities = data.map((city) => City.fromJson(city)).toList();
  }

  List<City> searchCities(String query) {
    if (query.isEmpty) return _cities;
    return _cities.where((city) => city.name.toLowerCase().contains(query.toLowerCase())).toList();
  }

  City findNearestCity(double lat, double lon) {
    City nearest = _cities.first;
    double minDistance = double.infinity;

    for (var city in _cities) {
      double distance = _calculateDistance(lat, lon, city.lat, city.lon);
      if (distance < minDistance) {
        minDistance = distance;
        nearest = city;
      }
    }
    return nearest;
  }

  double _calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    var p = 0.017453292519943295;
    var a = 0.5 - cos((lat2 - lat1) * p) / 2 + cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a));
  }
}
