// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/helpers/li_simple_loading_accessibility_test.dart

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:test/test.dart';

/// The loading curtain has to be announced: a busy, polite status region with
/// a visually hidden label, the spinner and bars hidden from screen readers.
void main() {
  tearDown(() {
    LiSimpleLoading.defaultLabel = null;
    LiLocale.defaultLocale = 'pt_BR';
    LiSimpleLoading.hideAll();
  });

  html.Element root() =>
      html.document.querySelector('[data-li-simple-loading="true"]')!;

  html.Element label() =>
      root().querySelector('[data-li-simple-loading-label]')!;

  Future<void> afterLabelDelay() => Future<void>.delayed(
      LiSimpleLoading.labelDelay + const Duration(milliseconds: 50));

  test('show mounts a busy polite status region labelled Carregando',
      () async {
    final loading = LiSimpleLoading()..show();

    final overlay = root();
    expect(overlay.getAttribute('role'), 'status');
    expect(overlay.getAttribute('aria-live'), 'polite');
    expect(overlay.getAttribute('aria-busy'), 'true');
    expect(overlay.querySelector('.li-simple-loading__spinner')!
        .getAttribute('aria-hidden'), 'true');
    expect(label().classes, contains('visually-hidden'));
    expect(label().text, isEmpty,
        reason: 'the text goes in after the region exists, so it is read');

    await afterLabelDelay();
    expect(label().text, 'Carregando');

    loading.hide();
    expect(html.document.querySelector('[data-li-simple-loading]'), isNull);
  });

  test('label of the instance wins over defaultLabel', () async {
    LiSimpleLoading.defaultLabel = 'Loading';

    final own = LiSimpleLoading(label: 'Enviando arquivo')..showSimple();
    await afterLabelDelay();
    expect(label().text, 'Enviando arquivo');
    own.hide();

    final fallback = LiSimpleLoading(label: '  ')..showSimple();
    await afterLabelDelay();
    expect(label().text, 'Loading');
    fallback.hide();
  });

  test('without defaultLabel the label follows LiLocale.defaultLocale',
      () async {
    LiLocale.defaultLocale = 'en_US';
    final english = LiSimpleLoading()..showSimple();
    await afterLabelDelay();
    expect(label().text, 'Loading');
    english.hide();

    LiLocale.defaultLocale = 'pt_BR';
    final portuguese = LiSimpleLoading()..showSimple();
    await afterLabelDelay();
    expect(label().text, 'Carregando');
    portuguese.hide();
  });

  test('precedence: own label, then defaultLabel, then LiLocale', () async {
    LiLocale.defaultLocale = 'en';
    LiSimpleLoading.defaultLabel = 'Aguarde';

    final global = LiSimpleLoading()..showSimple();
    await afterLabelDelay();
    expect(label().text, 'Aguarde',
        reason: 'defaultLabel set by the app wins over the locale text');
    global.hide();

    final own = LiSimpleLoading(label: 'Saving')..showSimple();
    await afterLabelDelay();
    expect(label().text, 'Saving', reason: 'the instance label wins');
    own.hide();
  });

  test('every presentation gets the same semantics', () async {
    final variants = <String, void Function(LiSimpleLoading)>{
      'showSimple': (loading) => loading.showSimple(),
      'showHorizontal': (loading) => loading.showHorizontal(),
      'showHorizontal2': (loading) => loading.showHorizontal2(),
      'showOnBody': (loading) => loading.showOnBody(),
    };

    for (final entry in variants.entries) {
      final loading = LiSimpleLoading();
      entry.value(loading);
      await afterLabelDelay();

      final overlay = root();
      expect(overlay.getAttribute('role'), 'status', reason: entry.key);
      expect(overlay.getAttribute('aria-busy'), 'true', reason: entry.key);
      expect(label().text, 'Carregando', reason: entry.key);
      for (final child in overlay.children) {
        if (child is html.StyleElement ||
            child.hasAttribute('data-li-simple-loading-label')) {
          continue;
        }
        expect(child.getAttribute('aria-hidden'), 'true',
            reason: '${entry.key}: visual parts are decorative');
      }
      expect(overlay.querySelectorAll('[aria-label]'), isEmpty,
          reason: '${entry.key}: no English aria-label left behind');
      loading.hide();
    }
  });

  test('show over a target keeps the semantics and hide removes only it',
      () async {
    final container = html.DivElement()..style.height = '120px';
    html.document.body!.append(container);
    addTearDown(container.remove);

    final loading = LiSimpleLoading()..show(target: container);
    expect(container.querySelector('[role="status"]'), isNotNull);

    loading.hide();
    expect(container.querySelector('[data-li-simple-loading]'), isNull);
  });

  test('a curtain hidden before the delay is never labelled', () async {
    final loading = LiSimpleLoading()..show();
    final pending = label();
    loading.hide();

    await afterLabelDelay();
    expect(pending.text, isEmpty);
    expect(html.document.querySelector('[data-li-simple-loading]'), isNull);
  });

  test('showing again replaces the region instead of stacking two', () async {
    final loading = LiSimpleLoading()..show();
    loading.show();
    await afterLabelDelay();

    expect(html.document.querySelectorAll('[data-li-simple-loading]'),
        hasLength(1));
    expect(label().text, 'Carregando');
    loading.hide();
    expect(html.document.querySelectorAll('[data-li-simple-loading]'),
        isEmpty);
  });
}
