// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/highlight/li_highlight_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_highlight_accessibility_test.template.dart' as ng;

@Component(
  selector: 'highlight-a11y-host',
  template: '''
    <li-highlight [code]="code" language="dart" [locale]="locale"></li-highlight>
  ''',
  directives: [coreDirectives, LiHighlightComponent],
)
class HighlightA11yHostComponent {
  String locale = 'pt_BR';
  String code = '// comentário\nfinal x = 1;';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<HighlightA11yHostComponent>(
      ng.HighlightA11yHostComponentNgFactory);

  test('regiao rolavel entra no Tab e tem nome em pt_BR', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final region =
        fixture.rootElement.querySelector('.li-highlight-container')!;
    expect(region.getAttribute('tabindex'), '0',
        reason: 'quem usa teclado precisa rolar o código largo');
    expect(region.getAttribute('role'), 'region');
    expect(region.getAttribute('aria-label'), 'Código dart');
  });

  test('nome da regiao em ingles', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    final region =
        fixture.rootElement.querySelector('.li-highlight-container')!;
    expect(region.getAttribute('aria-label'), 'dart code');
  });

  test('comentario com contraste de ao menos 4.5:1', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final comment = fixture.rootElement.querySelector('.th-comment');
    expect(comment, isNotNull);
    final container =
        fixture.rootElement.querySelector('.li-highlight-container')!;
    final ratio = _contrast(comment!.getComputedStyle().color,
        container.getComputedStyle().backgroundColor);
    expect(ratio, greaterThanOrEqualTo(4.5));
  });
}

double _contrast(String a, String b) {
  double luminance(String rgb) {
    final parts = RegExp(r'[\d.]+')
        .allMatches(rgb)
        .take(3)
        .map((m) => double.parse(m.group(0)!) / 255)
        .map((c) => c <= 0.03928
            ? c / 12.92
            : math.pow((c + 0.055) / 1.055, 2.4).toDouble())
        .toList();
    return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2];
  }

  final la = luminance(a);
  final lb = luminance(b);
  final light = la > lb ? la : lb;
  final dark = la > lb ? lb : la;
  return (light + 0.05) / (dark + 0.05);
}

Future<void> _settle(NgTestFixture<HighlightA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}
