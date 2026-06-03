class WeatherData {
  final double temp;
  final int humidity;
  final String main;
  final String description;
  final String icon;
  final String locationName;
  final double windSpeed;

  WeatherData({
    required this.temp,
    required this.humidity,
    required this.main,
    required this.description,
    required this.icon,
    required this.locationName,
    required this.windSpeed,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json) {
    final mainData = json['main'] as Map<String, dynamic>? ?? {};
    final windData = json['wind'] as Map<String, dynamic>? ?? {};
    final weatherList = json['weather'] as List<dynamic>? ?? const [];
    final weather = weatherList.isNotEmpty
        ? weatherList.first as Map<String, dynamic>
        : const <String, dynamic>{};

    return WeatherData(
      temp: ((mainData['temp'] as num?)?.toDouble() ?? 273.15) - 273.15,
      humidity: (mainData['humidity'] as num?)?.toInt() ?? 0,
      main: weather['main'] as String? ?? 'Weather',
      description: weather['description'] as String? ?? 'Weather update',
      icon: weather['icon'] as String? ?? '',
      locationName: json['name'] as String? ?? 'Current Location',
      windSpeed: (windData['speed'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
