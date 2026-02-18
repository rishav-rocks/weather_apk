import 'package:flutter/material.dart';



class WeatherModel {
  final String cityName;
  final double temperature;
  final String description;
  final String icon;
  final int humidity;
  final double windSpeed;
  final double feelsLike;
  final String sunrise;
  final String sunset;

  WeatherModel({
    required this.cityName,
    required this.temperature,
    required this.description,
    required this.icon,
    required this.humidity,
    required this.windSpeed,
    required this.feelsLike,
    required this.sunrise,
    required this.sunset,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    return WeatherModel(
      cityName: json['location']['name'],
      temperature: (json['current']['temp_c'] as num).toDouble(),
      description: json['current']['condition']['text'],
      icon: "https:${json['current']['condition']['icon']}",
      humidity: json['current']['humidity'] as int,
      windSpeed: (json['current']['wind_kph'] as num).toDouble(),
      feelsLike: (json['current']['feelslike_c'] as num).toDouble(),
      sunrise: json['forecast']['forecastday'][0]['astro']['sunrise'],
      sunset: json['forecast']['forecastday'][0]['astro']['sunset'],
    );
  }
}