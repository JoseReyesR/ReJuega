// (nuevo) Pruebas de widget para BarRow.
// (nuevo) Valida que muestre etiqueta, valor y sufijo.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/view/screens/reports/widgets/report_widgets.dart';

void main() {
  testWidgets('BarRow muestra etiqueta, valor y sufijo', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BarRow(
            label: 'Plástico',
            value: 5.5,
            max: 10.0,
            color: Colors.green,
            suffix: ' kg',
          ),
        ),
      ),
    );

    expect(find.text('Plástico'), findsOneWidget);
    expect(find.text('5.5 kg'), findsOneWidget);
  });

  testWidgets('BarRow sin sufijo muestra solo el valor', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BarRow(
            label: 'Donaciones',
            value: 42,
            max: 100,
            color: Colors.blue,
          ),
        ),
      ),
    );

    expect(find.text('42.0'), findsOneWidget);
  });

  testWidgets('BarRow con valor 0 no crashea', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BarRow(
            label: 'Rechazadas',
            value: 0,
            max: 10,
            color: Colors.red,
          ),
        ),
      ),
    );

    expect(find.text('Rechazadas'), findsOneWidget);
    expect(find.text('0.0'), findsOneWidget);
  });
}