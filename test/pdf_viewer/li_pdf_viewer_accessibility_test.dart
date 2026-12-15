// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/pdf_viewer/li_pdf_viewer_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;
import 'dart:js_util' as js_util;
import 'dart:typed_data';

import 'package:js/js.dart';

import 'package:limitless_ui/pdf_viewer.dart';
import 'package:limitless_ui/src/components/pdf_viewer/pdf_viewer_browser_bridge.dart';
import 'package:limitless_ui/src/components/pdf_viewer/pdf_viewer_pdfjs_bridge.dart';
import 'package:limitless_ui/src/components/pdf_viewer/pdfjs_bindings.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import '../support/key_events.dart';
import 'li_pdf_viewer_accessibility_test.template.dart' as ng;
import 'pdfjs_test_fakes.dart';

@Component(
  selector: 'pdf-viewer-a11y-test-host',
  template: '''
    <div style="height: 520px; width: 960px;">
      <li-pdf-viewer
          #viewer
          title="Documento de teste"
          [locale]="locale"
          [labels]="labels"
          [bytes]="bytes"
          [enablePanModeAction]="true"
          [enableGoToPageAction]="true"
          [enableFullscreenAction]="false"
          [enableDownloadAction]="false"
          [enablePrintAction]="false"
          [sidePanelOpen]="true"
          [sidePanelModalOnMobile]="false">
        <template liPdfViewerToolbarActions let-ctx>
          <select id="kb-select"><option>A</option><option>B</option></select>
          <div id="kb-editable" contenteditable="true" tabindex="0">nota</div>
          <div id="kb-listbox" role="listbox" tabindex="0">
            <div role="option">Item</div>
          </div>
        </template>
        <template liPdfViewerSidePanel let-ctx>
          <div id="kb-side-panel" tabindex="0">Painel</div>
        </template>
      </li-pdf-viewer>
    </div>
    <div style="height: 320px; width: 960px;">
      <li-pdf-viewer
          #second
          title="Segundo documento"
          [bytes]="bytes"
          [enableGoToPageAction]="true">
      </li-pdf-viewer>
    </div>
  ''',
  directives: [coreDirectives, liPdfViewerDirectives],
)
class PdfViewerA11yTestHostComponent {
  @ViewChild('viewer')
  LiPdfViewerComponent? viewer;

  @ViewChild('second')
  LiPdfViewerComponent? second;

  String locale = 'pt_BR';
  LiPdfViewerLabels labels = const LiPdfViewerLabels();
  Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
}

/// Bridge whose document never finishes loading, so the loading overlay
/// stays on screen.
class _PendingPdfJsBridge implements LiPdfViewerPdfJsBridge {
  final FakePdfJsBridge _delegate = FakePdfJsBridge(
    documentFactory: (_) => createFakePdfDocument(numPages: 1),
  );

  @override
  void configureWorker(String src) => _delegate.configureWorker(src);

  @override
  TextLayer createTextLayer(Map<String, dynamic> options) =>
      _delegate.createTextLayer(options);

  @override
  PDFDocumentLoadingTask getDocument(Map<String, dynamic> source) {
    final task = js_util.newObject();
    js_util.setProperty(task, 'cancel', allowInterop(() {}));
    js_util.setProperty(
      task,
      'promise',
      js_util.callConstructor(
        js_util.getProperty(html.window, 'Promise'),
        <Object>[allowInterop((dynamic resolve, dynamic reject) {})],
      ),
    );
    return task as dynamic;
  }
}

