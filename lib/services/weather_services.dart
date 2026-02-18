import 'package:http/http.dart' as http;
import 'package:weather/models/weather_model.dart';
import 'dart:convert';



class WeatherService {
  final String apiKey = '6f5403c4040448d99f0190206261602';
  final String baseUrl = 'http://api.weatherapi.com/v1/forecast.json';

  Future<WeatherModel> getWeather(String cityName) async {
    final response = await http.get(Uri.parse('$baseUrl?key=$apiKey&q=$cityName&days=1&aqi=no&alerts=no'));

    if (response.statusCode == 200) {
      return WeatherModel.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load weather');
    }
  }

  Future<List<String>> getCitySuggestions(String query) async {
    final response = await http.get(Uri.parse('http://api.weatherapi.com/v1/search.json?key=$apiKey&q=$query'));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => json['name'] as String).toList();
    } else {
      return [];
    }
  }
}