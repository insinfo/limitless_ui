// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/dropdown_menu/li_dropdown_menu_accessibility_test.dart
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
import 'li_dropdown_menu_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-dropdown-menu-a11y-host',
  template: '''
    <div>
      <li-dropdown-menu
          #bodyMenu
          [options]="options"
          [value]="selected"
          triggerLabel="Ações"
          menuClass="">
      </li-dropdown-menu>
      <button id="after-trigger" type="button">Depois</button>

      <li-dropdown-menu
          #iconMenu
          container="inline"
          [locale]="locale"
          [options]="options"
          triggerIconClass="ph ph-dots-three"
          menuClass="">
      </li-dropdown-menu>

      <li-dropdown-menu
          #mobileMenu
          container="inline"
          [locale]="locale"
          [options]="options"
          triggerLabel="Modal"
          menuClass=""
          mobilePresentation="modal"
          mobileBreakpoint="9999px"
          mobileMenuTitle="Escolha">
      </li-dropdown-menu>
      <button id="outside" type="button">Fora</button>
    </div>
  ''',
  directives: [coreDirectives, LiDropdownMenuComponent],
)
class DropdownMenuA11yHostComponent {
  @ViewChild('bodyMenu')
  LiDropdownMenuComponent? bodyMenu;

  @ViewChild('iconMenu')
  LiDropdownMenuComponent? iconMenu;

  @ViewChild('mobileMenu')
  LiDropdownMenuComponent? mobileMenu;

  String locale = 'pt_BR';
  String selected = 'paste';

  final List<LiDropdownMenuOption> options = const <LiDropdownMenuOption>[
    LiDropdownMenuOption(value: 'copy', label: 'Copiar'),
    LiDropdownMenuOption(value: 'blocked', label: 'Bloqueado', disabled: true),
    LiDropdownMenuOption(value: 'paste', label: 'Colar'),
    LiDropdownMenuOption(value: 'clear', label: 'Limpar'),
  ];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<DropdownMenuA11yHostComponent>(
      ng.DropdownMenuA11yHostComponentNgFactory);

  html.ButtonElement triggerOf(html.Element root, int index) =>
      root.querySelectorAll('[data-label="li_dm_btn_toggle"]')[index]
          as html.ButtonElement;

  List<html.ButtonElement> itemsOf(LiDropdownMenuComponent menu) =>
      menu.menuElement!
          .querySelectorAll('.dropdown-item')
          .cast<html.ButtonElement>()
          .toList();