void main() {
  setUp(() {
    setLiPdfViewerPdfJsBridgeForTesting(
      FakePdfJsBridge(
        documentFactory: (_) => createFakePdfDocument(numPages: 3),
      ),
    );
  });

  tearDown(() {
    setLiPdfViewerBrowserBridgeForTesting(null);
    setLiPdfViewerPdfJsBridgeForTesting(null);
    return disposeAnyRunningTest();
  });

  final testBed = NgTestBed<PdfViewerA11yTestHostComponent>(
    ng.PdfViewerA11yTestHostComponentNgFactory,
  );

  Future<NgTestFixture<PdfViewerA11yTestHostComponent>> open() async {
    final fixture = await testBed.create();
    await _settle(fixture);
    return fixture;
  }

  html.Element documentArea(NgTestFixture<PdfViewerA11yTestHostComponent> f) =>
      f.rootElement.querySelector('li-pdf-viewer #viewerContainer')!;

  group('document area', () {
    test('e uma regiao nomeada em portugues por padrao', () async {
      final fixture = await open();
      final area = documentArea(fixture);

      expect(area.getAttribute('role'), 'region');
      expect(area.getAttribute('aria-label'), 'Documento PDF');
      expect(area.getAttribute('tabindex'), '0');
      expect(area.getAttribute('aria-busy'), isNull,
          reason: 'só fica ocupado enquanto o documento carrega');
    });

    test('segue o locale en quando os labels nao definem o nome', () async {
      final fixture = await open();
      await fixture.update((host) => host.locale = 'en');
      await _settle(fixture);

      expect(documentArea(fixture).getAttribute('aria-label'), 'PDF document');
    });

    test('labels da aplicacao vencem o locale', () async {
      final fixture = await open();
      await fixture.update((host) {
        host.locale = 'en';
        host.labels = LiPdfViewerLabels.portuguese;
      });
      await _settle(fixture);

      expect(documentArea(fixture).getAttribute('aria-label'), 'Documento PDF');
    });

    test('mostra o anel de foco quando recebe o foco pelo teclado', () async {
      final fixture = await open();
      final area = documentArea(fixture) as html.HtmlElement;
      area.focus();
      await _settle(fixture);

      expect(html.document.activeElement, area);
      expect(area.matches(':focus-visible'), isTrue,
          reason: 'foco por script sem clique antes conta como teclado');
      final style = area.getComputedStyle();
      expect(style.outlineStyle, 'solid',
          reason: 'o outline: none não pode ficar sem substituto');
      expect(style.outlineWidth, isNot('0px'));
    });

    test('fica aria-busy enquanto carrega', () async {
      setLiPdfViewerPdfJsBridgeForTesting(_PendingPdfJsBridge());
      final fixture = await open();
      expect(fixture.assertOnlyInstance.viewer!.isLoading, isTrue);

      expect(documentArea(fixture).getAttribute('aria-busy'), 'true');
    });
  });

  group('overlays', () {
    test('carregando e anunciado como status', () async {
      setLiPdfViewerPdfJsBridgeForTesting(_PendingPdfJsBridge());
      final fixture = await open();

      final overlay = fixture.rootElement
          .querySelector('li-pdf-viewer .li-pdf-viewer__overlay:not(.li-pdf-viewer__overlay--error):not(.li-pdf-viewer__overlay--empty)');
      expect(overlay, isNotNull);
      expect(overlay!.getAttribute('role'), 'status');
    });

    test('erro e anunciado como alerta', () async {
      setLiPdfViewerPdfJsBridgeForTesting(
        FakePdfJsBridge(
          documentFactory: (_) => createFakePdfDocument(numPages: 1),
          loadError: StateError('falhou'),
        ),
      );
      final fixture = await open();

      final overlay = fixture.rootElement
          .querySelector('li-pdf-viewer .li-pdf-viewer__overlay--error');
      expect(overlay, isNotNull);
      expect(overlay!.getAttribute('role'), 'alert');
      expect(overlay.text, contains('falhou'));
    });
  });

  group('pan mode toggle', () {
    test('expoe aria-pressed com nome constante', () async {
      final fixture = await open();
      final button = fixture.rootElement
          .querySelector('li-pdf-viewer .pdf-pan-mode-toggle') as html.ButtonElement;

      expect(button.getAttribute('aria-pressed'), 'false');
      expect(button.getAttribute('aria-label'), 'Modo pan');

      await fixture.update((_) => button.click());
      await _settle(fixture);

      expect(button.getAttribute('aria-pressed'), 'true');
      expect(button.getAttribute('aria-label'), 'Modo pan',
          reason: 'o estado vem do aria-pressed, não de um nome que muda');
    });

    test('nome em ingles com locale en', () async {
      final fixture = await open();
      await fixture.update((host) => host.locale = 'en');
      await _settle(fixture);
      final button = fixture.rootElement
          .querySelector('li-pdf-viewer .pdf-pan-mode-toggle')!;

      expect(button.getAttribute('aria-label'), 'Pan mode');
    });
  });

  group('go to page', () {
    test('ids por instancia e descricao ligada ao campo', () async {
      final fixture = await open();
      final host = fixture.assertOnlyInstance;
      final first = host.viewer!;
      final second = host.second!;

      expect(first.goToPageInputId, isNot(second.goToPageInputId));
      expect(first.goToPageHintId, isNot(second.goToPageHintId));

      first.openGoToPageModal();
      await _settle(fixture);
      final input = await _waitForElement('#${first.goToPageInputId}')
          as html.InputElement;
      final hint = html.document.getElementById(first.goToPageHintId);

      expect(hint, isNotNull);
      expect(input.getAttribute('aria-describedby'), first.goToPageHintId);
      final label = html.document
          .querySelector('label[for="${first.goToPageInputId}"]');
      expect(label, isNotNull);
      expect(html.document.querySelectorAll('#pdfGoToPageInput'), isEmpty,
          reason: 'o id fixo colidia entre dois visualizadores');
    });
  });

  group('teclado', () {
    test('seta para baixo na area do documento vai para a proxima pagina',
        () async {
      final fixture = await open();
      final viewer = fixture.assertOnlyInstance.viewer!;
      expect(viewer.currentPage, 1);

      await fixture
          .update((_) => documentArea(fixture).dispatchEvent(liKeyEvent('ArrowDown')));
      await _settle(fixture);

      expect(viewer.currentPage, 2);
    });

    for (final id in <String>[
      'kb-select',
      'kb-editable',
      'kb-listbox',
      'kb-side-panel',
    ]) {
      test('setas e PageDown em #$id nao trocam a pagina', () async {
        final fixture = await open();
        final viewer = fixture.assertOnlyInstance.viewer!;
        final target = fixture.rootElement.querySelector('#$id');
        expect(target, isNotNull, reason: id);

        for (final key in <String>['ArrowDown', 'PageDown']) {
          await fixture.update((_) => target!.dispatchEvent(liKeyEvent(key)));
          await _settle(fixture);
        }

        expect(viewer.currentPage, 1, reason: '$id usa as próprias teclas');
      });
    }

    test('seta no gatilho do zoom nao troca a pagina', () async {
      final fixture = await open();
      final viewer = fixture.assertOnlyInstance.viewer!;
      final trigger =
          fixture.rootElement.querySelector('li-pdf-viewer .pdf-zoom-trigger');
      expect(trigger, isNotNull);

      await fixture.update((_) => trigger!.dispatchEvent(liKeyEvent('ArrowDown')));
      await _settle(fixture);

      expect(viewer.currentPage, 1);
    });

    test('tecla ja tratada por um filho nao troca a pagina', () async {
      final fixture = await open();
      final viewer = fixture.assertOnlyInstance.viewer!;
      final area = documentArea(fixture);
      final sub = area.onKeyDown.listen((event) => event.preventDefault());

      await fixture.update((_) => area.dispatchEvent(liKeyEvent('ArrowDown')));
      await _settle(fixture);
      await sub.cancel();

      expect(viewer.currentPage, 1);
    });
  });
}

Future<void> _settle(
  NgTestFixture<PdfViewerA11yTestHostComponent> fixture,
) async {
  await fixture.update((_) {});
  await _nextAnimationFrame();
  await _nextAnimationFrame();
  await fixture.update((_) {});
}

Future<void> _nextAnimationFrame() {
  final completer = Completer<void>();
  html.window.requestAnimationFrame((_) {
    completer.complete();
  });
  return completer.future;
}

Future<html.Element> _waitForElement(String selector,
    {int maxFrames = 20}) async {
  for (var attempt = 0; attempt < maxFrames; attempt++) {
    final element = html.document.body?.querySelector(selector);
    if (element != null) {
      return element;
    }
    await _nextAnimationFrame();
  }
  throw StateError('Elemento não encontrado: $selector');
}
