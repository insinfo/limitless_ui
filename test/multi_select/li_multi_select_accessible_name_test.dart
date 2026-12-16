// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/multi_select/li_multi_select_accessible_name_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_multi_select_accessible_name_test.template.dart' as ng;

@Component(
  selector: 'li-multi-select-accessible-name-test-host',
  template: '''
    <li-multi-select #byLabel
        [attr.data-test]="'by-label'"
        [dataSource]="options" labelKey="label" valueKey="id"
        [ariaLabel]="ariaLabel"
        [ariaLabelledBy]="ariaLabelledBy">
    </li-multi-select>

    <li-multi-select
        [attr.data-test]="'addon'"
        triggerIconMode="addon"
        [dataSource]="options" labelKey="label" valueKey="id"
        ariaLabel="Municípios (addon)">
    </li-multi-select>

    <li-multi-select
        [attr.data-test]="'custom'"
        [dataSource]="options" labelKey="label" valueKey="id"
        ariaLabel="Municípios (gatilho próprio)">
      <template liMultiSelectTrigger let-ctx>
        <span>{{ ctx.displayValue }}</span>
      </template>
    </li-multi-select>

    <label for="municipios-field">Municípios</label>
    <li-multi-select #native
        [attr.data-test]="'native'"
        inputId="municipios-field"
        [dataSource]="options" labelKey="label" valueKey="id">
    </li-multi-select>

    <li-multi-select
        [attr.data-test]="'autofill'"
        [autocomplete]="autocomplete"
        [dataSource]="options" labelKey="label" valueKey="id"
        (userValueChange)="userChanges.add(\$event)"
        [(ngModel)]="municipios">
    </li-multi-select>
  ''',
  directives: [
    coreDirectives,
    formDirectives,
    LiMultiSelectComponent,
    LiMultiSelectTriggerDirective,
  ],
)
class MultiSelectAccessibleNameHostComponent {
  @ViewChild('byLabel')
  LiMultiSelectComponent? byLabel;

  @ViewChild('native')
  LiMultiSelectComponent? native;

  String ariaLabel = 'Municípios';
  String? ariaLabelledBy;
  String autocomplete = 'address-level2';
  List<dynamic> municipios = <dynamic>['nit'];
  final List<dynamic> userChanges = <dynamic>[];

  final List<Map<String, dynamic>> options = <Map<String, dynamic>>[
    <String, dynamic>{'id': 'nit', 'label': 'Niterói'},
    <String, dynamic>{'id': 'rio', 'label': 'Rio de Janeiro'},
    <String, dynamic>{'id': 'rio-das-ostras', 'label': 'Rio das Ostras'},
  ];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<MultiSelectAccessibleNameHostComponent>(
    ng.MultiSelectAccessibleNameHostComponentNgFactory,
  );

  html.Element host(NgTestFixture fixture, String name) =>
      fixture.rootElement.querySelector('[data-test="$name"]')!;

  html.Element combobox(NgTestFixture fixture, String name) =>
      host(fixture, name).querySelector('[role="combobox"]')!;

  html.Element listbox(LiMultiSelectComponent multi) =>
      html.document.getElementById(multi.listboxId)!;

  Future<NgTestFixture<MultiSelectAccessibleNameHostComponent>>
      create() async {
    final fixture = await testBed.create();
    await fixture.update();
    // The <label for> lookup runs in a microtask after the first render.
    await fixture.update();
    return fixture;
  }

  test('ariaLabel vira aria-label do combobox e da listbox', () async {
    final fixture = await create();
    final multi = fixture.assertOnlyInstance.byLabel!;

    expect(combobox(fixture, 'by-label').getAttribute('aria-label'),
        'Municípios');
    expect(listbox(multi).getAttribute('aria-label'), 'Municípios');
  });

  test('ariaLabel chega ao combobox nas variantes addon e gatilho proprio',
      () async {
    final fixture = await create();
    expect(combobox(fixture, 'addon').getAttribute('aria-label'),
        'Municípios (addon)');
    expect(combobox(fixture, 'custom').getAttribute('aria-label'),
        'Municípios (gatilho próprio)');
  });

  test('ariaLabelledBy vira aria-labelledby e tem precedencia sobre ariaLabel',
      () async {
    final fixture = await create();
    await fixture.update((h) => h.ariaLabelledBy = 'rotulo-externo');
    final multi = fixture.assertOnlyInstance.byLabel!;

    final trigger = combobox(fixture, 'by-label');
    expect(trigger.getAttribute('aria-labelledby'), 'rotulo-externo');
    expect(trigger.getAttribute('aria-label'), isNull);
    expect(listbox(multi).getAttribute('aria-labelledby'), 'rotulo-externo');
  });

  test('inputId vai para o combobox e o label for da pagina o nomeia',
      () async {
    final fixture = await create();
    final multi = fixture.assertOnlyInstance.native!;
    final trigger = combobox(fixture, 'native');
    final label =
        fixture.rootElement.querySelector('label[for="municipios-field"]')!;

    expect(trigger.id, 'municipios-field');
    expect((trigger as html.ButtonElement).labels, contains(label));
    expect(trigger.getAttribute('aria-labelledby'), 'municipios-field-label');
    expect(listbox(multi).getAttribute('aria-labelledby'),
        'municipios-field-label');
  });

  test('autocomplete gera select nativo oculto com as opcoes', () async {
    final fixture = await create();
    final field = host(fixture, 'autofill')
        .querySelector('[data-label="li_ms_autofill"]') as html.SelectElement;

    expect(field.getAttribute('autocomplete'), 'address-level2');
    expect(field.getAttribute('aria-hidden'), 'true');
    expect(field.tabIndex, -1);
    expect(field.options.map((o) => o.value).toList(),
        <String>['', 'nit', 'rio', 'rio-das-ostras']);
  });

  test('preenchimento automatico acrescenta a opcao a selecao', () async {
    final fixture = await create();
    final field = host(fixture, 'autofill')
        .querySelector('[data-label="li_ms_autofill"]') as html.SelectElement;

    await fixture.update((_) {
      field.value = 'rio';
      field.dispatchEvent(html.Event('change', canBubble: true));
    });

    final hostComponent = fixture.assertOnlyInstance;
    expect(hostComponent.municipios, <dynamic>['nit', 'rio'],
        reason: 'a seleção anterior é mantida');
    expect(hostComponent.userChanges, hasLength(1));
    expect(field.selectedIndex, 0,
        reason: 'o campo oculto volta a ficar vazio para o próximo preenchimento');
  });

  test('autocomplete off nao gera o select oculto', () async {
    final fixture = await create();
    await fixture.update((h) => h.autocomplete = 'off');
    expect(
        host(fixture, 'autofill').querySelector('[data-label="li_ms_autofill"]'),
        isNull);
  });
}
