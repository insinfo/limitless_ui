// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/time_picker/li_time_picker_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';
import 'li_time_picker_accessibility_test.template.dart' as ng;

@Component(
  selector: 'tp-a11y-host',
  template: '''
    <li-time-picker
        #picker
        [value]="value"
        [use24Hour]="use24Hour"
        [locale]="locale"
        [invalid]="invalid"
        [errorText]="errorText"
        [helperText]="helperText"
        (valueChange)="value = \$event">
    </li-time-picker>
  ''',
  directives: [coreDirectives, LiTimePickerComponent],
)
class TimePickerA11yHostComponent {
  @ViewChild('picker')
  LiTimePickerComponent? picker;

  Duration? value = const Duration(hours: 18, minutes: 30);
  bool use24Hour = true;
  String locale = 'pt_BR';
  bool invalid = false;
  String errorText = '';
  String helperText = '';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<TimePickerA11yHostComponent>(
    ng.TimePickerA11yHostComponentNgFactory,
  );

  html.InputElement field(NgTestFixture<TimePickerA11yHostComponent> f) =>
      f.rootElement.querySelector('[data-label="li_tp_input"]')
          as html.InputElement;

  html.Element panel() =>
      html.document.querySelector('[data-label="li_tp_panel"]')!;

  html.InputElement hour() =>
      panel().querySelector('[data-label="li_tp_hour_input"]')
          as html.InputElement;

  html.InputElement minute() =>
      panel().querySelector('[data-label="li_tp_minute_input"]')
          as html.InputElement;

  Future<void> settle(NgTestFixture<TimePickerA11yHostComponent> f) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await f.update((_) {});
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }

  Future<void> key(NgTestFixture<TimePickerA11yHostComponent> f,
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
      host.errorText = 'Horário obrigatório';
      host.helperText = 'Use o relógio ou as setas';
    });
    await settle(fixture);

    final input = field(fixture);
    final ids = input.getAttribute('aria-describedby')!.split(' ');
    expect(ids, hasLength(2));
    expect(fixture.rootElement.querySelector('#${ids[0]}')!.text!.trim(),
        'Horário obrigatório');
    expect(fixture.rootElement.querySelector('#${ids[1]}')!.text!.trim(),
        'Use o relógio ou as setas');
    expect(input.getAttribute('aria-invalid'), 'true');
  });

  test('dialog and spin buttons are named in Portuguese by default',
      () async {
    final fixture = await testBed.create();
    await settle(fixture);

    final input = field(fixture)..focus();
    expect(input.getAttribute('role'), 'combobox');
    expect(input.getAttribute('aria-haspopup'), 'dialog');
    expect(input.getAttribute('aria-controls'), panel().id);
    await key(fixture, input, 'Enter');

    expect(input.getAttribute('aria-expanded'), 'true');
    expect(panel().getAttribute('role'), 'dialog');
    final title = html.document
        .getElementById(panel().getAttribute('aria-labelledby')!)!;
    expect(title.text!.trim(), isNotEmpty);
    expect(hour().getAttribute('role'), 'spinbutton');
    expect(hour().getAttribute('aria-label'), 'Horas');
    expect(hour().getAttribute('aria-valuenow'), '18');
    expect(hour().getAttribute('aria-valuemin'), '0');
    expect(hour().getAttribute('aria-valuemax'), '23');
    expect(minute().getAttribute('aria-label'), 'Minutos');
    expect(minute().getAttribute('aria-valuenow'), '30');
    expect(panel().querySelector('.time-picker-clock')!.getAttribute('aria-hidden'),
        'true');
    expect(html.document.activeElement, hour());
  });

  test('uses English texts with locale en and AM/PM state', () async {
    final fixture = await testBed.create(beforeChangeDetection: (host) {
      host.locale = 'en';
      host.use24Hour = false;
    });
    await settle(fixture);
    await key(fixture, field(fixture), 'Enter');

    expect(hour().getAttribute('aria-label'), 'Hours');
    expect(hour().getAttribute('aria-valuenow'), '6');
    expect(hour().getAttribute('aria-valuetext'), '06 PM');
    expect(minute().getAttribute('aria-label'), 'Minutes');
    expect(
        panel().querySelector('.time-picker-meridiem')!.getAttribute('aria-label'),
        'Period');
    expect(
        panel()
            .querySelector('[data-label="li_tp_pm"]')!
            .getAttribute('aria-pressed'),
        'true');
  });

  test('arrows, PageUp/PageDown, Home and End change the spin buttons',
      () async {
    final fixture = await testBed.create();
    await settle(fixture);
    await key(fixture, field(fixture), 'Enter');

    await key(fixture, hour(), 'ArrowUp');
    expect(hour().getAttribute('aria-valuenow'), '19');
    await key(fixture, hour(), 'PageDown');
    expect(hour().getAttribute('aria-valuenow'), '16');
    await key(fixture, hour(), 'End');
    expect(hour().getAttribute('aria-valuenow'), '23');
    await key(fixture, hour(), 'ArrowUp');
    expect(hour().getAttribute('aria-valuenow'), '0');

    await key(fixture, minute(), 'ArrowDown');
    expect(minute().getAttribute('aria-valuenow'), '29');
    await key(fixture, minute(), 'PageUp');
    expect(minute().getAttribute('aria-valuenow'), '34');
    await key(fixture, minute(), 'Home');
    expect(minute().getAttribute('aria-valuenow'), '0');
    expect(minute().value, '00');

    final apply = panel().querySelector('[data-label="li_tp_apply"]')
        as html.ButtonElement;
    await fixture.update((_) => apply.click());
    await settle(fixture);
    expect(fixture.assertOnlyInstance.value, const Duration(hours: 0));
  });

  test('Escape closes and returns focus to the field; Tab is kept inside',
      () async {
    final fixture = await testBed.create();
    await settle(fixture);
    final input = field(fixture)..focus();
    await key(fixture, input, 'Enter');

    final apply = panel().querySelector('[data-label="li_tp_apply"]')
        as html.HtmlElement;
    apply.focus();
    await key(fixture, apply, 'Tab');
    expect(html.document.activeElement, hour());
    await key(fixture, hour(), 'Tab', shift: true);
    expect(html.document.activeElement, apply);

    await key(fixture, apply, 'Escape');
    expect(fixture.assertOnlyInstance.picker!.isOpen, isFalse);
    expect(html.document.activeElement, input);
    expect(fixture.assertOnlyInstance.value,
        const Duration(hours: 18, minutes: 30));
  });
}
