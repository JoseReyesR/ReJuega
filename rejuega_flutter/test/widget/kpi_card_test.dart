// (nuevo) Pruebas de widget para KpiCard.
// (nuevo) Valida que muestre valor, etiqueta e ícono correctamente.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/view/screens/reports/widgets/report_widgets.dart';

void main() {
  testWidgets('KpiCard muestra el valor, etiqueta e ícono', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: KpiCard(
            valor: '128.4',
            etiqueta: 'Kg CO2 evitados',
            color: Colors.green,
            icon: Icons.eco,
          ),
        ),
      ),
    );

    expect(find.text('128.4'), findsOneWidget);
    expect(find.text('Kg CO2 evitados'), findsOneWidget);
    expect(find.byIcon(Icons.eco), findsOneWidget);
  });

  testWidgets('KpiCard acepta valores vacíos sin crashear', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: KpiCard(
            valor: '0',
            etiqueta: '',
            color: Colors.blue,
            icon: Icons.info,
          ),
        ),
      ),
    );

    expect(find.text('0'), findsOneWidget);
    expect(find.byIcon(Icons.info), findsOneWidget);
  });

  testWidgets('KpiCard cambia de ícono según el parámetro', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: KpiCard(
            valor: '5',
            etiqueta: 'Usuarios',
            color: Colors.orange,
            icon: Icons.people,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.people), findsOneWidget);
    expect(find.byIcon(Icons.eco), findsNothing);
  });
}