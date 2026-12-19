// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:city_delivery_services/data/services/api_client.dart';
import 'package:city_delivery_services/data/services/api_service.dart';
import 'package:city_delivery_services/providers/rider_session_provider.dart';
import 'package:city_delivery_services/screens/rider/rider_login_screen.dart';

void main() {
  testWidgets('City Delivery app starts', (WidgetTester tester) async {
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => RiderSessionProvider(ApiService(ApiClient())),
      child: const MaterialApp(home: RiderLoginScreen()),
    ));
    expect(find.text('Rider login'), findsOneWidget);
  });
}
