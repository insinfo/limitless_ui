// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/date_picker/li_date_picker_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';
import 'li_date_picker_accessibility_test.template.dart' as ng;

@Component(
  selector: 'dp-a11y-host',
  template: '''
    <button id="before">before</button>
    <li-date-picker
        #picker
        [value]="value"
        [locale]="locale"
        [invalid]="invalid"
        [errorText]="errorText"
        [helperText]="helperText"
        describedBy="external-hint"
        (valueChange)="value = \$event">
    </li-date-picker>
  ''',
  directives: [coreDirectives, LiDatePickerComponent],
)
class DatePickerA11yHostComponent {
  @ViewChild('picker')
  LiDatePickerComponent? picker;

  DateTime? value = DateTime(2026, 4, 15);
  String locale = 'pt_BR';
  bool invalid = false;
  String errorText = '';
  String helperText = '';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<DatePickerA11yHostComponent>(
    ng.DatePickerA11yHostComponentNgFactory,
  );

  html.InputElement field(NgTestFixture<DatePickerA11yHostComponent> f) =>
      f.rootElement.querySelector('[data-label="li_dp_input"]')
          as html.InputElement;

  html.Element panel() =>
      html.document.querySelector('[data-label="li_dp_panel"]')!;

  Future<void> settle(NgTestFixture<DatePickerA11yHostComponent> f) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await f.update((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  Future<void> key(NgTestFixture<DatePickerA11yHostComponent> f,
      html.Element target, String key,
      {bool shift = false}) async {
    await f.update((_) {
      target.dispatchEvent(liKeyEvent(key, shift: shift));
    });
    await settle(f);
  }

  test('links error and helper messages to the field', () async {
    final fixture = await testBed.create(beforeChangeDetection: (host) {
      host.invalid = true;
      host.errorText = 'Data obrigatória';
      host.helperText = 'Formato dd/mm/aaaa';
    });
    await settle(fixture);

    final input = field(fixture);
    final describedBy = input.getAttribute('aria-describedby')!.split(' ');
    expect(describedBy, hasLength(3));
    expect(describedBy.last, 'external-hint');
    final error = fixture.rootElement.querySelector('#${describedBy[0]}');
    final helper = fixture.rootElement.querySelector('#${describedBy[1]}');
    expect(error?.text?.trim(), 'Data obrigatória');
    expect(helper?.text?.trim(), 'Formato dd/mm/aaaa');
    expect(input.getAttribute('aria-invalid'), 'true');
  });

  test('trigger and dialog are named in Portuguese by default', () async {
    final fixture = await testBed.create();
    await settle(fixture);

    final input = field(fixture);
    expect(input.getAttribute('role'), 'combobox');
    expect(input.getAttribute('aria-haspopup'), 'dialog');
    expect(input.getAttribute('aria-expanded'), 'false');
    expect(input.getAttribute('aria-controls'), panel().id);

    await key(fixture, input, 'Enter');
    expect(input.getAttribute('aria-expanded'), 'true');
    expect(panel().getAttribute('role'), 'dialog');
    expect(panel().getAttribute('aria-modal'), 'true');
    expect(panel().getAttribute('aria-label'), 'Escolher data');
    expect(
        panel()
            .querySelector('[data-label="li_dp_prev"]')!
            .getAttribute('aria-label'),
        'Mês anterior');
    expect(
        panel()
            .querySelector('[data-label="li_dp_next"]')!
            .getAttribute('aria-label'),
        'Próximo mês');
    final grid = panel().querySelector('[role="grid"]')!;
    final heading = html.document.getElementById(
        grid.getAttribute('aria-labelledby')!)!;
    expect(heading.text!.trim(), 'abril de 2026');
    expect(heading.getAttribute('aria-live'), 'polite');
    final selected = panel().querySelector('td[aria-selected="true"]')!;
    expect(selected.getAttribute('aria-label'), 'quarta-feira, 15 de abril de 2026');
    expect(panel().querySelector('th')!.getAttribute('abbr'), 'domingo');
  });

  test('uses English texts with locale en', () async {
    final fixture = await testBed.create(beforeChangeDetection: (host) {
      host.locale = 'en';
    });
    await settle(fixture);

    await key(fixture, field(fixture), 'Enter');
    expect(panel().getAttribute('aria-label'), 'Choose date');
    expect(
        panel()
            .querySelector('[data-label="li_dp_prev"]')!
            .getAttribute('aria-label'),
        'Previous month');
    final selected = panel().querySelector('td[aria-selected="true"]')!;
    expect(selected.getAttribute('aria-label'), 'Wednesday, April 15, 2026');
  });

  test('opening by keyboard moves focus to the selected day', () async {
    final fixture = await testBed.create();
    await settle(fixture);

    final input = field(fixture)..focus();
    await key(fixture, input, 'Enter');

    final active = html.document.activeElement!;
    expect(active.getAttribute('data-value'), '2026-04-15');
    expect(active.getAttribute('tabindex'), '0');
    expect(panel().querySelectorAll('td[tabindex="0"]'), hasLength(1));
  });

  test('arrows, Home, End and PageUp/PageDown move the focused day',
      () async {
    final fixture = await testBed.create();
    await settle(fixture);
    await key(fixture, field(fixture), 'Enter');

    String focused() =>
        html.document.activeElement!.getAttribute('data-value')!;

    await key(fixture, html.document.activeElement!, 'ArrowRight');
    expect(focused(), '2026-04-16');
    await key(fixture, html.document.activeElement!, 'ArrowDown');
    expect(focused(), '2026-04-23');
    await key(fixture, html.document.activeElement!, 'ArrowLeft');
    expect(focused(), '2026-04-22');
    await key(fixture, html.document.activeElement!, 'ArrowUp');
    expect(focused(), '2026-04-15');
    await key(fixture, html.document.activeElement!, 'Home');
    expect(focused(), '2026-04-12');
    await key(fixture, html.document.activeElement!, 'End');
    expect(focused(), '2026-04-18');
    await key(fixture, html.document.activeElement!, 'PageDown');
    expect(focused(), '2026-05-18');
    expect(
        panel().querySelector('[data-label="li_dp_heading"]')!.text!.trim(),
        'maio de 2026');
    await key(fixture, html.document.activeElement!, 'PageUp', shift: true);
    expect(focused(), '2025-05-18');
  });

  test('Enter selects the focused day and returns focus to the field',
      () async {
    final fixture = await testBed.create();
    await settle(fixture);
    final input = field(fixture)..focus();
    await key(fixture, input, 'Enter');
    await key(fixture, html.document.activeElement!, 'ArrowRight');
    await key(fixture, html.document.activeElement!, 'Enter');

    expect(fixture.assertOnlyInstance.value, DateTime(2026, 4, 16));
    expect(fixture.assertOnlyInstance.picker!.isOpen, isFalse);
    expect(html.document.activeElement, input);
  });

  test('Escape closes without selecting and returns focus to the field',
      () async {
    final fixture = await testBed.create();
    await settle(fixture);
    final input = field(fixture)..focus();
    await key(fixture, input, 'Enter');
    await key(fixture, html.document.activeElement!, 'ArrowRight');
    await key(fixture, html.document.activeElement!, 'Escape');

    expect(fixture.assertOnlyInstance.value, DateTime(2026, 4, 15));
    expect(fixture.assertOnlyInstance.picker!.isOpen, isFalse);
    expect(html.document.activeElement, input);
    expect(input.getAttribute('aria-expanded'), 'false');
  });

  test('Tab stays inside the open dialog', () async {
    final fixture = await testBed.create();
    await settle(fixture);
    await key(fixture, field(fixture), 'Enter');

    final cancel = panel().querySelector('[data-label="li_dp_cancel"]')
        as html.HtmlElement;
    cancel.focus();
    await key(fixture, cancel, 'Tab');
    expect(html.document.activeElement,
        panel().querySelector('[data-label="li_dp_prev"]'));
    await key(fixture, html.document.activeElement!, 'Tab', shift: true);
    expect(html.document.activeElement, cancel);
  });
}
