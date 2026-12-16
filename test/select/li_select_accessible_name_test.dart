// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/select/li_select_accessible_name_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_select_accessible_name_test.template.dart' as ng;

@Component(
  selector: 'li-select-accessible-name-test-host',
  template: '''
    <li-select #byLabel
        [attr.data-test]="'by-label'"
        [dataSource]="options" labelKey="label" valueKey="id"
        [ariaLabel]="ariaLabel"
        [ariaLabelledBy]="ariaLabelledBy">
    </li-select>

    <li-select #addon
        [attr.data-test]="'addon'"
        triggerIconMode="addon"
        [dataSource]="options" labelKey="label" valueKey="id"
        ariaLabel="Estado (addon)">
    </li-select>

    <li-select #custom
        [attr.data-test]="'custom'"
        [dataSource]="options" labelKey="label" valueKey="id"
        ariaLabel="Estado (gatilho próprio)">
      <template liSelectTrigger let-ctx>
        <span>{{ ctx.displayValue }}</span>
      </template>
    </li-select>

    <label for="uf-field">UF</label>
    <li-select #native
        [attr.data-test]="'native'"
        inputId="uf-field"
        [ariaLabel]="nativeAriaLabel"
        [dataSource]="options" labelKey="label" valueKey="id">
    </li-select>

    <label id="rotulo-gatilho" for="uf-custom">UF com gatilho</label>
    <li-select #nativeCustom
        [attr.data-test]="'native-custom'"
        inputId="uf-custom"
        [dataSource]="options" labelKey="label" valueKey="id">
      <template liSelectTrigger let-ctx>
        <span>{{ ctx.displayValue }}</span>
      </template>
    </li-select>

    <li-select #autofill
          [attr.data-test]="'autofill'"
          [autocomplete]="autocomplete"
          [dataSource]="options" labelKey="label" valueKey="id"
          disabledKey="disabled"
          (userValueChange)="userChanges.add(\$event)"
          [(ngModel)]="uf">
      </li-select>
  ''',
  directives: [
    coreDirectives,
    formDirectives,
    LiSelectComponent,
    LiSelectTriggerDirective,
  ],
)
class SelectAccessibleNameHostComponent {
  @ViewChild('byLabel')
  LiSelectComponent? byLabel;

  @ViewChild('native')
  LiSelectComponent? native;

  @ViewChild('autofill')
  LiSelectComponent? autofill;

  String ariaLabel = 'Estado';
  String? ariaLabelledBy;
  String nativeAriaLabel = '';
  String autocomplete = 'address-level1';
  String? uf;
  final List<dynamic> userChanges = <dynamic>[];

  final List<Map<String, dynamic>> options = <Map<String, dynamic>>[
    <String, dynamic>{'id': 'ES', 'label': 'Espírito Santo'},
    <String, dynamic>{'id': 'MG', 'label': 'Minas Gerais'},
    <String, dynamic>{'id': 'RJ', 'label': 'Rio de Janeiro'},
    <String, dynamic>{'id': 'SP', 'label': 'São Paulo', 'disabled': true},
  ];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<SelectAccessibleNameHostComponent>(
    ng.SelectAccessibleNameHostComponentNgFactory,
  );

  html.Element host(NgTestFixture fixture, String name) =>
      fixture.rootElement.querySelector('[data-test="$name"]')!;

  html.Element combobox(NgTestFixture fixture, String name) =>
      host(fixture, name).querySelector('[role="combobox"]')!;

  html.Element listbox(LiSelectComponent select) =>
      html.document.getElementById(select.listboxId)!;

  Future<NgTestFixture<SelectAccessibleNameHostComponent>> create() async {
    final fixture = await testBed.create();
    await fixture.update();
    // The <label for> lookup runs in a microtask after the first render.
    await fixture.update();
    return fixture;
  }

  test('ariaLabel vira aria-label do combobox e da listbox', () async {
    final fixture = await create();
    final select = fixture.assertOnlyInstance.byLabel!;

    expect(combobox(fixture, 'by-label').getAttribute('aria-label'), 'Estado');
    expect(combobox(fixture, 'by-label').getAttribute('aria-labelledby'),
        isNull);
    expect(listbox(select).getAttribute('aria-label'), 'Estado',
        reason: 'a listbox do painel também precisa de nome');
  });

  test('ariaLabel chega ao combobox nas variantes addon e gatilho proprio',
      () async {
    final fixture = await create();

    final addon = combobox(fixture, 'addon');
    expect(addon.tagName.toLowerCase(), 'button');
    expect(addon.getAttribute('aria-label'), 'Estado (addon)');

    final custom = combobox(fixture, 'custom');
    expect(custom.tagName.toLowerCase(), 'div');
    expect(custom.getAttribute('aria-label'), 'Estado (gatilho próprio)');
  });

