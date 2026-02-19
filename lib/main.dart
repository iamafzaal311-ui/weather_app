import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:math' as math;
import 'dart:ui';
import 'package:intl/intl.dart';
import 'dart:async';

void main() => runApp(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black,
        textTheme: TextTheme(bodyMedium: TextStyle(fontFamily: 'Roboto')),
      ),
      home: ProWeatherApp(),
    ));

class ProWeatherApp extends StatefulWidget {
  @override
  _ProWeatherAppState createState() => _ProWeatherAppState();
}

class _ProWeatherAppState extends State<ProWeatherApp> with TickerProviderStateMixin {
  final String apiKey = "d195d27cc76446adad7e6cff92aa2d21";

  final Map<String, LatLng> pkCities = {
    "Sahiwal": LatLng(30.6682, 73.1114),
    "Okara": LatLng(30.8100, 73.4500),
    "Depalpur": LatLng(30.6700, 73.6500),
    "Lahore": LatLng(31.5204, 74.3587),
    "Islamabad": LatLng(33.6844, 73.0479),
    "Karachi": LatLng(24.8607, 67.0011),
    "Murree": LatLng(33.9070, 73.3943),
    "Multan": LatLng(30.1575, 71.4505),
    "Peshawar": LatLng(34.0151, 71.5249),
    "Quetta": LatLng(30.1798, 66.9750),
    "Gwadar": LatLng(25.1216, 62.3254),
  };

  String selectedCity = "Sahiwal";
  Map<String, dynamic>? weatherData;
  List<dynamic>? forecastData;
  int aqi = 0;
  bool isLoading = true;
  bool isNight = true;
  String currentTime = "";
  late Timer _timer;
  final MapController _mapController = MapController();

  @override
  void initState() {
    super.initState();
    fetchData(pkCities[selectedCity]!);
    _timer = Timer.periodic(Duration(seconds: 1), (Timer t) => _updateTime());
    _updateTime();
  }

