// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/quill_text_editor/li_quill_text_editor_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;

import 'package:limitless_ui/quill_text_editor.dart';
import 'package:limitless_ui/src/components/quill_text_editor/quill_text_editor_bridge.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_quill_text_editor_accessibility_test.template.dart' as ng;
import 'quill_test_fakes.dart';

@Component(
  selector: 'li-quill-a11y-test-host',
  template: '''
    <label id="ext-label">Parecer</label>
    <p id="ext-help">Até 2000 caracteres.</p>
    <li-quill-text-editor
        #editor
        [locale]="locale"
        [labels]="labels"
        [ariaLabel]="ariaLabel"
        [ariaLabelledBy]="ariaLabelledBy"
        [describedBy]="describedBy"
        [readOnly]="readOnly"
        [placeholder]="placeholder"
        [toolbarVisible]="toolbarVisible"
        [toolbarActions]="toolbarActions">
    </li-quill-text-editor>
  ''',
  directives: [coreDirectives, liQuillTextEditorDirectives],
)
class QuillA11yTestHostComponent {
  @ViewChild('editor')
  LiQuillTextEditorComponent? editor;

  String locale = 'pt_BR';
  LiQuillTextEditorLabels? labels;
  String? ariaLabel;
  String? ariaLabelledBy;
  String? describedBy;
  bool readOnly = false;
  String placeholder = '';
  bool toolbarVisible = true;

  final List<LiQuillToolbarAction> toolbarActions = <LiQuillToolbarAction>[
    const LiQuillToolbarAction(
      id: 'icon-only',
      iconClass: 'ph ph-signature',
      title: 'Inserir assinatura',
    ),
    const LiQuillToolbarAction(
      id: 'with-label',
      iconClass: 'ph ph-eye',
      label: 'Visualizar',
      title: 'Visualizar documento',
    ),
  ];
}

