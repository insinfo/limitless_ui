// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/popover/li_popover_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';
import 'li_popover_accessibility_test.template.dart' as ng;

@Component(
  selector: 'popover-a11y-host',
  template: '''
    <li-popover #clickPopover popoverTitle="Filtros"
        [popover]="innerBody"
        [html]="true" trigger="click" autoClose="false" [animation]="false">
      <button id="click-trigger" type="button">Abrir filtros</button>
    </li-popover>

    <li-popover #untitled popover="Sem título" trigger="click" [animation]="false">
      <button id="untitled-trigger" type="button">Sem título</button>
    </li-popover>

    <li-popover #hoverPopover popover="Dica" trigger="hover focus" [animation]="false">
      <button id="hover-trigger" type="button" aria-describedby="hint">Dica</button>
    </li-popover>
    <span id="hint">Hint</span>
  ''',
  directives: [coreDirectives, LiPopoverComponent],
)
class PopoverA11yHostComponent {
  String innerBody = '<button id="inner" type="button">Aplicar</button>';

  @ViewChild('clickPopover')
  LiPopoverComponent? clickPopover;

  @ViewChild('untitled')
  LiPopoverComponent? untitled;

  @ViewChild('hoverPopover')
  LiPopoverComponent? hoverPopover;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed =
      NgTestBed<PopoverA11yHostComponent>(ng.PopoverA11yHostComponentNgFactory);

  Future<void> settle(NgTestFixture<PopoverA11yHostComponent> f) async {
    await Future<void>.delayed(const Duration(milliseconds: 40));
    await f.update((_) {});
  }

  html.Element byId(String id) => html.document.getElementById(id)!;

  test('click popover is a dialog named by its title', () async {
    final fixture = await testBed.create();
    await settle(fixture);
    final trigger = byId('click-trigger');
    expect(trigger.getAttribute('aria-expanded'), 'false');

    await fixture.update((_) => trigger.click());
    await settle(fixture);
    final panel =
        html.document.querySelector('[data-label="li_popover_panel"]')!;
    expect(panel.getAttribute('role'), 'dialog');
    expect(html.document.getElementById(panel.getAttribute('aria-labelledby')!)!
        .text, 'Filtros');
    expect(trigger.getAttribute('aria-expanded'), 'true');
    expect(trigger.getAttribute('aria-controls'), panel.id);

    await fixture.update((host) => host.clickPopover!.close(false));
    await settle(fixture);
    expect(trigger.getAttribute('aria-expanded'), 'false');
    expect(trigger.getAttribute('aria-controls'), isNull);
  });

  test('click popover without title has no empty header nor labelledby',
      () async {
    final fixture = await testBed.create();
    await fixture.update((_) => byId('untitled-trigger').click());
    await settle(fixture);
    final panel =
        html.document.querySelector('[data-label="li_popover_panel"]')!;
    expect(panel.querySelector('.popover-header'), isNull);
    expect(panel.getAttribute('aria-labelledby'), isNull);
  });

  test('hover popover stays a tooltip and keeps existing descriptions',
      () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.hoverPopover!.open());
    await settle(fixture);
    final ids = byId('hover-trigger').getAttribute('aria-describedby')!;
    expect(ids.split(' ').first, 'hint');
    expect(ids.split(' '), hasLength(2));
    final panel =
        html.document.querySelector('[data-label="li_popover_panel"]')!;
    expect(panel.getAttribute('role'), 'tooltip');

    await fixture.update((host) => host.hoverPopover!.close(false));
    await settle(fixture);
    expect(byId('hover-trigger').getAttribute('aria-describedby'), 'hint');
  });

  test('Escape closes even with autoClose false and returns the focus',
      () async {
    final fixture = await testBed.create();
    await fixture.update((_) => byId('click-trigger').click());
    await settle(fixture);
    final inner = byId('inner') as html.ButtonElement;
    inner.focus();
    expect(html.document.activeElement, inner);

    await fixture.update((_) => inner.dispatchEvent(liKeyEvent('Escape')));
    await settle(fixture);
    expect(html.document.querySelector('[data-label="li_popover_panel"]'),
        isNull);
    expect(html.document.activeElement, byId('click-trigger'));
  });
}
