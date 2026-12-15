// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/date_range_picker/li_date_range_picker_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';
import 'li_date_range_picker_accessibility_test.template.dart' as ng;

@Component(
  selector: 'drp-a11y-host',
  template: '''
    <li-date-range-picker
        #picker
        [inicio]="rangeStart"
        [fim]="rangeEnd"
        [locale]="locale"
        [invalid]="invalid"
        [errorText]="errorText"
        [helperText]="helperText"
        (inicioChange)="rangeStart = \$event"
        (fimChange)="rangeEnd = \$event">
    </li-date-range-picker>
  ''',
  directives: [coreDirectives, LiDateRangePickerComponent],
)
class DateRangeA11yHostComponent {
  @ViewChild('picker')
  LiDateRangePickerComponent? picker;

  DateTime? rangeStart = DateTime(2026, 4, 15);
  DateTime? rangeEnd = DateTime(2026, 4, 20);
  String locale = 'pt_BR';
  bool invalid = false;
  String errorText = '';
  String helperText = '';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<DateRangeA11yHostComponent>(
    ng.DateRangeA11yHostComponentNgFactory,
  );

  html.InputElement field(NgTestFixture<DateRangeA11yHostComponent> f) =>
      f.rootElement.querySelector('[data-label="li_drp_input"]')
          as html.InputElement;

  html.Element panel() =>
      html.document.querySelector('[data-label="li_drp_panel"]')!;

  Future<void> settle(NgTestFixture<DateRangeA11yHostComponent> f) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await f.update((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  Future<void> key(NgTestFixture<DateRangeA11yHostComponent> f,
      html.Element target, String key,
      {bool shift = false}) async {
    await f.update((_) {
      target.dispatchEvent(liKeyEvent(key, shift: shift));
    });
    await settle(f);
  }

  html.Element focused() => html.document.activeElement!;

  test('links error and helper messages to the field', () async {
    final fixture = await testBed.create(beforeChangeDetection: (host) {
      host.invalid = true;
      host.errorText = 'Período obrigatório';
      host.helperText = 'Escolha início e fim';
    });
    await settle(fixture);

    final input = field(fixture);
    final ids = input.getAttribute('aria-describedby')!.split(' ');
    expect(ids, hasLength(2));
    expect(fixture.rootElement.querySelector('#${ids[0]}')!.text!.trim(),
        'Período obrigatório');
    expect(fixture.rootElement.querySelector('#${ids[1]}')!.text!.trim(),
        'Escolha início e fim');
    expect(input.getAttribute('aria-invalid'), 'true');
  });

  test('trigger, dialog and grids are named in Portuguese by default',
      () async {
    final fixture = await testBed.create();
    await settle(fixture);

    final input = field(fixture);
    expect(input.getAttribute('role'), 'combobox');
    expect(input.getAttribute('aria-haspopup'), 'dialog');
    expect(input.getAttribute('aria-controls'), panel().id);
    expect(input.getAttribute('aria-expanded'), 'false');

    await key(fixture, input, 'Enter');
    expect(input.getAttribute('aria-expanded'), 'true');
    expect(panel().getAttribute('role'), 'dialog');
    expect(panel().getAttribute('aria-label'), 'Escolher período');
    final grids = panel().querySelectorAll('[role="grid"]');
    expect(grids, hasLength(2));
    expect(
        html.document
            .getElementById(grids.first.getAttribute('aria-labelledby')!)!
            .text!
            .trim(),
        'abril de 2026');
    expect(
        panel()
            .querySelector('[data-label="li_drp_left_prev"]')!
            .getAttribute('aria-label'),
        'Mês anterior');
    final start = panel().querySelector(
        'td[data-calendar="left"][data-value="2026-04-15"]')!;
    expect(start.getAttribute('aria-label'),
        'quarta-feira, 15 de abril de 2026, início do período');
    expect(start.getAttribute('aria-selected'), 'true');
    expect(
        panel()
            .querySelector('td[data-calendar="left"][data-value="2026-04-17"]')!
            .getAttribute('aria-selected'),
        'true');
  });

  test('uses English texts with locale en', () async {
    final fixture = await testBed.create(beforeChangeDetection: (host) {
      host.locale = 'en';
    });
    await settle(fixture);
    await key(fixture, field(fixture), 'Enter');

    expect(panel().getAttribute('aria-label'), 'Choose date range');
    expect(
        panel()
            .querySelector('[data-label="li_drp_right_next"]')!
            .getAttribute('aria-label'),
        'Next month');
    final end = panel()
        .querySelector('td[data-calendar="left"][data-value="2026-04-20"]')!;
    expect(end.getAttribute('aria-label'),
        'Monday, April 20, 2026, end of range');
  });

  test('keyboard moves across both calendars and picks a new range',
      () async {
    final fixture = await testBed.create();
    await settle(fixture);
    final input = field(fixture)..focus();
    await key(fixture, input, 'Enter');

    expect(focused().getAttribute('data-value'), '2026-04-15');
    expect(panel().querySelectorAll('td[tabindex="0"]'), hasLength(1));

    await key(fixture, focused(), 'ArrowRight');
    expect(focused().getAttribute('data-value'), '2026-04-16');
    await key(fixture, focused(), 'PageDown');
    expect(focused().getAttribute('data-value'), '2026-05-16');
    expect(focused().getAttribute('data-calendar'), 'right');
    await key(fixture, focused(), 'PageDown');
    expect(focused().getAttribute('data-value'), '2026-06-16');
    expect(focused().getAttribute('data-calendar'), 'right');
    expect(panel().querySelectorAll('td[tabindex="0"]'), hasLength(1));

    await key(fixture, focused(), 'Enter');
    await key(fixture, focused(), 'ArrowDown');
    await key(fixture, focused(), 'Enter');
    expect(
        panel().querySelector('.drp-selected')!.getAttribute('aria-live'),
        'polite');
    expect(panel().querySelector('.drp-selected')!.text!.trim(),
        '16/06/2026 - 23/06/2026');

    // Escape closes without applying and gives the focus back to the field.
    await key(fixture, focused(), 'Escape');
    expect(fixture.assertOnlyInstance.picker!.isOpen, isFalse);
    expect(fixture.assertOnlyInstance.rangeStart, DateTime(2026, 4, 15));
    expect(html.document.activeElement, input);
  });

  test('Tab stays inside the open dialog', () async {
    final fixture = await testBed.create();
    await settle(fixture);
    await key(fixture, field(fixture), 'Enter');

    final apply =
        panel().querySelector('[data-label="li_drp_apply"]') as html.HtmlElement;
    apply.focus();
    await key(fixture, apply, 'Tab');
    expect(html.document.activeElement,
        panel().querySelector('[data-label="li_drp_left_prev"]'));
    await key(fixture, focused(), 'Tab', shift: true);
    expect(html.document.activeElement, apply);
  });
}
