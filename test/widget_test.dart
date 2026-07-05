import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_puzzle/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const PhotoPuzzleApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
