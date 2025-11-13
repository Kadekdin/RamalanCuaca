import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// -----------------------------
// CONFIG
// -----------------------------
const String apiKey = '3ba212eb0bd4c9bf5e8aeee2d508dc1a';
const String weatherBaseUrl = 'https://api.openweathermap.org/data/2.5/weather';
const String airPollutionUrl = 'https://api.openweathermap.org/data/2.5/air_pollution';

// -----------------------------
// MODELS
// -----------------------------
class Weather {
  final String city;
  final double tempC;
  final String description;
  final String icon;

  Weather({
    required this.city,
    required this.tempC,
    required this.description,
    required this.icon,
  });

  factory Weather.fromJson(Map<String, dynamic> json) {
    return Weather(
      city: json['name'] ?? 'Unknown',
      tempC: (json['main']['temp'] as num).toDouble(),
      description: json['weather'][0]['description'] ?? '',
      icon: json['weather'][0]['icon'] ?? '01d',
    );
  }
}

class AirQuality {
  final int aqi; // 1..5 (OpenWeatherMap)
  AirQuality({required this.aqi});
  factory AirQuality.fromJson(Map<String, dynamic> json) {
    final list = json['list'] as List<dynamic>;
    final main = list.isNotEmpty ? list[0]['main'] : null;
    final aqiVal = main != null ? (main['aqi'] as int) : 0;
    return AirQuality(aqi: aqiVal);
  }

  String get label {
    switch (aqi) {
      case 1:
        return 'Good';
      case 2:
        return 'Fair';
      case 3:
        return 'Moderate';
      case 4:
        return 'Poor';
      case 5:
        return 'Very Poor';
      default:
        return 'Unknown';
    }
  }
}

// -----------------------------
// SERVICES
// -----------------------------
class WeatherService {
  Future<Weather> fetchWeatherByCity(String city) async {
    final uri = Uri.parse('$weatherBaseUrl?q=$city&appid=$apiKey&units=metric');
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return Weather.fromJson(data);
    } else {
      throw Exception('Gagal memuat data cuaca: ${response.statusCode}');
    }
  }

  Future<AirQuality> fetchAirQuality(double lat, double lon) async {
    final uri = Uri.parse('$airPollutionUrl?lat=$lat&lon=$lon&appid=$apiKey');
    final response = await http.get(uri);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return AirQuality.fromJson(data);
    } else {
      throw Exception('Gagal memuat data Air Quality: ${response.statusCode}');
    }
  }
}

