import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_chips_input/select_chips_input.dart';

void main() {
  Future<void> pump(WidgetTester tester, SelectChipsInput input) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: input)));

  Future<void> tap(WidgetTester tester, String chip) async {
    await tester.tap(find.text(chip));
    await tester.pump();
  }

  const selectedStyle = TextStyle(color: Colors.black);
  const unselectedStyle = TextStyle(color: Colors.white);

  bool isSelected(WidgetTester tester, String chip) =>
      tester.widget<Text>(find.text(chip)).style == selectedStyle;

  group('selection', () {
    testWidgets('multiple chips toggle and report in selection order', (
      tester,
    ) async {
      final taps = <(String, int)>[];
      await pump(
        tester,
        SelectChipsInput(
          chipsText: const ['a', 'b', 'c'],
          separatorCharacter: ';',
          selectedChipTextStyle: selectedStyle,
          unselectedChipTextStyle: unselectedStyle,
          onTap: (output, index) => taps.add((output, index)),
        ),
      );

      await tap(tester, 'c');
      await tap(tester, 'a');
      expect(isSelected(tester, 'a'), isTrue);
      expect(isSelected(tester, 'b'), isFalse);
      expect(isSelected(tester, 'c'), isTrue);

      await tap(tester, 'c');
      expect(isSelected(tester, 'c'), isFalse);
      expect(taps, [('c;', 2), ('c;a;', 0), ('a;', 2)]);
    });

    testWidgets('onlyOneChipSelectable replaces the selection', (tester) async {
      final taps = <(String, int)>[];
      await pump(
        tester,
        SelectChipsInput(
          chipsText: const ['a', 'b'],
          onlyOneChipSelectable: true,
          preSelectedChips: const [0],
          selectedChipTextStyle: selectedStyle,
          unselectedChipTextStyle: unselectedStyle,
          onTap: (output, index) => taps.add((output, index)),
        ),
      );
      expect(isSelected(tester, 'a'), isTrue);

      await tap(tester, 'b');
      expect(isSelected(tester, 'a'), isFalse);
      expect(isSelected(tester, 'b'), isTrue);
      expect(taps, [('b', 1)]);
    });

    testWidgets('preselected chips are part of the output', (tester) async {
      String? output;
      await pump(
        tester,
        SelectChipsInput(
          chipsText: const ['a', 'b', 'c'],
          separatorCharacter: ',',
          preSelectedChips: const [1, 2],
          onTap: (value, _) => output = value,
        ),
      );

      await tap(tester, 'a');
      expect(output, 'b,c,a,');
    });
  });

  group('icons', () {
    testWidgets('selectedPrefixIcon and selectedSuffixIcon replace the icons', (
      tester,
    ) async {
      await pump(
        tester,
        const SelectChipsInput(
          chipsText: ['a'],
          separatorCharacter: ',',
          prefixIcons: [Icon(Icons.lock)],
          suffixIcons: [Icon(Icons.cloud)],
          selectedPrefixIcon: Icon(Icons.lock_open),
          selectedSuffixIcon: Icon(Icons.sunny),
        ),
      );
      expect(find.byIcon(Icons.lock), findsOneWidget);
      expect(find.byIcon(Icons.cloud), findsOneWidget);
      expect(find.byIcon(Icons.lock_open), findsNothing);
      expect(find.byIcon(Icons.sunny), findsNothing);

      await tap(tester, 'a');
      expect(find.byIcon(Icons.lock), findsNothing);
      expect(find.byIcon(Icons.cloud), findsNothing);
      expect(find.byIcon(Icons.lock_open), findsOneWidget);
      expect(find.byIcon(Icons.sunny), findsOneWidget);
    });

    testWidgets('per-chip selected icons apply only to their own chip', (
      tester,
    ) async {
      await pump(
        tester,
        const SelectChipsInput(
          chipsText: ['a', 'b'],
          separatorCharacter: ',',
          prefixIcons: [Icon(Icons.lock), Icon(Icons.cloud)],
          selectedPrefixIcons: [Icon(Icons.lock_open), null],
        ),
      );

      await tap(tester, 'a');
      expect(find.byIcon(Icons.lock_open), findsOneWidget);
      expect(find.byIcon(Icons.cloud), findsOneWidget);

      await tap(tester, 'b');
      expect(find.byIcon(Icons.lock_open), findsOneWidget);
      expect(find.byIcon(Icons.cloud), findsNothing);
    });

    testWidgets('unselected icons stay when no selected icons are given', (
      tester,
    ) async {
      await pump(
        tester,
        const SelectChipsInput(
          chipsText: ['a'],
          separatorCharacter: ',',
          prefixIcons: [Icon(Icons.lock)],
        ),
      );

      await tap(tester, 'a');
      expect(find.byIcon(Icons.lock), findsOneWidget);
    });

    testWidgets('null entries leave a chip without an icon', (tester) async {
      await pump(
        tester,
        const SelectChipsInput(
          chipsText: ['a', 'b'],
          separatorCharacter: ',',
          prefixIcons: [Icon(Icons.lock), null],
          suffixIcons: [null, Icon(Icons.cloud)],
        ),
      );

      await tap(tester, 'a');
      await tap(tester, 'b');
      expect(find.byType(Icon), findsNWidgets(2));
    });
  });

  group('invalid configuration asserts', () {
    const icon = Icon(Icons.lock);
    const cases = {
      'no chips': SelectChipsInput(chipsText: [], separatorCharacter: ','),
      'missing separator': SelectChipsInput(chipsText: ['a']),
      'separator with onlyOneChipSelectable': SelectChipsInput(
        chipsText: ['a'],
        onlyOneChipSelectable: true,
        separatorCharacter: ',',
      ),
      'many preselected with onlyOneChipSelectable': SelectChipsInput(
        chipsText: ['a', 'b'],
        onlyOneChipSelectable: true,
        preSelectedChips: [0, 1],
      ),
      'icon count mismatch': SelectChipsInput(
        chipsText: ['a', 'b'],
        separatorCharacter: ',',
        prefixIcons: [icon],
      ),
      'both selected icon options': SelectChipsInput(
        chipsText: ['a'],
        separatorCharacter: ',',
        selectedSuffixIcon: icon,
        selectedSuffixIcons: [icon],
      ),
    };

    cases.forEach((name, input) {
      testWidgets(name, (tester) async {
        await pump(tester, input);
        expect(tester.takeException(), isAssertionError);
      });
    });
  });
}
