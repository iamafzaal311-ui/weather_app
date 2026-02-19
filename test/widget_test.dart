import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:weathering/main.dart'; // Ensure this matches your project name

void main() {
  testWidgets('AuraMap UI initial load test', (WidgetTester tester) async {
    // 1. Build our app and trigger a frame.
    await tester.pumpWidget(MaterialApp(home: ProWeatherApp()));

    // 2. Verify that the Map is present.
    // We look for the FlutterMap widget specifically.
    expect(find.byType(FlutterMap), findsOneWidget);

    // 3. Verify that the app starts in a Loading state.
    // Since fetchWeatherData is called in initState, the screen 
    // should initially show a CircularProgressIndicator.
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // 4. Verify the App Title is visible.
    expect(find.text('AuraMap Live'), findsOneWidget);
  });

  testWidgets('Check for weather layer existence', (WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(home:ProWeatherApp()));

    // Verify that there are at least two TileLayers 
    // (One for the Base Map, one for the Weather Overlay)
    expect(find.byType(TileLayer), findsNWidgets(2));
  });
}