// -----------------------------
// UI
// -----------------------------
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ramalan Cuaca',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const MainPage(),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});
  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _index = 1; // default to Weather screen
  final WeatherService _service = WeatherService();

  // For AirQuality list: sample cities with coords
  final List<Map<String, dynamic>> sampleCities = [
    {'name': 'Kemayoran', 'lat': -6.158, 'lon': 106.843},
    {'name': 'Kubu Raya', 'lat': -0.021, 'lon': 109.331},
    {'name': 'Medan', 'lat': 3.595, 'lon': 98.672},
    {'name': 'Muaro Jambi', 'lat': -1.6, 'lon': 103.6},
    {'name': 'Pesawaran', 'lat': -5.545, 'lon': 105.614},
  ];

  @override
  Widget build(BuildContext context) {
    Widget body;
    Widget appBar = AppBar(
      title: Row(
        children: [
          const Icon(Icons.cloud, size: 26),
          const SizedBox(width: 8),
          const Text('Weather App'),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.info_outline),
          onPressed: () => showInfoModal(context),
        ),
      ],
    );

    switch (_index) {
      case 0:
        body = InfoScreen();
        break;
      case 1:
        body = WeatherScreen(service: _service);
        break;
      case 2:
        body = AirQualityScreen(service: _service, cities: sampleCities);
        break;
      default:
        body = WeatherScreen(service: _service);
    }

    return Scaffold(
      appBar: appBar as PreferredSizeWidget?,
      body: body,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.info), label: 'Info'),
          BottomNavigationBarItem(icon: Icon(Icons.cloud), label: 'Weather'),
          BottomNavigationBarItem(icon: Icon(Icons.air), label: 'Air Quality'),
        ],
      ),
    );
  }

  void showInfoModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) {
        return Container(
          padding: const EdgeInsets.all(20),
          height: 380,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('Info BMKG', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              const SizedBox(height: 8),
              const Text('Multi-Hazard Early Warning System', style: TextStyle(color: Colors.black54)),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 3,
                  childAspectRatio: 0.9,
                  children: [
                    featureTile(Icons.thermostat, 'Weather'),
                    featureTile(Icons.beach_access, 'Climate'),
                    featureTile(Icons.public, 'Radar'),
                    featureTile(Icons.satellite, 'Satellite'),
                    // featureTile(Icons.earthquake, 'Earthquake'),
                    featureTile(Icons.book, 'Glossarium'),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget featureTile(IconData icon, String label) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircleAvatar(child: Icon(icon, size: 18), radius: 26, backgroundColor: Colors.blue.shade50),
        const SizedBox(height: 8),
        Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

// -----------------------------
// Info Screen (simple placeholder)
// -----------------------------
class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.blue.shade50,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text('Info Cuaca cuyy...', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              SizedBox(height: 12),
              Text('Aplikasi ini menampilkan informasi cuaca, prakiraan singkat, serta kualitas udara berdasarkan data OpenWeatherMap.'),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------
// WEATHER SCREEN
// -----------------------------
class WeatherScreen extends StatefulWidget {
  final WeatherService service;
  const WeatherScreen({super.key, required this.service});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final TextEditingController _controller = TextEditingController(text: 'Denpasar');
  Weather? _weather;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // load default city
    _fetchWeather(_controller.text);
  }

  Future<void> _fetchWeather(String city) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final w = await widget.service.fetchWeatherByCity(city);
      setState(() => _weather = w);
    } catch (e) {
      setState(() {
        _error = e.toString();
        _weather = null;
      });
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(children: [
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Search city...',
                contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => _fetchWeather(_controller.text.trim()),
            child: const Icon(Icons.search),
          ),
        ]),
        const SizedBox(height: 16),
        if (_loading)
          const CircularProgressIndicator()
        else if (_error != null)
          Text(_error!, style: const TextStyle(color: Colors.red))
        else if (_weather != null)
          WeatherCardWidget(weather: _weather!)
        else
          const Text('Masukkan nama kota untuk melihat cuaca.'),
        const SizedBox(height: 20),
        const Align(
          alignment: Alignment.centerLeft,
          child: Text('Weather Forecasts', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 8),
        // Simple horizontal list of small forecast cards (we only have current weather: create placeholders)
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 5,
            itemBuilder: (context, idx) {
              final temp = _weather != null ? (_weather!.tempC + idx - 2).toStringAsFixed(0) : '--';
              final icon = _weather != null ? _weather!.icon : '01d';
              return Container(
                width: 100,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 4))
                ]),
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(['Now', '02:00', '03:00', '04:00', '05:00'][idx], style: const TextStyle(fontSize: 12)),
                    const SizedBox(height: 6),
                    Image.network('https://openweathermap.org/img/wn/$icon@2x.png', width: 40, height: 40),
                    const SizedBox(height: 6),
                    Text('$temp°C', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class WeatherCardWidget extends StatelessWidget {
  final Weather weather;
  const WeatherCardWidget({super.key, required this.weather});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 10,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(weather.city, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(weather.description.toUpperCase(), style: const TextStyle(color: Colors.black54)),
              ]),
            ),
            Image.network('https://openweathermap.org/img/wn/${weather.icon}@2x.png', width: 80, height: 80),
          ]),
          const SizedBox(height: 12),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(children: [
              const Text('Humidity', style: TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 6),
              // we don't have humidity in Weather model; placeholder
              const Text('95%', style: TextStyle(fontWeight: FontWeight.bold)),
            ]),
            Column(children: [
              const Text('Wind Speed', style: TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 6),
              const Text('0.8 Km/H', style: TextStyle(fontWeight: FontWeight.bold)),
            ]),
            Column(children: [
              const Text('Wind Dir.', style: TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 6),
              const Text('E', style: TextStyle(fontWeight: FontWeight.bold)),
            ]),
          ]),
          const SizedBox(height: 12),
          Text('${weather.tempC.toStringAsFixed(1)} °C', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
        ]),
      ),
    );
  }
}

// -----------------------------
// AIR QUALITY SCREEN
// -----------------------------
class AirQualityScreen extends StatefulWidget {
  final WeatherService service;
  final List<Map<String, dynamic>> cities;
  const AirQualityScreen({super.key, required this.service, required this.cities});

  @override
  State<AirQualityScreen> createState() => _AirQualityScreenState();
}

class _AirQualityScreenState extends State<AirQualityScreen> {
  late Future<List<Map<String, dynamic>>> _futureData;

  @override
  void initState() {
    super.initState();
    _futureData = _loadAllAQ();
  }

  Future<List<Map<String, dynamic>>> _loadAllAQ() async {
    final results = <Map<String, dynamic>>[];
    for (final c in widget.cities) {
      try {
        final aq = await widget.service.fetchAirQuality(c['lat'] as double, c['lon'] as double);
        results.add({'name': c['name'], 'aq': aq});
      } catch (e) {
        results.add({'name': c['name'], 'aq': null, 'error': e.toString()});
      }
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _futureData,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }
        final list = snap.data ?? [];
        return ListView.separated(
          padding: const EdgeInsets.all(12),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, idx) {
            final item = list[idx];
            final name = item['name'] as String;
            final aq = item['aq'] as AirQuality?;
            return Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                title: Text(name),
                subtitle: Text(aq != null ? aq.label : 'Data tidak tersedia'),
                trailing: CircleAvatar(
                  radius: 22,
                  backgroundColor: _colorForAqi(aq?.aqi ?? 0),
                  child: Text(
                    aq != null ? (aq.aqi.toString()) : '-',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Color _colorForAqi(int aqi) {
    switch (aqi) {
      case 1:
        return Colors.green;
      case 2:
        return Colors.lightBlue;
      case 3:
        return Colors.orange;
      case 4:
        return Colors.deepOrange;
      case 5:
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}