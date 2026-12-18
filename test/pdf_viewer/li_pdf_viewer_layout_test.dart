// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/pdf_viewer/li_pdf_viewer_layout_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;
import 'dart:js_util' as js_util;
import 'dart:typed_data';

import 'package:limitless_ui/pdf_viewer.dart';
import 'package:limitless_ui/src/components/pdf_viewer/pdf_viewer_browser_bridge.dart';
import 'package:limitless_ui/src/components/pdf_viewer/pdf_viewer_pdfjs_bridge.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_pdf_viewer_layout_test.template.dart' as ng;
import 'pdf_viewer_browser_test_fakes.dart';
import 'pdfjs_test_fakes.dart';

/// Height and scroll of the document area, its scrollbar, page rotation and
/// the size of the pages not rendered yet.
@Component(
  selector: 'pdf-viewer-layout-test-host',
  template: '''
    <div id="viewer-slot" style="height: 600px; width: 900px;">
      <li-pdf-viewer
          #viewer
          title="Layout"
          [bytes]="bytes"
          [enableRotateAction]="true"
          (documentLoaded)="loaded.add(\$event)">
      </li-pdf-viewer>
    </div>
  ''',
  directives: [coreDirectives, liPdfViewerDirectives],
)
class PdfViewerLayoutTestHostComponent {
  @ViewChild('viewer')
  LiPdfViewerComponent? viewer;

  Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);
  final List<int> loaded = <int>[];
}

/// The Limitless variables the viewer colours come from.
const String _themeVariables = '''
:root {
  --white: #fff;
  --dark: #252b36;
  --body-bg: #f1f4f9;
  --border-color: #d1d5db;
}
''';

/// A page stylesheet hostile to the viewer scrollbar, like the SALI portal
/// one: thin dark bars everywhere.
const String _hostileScrollbars = '''
* {
  scrollbar-width: thin;
  scrollbar-color: rgba(0, 0, 0, 0.15) transparent;
}
::-webkit-scrollbar { width: 6px; height: 6px; }
::-webkit-scrollbar-thumb { background-color: rgba(0, 0, 0, 0.15); }
''';

