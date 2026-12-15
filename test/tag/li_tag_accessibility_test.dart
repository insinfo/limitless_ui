// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/tag/li_tag_accessibility_test.dart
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
import 'li_tag_accessibility_test.template.dart' as ng;

@Component(
  selector: 'li-tag-a11y-host',
  template: '''
    <div style="width: 360px">
      <li-tag-filter
          #filter
          [locale]="locale"
          [dataSource]="tags"
          labelKey="nome"
          valueKey="id"
          colorKey="cor"
          [showReloadButton]="true"
          [(ngModel)]="selectedIds">
      </li-tag-filter>
      <button id="after-filter" type="button">Depois</button>

      <li-tag-manager
          #manager
          [locale]="locale"
          [dataSource]="tags"
          labelKey="nome"
          valueKey="id"
          colorKey="cor"
          [showReloadButton]="true"
          [selectedValues]="managerSelected"
          (currentValueChange)="managerSelected = \$event">
      </li-tag-manager>

      <li-tag-editor
          [locale]="locale"
          [value]="editorValue"
          labelKey="nome"
          colorKey="cor">
      </li-tag-editor>
    </div>
  ''',
  directives: [
    coreDirectives,
    formDirectives,
    LiTagFilterComponent,
    LiTagManagerComponent,
    LiTagEditorComponent,
  ],
)
class TagA11yHostComponent {
  @ViewChild('filter')
  LiTagFilterComponent? filter;

  @ViewChild('manager')
  LiTagManagerComponent? manager;

  String locale = 'pt_BR';
  List<dynamic> selectedIds = <dynamic>[1, 2];
  List<dynamic> managerSelected = <dynamic>[1];
  Map<String, dynamic> editorValue = <String, dynamic>{
    'nome': 'Urgente',
    'cor': '#f4511e',
  };

  final List<Map<String, dynamic>> tags = <Map<String, dynamic>>[
    <String, dynamic>{'id': 1, 'nome': 'Aguardar', 'cor': '#f4511e'},
    <String, dynamic>{'id': 2, 'nome': 'Apoio', 'cor': '#43a047'},
    <String, dynamic>{'id': 3, 'nome': 'Assessoria', 'cor': '#d81b60'},
  ];
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed =
      NgTestBed<TagA11yHostComponent>(ng.TagA11yHostComponentNgFactory);

