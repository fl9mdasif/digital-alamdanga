// Basic smoke test for Digital Alamdanga.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:digital_alamdanga/theme.dart';

void main() {
  testWidgets('theme builds and app renders a MaterialApp', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      home: const Scaffold(body: Center(child: Text('Digital Alamdanga'))),
    ));
    expect(find.text('Digital Alamdanga'), findsOneWidget);
  });
}
