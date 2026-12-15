// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/directives/li_dropdown_menu_position_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';
import 'li_dropdown_menu_position_accessibility_test.template.dart' as ng;

@Component(
  selector: 'dropdown-menu-position-a11y-host',
  template: '''
    <div>
      <div class="dropdown" liDropdownMenuPosition="bottom-end">
        <button id="trigger" type="button" class="btn btn-light li-dropdown-trigger">
          Colunas
        </button>
        <div class="dropdown-menu dropdown-menu-end">
          <label class="dropdown-item">
            <input id="first-check" type="checkbox" class="form-check-input m-0 me-3"> Nome
          </label>
          <label class="dropdown-item">
            <input id="last-check" type="checkbox" class="form-check-input m-0 me-3"> Data
          </label>
        </div>
      </div>
      <button id="after" type="button">Depois</button>
      <button id="outside" type="button">Fora</button>
    </div>
  ''',
  directives: [coreDirectives, LiDropdownMenuPositionDirective],
)
class DropdownMenuPositionA11yHostComponent {}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<DropdownMenuPositionA11yHostComponent>(
      ng.DropdownMenuPositionA11yHostComponentNgFactory);

  html.Element menuOf(html.Element trigger) =>
      html.document.getElementById(trigger.getAttribute('aria-controls')!)!;

  test('gatilho tem aria-controls apontando para o menu', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = fixture.rootElement.querySelector('#trigger')!;
    final id = trigger.getAttribute('aria-controls');
    expect(id, isNotNull);
    expect(html.document.getElementById(id!)?.classes, contains('dropdown-menu'));
  });

  test('aberto pelo teclado, o foco vai ao primeiro controle do menu',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = fixture.rootElement.querySelector('#trigger')!;

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(liKeyEvent('Enter'));
      trigger.click();
    });
    await _settle(fixture);

    expect(trigger.getAttribute('aria-expanded'), 'true');
    expect(html.document.activeElement?.id, 'first-check',
        reason: 'o menu vai para o fim do body; sem isso o Tab não chega nele');
  });

  test('ArrowDown no gatilho abre e foca o primeiro controle', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = fixture.rootElement.querySelector('#trigger')!;

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(liKeyEvent('ArrowDown'));
    });
    await _settle(fixture);

    expect(trigger.getAttribute('aria-expanded'), 'true');
    expect(html.document.activeElement?.id, 'first-check');
  });

  test('clique do mouse abre sem mover o foco; Tab leva ao menu', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = fixture.rootElement.querySelector('#trigger')!;

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(html.MouseEvent('click', canBubble: true));
    });
    await _settle(fixture);
    expect(html.document.activeElement, same(trigger));

    final tab = liKeyEvent('Tab');
    await fixture.update((_) => trigger.dispatchEvent(tab));
    await _settle(fixture);
    expect(tab.defaultPrevented, isTrue);
    expect(html.document.activeElement?.id, 'first-check');
  });

  test('Tab no ultimo controle fecha e segue para depois do gatilho',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = fixture.rootElement.querySelector('#trigger')!;

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(liKeyEvent('ArrowDown'));
    });
    await _settle(fixture);
    final last = menuOf(trigger).querySelector('#last-check')!;
    await fixture.update((_) => last.focus());
    await fixture.update((_) => last.dispatchEvent(liKeyEvent('Tab')));
    await _settle(fixture);

    expect(trigger.getAttribute('aria-expanded'), 'false');
    expect(html.document.activeElement?.id, 'after');
  });

  test('Shift+Tab no primeiro controle volta ao gatilho', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = fixture.rootElement.querySelector('#trigger')!;

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(liKeyEvent('ArrowDown'));
    });
    await _settle(fixture);
    final first = html.document.activeElement!;
    expect(first.id, 'first-check');
    await fixture
        .update((_) => first.dispatchEvent(liKeyEvent('Tab', shift: true)));
    await _settle(fixture);

    expect(html.document.activeElement, same(trigger));
  });

  test('foco que sai do menu fecha sem puxar o foco', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = fixture.rootElement.querySelector('#trigger')!;
    final outside = fixture.rootElement.querySelector('#outside')!;

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(liKeyEvent('ArrowDown'));
    });
    await _settle(fixture);
    await fixture.update((_) => outside.focus());
    await _settle(fixture);

    expect(trigger.getAttribute('aria-expanded'), 'false');
    expect(html.document.activeElement, same(outside));
  });

  test('Escape fecha, devolve o foco e nao chega ao document', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = fixture.rootElement.querySelector('#trigger')!;
    var documentEscapes = 0;
    final subscription = html.document.on['keydown'].listen((event) {
      if (event is html.KeyboardEvent && event.key == 'Escape') {
        documentEscapes++;
      }
    });
    addTearDown(subscription.cancel);

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(html.MouseEvent('click', canBubble: true));
    });
    await _settle(fixture);
    final first = menuOf(trigger).querySelector('#first-check')!;
    await fixture.update((_) => first.focus());
    await fixture.update((_) => first.dispatchEvent(liKeyEvent('Escape')));
    await _settle(fixture);

    expect(trigger.getAttribute('aria-expanded'), 'false');
    expect(html.document.activeElement, same(trigger));
    expect(documentEscapes, 0);
  });
}

Future<void> _settle(
    NgTestFixture<DropdownMenuPositionA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 40));
  await fixture.update((_) {});
  await Future<void>.delayed(const Duration(milliseconds: 40));
  await fixture.update((_) {});
}