  group('li-tag-filter', () {
    html.ButtonElement triggerOf(NgTestFixture<TagA11yHostComponent> f) =>
        f.rootElement.querySelector('.li-tag-filter__button')
            as html.ButtonElement;

    html.Element panelOf(NgTestFixture<TagA11yHostComponent> f) =>
        f.assertOnlyInstance.filter!.dropdownContainerElement!;

    test('nada interativo aninhado no combobox', () async {
      final fixture = await testBed.create();
      await _settle(fixture);
      final trigger = triggerOf(fixture);
      expect(trigger.getAttribute('role'), 'combobox');
      expect(trigger.querySelectorAll('[role="button"]'), isEmpty,
          reason: 'botão dentro de botão não recebe foco nem é lido');
      for (final remove in trigger
          .querySelectorAll('.li-tag-filter__remove, .dropdown-clear')) {
        expect(remove.getAttribute('aria-hidden'), 'true');
      }
      expect(
          fixture.rootElement
              .querySelector('.li-tag-filter__remove')!
              .getAttribute('title'),
          'Remover Aguardar');
    });

    test('Backspace remove a ultima etiqueta e Delete limpa tudo', () async {
      final fixture = await testBed.create();
      await _settle(fixture);
      final trigger = triggerOf(fixture);

      await fixture.update((_) => trigger.dispatchEvent(liKeyEvent('Backspace')));
      await _settle(fixture);
      expect(fixture.assertOnlyInstance.selectedIds, <dynamic>[1]);

      await fixture.update((_) => trigger.dispatchEvent(liKeyEvent('Delete')));
      await _settle(fixture);
      expect(fixture.assertOnlyInstance.selectedIds, isEmpty);
    });

    test('opcoes fora do Tab; setas, Home/End e Enter pelo activedescendant',
        () async {
      final fixture = await testBed.create();
      await _settle(fixture);
      final trigger = triggerOf(fixture);

      await fixture.update((_) => trigger.click());
      await _settle(fixture);
      final panel = panelOf(fixture);
      final search = panel.querySelector('input')!;
      final options = panel.querySelectorAll('[role="option"]');
      for (final option in options) {
        expect(option.getAttribute('tabindex'), '-1');
      }
      expect(html.document.activeElement, same(search));

      await fixture.update((_) => search.dispatchEvent(liKeyEvent('ArrowDown')));
      await _settle(fixture);
      expect(search.getAttribute('aria-activedescendant'), options[0].id);

      await fixture.update((_) => search.dispatchEvent(liKeyEvent('End')));
      await _settle(fixture);
      expect(search.getAttribute('aria-activedescendant'), options[2].id);

      await fixture.update((_) => search.dispatchEvent(liKeyEvent('Enter')));
      await _settle(fixture);
      expect(fixture.assertOnlyInstance.selectedIds, containsAll(<int>[1, 2, 3]));
      expect(options[2].getAttribute('aria-selected'), 'true');

      await fixture.update((_) => search.dispatchEvent(liKeyEvent('Home')));
      await _settle(fixture);
      expect(search.getAttribute('aria-activedescendant'), options[0].id);
    });

    test('busca e recarregar com nome; regiao viva com resultado', () async {
      final fixture = await testBed.create();
      await _settle(fixture);
      await fixture.update((_) => triggerOf(fixture).click());
      await _settle(fixture);
      final panel = panelOf(fixture);
      final search = panel.querySelector('input') as html.InputElement;
      expect(search.getAttribute('aria-label'), 'Buscar etiquetas');
      expect(panel.querySelector('[data-label="li_tf_reload"]')!
          .getAttribute('aria-label'), 'Recarregar etiquetas');

      await fixture.update((_) {
        search.value = 'zzz';
        search.dispatchEvent(html.Event('input', canBubble: true));
      });
      await _settle(fixture);
      final status = panel.querySelector('[role="status"]');
      expect(status, isNotNull);
      expect(status!.text!.trim(), 'Nenhuma etiqueta encontrada.');

      await fixture.update((_) {
        search.value = 'apo';
        search.dispatchEvent(html.Event('input', canBubble: true));
      });
      await _settle(fixture);
      expect(status.text!.trim(), '1 resultado');
    });

    test('textos em ingles', () async {
      final fixture = await testBed.create();
      await fixture.update((host) => host.locale = 'en');
      await _settle(fixture);
      expect(
          fixture.rootElement
              .querySelector('.li-tag-filter__remove')!
              .getAttribute('title'),
          'Remove Aguardar');
      await fixture.update((_) => triggerOf(fixture).click());
      await _settle(fixture);
      final panel = panelOf(fixture);
      expect(panel.querySelector('input')!.getAttribute('aria-label'),
          'Search tags');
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
      final trigger = triggerOf(fixture);
      await fixture.update((_) => trigger.click());
      await _settle(fixture);
      final search = panelOf(fixture).querySelector('input')!;
      await fixture.update((_) => search.dispatchEvent(liKeyEvent('Escape')));
      await _settle(fixture);
      expect(trigger.getAttribute('aria-expanded'), 'false');
      expect(html.document.activeElement, same(trigger));
      expect(documentEscapes, 0);
    });

    test('foco que sai do painel fecha', () async {
      final fixture = await testBed.create();
      await _settle(fixture);
      final trigger = triggerOf(fixture);
      final after = fixture.rootElement.querySelector('#after-filter')!;
      await fixture.update((_) => trigger.click());
      await _settle(fixture);
      await fixture.update((_) => after.focus());
      await _settle(fixture);
      expect(trigger.getAttribute('aria-expanded'), 'false');
      expect(html.document.activeElement, same(after));
    });
  });

