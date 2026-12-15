// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/color_picker/li_color_picker_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';
import 'li_color_picker_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-color-picker-a11y-host',
  template: '''
    <li-color-picker
        #picker
        [locale]="locale"
        [(ngModel)]="value"
        [showPalette]="true"
        [palette]="palette"
        [showAlpha]="true"
        [showInput]="true"
        [allowEmpty]="true">
    </li-color-picker>
  ''',
  directives: [coreDirectives, formDirectives, LiColorPickerComponent],
)
class ColorPickerA11yHostComponent {
  @ViewChild('picker')
  LiColorPickerComponent? picker;

  String locale = 'pt_BR';
  String? value = '#20bf7e';
  List<String> palette = const <String>['#20bf7e', '#ff0000'];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<ColorPickerA11yHostComponent>(
    ng.ColorPickerA11yHostComponentNgFactory,
  );

  Future<NgTestFixture<ColorPickerA11yHostComponent>> openPicker(
      {String locale = 'pt_BR'}) async {
    final fixture = await testBed.create(
        beforeChangeDetection: (host) => host.locale = locale);
    await _settle(fixture);
    final trigger = _trigger(fixture);
    await fixture.update((_) => trigger.click());
    await _settle(fixture);
    return fixture;
  }

  test('trigger announces the dialog it opens', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = _trigger(fixture);
    expect(trigger.getAttribute('aria-haspopup'), 'dialog');
    expect(trigger.getAttribute('aria-expanded'), 'false');

    await fixture.update((_) => trigger.click());
    await _settle(fixture);
    expect(trigger.getAttribute('aria-expanded'), 'true');
    final panel = _panel();
    expect(trigger.getAttribute('aria-controls'), panel.id);
    expect(panel.id, isNotEmpty);
    expect(panel.getAttribute('role'), 'dialog');
    expect(panel.getAttribute('aria-label'), isNotEmpty);
  });

  test('palette swatches are focusable buttons with name and state',
      () async {
    final fixture = await openPicker();
    final swatches =
        _panel().querySelectorAll('[data-label="li_cp_swatch"]').toList();
    expect(swatches, hasLength(2));
    for (final swatch in swatches) {
      expect(swatch.getAttribute('role'), 'button');
      expect(swatch.getAttribute('tabindex'), '0');
      expect(swatch.getAttribute('aria-label'), isNotEmpty);
    }
    expect(swatches.first.getAttribute('aria-pressed'), 'true');
    expect(swatches.last.getAttribute('aria-pressed'), 'false');

    await fixture.update((_) => swatches.last.dispatchEvent(liKeyEvent('Enter')));
    await _settle(fixture);
    expect(swatches.last.getAttribute('aria-pressed'), 'true',
        reason: 'Enter na amostra escolhe a cor');
  });

  test('hue, alpha and color area are keyboard sliders', () async {
    final fixture = await openPicker();
    final panel = _panel();
    final hue = panel.querySelector('[data-label="li_cp_hue"]')!;
    expect(hue.getAttribute('role'), 'slider');
    expect(hue.getAttribute('tabindex'), '0');
    expect(hue.getAttribute('aria-label'), 'Matiz');
    expect(hue.getAttribute('aria-orientation'), 'vertical');
    final hueBefore = int.parse(hue.getAttribute('aria-valuenow')!);
    await fixture.update((_) => hue.dispatchEvent(liKeyEvent('ArrowUp')));
    await _settle(fixture);
    expect(int.parse(hue.getAttribute('aria-valuenow')!), hueBefore + 1);

    final alpha = panel.querySelector('[data-label="li_cp_alpha"]')!;
    expect(alpha.getAttribute('role'), 'slider');
    expect(alpha.getAttribute('aria-label'), 'Opacidade');
    expect(alpha.getAttribute('aria-valuenow'), '100');
    await fixture.update((_) => alpha.dispatchEvent(liKeyEvent('PageDown')));
    await _settle(fixture);
    expect(alpha.getAttribute('aria-valuenow'), '90');
    expect(alpha.getAttribute('aria-valuetext'), '90%');

    final area = panel.querySelector('[data-label="li_cp_area"]')!;
    expect(area.getAttribute('role'), 'slider');
    expect(area.getAttribute('tabindex'), '0');
    final saturationBefore = int.parse(area.getAttribute('aria-valuenow')!);
    await fixture.update((_) => area.dispatchEvent(liKeyEvent('ArrowLeft')));
    await _settle(fixture);
    expect(int.parse(area.getAttribute('aria-valuenow')!),
        saturationBefore - 1);
    expect(area.getAttribute('aria-valuetext'), contains('brilho'));
  });

  test('text field and clear control are named in English', () async {
    final fixture = await openPicker(locale: 'en');
    final panel = _panel();
    final input = panel.querySelector('[data-label="li_cp_input"]')!;
    expect(input.getAttribute('aria-label'), 'Color code');
    final clear = panel.querySelector('[data-label="li_cp_clear"]')!;
    expect(clear.getAttribute('role'), 'button');
    expect(clear.getAttribute('tabindex'), '0');
    expect(clear.getAttribute('aria-label'), 'Clear');
    expect(
        panel
            .querySelector('[data-label="li_cp_hue"]')!
            .getAttribute('aria-label'),
        'Hue');

    await fixture.update((_) => clear.dispatchEvent(liKeyEvent(' ')));
    await _settle(fixture);
    expect((input as html.InputElement).value, isEmpty,
        reason: 'Espaço no Limpar esvazia a cor');
  });

  test('focus enters the panel and Escape gives it back to the trigger',
      () async {
    var pageHeardEscape = false;
    final sub = html.document.onKeyDown.listen((event) {
      if (event.key == 'Escape') pageHeardEscape = true;
    });
    final fixture = await openPicker();
    final panel = _panel();
    expect(panel.contains(html.document.activeElement), isTrue,
        reason: 'ao abrir, o foco entra no painel');

    await fixture.update(
        (_) => html.document.activeElement!.dispatchEvent(liKeyEvent('Escape')));
    await _settle(fixture);
    expect(_trigger(fixture).getAttribute('aria-expanded'), 'false');
    expect(html.document.activeElement, same(_trigger(fixture)),
        reason: 'Esc devolve o foco ao botão');
    expect(pageHeardEscape, isFalse,
        reason: 'Esc do seletor não pode fechar um li-modal atrás');
    await sub.cancel();
  });
}

html.Element _trigger(NgTestFixture<ColorPickerA11yHostComponent> fixture) =>
    fixture.rootElement.querySelector('.color-picker-trigger .sp-replacer')!;

html.Element _panel() =>
    html.document.querySelector('.sp-container:not(.sp-hidden)')!;

Future<void> _settle(NgTestFixture<ColorPickerA11yHostComponent> fixture) async {
  await fixture.update((_) {});
  await Future<void>.delayed(const Duration(milliseconds: 30));
  await fixture.update((_) {});
}
