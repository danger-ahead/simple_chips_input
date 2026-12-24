import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:simple_chips_input/simple_chips_input.dart';

void main() {
  final field = find.byType(TextFormField);

  Future<void> pump(WidgetTester tester, SimpleChipsInput input) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: input)));

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(field, text);
    await tester.pump();
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
  }

  String fieldText(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).controller.text;

  group('creating chips', () {
    testWidgets('typing the create character adds a chip', (tester) async {
      final added = <String>[];
      final changed = <String>[];
      await pump(
        tester,
        SimpleChipsInput(
          separatorCharacter: ',',
          onChipAdded: added.add,
          onChanged: changed.add,
        ),
      );

      await type(tester, 'one');
      expect(added, isEmpty);

      await type(tester, 'one ');
      expect(find.text('one'), findsOneWidget);
      expect(fieldText(tester), isEmpty);
      expect(added, ['one']);
      expect(changed, ['one', 'one ']);
    });

    testWidgets('respects a custom create character', (tester) async {
      final added = <String>[];
      await pump(
        tester,
        SimpleChipsInput(
          separatorCharacter: ',',
          createCharacter: ';',
          onChipAdded: added.add,
        ),
      );

      await type(tester, 'one ');
      expect(added, isEmpty);

      await type(tester, 'one two;');
      expect(added, ['one two']);
    });
  });

  group('output', () {
    testWidgets('submitting adds the pending text and joins all chips', (
      tester,
    ) async {
      String? output;
      await pump(
        tester,
        SimpleChipsInput(
          separatorCharacter: '|',
          onSubmitted: (value) => output = value,
        ),
      );

      await type(tester, 'one ');
      await type(tester, 'two');
      await submit(tester);

      expect(output, 'one|two|');
      expect(find.text('two'), findsOneWidget);
      expect(fieldText(tester), isEmpty);
    });

    testWidgets('saving through formKey returns all chips', (tester) async {
      final formKey = GlobalKey<FormState>();
      String? output;
      await pump(
        tester,
        SimpleChipsInput(
          separatorCharacter: ',',
          formKey: formKey,
          onSaved: (value) => output = value,
        ),
      );

      await type(tester, 'one ');
      await type(tester, 'two');
      formKey.currentState!.save();
      await tester.pump();

      expect(output, 'one,two,');
      expect(fieldText(tester), isEmpty);
    });
  });

  group('validation', () {
    SimpleChipsInput validated({
      required bool validateInput,
      void Function(String)? onChipAdded,
      void Function(String)? onSubmitted,
    }) => SimpleChipsInput(
      separatorCharacter: ',',
      validateInput: validateInput,
      validateInputMethod: (value) => value.length < 3 ? 'Too short' : null,
      onChipAdded: onChipAdded,
      onSubmitted: onSubmitted,
    );

    testWidgets('invalid text shows the error and stays in the field', (
      tester,
    ) async {
      final added = <String>[];
      String? output;
      await pump(
        tester,
        validated(
          validateInput: true,
          onChipAdded: added.add,
          onSubmitted: (value) => output = value,
        ),
      );

      await type(tester, 'ab ');
      expect(find.text('Too short'), findsOneWidget);
      expect(fieldText(tester), 'ab');

      await submit(tester);
      expect(output, isEmpty);
      expect(added, isEmpty);

      await type(tester, 'abc ');
      expect(added, ['abc']);
    });

    testWidgets('is skipped when validateInput is false', (tester) async {
      final added = <String>[];
      await pump(
        tester,
        validated(validateInput: false, onChipAdded: added.add),
      );

      await type(tester, 'ab ');
      expect(added, ['ab']);
    });
  });

  group('deleting chips', () {
    testWidgets('delete icon removes that chip', (tester) async {
      final deleted = <(String, int)>[];
      await pump(
        tester,
        SimpleChipsInput(
          separatorCharacter: ',',
          deleteIcon: const Icon(Icons.delete),
          onChipDeleted: (text, index) => deleted.add((text, index)),
        ),
      );
      await type(tester, 'one ');
      await type(tester, 'two ');

      await tester.tap(find.byIcon(Icons.delete).first);
      await tester.pump();

      expect(deleted, [('one', 0)]);
      expect(find.text('one'), findsNothing);
      expect(find.text('two'), findsOneWidget);
    });

    testWidgets(
      'backspace removes the last chip only when the field is empty',
      (tester) async {
        final deleted = <(String, int)>[];
        await pump(
          tester,
          SimpleChipsInput(
            separatorCharacter: ',',
            onChipDeleted: (text, index) => deleted.add((text, index)),
          ),
        );
        await type(tester, 'one ');
        await type(tester, 'two ');

        await type(tester, 'x');
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();
        expect(deleted, isEmpty);

        await type(tester, '');
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();
        expect(deleted, [('two', 1)]);
        expect(find.text('one'), findsOneWidget);
        expect(find.text('two'), findsNothing);
      },
    );

    testWidgets('respects a custom erase key', (tester) async {
      await pump(
        tester,
        const SimpleChipsInput(
          separatorCharacter: ',',
          eraseKeyLabel: 'Delete',
        ),
      );
      await type(tester, 'one ');

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(find.text('one'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pump();
      expect(find.text('one'), findsNothing);
    });

    testWidgets('clearChips removes the chips and the pending text', (
      tester,
    ) async {
      final key = GlobalKey<SimpleChipsInputState>();
      var cleared = 0;
      await pump(
        tester,
        SimpleChipsInput(
          key: key,
          separatorCharacter: ',',
          onChipsCleared: () => cleared++,
        ),
      );
      await type(tester, 'one ');
      await type(tester, 'two');

      key.currentState!.clearChips();
      await tester.pump();

      expect(find.text('one'), findsNothing);
      expect(fieldText(tester), isEmpty);
      expect(cleared, 1);
    });
  });

  group('configuration', () {
    for (final above in [true, false]) {
      testWidgets('placeChipsSectionAbove: $above', (tester) async {
        await pump(
          tester,
          SimpleChipsInput(
            separatorCharacter: ',',
            placeChipsSectionAbove: above,
          ),
        );
        await type(tester, 'one ');

        final chipY = tester.getCenter(find.text('one')).dy;
        final fieldY = tester.getCenter(field).dy;
        expect(chipY < fieldY, above);
      });
    }

    testWidgets('uses the given controller, focus node and field style', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'initial');
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);
      await pump(
        tester,
        SimpleChipsInput(
          separatorCharacter: ',',
          controller: controller,
          focusNode: focusNode,
          autoFocus: true,
          textFormFieldStyle: const TextFormFieldStyle(
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(hintText: 'Phone'),
          ),
        ),
      );
      await tester.pump();

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(fieldText(tester), 'initial');
      expect(focusNode.hasFocus, isTrue);
      expect(textField.keyboardType, TextInputType.phone);
      expect(textField.decoration!.hintText, 'Phone');
    });
  });
}
