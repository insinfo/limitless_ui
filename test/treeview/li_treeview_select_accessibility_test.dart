// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/treeview/li_treeview_select_accessibility_test.dart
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
import 'li_treeview_select_accessibility_test.template.dart' as ng;

@Component(
  selector: 'treeview-select-a11y-host',
  template: '''
    <div>
      <li-treeview-select
          #single
          container="inline"
          [locale]="locale"
          [data]="nodes"
          [searchable]="false"
          [(ngModel)]="singleValue">
      </li-treeview-select>
      <li-treeview-select
          #multi
          container="inline"
          [locale]="locale"
          [data]="multiNodes"
          [multiple]="true"
          [closeOnSelect]="false"
          [searchable]="false"
          [(ngModel)]="multiValues">
      </li-treeview-select>
    </div>
  ''',
  directives: [coreDirectives, formDirectives, LiTreeviewSelectComponent],
)
class TreeviewSelectA11yHostComponent {
  final List<TreeViewNode> nodes = _build();
  final List<TreeViewNode> multiNodes = _build();
  String locale = 'pt_BR';
  dynamic singleValue = 'triage';
  List<dynamic> multiValues = <dynamic>['triage'];

  @ViewChild('single')
  LiTreeviewSelectComponent? single;

  static List<TreeViewNode> _build() {
    final root = TreeViewNode(
      treeViewNodeLabel: 'Atendimento',
      treeViewNodeLevel: 0,
      value: 'service',
      treeViewNodeIsCollapse: false,
    );
    root.addChild(TreeViewNode(
      treeViewNodeLabel: 'Triagem',
      treeViewNodeLevel: 1,
      value: 'triage',
    ));
    return <TreeViewNode>[root];
  }
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<TreeviewSelectA11yHostComponent>(
      ng.TreeviewSelectA11yHostComponentNgFactory);

  List<html.ButtonElement> triggers(html.Element root) => root
      .querySelectorAll('[data-label="li_ts_toggle"]')
      .cast<html.ButtonElement>()
      .toList();

  Future<html.Element> openTree(
      NgTestFixture<TreeviewSelectA11yHostComponent> fixture, int index) async {
    await fixture.update((_) => triggers(fixture.rootElement)[index].click());
    await _settle(fixture);
    return fixture.rootElement.querySelectorAll('li-treeview-select')[index];
  }

  test('treeitem com aria-level e aria-selected', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = await openTree(fixture, 0);
    final items = host.querySelectorAll('[role="treeitem"]').toList();
    expect(items, hasLength(2));
    expect(items[0].getAttribute('aria-level'), '1');
    expect(items[1].getAttribute('aria-level'), '2');
    expect(items[0].getAttribute('aria-selected'), 'false');
    expect(items[1].getAttribute('aria-selected'), 'true');
  });

  test('expansor nomeado em pt_BR; placeholder fora do Tab; icones ocultos',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = await openTree(fixture, 0);
    final expanders =
        host.querySelectorAll('[data-label="li_ts_expander"]').toList();
    expect(expanders[0].getAttribute('aria-label'), 'Recolher Atendimento');
    expect(expanders[1].getAttribute('tabindex'), '-1',
        reason: 'nó sem filhos não tem o que expandir');
    expect(expanders[1].getAttribute('aria-hidden'), 'true');
    for (final icon in host.querySelectorAll('.treeview-dropdown-select__tree i')) {
      expect(icon.getAttribute('aria-hidden'), 'true');
    }
  });

  test('checkbox do modo multiplo nomeado e com estado', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = await openTree(fixture, 1);
    final checks =
        host.querySelectorAll('[data-label="li_ts_checkbox"]').toList();
    expect(checks[0].getAttribute('aria-label'), 'Selecionar Atendimento');
    expect(checks[1].getAttribute('role'), 'checkbox');
    expect(checks[1].getAttribute('aria-checked'), 'true');
    expect(host.querySelector('[role="tree"]')!.getAttribute('aria-multiselectable'),
        'true');
  });

  test('textos em ingles', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    final host = await openTree(fixture, 1);
    expect(
        host
            .querySelector('[data-label="li_ts_expander"]')!
            .getAttribute('aria-label'),
        'Collapse Atendimento');
    expect(
        host
            .querySelector('[data-label="li_ts_checkbox"]')!
            .getAttribute('aria-label'),
        'Select Atendimento');
  });

  test('botao de limpar nao fica aninhado como botao no gatilho', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final trigger = triggers(fixture.rootElement)[0];
    expect(trigger.querySelectorAll('[role="button"]'), isEmpty);
    expect(trigger.querySelectorAll('[tabindex]'), isEmpty);

    await fixture.update((_) => trigger.dispatchEvent(liKeyEvent('Delete')));
    await _settle(fixture);
    expect(fixture.assertOnlyInstance.singleValue, isNull,
        reason: 'Delete no gatilho limpa a seleção pelo teclado');
  });

  test('Escape fecha, devolve o foco e nao chega ao document', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    var documentEscapes = 0;
    final subscription = html.document.on['keydown'].listen((event) {
      if (event is html.KeyboardEvent && event.key == 'Escape') {
        documentEscapes++;
      }
    });
    addTearDown(subscription.cancel);
    final host = await openTree(fixture, 0);
    final label = host.querySelector('[data-label="li_ts_label"]')!;
    await fixture.update((_) {
      label.focus();
      label.dispatchEvent(liKeyEvent('Escape'));
    });
    await _settle(fixture);
    final trigger = triggers(fixture.rootElement)[0];
    expect(trigger.getAttribute('aria-expanded'), 'false');
    expect(html.document.activeElement, same(trigger));
    expect(documentEscapes, 0);
  });
}

Future<void> _settle(
    NgTestFixture<TreeviewSelectA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 40));
  await fixture.update((_) {});
  await Future<void>.delayed(const Duration(milliseconds: 40));
  await fixture.update((_) {});
}
