// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/directives/li_mask_inputmode_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_mask_inputmode_test.template.dart' as ng;

@Component(
  selector: 'li-mask-inputmode-host',
  template: '''
    <input id="cpf" type="text" liCpfMask>
    <input id="cpf-text" type="text" [attr.inputmode]="'text'" liCpfMask>
    <input id="cnpj" type="text" liCnpjMask>
    <input id="cep" type="text" [liTextMask]="'00000-000'">
    <input id="placa" type="text" [liTextMask]="'SSS-0A00'">
    <input id="escaped" type="text" [liTextMask]="'\\\\A0000'">
    <input id="tel-decimal" type="text" [attr.inputmode]="decimalMode" [liTextMask]="tightMask">
    <input id="dynamic" type="text" [liTextMask]="dynamicMask">
  ''',
  directives: [
    LiCpfMaskDirective,
    LiCnpjMaskDirective,
    LiTextMaskDirective,
  ],
)
class MaskInputModeHostComponent {
  String dynamicMask = '000.000';
  String decimalMode = 'decimal';
  String tightMask = '0000';
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<MaskInputModeHostComponent>(
    ng.MaskInputModeHostComponentNgFactory,
  );

  String? inputMode(NgTestFixture<MaskInputModeHostComponent> fixture,
          String id) =>
      fixture.rootElement.querySelector('#$id')!.getAttribute('inputmode');

  test('cpf abre o teclado numerico', () async {
    final fixture = await testBed.create();
    expect(inputMode(fixture, 'cpf'), 'numeric');
  });

  test('inputmode escrito pela pagina e mantido', () async {
    final fixture = await testBed.create();
    expect(inputMode(fixture, 'cpf-text'), 'text');
    expect(inputMode(fixture, 'tel-decimal'), 'decimal');
  });

  test('cnpj alfanumerico nao forca teclado numerico', () async {
    final fixture = await testBed.create();
    expect(inputMode(fixture, 'cnpj'), isNull,
        reason: 'o CNPJ aceita letras nas doze primeiras posições');
  });

  test('mascara so de digitos abre o teclado numerico', () async {
    final fixture = await testBed.create();
    expect(inputMode(fixture, 'cep'), 'numeric');
  });

  test('mascara com letras ou token escapado nao e numerica', () async {
    final fixture = await testBed.create();
    expect(inputMode(fixture, 'placa'), isNull);
    expect(
        (fixture.rootElement.querySelector('#escaped') as html.InputElement)
            .getAttribute('inputmode'),
        'numeric',
        reason: r'\A é literal: sobram só dígitos editáveis');
  });

  test('troca de mascara remove o inputmode que a diretiva escreveu',
      () async {
    final fixture = await testBed.create();
    expect(inputMode(fixture, 'dynamic'), 'numeric');

    await fixture.update((host) => host.dynamicMask = 'AAA-000');
    expect(inputMode(fixture, 'dynamic'), isNull);

    await fixture.update((host) => host.dynamicMask = '0000');
    expect(inputMode(fixture, 'dynamic'), 'numeric');
  });

  test('inputmode da pagina sobrevive a troca de mascara', () async {
    final fixture = await testBed.create();
    await fixture.update((host) => host.tightMask = 'AAAA');
    expect(inputMode(fixture, 'tel-decimal'), 'decimal');
    await fixture.update((host) => host.tightMask = '000');
    expect(inputMode(fixture, 'tel-decimal'), 'decimal');
  });
}