void main() {
  tearDown(() {
    setLiQuillTextEditorBridgeForTesting(null);
    return disposeAnyRunningTest();
  });

  final testBed = NgTestBed<QuillA11yTestHostComponent>(
    ng.QuillA11yTestHostComponentNgFactory,
  );

  Future<NgTestFixture<QuillA11yTestHostComponent>> open(
      {bool mimicQuillPickers = false}) async {
    setLiQuillTextEditorBridgeForTesting(
      FakeLiQuillTextEditorBridge(mimicQuillPickers: mimicQuillPickers),
    );
    final fixture = await testBed.create();
    await _settle(fixture);
    return fixture;
  }

  html.Element editingArea(NgTestFixture<QuillA11yTestHostComponent> f) =>
      f.rootElement.querySelector('.ql-editor')!;

  html.Element toolbar(NgTestFixture<QuillA11yTestHostComponent> f) =>
      f.rootElement.querySelector('.li-quill-text-editor__toolbar')!;

  group('area de edicao', () {
    test('e um textbox multilinha com nome em portugues por padrao', () async {
      final fixture = await open();
      final area = editingArea(fixture);

      expect(area.getAttribute('role'), 'textbox');
      expect(area.getAttribute('aria-multiline'), 'true');
      expect(area.getAttribute('aria-label'), 'Editor de texto');
      expect(area.getAttribute('aria-labelledby'), isNull);
      expect(area.getAttribute('aria-describedby'), isNull);
      expect(area.getAttribute('aria-readonly'), isNull);
    });

    test('nome padrao em ingles com locale en', () async {
      final fixture = await open();
      await fixture.update((host) => host.locale = 'en');
      await _settle(fixture);

      expect(editingArea(fixture).getAttribute('aria-label'), 'Text editor');
    });

    test('ariaLabel da aplicacao vence o texto do locale', () async {
      final fixture = await open();
      await fixture.update((host) => host.ariaLabel = 'Parecer técnico');
      await _settle(fixture);

      expect(editingArea(fixture).getAttribute('aria-label'), 'Parecer técnico');
    });

    test('ariaLabelledBy liga o rotulo visivel e dispensa o aria-label',
        () async {
      final fixture = await open();
      await fixture.update((host) => host.ariaLabelledBy = 'ext-label');
      await _settle(fixture);
      final area = editingArea(fixture);

      expect(area.getAttribute('aria-labelledby'), 'ext-label');
      expect(area.getAttribute('aria-label'), isNull);
    });

    test('describedBy, readOnly e placeholder chegam ao ql-editor', () async {
      final fixture = await open();
      await fixture.update((host) {
        host.describedBy = 'ext-help';
        host.readOnly = true;
        host.placeholder = 'Escreva o parecer';
      });
      await _settle(fixture);
      final area = editingArea(fixture);

      expect(area.getAttribute('aria-describedby'), 'ext-help');
      expect(area.getAttribute('aria-readonly'), 'true');
      expect(area.getAttribute('aria-placeholder'), 'Escreva o parecer');
    });

    test('o erro entra no aria-describedby junto da descricao da aplicacao',
        () async {
      final fixture = await open();
      final editor = fixture.assertOnlyInstance.editor!;
      await fixture.update((host) => host.describedBy = 'ext-help');
      await _settle(fixture);

      editor.errorMessage = 'falhou';
      expect(editor.resolvedEditorDescribedBy, 'ext-help ${editor.errorId}');
    });
  });

  group('barra de ferramentas', () {
    test('e um toolbar nomeado em portugues por padrao', () async {
      final fixture = await open();
      final bar = toolbar(fixture);

      expect(bar.getAttribute('role'), 'toolbar');
      expect(bar.getAttribute('aria-label'), 'Formatação');
    });

    test('nome em ingles com locale en', () async {
      final fixture = await open();
      await fixture.update((host) => host.locale = 'en');
      await _settle(fixture);

      expect(toolbar(fixture).getAttribute('aria-label'), 'Formatting');
    });

    test('labels da aplicacao vencem o locale', () async {
      final fixture = await open();
      await fixture.update((host) => host.labels = LiQuillTextEditorLabels.english);
      await _settle(fixture);

      expect(toolbar(fixture).getAttribute('aria-label'), 'Formatting');
      expect(editingArea(fixture).getAttribute('aria-label'), 'Text editor');
    });

    test('escondida perde o papel e o nome', () async {
      final fixture = await open();
      await fixture.update((host) => host.toolbarVisible = false);
      await _settle(fixture);
      final bar = toolbar(fixture);

      expect(bar.getAttribute('role'), isNull);
      expect(bar.getAttribute('aria-label'), isNull);
      expect(bar.getAttribute('aria-hidden'), 'true');
    });

    test('botoes so de icone tem aria-label e estado aria-pressed inicial',
        () async {
      final fixture = await open();
      final bold = fixture.rootElement.querySelector('button.ql-bold')!;
      final clean = fixture.rootElement.querySelector('button.ql-clean')!;

      expect(bold.getAttribute('aria-label'), 'Bold');
      expect(bold.getAttribute('aria-pressed'), 'false');
      expect(clean.getAttribute('aria-label'), 'Clear formatting');
      expect(clean.getAttribute('aria-pressed'), isNull,
          reason: 'limpar formatação é ação, não alternância');
    });

    test('acao personalizada so de icone usa o title como nome', () async {
      final fixture = await open();
      final actions = fixture.rootElement
          .querySelectorAll('.li-quill-text-editor__toolbar-action');
      final iconOnly = actions.firstWhere(
          (button) => button.getAttribute('title') == 'Inserir assinatura');
      final withLabel = actions.firstWhere(
          (button) => button.getAttribute('title') == 'Visualizar documento');

      expect(iconOnly.getAttribute('aria-label'), 'Inserir assinatura');
      expect(withLabel.getAttribute('aria-label'), isNull,
          reason: 'o texto visível já dá o nome');
    });

    test('seletores e pickers do Quill recebem o nome do title', () async {
      final fixture = await open(mimicQuillPickers: true);
      final selects = toolbar(fixture).querySelectorAll('select');
      expect(selects, isNotEmpty);

      for (final select in selects) {
        final title = select.getAttribute('title');
        expect(select.getAttribute('aria-label'), title);
        final pickerLabel =
            select.previousElementSibling!.querySelector('.ql-picker-label')!;
        expect(pickerLabel.getAttribute('aria-label'), title,
            reason: 'o Quill esconde o select e mostra o picker sem nome');
      }
    });
  });

  group('erro', () {
    test('e anunciado como alerta com id proprio', () async {
      setLiQuillTextEditorBridgeForTesting(
        FakeLiQuillTextEditorBridge(isQuillAvailable: false),
      );
      final fixture = await testBed.create();
      await _settle(fixture);
      final editor = fixture.assertOnlyInstance.editor!;

      final error =
          fixture.rootElement.querySelector('.li-quill-text-editor__error');
      expect(error, isNotNull);
      expect(error!.getAttribute('role'), 'alert');
      expect(error.id, editor.errorId);
    });
  });
}

Future<void> _settle(NgTestFixture<QuillA11yTestHostComponent> fixture) async {
  await fixture.update((_) {});
  await Future<void>.delayed(Duration.zero);
  await fixture.update((_) {});
}