  test('gatilho tem aria-controls com o id do menu', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = triggerOf(fixture.rootElement, 0);
    final menu = fixture.assertOnlyInstance.bodyMenu!.menuElement!;

    expect(menu.id, isNotEmpty);
    expect(trigger.getAttribute('aria-controls'), menu.id);
  });

  test('gatilho so de icone ganha nome em pt_BR', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    expect(triggerOf(fixture.rootElement, 1).getAttribute('aria-label'),
        'Mais opções');
    expect(triggerOf(fixture.rootElement, 0).getAttribute('aria-label'), isNull,
        reason: 'o rótulo visível já nomeia o botão');
  });

  test('gatilho so de icone ganha nome em ingles', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    expect(triggerOf(fixture.rootElement, 1).getAttribute('aria-label'),
        'More options');
  });

  test('opcao escolhida tem aria-current', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final items = itemsOf(fixture.assertOnlyInstance.bodyMenu!);
    expect(items[2].getAttribute('aria-current'), 'true');
    expect(items[0].getAttribute('aria-current'), isNull);
  });

  test('ArrowDown no gatilho abre e foca o primeiro item; setas, Home e End',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = triggerOf(fixture.rootElement, 0);
    final items = itemsOf(fixture.assertOnlyInstance.bodyMenu!);

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(liKeyEvent('ArrowDown'));
    });
    await _settle(fixture);
    expect(trigger.getAttribute('aria-expanded'), 'true');
    expect(html.document.activeElement, same(items[0]));

    await fixture.update((_) => items[0].dispatchEvent(liKeyEvent('ArrowDown')));
    await _settle(fixture);
    expect(html.document.activeElement, same(items[2]),
        reason: 'o item desabilitado é pulado');

    await fixture.update((_) => items[2].dispatchEvent(liKeyEvent('End')));
    await _settle(fixture);
    expect(html.document.activeElement, same(items[3]));

    await fixture.update((_) => items[3].dispatchEvent(liKeyEvent('Home')));
    await _settle(fixture);
    expect(html.document.activeElement, same(items[0]));

    await fixture.update((_) => items[0].dispatchEvent(liKeyEvent('ArrowUp')));
    await _settle(fixture);
    expect(html.document.activeElement, same(items[3]), reason: 'volta ao fim');
  });

  test('Enter no gatilho abre e foca o primeiro item', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = triggerOf(fixture.rootElement, 0);
    final items = itemsOf(fixture.assertOnlyInstance.bodyMenu!);

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(liKeyEvent('Enter'));
      trigger.click();
    });
    await _settle(fixture);
    expect(html.document.activeElement, same(items[0]));
  });

  test('menu no body: Tab no gatilho aberto vai ao primeiro item', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = triggerOf(fixture.rootElement, 0);
    final items = itemsOf(fixture.assertOnlyInstance.bodyMenu!);

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(html.MouseEvent('click', canBubble: true));
    });
    await _settle(fixture);
    expect(html.document.activeElement, same(trigger),
        reason: 'clique do mouse não move o foco');

    await fixture.update((_) => trigger.dispatchEvent(liKeyEvent('Tab')));
    await _settle(fixture);
    expect(html.document.activeElement, same(items[0]));
  });

  test('menu no body: Tab no ultimo item fecha e segue apos o gatilho',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = triggerOf(fixture.rootElement, 0);
    final items = itemsOf(fixture.assertOnlyInstance.bodyMenu!);

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(liKeyEvent('ArrowUp'));
    });
    await _settle(fixture);
    expect(html.document.activeElement, same(items[3]));

    await fixture.update((_) => items[3].dispatchEvent(liKeyEvent('Tab')));
    await _settle(fixture);
    expect(html.document.activeElement?.id, 'after-trigger');
    expect(trigger.getAttribute('aria-expanded'), 'false');
  });

  test('menu no body: Shift+Tab no primeiro item volta ao gatilho', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = triggerOf(fixture.rootElement, 0);
    final items = itemsOf(fixture.assertOnlyInstance.bodyMenu!);

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(liKeyEvent('ArrowDown'));
    });
    await _settle(fixture);
    await fixture
        .update((_) => items[0].dispatchEvent(liKeyEvent('Tab', shift: true)));
    await _settle(fixture);
    expect(html.document.activeElement, same(trigger));
  });

  test('foco que sai do menu fecha sem puxar o foco', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = triggerOf(fixture.rootElement, 0);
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
    final trigger = triggerOf(fixture.rootElement, 0);
    final items = itemsOf(fixture.assertOnlyInstance.bodyMenu!);
    var documentEscapes = 0;
    final subscription = html.document.on['keydown'].listen((event) {
      if (event is html.KeyboardEvent && event.key == 'Escape') {
        documentEscapes++;
      }
    });
    addTearDown(subscription.cancel);

    await fixture.update((_) {
      trigger.focus();
      trigger.dispatchEvent(liKeyEvent('ArrowDown'));
    });
    await _settle(fixture);
    await fixture.update((_) => items[0].dispatchEvent(liKeyEvent('Escape')));
    await _settle(fixture);

    expect(trigger.getAttribute('aria-expanded'), 'false');
    expect(html.document.activeElement, same(trigger));
    expect(documentEscapes, 0);
  });

  test('apresentacao modal: dialogo rotulado pelo titulo e fechar em ingles',
      () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    final trigger = triggerOf(fixture.rootElement, 2);

    await fixture.update((_) {
      trigger.dispatchEvent(html.MouseEvent('click', canBubble: true));
    });
    await _settle(fixture);
    final menu = fixture.assertOnlyInstance.mobileMenu!.menuElement!;
    expect(menu.getAttribute('role'), 'dialog');
    final titleId = menu.getAttribute('aria-labelledby');
    expect(titleId, isNotNull);
    expect(html.document.getElementById(titleId!)?.text?.trim(), 'Escolha');
    expect(
        menu
            .querySelector('[data-label="li_dm_mobile_close"]')!
            .getAttribute('aria-label'),
        'Close');
  });

  test('apresentacao modal: fechar em pt_BR', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = triggerOf(fixture.rootElement, 2);
    await fixture.update((_) {
      trigger.dispatchEvent(html.MouseEvent('click', canBubble: true));
    });
    await _settle(fixture);
    final menu = fixture.assertOnlyInstance.mobileMenu!.menuElement!;
    expect(
        menu
            .querySelector('[data-label="li_dm_mobile_close"]')!
            .getAttribute('aria-label'),
        'Fechar');
  });
}

Future<void> _settle(NgTestFixture<DropdownMenuA11yHostComponent> fixture) async {
  await fixture.update((_) {});
  await Future<void>.delayed(const Duration(milliseconds: 40));
  await fixture.update((_) {});
  await Future<void>.delayed(const Duration(milliseconds: 40));
  await fixture.update((_) {});
}