  group('li-tag-manager', () {
    test('itens selecionaveis sao checkbox com teclado', () async {
      final fixture = await testBed.create();
      await _settle(fixture);
      final rows = fixture.rootElement
          .querySelectorAll('.li-tag-manager__item-main')
          .toList();
      expect(rows[0].getAttribute('role'), 'checkbox');
      expect(rows[0].getAttribute('aria-checked'), 'true');
      expect(rows[1].getAttribute('aria-checked'), 'false');
      expect(rows[1].getAttribute('tabindex'), '0');

      await fixture.update((_) => rows[1].dispatchEvent(liKeyEvent(' ')));
      await _settle(fixture);
      expect(fixture.assertOnlyInstance.managerSelected,
          containsAll(<int>[1, 2]));
      expect(rows[1].getAttribute('aria-checked'), 'true');

      await fixture.update((_) => rows[1].dispatchEvent(liKeyEvent('Enter')));
      await _settle(fixture);
      expect(fixture.assertOnlyInstance.managerSelected, <dynamic>[1]);
    });

    test('botoes so de icone e busca tem nome em pt_BR', () async {
      final fixture = await testBed.create();
      await _settle(fixture);
      final manager = fixture.rootElement.querySelector('li-tag-manager')!;
      final actions = manager
          .querySelectorAll('.li-tag-manager__action-button')
          .toList();
      expect(actions[0].getAttribute('aria-label'), 'Editar Aguardar');
      expect(actions[1].getAttribute('aria-label'), 'Excluir Aguardar');
      expect(
          manager
              .querySelector('.li-tag-manager__toolbar .btn-icon')!
              .getAttribute('aria-label'),
          'Recarregar etiquetas');
      expect(
          manager
              .querySelector('.li-tag-manager__toolbar input')!
              .getAttribute('aria-label'),
          'Buscar etiquetas');
    });

    test('botoes em ingles', () async {
      final fixture = await testBed.create();
      await fixture.update((host) => host.locale = 'en');
      await _settle(fixture);
      final manager = fixture.rootElement.querySelector('li-tag-manager')!;
      final actions = manager
          .querySelectorAll('.li-tag-manager__action-button')
          .toList();
      expect(actions[0].getAttribute('aria-label'), 'Edit Aguardar');
      expect(actions[1].getAttribute('aria-label'), 'Delete Aguardar');
    });

    test('entrar na edicao foca o nome; voltar devolve ao botao editar',
        () async {
      final fixture = await testBed.create();
      await _settle(fixture);
      final manager = fixture.rootElement.querySelector('li-tag-manager')!;
      final edit =
          manager.querySelectorAll('.li-tag-manager__action-button')[2];
      await fixture.update((_) {
        edit.focus();
        edit.click();
      });
      await _settle(fixture);
      final nameInput = manager.querySelector('.li-tag-manager__editor input');
      expect(html.document.activeElement, same(nameInput));

      final back = manager.querySelector('.li-tag-manager__back')!;
      expect(back.getAttribute('aria-label'), 'Voltar');
      await fixture.update((_) => back.click());
      await _settle(fixture);
      final editAgain =
          manager.querySelectorAll('.li-tag-manager__action-button')[2];
      expect(html.document.activeElement, same(editAgain));
    });

    test('lista vazia anunciada por role=status', () async {
      final fixture = await testBed.create();
      await _settle(fixture);
      final manager = fixture.rootElement.querySelector('li-tag-manager')!;
      final search = manager.querySelector('.li-tag-manager__toolbar input')
          as html.InputElement;
      await fixture.update((_) {
        search.value = 'zzz';
        search.dispatchEvent(html.Event('input', canBubble: true));
      });
      await _settle(fixture);
      final status = manager.querySelector('[role="status"]');
      expect(status, isNotNull);
      expect(status!.text!.trim(), 'Nenhuma etiqueta encontrada.');
    });
  });

  group('li-tag-editor', () {
    test('rotulos ligados aos campos e paleta com nome e estado', () async {
      final fixture = await testBed.create();
      await _settle(fixture);
      final editor = fixture.rootElement.querySelector('li-tag-editor')!;
      final labels = editor.querySelectorAll('label').toList();
      final inputs = editor.querySelectorAll('input').toList();
      expect(labels[0].getAttribute('for'), inputs[0].id);
      expect(inputs[0].id, isNotEmpty);
      expect(labels[1].getAttribute('for'), inputs[1].id);

      final palette = editor.querySelector('.li-tag-editor__palette')!;
      expect(palette.getAttribute('role'), 'group');
      expect(palette.getAttribute('aria-labelledby'), labels[1].id);
      final swatches = palette.querySelectorAll('button').toList();
      final selected = swatches.where(
          (swatch) => swatch.getAttribute('aria-pressed') == 'true');
      expect(selected, hasLength(1));
      expect(selected.single.getAttribute('aria-label'), contains('#f4511e'));
      expect(
          swatches.every((swatch) =>
              swatch.getAttribute('aria-pressed') == 'true' ||
              swatch.getAttribute('aria-pressed') == 'false'),
          isTrue);
    });

    test('nome da cor em ingles', () async {
      final fixture = await testBed.create();
      await fixture.update((host) => host.locale = 'en');
      await _settle(fixture);
      final swatch = fixture.rootElement
          .querySelector('li-tag-editor .li-tag-editor__palette button')!;
      expect(swatch.getAttribute('aria-label'), startsWith('Color '));
    });
  });
}

Future<void> _settle(NgTestFixture<TagA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 40));
  await fixture.update((_) {});
  await Future<void>.delayed(const Duration(milliseconds: 40));
  await fixture.update((_) {});
}