  test('ariaLabelledBy vira aria-labelledby e tem precedencia sobre ariaLabel',
      () async {
    final fixture = await create();
    await fixture.update((h) => h.ariaLabelledBy = 'rotulo-externo');
    final select = fixture.assertOnlyInstance.byLabel!;

    final trigger = combobox(fixture, 'by-label');
    expect(trigger.getAttribute('aria-labelledby'), 'rotulo-externo');
    expect(trigger.getAttribute('aria-label'), isNull,
        reason: 'aria-labelledby já vence aria-label; manter os dois confunde');
    expect(listbox(select).getAttribute('aria-labelledby'), 'rotulo-externo');
    expect(listbox(select).getAttribute('aria-label'), isNull);
  });

  test('sem nome nenhum, nao emite aria-label nem aria-labelledby', () async {
    final fixture = await create();
    await fixture.update((h) => h.ariaLabel = '');

    final trigger = combobox(fixture, 'by-label');
    expect(trigger.getAttribute('aria-label'), isNull);
    expect(trigger.getAttribute('aria-labelledby'), isNull);
  });

  test('inputId vai para o combobox e o label for da pagina o nomeia',
      () async {
    final fixture = await create();
    final select = fixture.assertOnlyInstance.native!;
    final trigger = combobox(fixture, 'native');
    final label =
        fixture.rootElement.querySelector('label[for="uf-field"]')!;

    expect(trigger.id, 'uf-field');
    expect(host(fixture, 'native').id, isNot('uf-field'),
        reason: 'o id não pode ficar repetido no host');
    expect((trigger as html.ButtonElement).labels, contains(label),
        reason: 'o botão é rotulável: o label for já o nomeia no navegador');
    expect(label.id, 'uf-field-label',
        reason: 'label sem id ganha <inputId>-label');
    expect(trigger.getAttribute('aria-labelledby'), 'uf-field-label');
    expect(listbox(select).getAttribute('aria-labelledby'), 'uf-field-label');
  });

  test('ariaLabel vence o label for do inputId', () async {
    final fixture = await create();
    await fixture.update((h) => h.nativeAriaLabel = 'Unidade federativa');

    final trigger = combobox(fixture, 'native');
    expect(trigger.getAttribute('aria-label'), 'Unidade federativa');
    expect(trigger.getAttribute('aria-labelledby'), isNull);
  });

  test('label for nomeia o gatilho proprio, que nao e rotulavel', () async {
    final fixture = await create();
    final trigger = combobox(fixture, 'native-custom');

    expect(trigger.id, 'uf-custom');
    expect(trigger.getAttribute('aria-labelledby'), 'rotulo-gatilho',
        reason: 'o label que já tem id é usado como está');
  });

  test('sem inputId o combobox recebe um id gerado e unico', () async {
    final fixture = await create();
    final first = combobox(fixture, 'by-label').id;
    final second = combobox(fixture, 'addon').id;
    expect(first, isNotEmpty);
    expect(second, isNotEmpty);
    expect(first, isNot(second));
  });

  test('autocomplete gera select nativo oculto com as opcoes', () async {
    final fixture = await create();
    final field = host(fixture, 'autofill')
        .querySelector('[data-label="li_select_autofill"]') as html.SelectElement;

    expect(field.getAttribute('autocomplete'), 'address-level1');
    expect(field.getAttribute('aria-hidden'), 'true');
    expect(field.tabIndex, -1);
    expect(field.options.map((o) => o.value).toList(),
        <String>['', 'ES', 'MG', 'RJ', 'SP']);
    expect(field.options.map((o) => o.text).toList(),
        <String>['', 'Espírito Santo', 'Minas Gerais', 'Rio de Janeiro', 'São Paulo']);
    expect(field.options.last.disabled, isTrue);
    expect(field.getBoundingClientRect().width, lessThanOrEqualTo(1),
        reason: 'o campo nativo fica fora da vista');
  });

  test('preenchimento automatico do select oculto escolhe a opcao', () async {
    final fixture = await create();
    final field = host(fixture, 'autofill')
        .querySelector('[data-label="li_select_autofill"]') as html.SelectElement;

    await fixture.update((_) {
      field.value = 'RJ';
      field.dispatchEvent(html.Event('change', canBubble: true));
    });

    final hostComponent = fixture.assertOnlyInstance;
    expect(hostComponent.uf, 'RJ');
    expect(hostComponent.userChanges, <dynamic>['RJ'],
        reason: 'autofill conta como escolha do usuário');
    expect(combobox(fixture, 'autofill').text, contains('Rio de Janeiro'));
  });

  test('preenchimento com opcao desabilitada volta ao valor atual', () async {
    final fixture = await create();
    await fixture.update((h) => h.uf = 'MG');
    final field = host(fixture, 'autofill')
        .querySelector('[data-label="li_select_autofill"]') as html.SelectElement;

    await fixture.update((_) {
      field.value = 'SP';
      field.dispatchEvent(html.Event('change', canBubble: true));
    });

    expect(fixture.assertOnlyInstance.uf, 'MG');
    expect(field.value, 'MG');
  });

  test('autocomplete vazio ou off nao gera o select oculto', () async {
    final fixture = await create();
    html.Element? field() => host(fixture, 'autofill')
        .querySelector('[data-label="li_select_autofill"]');

    await fixture.update((h) => h.autocomplete = 'off');
    expect(field(), isNull);
    await fixture.update((h) => h.autocomplete = '');
    expect(field(), isNull);
  });
}