void main() {
  final styles = <html.StyleElement>[];

  void usePageCss(String css) {
    final style = html.StyleElement()..text = css;
    html.document.head!.append(style);
    styles.add(style);
  }

  void useDocument({int numPages = 40, int pageRotate = 0}) {
    setLiPdfViewerBrowserBridgeForTesting(FakePdfViewerBrowserBridge());
    setLiPdfViewerPdfJsBridgeForTesting(FakePdfJsBridge(
      documentFactory: (_) => createFakePdfDocument(
        numPages: numPages,
        pageRotate: pageRotate,
      ),
    ));
  }

  setUp(() => usePageCss(_themeVariables));

  tearDown(() {
    for (final style in styles) {
      style.remove();
    }
    styles.clear();
    setLiPdfViewerBrowserBridgeForTesting(null);
    setLiPdfViewerPdfJsBridgeForTesting(null);
    return disposeAnyRunningTest();
  });

  final testBed = NgTestBed<PdfViewerLayoutTestHostComponent>(
    ng.PdfViewerLayoutTestHostComponentNgFactory,
  );

  Future<NgTestFixture<PdfViewerLayoutTestHostComponent>> load() async {
    final fixture = await testBed.create();
    await _settle(fixture);
    expect(fixture.assertOnlyInstance.loaded, isNotEmpty,
        reason: 'the fake document must have loaded');
    return fixture;
  }

  group('document area', () {
    test('has the height of the viewer and scrolls the document', () async {
      useDocument();
      await load();

      final container = _viewerContainer();
      final stack = html.document.querySelector('.li-pdf-viewer__stack')!;
      final toolbar = html.document.querySelector('#toolbarContainer')!;

      expect(container.clientHeight, greaterThan(0));
      expect(container.offsetHeight, stack.clientHeight,
          reason: 'the document area fills the stack');
      expect(container.offsetHeight + toolbar.offsetHeight, closeTo(600, 2),
          reason: 'toolbar + document area = the 600 px of the slot');
      expect(container.scrollHeight, greaterThan(container.clientHeight),
          reason: 'forty pages do not fit: the area must scroll');

      container.scrollTop = 1500;
      expect(container.scrollTop, 1500,
          reason: 'the area itself scrolls, not the page around it');
    });

    test('keeps its height on a narrow (phone) screen', () async {
      useDocument();
      await load();

      // The media queries follow the width of the window, so the rendered
      // viewer is copied, with every stylesheet of the page, into a 390 px
      // iframe. The defect was pure CSS: below 768 px the content shell
      // became `display: block`, the stack lost its height and the document
      // area grew to the size of the whole PDF, cut by the host.
      final phone = await _PhoneFrame.open(
        html.document.querySelector('#viewer-slot')!,
      );
      try {
        expect(phone.display('#toolbarViewerMiddle'), 'none',
            reason: 'the phone layout of the viewer is active in the frame');
        expect(phone.display('.li-pdf-viewer__content-shell'), 'flex');

        final containerHeight = phone.number('#viewerContainer', 'offsetHeight');
        final stackHeight =
            phone.number('.li-pdf-viewer__stack', 'clientHeight');
        final toolbarHeight = phone.number('#toolbarContainer', 'offsetHeight');
        expect(containerHeight, stackHeight);
        expect(containerHeight + toolbarHeight, closeTo(600, 2),
            reason: 'the document area ends where the viewer ends');
        expect(phone.number('#viewerContainer', 'scrollHeight'),
            greaterThan(phone.number('#viewerContainer', 'clientHeight')));

        phone.setNumber('#viewerContainer', 'scrollTop', 1200);
        expect(phone.number('#viewerContainer', 'scrollTop'), 1200,
            reason: 'the rest of the PDF is reachable by scrolling');
      } finally {
        phone.close();
      }
    });
  });

  group('scrollbar', () {
    test('is light and full width over the dark area, whatever the page says',
        () async {
      usePageCss(_hostileScrollbars);
      useDocument();
      await load();

      final style = _viewerContainer().getComputedStyle();
      expect(style.getPropertyValue('scrollbar-color'),
          startsWith('rgba(255, 255, 255, 0.55)'),
          reason: 'the viewer thumb, not the dark one of the page');
      expect(style.getPropertyValue('scrollbar-width'), 'auto');

      // Where the browser draws scrollbars at all (headless runs may hide
      // them), the viewer bar is wider than the 6 px of the page.
      final reference = html.DivElement()
        ..style.width = '100px'
        ..style.height = '100px'
        ..style.overflow = 'scroll';
      html.document.body!.append(reference);
      final pageBar = reference.offsetWidth - reference.clientWidth;
      reference.remove();
      final container = _viewerContainer();
      final viewerBar = container.offsetWidth - container.clientWidth;
      if (pageBar > 0) {
        expect(viewerBar, greaterThan(pageBar));
      }
    });
  });

  group('pages', () {
    test('not rendered yet follow the zoom instead of 816x1056 px', () async {
      useDocument(numPages: 40);
      final fixture = await load();
      final viewer = fixture.assertOnlyInstance.viewer!;

      await fixture.update((_) => viewer.onScaleDropdownChange('0.5'));
      await _settle(fixture);

      final pages = html.document.querySelectorAll('.page');
      final first = pages.first.getBoundingClientRect();
      final last = pages.last.getBoundingClientRect();
      expect(first.width, closeTo(612 * 0.5, 1));
      expect(last.width, closeTo(first.width, 1),
          reason: 'page 40 is not loaded, but has the size of page 1');
      expect(last.height, closeTo(first.height, 1));
    });

    test('honour the /Rotate of the PDF and add the viewer rotation',
        () async {
      useDocument(numPages: 2, pageRotate: 90);
      final fixture = await load();
      final viewer = fixture.assertOnlyInstance.viewer!;

      final page = html.document.querySelector('.page')!;
      expect(page.offsetWidth, greaterThan(page.offsetHeight),
          reason: 'a 612x792 page stored with /Rotate 90 is landscape');
      final info = await viewer.getPageInfo(1);
      expect(info.rotation, 90);
      expect(info.width, 792);

      await fixture.update((_) => viewer.rotate());
      await _settle(fixture);
      expect(page.offsetWidth, lessThan(page.offsetHeight),
          reason: '90 of the PDF + 90 of the viewer = 180: portrait');
    });

    test('fit the width of the area with "page-width"', () async {
      useDocument(numPages: 3);
      final fixture = await load();
      final viewer = fixture.assertOnlyInstance.viewer!;

      await fixture.update((_) => viewer.onScaleDropdownChange('page-width'));
      await _settle(fixture);

      final container = _viewerContainer();
      final page = html.document.querySelector('.page')!;
      expect(page.offsetWidth, lessThanOrEqualTo(container.clientWidth));
      expect(page.offsetWidth, greaterThan(container.clientWidth - 40));
      expect(container.scrollWidth, lessThanOrEqualTo(container.clientWidth),
          reason: 'no horizontal scroll at page width');
    });
  });
}

