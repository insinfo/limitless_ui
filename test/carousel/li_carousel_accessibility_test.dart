// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/carousel/li_carousel_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:async';
import 'dart:html' as html;
import 'dart:js_util' as js_util;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_carousel_accessibility_test.template.dart' as ng;

@Component(
  selector: 'carousel-a11y-test-host',
  template: '''
    <li-carousel #still id="still-carousel" [locale]="locale">
      <li-carousel-item><div id="s1">One</div></li-carousel-item>
      <li-carousel-item><div id="s2">Two</div></li-carousel-item>
      <li-carousel-item><div id="s3">Three</div></li-carousel-item>
    </li-carousel>

    <li-carousel #auto id="auto-carousel" [locale]="locale"
        ariaLabel="Highlights" [autoPlay]="autoPlay" [intervalMs]="150"
        [pauseOnHover]="false">
      <li-carousel-item><div>A</div></li-carousel-item>
      <li-carousel-item><div>B</div></li-carousel-item>
    </li-carousel>
    <button id="outside" type="button">Outside</button>
  ''',
  directives: [coreDirectives, liCarouselDirectives],
)
class CarouselA11yHostComponent {
  @ViewChild('still')
  LiCarouselComponent? still;

  @ViewChild('auto')
  LiCarouselComponent? auto;

  String locale = 'pt_BR';
  bool autoPlay = false;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<CarouselA11yHostComponent>(
      ng.CarouselA11yHostComponentNgFactory);

  test('carousel and slides expose the APG roles in pt_BR', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.rootElement.querySelector('#still-carousel')!;

    expect(host.getAttribute('role'), 'region');
    expect(host.getAttribute('aria-roledescription'), 'carrossel');
    expect(host.getAttribute('aria-label'), 'Carrossel');

    final slides = host.querySelectorAll('li-carousel-item');
    expect(slides[0].getAttribute('role'), 'group');
    expect(slides[0].getAttribute('aria-roledescription'), 'slide');
    expect(slides[0].getAttribute('aria-label'), 'Slide 1 de 3');
    expect(slides[2].getAttribute('aria-label'), 'Slide 3 de 3');

    expect(_controlLabel(host, '.carousel-control-prev'), 'Slide anterior');
    expect(_controlLabel(host, '.carousel-control-next'), 'Próximo slide');
    expect(host.querySelector('.carousel-inner')!.getAttribute('aria-live'),
        'polite');
    expect(host.querySelector('.li-carousel-rotation'), isNull,
        reason: 'no rotation control without autoplay');
  });

  test('texts follow locale en and the application label wins', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.locale = 'en');
    await _settle(fixture);
    final still = fixture.rootElement.querySelector('#still-carousel')!;
    final auto = fixture.rootElement.querySelector('#auto-carousel')!;

    expect(still.getAttribute('aria-roledescription'), 'carousel');
    expect(still.getAttribute('aria-label'), 'Carousel');
    expect(auto.getAttribute('aria-label'), 'Highlights');
    expect(still.querySelectorAll('li-carousel-item')[1].getAttribute('aria-label'),
        'Slide 2 of 3');
    expect(_controlLabel(still, '.carousel-control-prev'), 'Previous slide');
    expect(_controlLabel(still, '.carousel-control-next'), 'Next slide');
  });

  test('Home and End jump to the first and last slide', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final element = fixture.rootElement.querySelector('#still-carousel')!;

    await _key(fixture, element, 'End');
    await _waitTransition(fixture);
    expect(host.still!.activeIndex, 2);

    await _key(fixture, element, 'Home');
    await _waitTransition(fixture);
    expect(host.still!.activeIndex, 0);
  });

  test('autoplay has a pause control and silences the live region',
      () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.autoPlay = true);
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final element = fixture.rootElement.querySelector('#auto-carousel')!;
    final inner = element.querySelector('.carousel-inner')!;
    final rotation = element.querySelector('.li-carousel-rotation');

    expect(rotation, isNotNull, reason: 'WCAG 2.2.2 needs a pause control');
    expect(rotation!.getAttribute('aria-label'), 'Pausar');
    expect(rotation.getAttribute('aria-pressed'), 'false');
    expect(inner.getAttribute('aria-live'), 'off');

    await fixture.update((_) {
      rotation.dispatchEvent(html.MouseEvent('click', canBubble: true));
    });
    await _settle(fixture);
    expect(rotation.getAttribute('aria-pressed'), 'true');
    expect(inner.getAttribute('aria-live'), 'polite');

    final indexWhenPaused = host.auto!.activeIndex;
    await _waitTransition(fixture);
    await _waitTransition(fixture);
    expect(host.auto!.activeIndex, indexWhenPaused,
        reason: 'paused carousel must not rotate');

    await fixture.update((_) {
      rotation.dispatchEvent(html.MouseEvent('click', canBubble: true));
    });
    await _settle(fixture);
    expect(rotation.getAttribute('aria-pressed'), 'false');
    expect(inner.getAttribute('aria-live'), 'off');
  });

  test('keyboard focus inside the carousel stops the rotation', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.autoPlay = true);
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final element =
        fixture.rootElement.querySelector('#auto-carousel') as html.HtmlElement;

    await fixture.update((_) => element.focus());
    await _settle(fixture);
    final rotation = element.querySelector('.li-carousel-rotation')!;
    expect(rotation.getAttribute('aria-pressed'), 'true');

    final indexWhenFocused = host.auto!.activeIndex;
    await _waitTransition(fixture);
    await _waitTransition(fixture);
    expect(host.auto!.activeIndex, indexWhenFocused);
  });

  test('host keeps a visible focus indicator', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final sheets = html.document.querySelectorAll('style');
    final css = sheets.map((sheet) => sheet.text ?? '').join('\n');
    expect(css, contains(':focus-visible'),
        reason: 'the host is a tab stop and must show where the focus is');
    expect(css, contains('--focus-ring-box-shadow'));
  });
}

String? _controlLabel(html.Element host, String selector) =>
    host.querySelector('$selector .visually-hidden')?.text?.trim();

Future<void> _settle(NgTestFixture<CarouselA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 30));
  await fixture.update((_) {});
}

Future<void> _waitTransition(
    NgTestFixture<CarouselA11yHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 700));
  await fixture.update((_) {});
}

Future<void> _key(
  NgTestFixture<CarouselA11yHostComponent> fixture,
  html.Element element,
  String key,
) async {
  await fixture.update((_) {
    final constructor = js_util.getProperty(html.window, 'KeyboardEvent');
    final event = js_util.callConstructor(constructor, <Object>[
      'keydown',
      js_util.jsify(<String, Object>{
        'key': key,
        'bubbles': true,
        'cancelable': true,
      }),
    ]) as html.Event;
    element.dispatchEvent(event);
  });
  await _settle(fixture);
}
