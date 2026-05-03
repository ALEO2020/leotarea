import 'package:flutter_test/flutter_test.dart';
import 'package:leo/main.dart';

void main() {
  testWidgets('Detector de movimiento se inicia correctamente', (WidgetTester tester) async {
    await tester.pumpWidget(const DetectorApp());

    expect(find.text('Detector de Movimiento'), findsOneWidget);
    expect(find.text('Sin movimiento'), findsOneWidget);
  });
}