  void _updateTime() {
    setState(() {
      currentTime = DateFormat('hh:mm a').format(DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> fetchData(LatLng coords) async {
    setState(() => isLoading = true);
    try {
      final weatherUrl = "https://api.openweathermap.org/data/2.5/weather?lat=${coords.latitude}&lon=${coords.longitude}&units=metric&appid=$apiKey";
      final aqiUrl = "https://api.openweathermap.org/data/2.5/air_pollution?lat=${coords.latitude}&lon=${coords.longitude}&appid=$apiKey";
      final forecastUrl = "https://api.openweathermap.org/data/2.5/forecast?lat=${coords.latitude}&lon=${coords.longitude}&units=metric&appid=$apiKey";

      final responses = await Future.wait([
        http.get(Uri.parse(weatherUrl)),
        http.get(Uri.parse(aqiUrl)),
        http.get(Uri.parse(forecastUrl)),
      ]);

      if (responses[0].statusCode == 200) {
        var currentData = json.decode(responses[0].body);
        
        int sunrise = currentData['sys']['sunrise'];
        int sunset = currentData['sys']['sunset'];
        int now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
        bool nightStatus = (now < sunrise || now > sunset);

        setState(() {
          weatherData = currentData;
          aqi = json.decode(responses[1].body)['list'][0]['main']['aqi'];
          forecastData = json.decode(responses[2].body)['list'].where((i) => i['dt_txt'].contains("12:00:00")).toList();
          isNight = nightStatus;
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. FULL SCREEN MAP
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: pkCities[selectedCity]!, 
              initialZoom: 12.0,
              // Keep map strictly strictly bounded or free
            ),
            children: [
              TileLayer(
                urlTemplate: isNight 
                    ? "https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png"
                    : "https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png",
              ),
              TileLayer(
                urlTemplate: "https://tile.openweathermap.org/map/precipitation_new/{z}/{x}/{y}.png?appid=$apiKey",
                
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: pkCities[selectedCity]!,
                    width: 80,
                    height: 80,
                    child: Icon(Icons.location_on, color: Colors.cyanAccent, size: 40),
                  ),
                ],
              ),
            ],
          ),

          // 2. HEADER (Time & Dropdown)
          Positioned(
            top: 50, left: 20, right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _glassBox(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedCity,
                      dropdownColor: Color(0xFF1A1A1A),
                      barrierDismissible: true,
                      icon: Icon(Icons.keyboard_arrow_down, color: Colors.cyanAccent),
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      items: pkCities.keys.map((name) => DropdownMenuItem(value: name, child: Text(name))).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => selectedCity = val);
                          _mapController.move(pkCities[val]!, 12.0);
                          fetchData(pkCities[val]!);
                        }
                      },
                    ),
                  ),
                ),
                _glassBox(
                  child: Text(currentTime, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),

          // 3. DRAGGABLE BOTTOM SHEET (The Pro Feature)
          isLoading 
            ? Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
            : DraggableScrollableSheet(
                initialChildSize: 0.55,
                minChildSize: 0.40,
                maxChildSize: 0.85,
                builder: (context, scrollController) {
                  return Container(
                    decoration: BoxDecoration(
                      color: isNight ? Colors.black.withOpacity(0.85) : Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                      boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 20, spreadRadius: 5)],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                        child: SingleChildScrollView(
                          controller: scrollController,
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: _buildWeatherContent(),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
        ],
      ),
    );
  }

  Widget _glassBox({required Widget child}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          color: Colors.black.withOpacity(0.3),
          child: child,
        ),
      ),
    );
  }

  Widget _buildWeatherContent() {
    final main = weatherData!['main'];
    final wind = weatherData!['wind'];
    final weather = weatherData!['weather'][0];
    final sys = weatherData!['sys'];
    
    // Pro Calculations
    double speedKmh = (wind['speed'] * 3.6);
    double windDeg = (wind['deg'] ?? 0).toDouble();
    String sunrise = DateFormat('hh:mm a').format(DateTime.fromMillisecondsSinceEpoch(sys['sunrise'] * 1000));
    String sunset = DateFormat('hh:mm a').format(DateTime.fromMillisecondsSinceEpoch(sys['sunset'] * 1000));

    Color textColor = isNight ? Colors.white : Colors.black87;
    Color accentColor = isNight ? Colors.cyanAccent : Colors.blueAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Handle Bar
        Center(child: Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(10)))),
        SizedBox(height: 20),

        // Main Temperature
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("${main['temp'].round()}°", style: TextStyle(fontSize: 80, height: 1, fontWeight: FontWeight.w200, color: textColor)),
                Text("Feels like ${main['feels_like'].round()}°", style: TextStyle(color: Colors.grey, fontSize: 16)),
              ],
            ),
            Image.network("https://openweathermap.org/img/wn/${weather['icon']}@4x.png", width: 120, height: 120),
          ],
        ),
        Text(weather['description'].toString().toUpperCase(), style: TextStyle(color: accentColor, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
        
        SizedBox(height: 30),

        // Grid Dashboard
        GridView.count(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          childAspectRatio: 2.5,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          children: [
            _gridItem(Icons.water_drop, "Humidity", "${main['humidity']}%", Colors.blue, textColor),
            _gridItem(Icons.compress, "Pressure", "${main['pressure']} hPa", Colors.orange, textColor),
            _gridItem(Icons.remove_red_eye, "Visibility", "${(weatherData!['visibility']/1000).toStringAsFixed(1)} km", Colors.green, textColor),
            _gridItem(Icons.wb_sunny, "UV Index", "Moderate", Colors.amber, textColor), // Static placeholder
          ],
        ),

        SizedBox(height: 20),
        
        // Advanced Wind Module
        Container(
          padding: EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: accentColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accentColor.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  Icon(Icons.air, color: accentColor, size: 30),
                  SizedBox(height: 5),
                  Text("${speedKmh.round()} km/h", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
                  Text("Wind Speed", style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
              Container(height: 40, width: 1, color: Colors.grey.withOpacity(0.5)),
              Column(
                children: [
                  Transform.rotate(
                    angle: (windDeg * math.pi / 180),
                    child: Icon(Icons.navigation, color: accentColor, size: 30),
                  ),
                  SizedBox(height: 5),
                  Text(_getDirection(windDeg), style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textColor)),
                  Text("Direction", style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ],
          ),
        ),

        SizedBox(height: 20),

        // Sun Rise/Set Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _sunInfo(Icons.wb_twilight, "Sunrise", sunrise, Colors.orangeAccent),
            _sunInfo(Icons.nights_stay, "Sunset", sunset, Colors.indigoAccent),
          ],
        ),

        SizedBox(height: 30),
        Text("7-Day Forecast", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor)),
        SizedBox(height: 15),

        // Horizontal Forecast List
        Container(
          height: 140,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: forecastData?.length ?? 0,
            itemBuilder: (context, index) {
              var day = forecastData![index];
              var date = DateTime.parse(day['dt_txt']);
              return Container(
                width: 70,
                margin: EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: isNight ? Colors.white10 : Colors.black.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.grey.withOpacity(0.2)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(DateFormat('EEE').format(date), style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                    SizedBox(height: 5),
                    Image.network("https://openweathermap.org/img/wn/${day['weather'][0]['icon']}.png", width: 40),
                    SizedBox(height: 5),
                    Text("${day['main']['temp'].round()}°", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
                    Text(DateFormat('d/M').format(date), style: TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              );
            },
          ),
        ),
        SizedBox(height: 40),
      ],
    );
  }

  Widget _gridItem(IconData icon, String label, String value, Color color, Color textColor) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
              Text(label, style: TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          )
        ],
      ),
    );
  }

  Widget _sunInfo(IconData icon, String label, String time, Color color) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(color: color.withOpacity(0.2), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 20),
        ),
        SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(time, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: isNight ? Colors.white : Colors.black)),
            Text(label, style: TextStyle(color: Colors.grey, fontSize: 12)),
          ],
        )
      ],
    );
  }

  String _getDirection(double deg) {
    if (deg >= 337.5 || deg < 22.5) return "N";
    if (deg >= 22.5 && deg < 67.5) return "NE";
    if (deg >= 67.5 && deg < 112.5) return "E";
    if (deg >= 112.5 && deg < 157.5) return "SE";
    if (deg >= 157.5 && deg < 202.5) return "S";
    if (deg >= 202.5 && deg < 247.5) return "SW";
    if (deg >= 247.5 && deg < 292.5) return "W";
    if (deg >= 292.5 && deg < 337.5) return "NW";
    return "?";
  }
}