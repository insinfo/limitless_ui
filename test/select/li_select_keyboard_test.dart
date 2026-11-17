// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/select/li_select_keyboard_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;
import 'dart:js_util' as js_util;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_select_keyboard_test.template.dart' as ng;

@Component(
  selector: 'li-select-keyboard-test-host',
  template: '''
    <li-select
        #select
        [dataSource]="options"
        labelKey="label"
        valueKey="id"
        disabledKey="disabled"
        [readonly]="readonly"
        [searchable]="searchable"
        (userValueChange)="userChanges.add(\$event)"
        [(ngModel)]="selected">
    </li-select>
  ''',
  directives: [coreDirectives, formDirectives, LiSelectComponent],
)
class SelectKeyboardHostComponent {
  @ViewChild('select')
  LiSelectComponent? select;

  bool readonly = false;
  bool searchable = false;
  String? selected;
  final List<dynamic> userChanges = <dynamic>[];

  final List<Map<String, dynamic>> options = <Map<String, dynamic>>[
    <String, dynamic>{'id': 'a', 'label': 'Ácido', 'disabled': false},
    <String, dynamic>{'id': 'b', 'label': 'Bairro', 'disabled': false},
    <String, dynamic>{'id': 'c', 'label': 'Bloqueado', 'disabled': true},
    <String, dynamic>{'id': 'd', 'label': 'Bota', 'disabled': false},
    <String, dynamic>{'id': 'e', 'label': 'Casa', 'disabled': false},
  ];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<SelectKeyboardHostComponent>(
    ng.SelectKeyboardHostComponentNgFactory,
  );

  html.ButtonElement trigger(NgTestFixture fixture) =>
      fixture.rootElement.querySelector('[data-label="li_select_toggle"]')
          as html.ButtonElement;

  Future<void> press(
    NgTestFixture fixture,
    String key, {
    bool altKey = false,
  }) =>
      fixture.update(
          (_) => trigger(fixture).dispatchEvent(_keydown(key, altKey: altKey)));

  group('closed panel', () {
    test('ArrowDown and ArrowUp change the value without opening', () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await press(fixture, 'ArrowDown');
      expect(host.selected, 'a');

      await press(fixture, 'ArrowDown');
      expect(host.selected, 'b');

      await press(fixture, 'ArrowUp');
      expect(host.selected, 'a');

      expect(host.select!.dropdownOpen, isFalse);
      expect(host.userChanges, <dynamic>['a', 'b', 'a']);
      expect(trigger(fixture).querySelector('.dropdown-value')!.text, 'Ácido');
    });

    test('skips disabled options and stops at the ends', () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await fixture.update((h) => h.selected = 'b');
      await fixture.update();

      await press(fixture, 'ArrowDown');
      expect(host.selected, 'd');

      await press(fixture, 'ArrowDown');
      await press(fixture, 'ArrowDown');
      expect(host.selected, 'e');

      await press(fixture, 'Home');
      await press(fixture, 'ArrowUp');
      expect(host.selected, 'a');

      // Only real changes are reported; the presses at the ends are silent.
      expect(host.userChanges, <dynamic>['d', 'e', 'a']);
    });

    test('Home and End select the first and last enabled option', () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await press(fixture, 'End');
      expect(host.selected, 'e');

      await press(fixture, 'Home');
      expect(host.selected, 'a');
    });

    test('typing selects by the start of the label, ignoring accents',
        () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await press(fixture, 'a');
      expect(host.selected, 'a');

      // "ac" matches nothing, so the value stays.
      await press(fixture, 'c');
      expect(host.selected, 'a');
    });

    test('repeating a letter cycles through the options starting with it',
        () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await press(fixture, 'b');
      expect(host.selected, 'b');

      // "Bloqueado" is disabled and skipped.
      await press(fixture, 'b');
      expect(host.selected, 'd');

      await press(fixture, 'b');
      expect(host.selected, 'b');
    });

    test('a longer prefix keeps refining the match', () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await press(fixture, 'b');
      await press(fixture, 'o');
      expect(host.selected, 'd');
    });

    test('Enter opens the panel and keeps it open', () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await press(fixture, 'Enter');
      expect(host.select!.dropdownOpen, isTrue);
      expect(host.selected, isNull);

      await fixture.update((_) => host.select!.closeDropdown());
    });

    test('Alt+ArrowDown opens the panel without changing the value', () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await press(fixture, 'ArrowDown', altKey: true);
      expect(host.select!.dropdownOpen, isTrue);
      expect(host.selected, isNull);

      await fixture.update((_) => host.select!.closeDropdown());
    });

    test('readonly ignores every key', () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await fixture.update((h) => h.readonly = true);
      await press(fixture, 'ArrowDown');
      await press(fixture, 'End');
      await press(fixture, 'b');

      expect(host.selected, isNull);
      expect(host.userChanges, isEmpty);
    });
  });

  group('open panel', () {
    test('arrows move the highlight and Enter selects it', () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await fixture.update((_) => host.select!.openDropdown());
      await press(fixture, 'ArrowDown');
      await press(fixture, 'ArrowDown');
      await press(fixture, 'ArrowDown');

      expect(host.select!.currentIndex, 3);
      expect(host.selected, isNull);

      await press(fixture, 'Enter');
      expect(host.selected, 'd');
      expect(host.select!.dropdownOpen, isFalse);
    });

    test('End and typing move the highlight when not searchable', () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await fixture.update((_) => host.select!.openDropdown());
      await press(fixture, 'End');
      expect(host.select!.currentIndex, 4);

      await press(fixture, 'b');
      expect(host.select!.currentIndex, 1);
      expect(host.selected, isNull);

      await fixture.update((_) => host.select!.closeDropdown());
    });

    test('Tab closes the panel without selecting', () async {
      final fixture = await testBed.create();
      final host = fixture.assertOnlyInstance;

      await fixture.update((_) => host.select!.openDropdown());
      await press(fixture, 'ArrowDown');
      await press(fixture, 'Tab');

      expect(host.select!.dropdownOpen, isFalse);
      expect(host.selected, isNull);
    });
  });
}

html.KeyboardEvent _keydown(String key, {bool altKey = false}) =>
    js_util.callConstructor(
      js_util.getProperty(html.window, 'KeyboardEvent'),
      <Object>[
        'keydown',
        js_util.jsify(<String, Object>{
          'key': key,
          'altKey': altKey,
          'bubbles': true,
          'cancelable': true,
        }),
      ],
    ) as html.KeyboardEvent;
