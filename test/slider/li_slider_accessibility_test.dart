// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/slider/li_slider_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_slider_accessibility_test.template.dart' as ng;

@Component(
  selector: 'slider-a11y-test-host',
  template: '''
    <div style="width: 320px; padding: 24px;">
      <li-slider id="single" [locale]="locale" [(ngModel)]="single"
          [min]="0" [max]="100" [step]="10" [disabled]="disabled"></li-slider>

      <li-slider id="range" [locale]="locale" [range]="true" connect="range"
          ariaLabel="Preço" [margin]="10"
          [(rangeValues)]="range" [min]="0" [max]="100" [step]="10"></li-slider>

      <li-slider id="vertical" [locale]="locale" orientation="vertical"
          [value]="40" [min]="0" [max]="100"></li-slider>
    </div>
  ''',
  directives: [coreDirectives, formDirectives, LiSliderComponent],
)
class SliderA11yHostComponent {
  String locale = 'pt_BR';
  num single = 30;
  List<num> range = <num>[20, 70];
  bool disabled = false;
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<SliderA11yHostComponent>(
    ng.SliderA11yHostComponentNgFactory,
  );

  List<html.Element> handlesOf(NgTestFixture fixture, String id) =>
      fixture.rootElement
          .querySelectorAll('li-slider#$id [role="slider"]')
          .toList();

  Future<NgTestFixture<SliderA11yHostComponent>> create(
      [String locale = 'pt_BR']) async {
    final fixture = await testBed.create(
        beforeChangeDetection: (host) => host.locale = locale);
    await fixture.update();
    return fixture;
  }

  test('handle unico tem nome em portugues e valor numerico', () async {
    final fixture = await create();
    final handle = handlesOf(fixture, 'single').single;

    expect(handle.getAttribute('aria-label'), 'Controle deslizante');
    expect(handle.getAttribute('aria-valuenow'), '30');
    expect(handle.getAttribute('aria-valuemin'), '0');
    expect(handle.getAttribute('aria-valuemax'), '100');
    expect(handle.getAttribute('aria-orientation'), isNull);
    expect(handle.getAttribute('aria-disabled'), isNull);
  });

  test('handle desabilitado expoe aria-disabled', () async {
    final fixture = await create();
    await fixture.update((host) => host.disabled = true);
    final handle = handlesOf(fixture, 'single').single;
    expect(handle.getAttribute('aria-disabled'), 'true');
    expect(handle.getAttribute('tabindex'), '-1');
  });

  test('range segue a APG multi-thumb e nomeia os handles em portugues',
      () async {
    final fixture = await create();
    final handles = handlesOf(fixture, 'range');

    expect(handles[0].getAttribute('aria-label'), 'Preço mínimo');
    expect(handles[1].getAttribute('aria-label'), 'Preço máximo');
    expect(handles[0].getAttribute('aria-valuenow'), '20');
    expect(handles[0].getAttribute('aria-valuemin'), '0');
    expect(handles[0].getAttribute('aria-valuemax'), '60',
        reason: 'o mínimo para no máximo menos a margem');
    expect(handles[1].getAttribute('aria-valuenow'), '70');
    expect(handles[1].getAttribute('aria-valuemin'), '30',
        reason: 'o máximo para no mínimo mais a margem');
    expect(handles[1].getAttribute('aria-valuemax'), '100');
  });

  test('textos em ingles com locale en', () async {
    final fixture = await create('en');
    expect(handlesOf(fixture, 'single').single.getAttribute('aria-label'),
        'Slider');
    final handles = handlesOf(fixture, 'range');
    expect(handles[0].getAttribute('aria-label'), 'Minimum Preço');
    expect(handles[1].getAttribute('aria-label'), 'Maximum Preço');
  });

  test('slider vertical expoe aria-orientation', () async {
    final fixture = await create();
    expect(
        handlesOf(fixture, 'vertical').single.getAttribute('aria-orientation'),
        'vertical');
  });

  test('area de toque do handle tem ao menos 24px', () async {
    final fixture = await create();
    final handle = handlesOf(fixture, 'single').single;
    final area = handle.querySelector('.noUi-touch-area')!;
    final rect = area.getBoundingClientRect();
    expect(rect.width, greaterThanOrEqualTo(24));
    expect(rect.height, greaterThanOrEqualTo(24));
  });
}
