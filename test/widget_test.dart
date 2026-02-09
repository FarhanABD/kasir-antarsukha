import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kasir_antarsukha/main.dart';

void main() {
  testWidgets('App loads test', (WidgetTester tester) async {
    await tester.pumpWidget(MyApp(isLoggedIn: false));

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
