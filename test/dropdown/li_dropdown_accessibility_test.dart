// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/dropdown/li_dropdown_accessibility_test.dart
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
import 'li_dropdown_accessibility_test.template.dart' as ng;

@Component(
  selector: 'dropdown-a11y-test-host',
  template: '''
    <div>
      <div id="inline-dropdown" liDropdown>
        <button id="inline-toggle" liDropdownToggle>Inline</button>
        <div liDropdownMenu>
          <button id="inline-item-1" liDropdownItem>First</button>
          <a id="inline-disabled" href="#" liDropdownItem [disabled]="true">Disabled</a>
          <button id="inline-item-2" liDropdownItem>Second</button>
        </div>
      </div>

      <div id="custom-id-dropdown" liDropdown>
        <button id="custom-id-toggle" liDropdownToggle>Custom</button>
        <div id="my-menu" liDropdownMenu>
          <button liDropdownItem>Item</button>
        </div>
      </div>

      <div id="body-dropdown" liDropdown container="body">
        <button id="body-toggle" liDropdownToggle>Body</button>
        <div id="body-menu" liDropdownMenu>
          <button id="body-item-1" liDropdownItem>Body one</button>
          <button id="body-item-2" liDropdownItem>Body two</button>
        </div>
      </div>
      <button id="after-body" type="button">After</button>
      <button id="outside-target" type="button">Outside</button>
    </div>
  ''',
  directives: [coreDirectives, liDropdownDirectives],
)
class DropdownA11yHostComponent {}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed =
      NgTestBed<DropdownA11yHostComponent>(ng.DropdownA11yHostComponentNgFactory);

  test('toggle aponta para o menu por aria-controls', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#inline-toggle')!;
    final menuId = toggle.getAttribute('aria-controls');

    expect(menuId, isNotNull, reason: 'o gatilho precisa de aria-controls');
    expect(html.document.getElementById(menuId!), isNotNull,
        reason: 'o id gerado tem de existir no documento');
    expect(html.document.getElementById(menuId)!.classes,
        contains('dropdown-menu'));

    final customToggle =
        fixture.rootElement.querySelector('#custom-id-toggle')!;
    expect(customToggle.getAttribute('aria-controls'), 'my-menu',
        reason: 'o id dado pela aplicação é mantido');
  });

  test('item desabilitado que nao e botao recebe aria-disabled', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final disabled = fixture.rootElement.querySelector('#inline-disabled')!;
    final enabled = fixture.rootElement.querySelector('#inline-item-1')!;

    expect(disabled.getAttribute('aria-disabled'), 'true');
    expect(disabled.getAttribute('tabindex'), '-1');
    expect(enabled.getAttribute('aria-disabled'), isNull);
  });

  test('Tab no gatilho aberto nao fecha o menu', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#inline-toggle')!;
    final dropdown = fixture.rootElement.querySelector('#inline-dropdown')!;

    await fixture.update((_) {
      toggle.focus();
      toggle.click();
    });
    await _settle(fixture);
    expect(dropdown.classes, contains('show'));

    await fixture.update((_) => toggle.dispatchEvent(liKeyEvent('Tab')));
    await _settle(fixture);

    expect(dropdown.classes, contains('show'),
        reason: 'Tab precisa levar o foco aos itens, não fechar o menu');
  });

  test('foco que sai do dropdown fecha o menu sem puxar o foco', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#inline-toggle')!;
    final dropdown = fixture.rootElement.querySelector('#inline-dropdown')!;
    final item = fixture.rootElement.querySelector('#inline-item-1')!;
    final outside = fixture.rootElement.querySelector('#outside-target')!;

    await fixture.update((_) {
      toggle.focus();
      toggle.dispatchEvent(liKeyEvent('ArrowDown'));
    });
    await _settle(fixture);
    expect(html.document.activeElement, same(item));

    await fixture.update((_) => outside.focus());
    await _settle(fixture);

    expect(dropdown.classes.contains('show'), isFalse);
    expect(html.document.activeElement, same(outside));
  });

  test('menu no body: Tab do gatilho vai ao primeiro item', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#body-toggle')!;

    await fixture.update((_) {
      toggle.focus();
      toggle.click();
    });
    await _settle(fixture);

    final event = liKeyEvent('Tab');
    await fixture.update((_) => toggle.dispatchEvent(event));
    await _settle(fixture);

    expect(event.defaultPrevented, isTrue);
    expect(html.document.activeElement?.id, 'body-item-1');
  });

  test('menu no body: Tab no ultimo item segue para depois do gatilho',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#body-toggle')!;

    await fixture.update((_) {
      toggle.focus();
      toggle.dispatchEvent(liKeyEvent('End'));
    });
    await _settle(fixture);
    final last = html.document.querySelector('#body-item-2')!;
    expect(html.document.activeElement, same(last));

    await fixture.update((_) => last.dispatchEvent(liKeyEvent('Tab')));
    await _settle(fixture);

    expect(html.document.activeElement?.id, 'after-body');
    expect(toggle.getAttribute('aria-expanded'), 'false');
  });

  test('menu no body: Shift+Tab no primeiro item volta ao gatilho', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#body-toggle')!;

    await fixture.update((_) {
      toggle.focus();
      toggle.dispatchEvent(liKeyEvent('ArrowDown'));
    });
    await _settle(fixture);
    final first = html.document.querySelector('#body-item-1')!;
    expect(html.document.activeElement, same(first));

    await fixture
        .update((_) => first.dispatchEvent(liKeyEvent('Tab', shift: true)));
    await _settle(fixture);

    expect(html.document.activeElement, same(toggle));
  });

  test('Escape fecha so o dropdown, sem chegar ao document (modal)', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final toggle = fixture.rootElement.querySelector('#inline-toggle')!;
    final item = fixture.rootElement.querySelector('#inline-item-1')!;
    var documentEscapes = 0;
    final subscription = html.document.on['keydown'].listen((event) {
      if (event is html.KeyboardEvent && event.key == 'Escape') {
        documentEscapes++;
      }
    });
    addTearDown(subscription.cancel);

    await fixture.update((_) {
      toggle.focus();
      toggle.dispatchEvent(liKeyEvent('ArrowDown'));
    });
    await _settle(fixture);

    await fixture.update((_) => item.dispatchEvent(liKeyEvent('Escape')));
    await _settle(fixture);

    expect(toggle.getAttribute('aria-expanded'), 'false');
    expect(html.document.activeElement, same(toggle));
    expect(documentEscapes, 0,
        reason: 'um modal em volta escuta o document e fecharia junto');
  });
}

Future<void> _settle(NgTestFixture<DropdownA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 40));
  await fixture.update((_) {});
  await Future<void>.delayed(const Duration(milliseconds: 40));
  await fixture.update((_) {});
}
