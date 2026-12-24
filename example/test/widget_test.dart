import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:simple_chips_input_example/main.dart';

void main() {
  testWidgets('creates a chip only from valid input', (tester) async {
    await tester.pumpWidget(const MyApp());

    await tester.enterText(find.byType(TextFormField), 'abc ');
    await tester.pump();
    expect(find.text('Enter a valid phone number'), findsOneWidget);
    expect(find.byIcon(Icons.delete), findsNothing);

    await tester.enterText(find.byType(TextFormField), '9876543210 ');
    await tester.pump();
    expect(find.text('9876543210'), findsOneWidget);
    expect(find.byIcon(Icons.delete), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete));
    await tester.pump();
    expect(find.text('9876543210'), findsNothing);
  });

  testWidgets('outputs the selected chips', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Select Chips Input'));
    await tester.pump();

    await tester.tap(find.text('lock'));
    await tester.pump();
    expect(find.text('Output: lock;'), findsOneWidget);
  });
}