html.Element _viewerContainer() =>
    html.document.querySelector('#viewerContainer')!;

/// A same-origin iframe 390 px wide with a static copy of [slot] and every
/// stylesheet of the page. Read through `js_util`, since the elements belong
/// to another document.
class _PhoneFrame {
  _PhoneFrame._(this._frame, this._window, this._document);

  final html.IFrameElement _frame;
  final Object _window;
  final Object _document;

  static Future<_PhoneFrame> open(html.Element slot) async {
    final css = html.document
        .querySelectorAll('style')
        .map((style) => style.text ?? '')
        .join('\n');
    final frame = html.IFrameElement()
      ..style.width = '390px'
      ..style.height = '700px'
      ..style.border = '0'
      ..srcdoc = '<!DOCTYPE html><html><head><style>$css</style></head>'
          '<body style="margin:0">${slot.outerHtml}</body></html>';
    final loaded = frame.onLoad.first;
    html.document.body!.append(frame);
    await loaded;
    final window = js_util.getProperty<Object>(frame, 'contentWindow');
    final document = js_util.getProperty<Object>(frame, 'contentDocument');
    // The copy keeps the 900 px of the slot; the phone gives it its width.
    final copy = js_util.callMethod<Object>(
        document, 'querySelector', <Object>['#viewer-slot']);
    js_util.setProperty(
        js_util.getProperty<Object>(copy, 'style'), 'width', '390px');
    return _PhoneFrame._(frame, window, document);
  }

  Object _element(String selector) {
    final element = js_util.callMethod<Object?>(
        _document, 'querySelector', <Object>[selector]);
    if (element == null) {
      throw StateError('Element not found in the phone frame: $selector');
    }
    return element;
  }

  num number(String selector, String property) =>
      js_util.getProperty<num>(_element(selector), property);

  void setNumber(String selector, String property, num value) {
    js_util.setProperty(_element(selector), property, value);
  }

  String display(String selector) {
    final style = js_util.callMethod<Object>(
        _window, 'getComputedStyle', <Object>[_element(selector)]);
    return js_util.getProperty<String>(style, 'display');
  }

  void close() => _frame.remove();
}

Future<void> _settle(
  NgTestFixture<PdfViewerLayoutTestHostComponent> fixture,
) async {
  for (var i = 0; i < 3; i++) {
    await fixture.update((_) {});
    await _nextAnimationFrame();
    await _nextAnimationFrame();
  }
  // The zoom redraw is debounced (100 ms).
  await Future<void>.delayed(const Duration(milliseconds: 150));
  await fixture.update((_) {});
}

Future<void> _nextAnimationFrame() {
  final completer = Completer<void>();
  html.window.requestAnimationFrame((_) {
    completer.complete();
  });
  return completer.future;
}
