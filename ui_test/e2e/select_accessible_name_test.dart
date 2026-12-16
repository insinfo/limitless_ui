import 'package:puppeteer/puppeteer.dart';
import 'package:test/test.dart';

import 'puppeteer_setup.dart';

/// Abre a aba "Acessibilidade" da página atual.
Future<void> _abrirAbaAcessibilidade(Page page) async {
  await page.evaluate(r'''() => {
    const tab = [...document.querySelectorAll('[role="tab"]')]
      .find((el) => /Acessibilidade|Accessibility/.test(el.textContent || ''));
    if (tab) tab.click();
  }''');
  await aguarde(300);
}

/// Nome acessível calculado pelo Chrome para o elemento de [selector].
Future<String?> _nomeAcessivel(Page page, String selector) async {
  final handle = await page.$(selector);
  try {
    final node = await page.accessibility
        .snapshot(root: handle, interestingOnly: false);
    return node.name;
  } finally {
    await handle.dispose();
  }
}

/// Simula o navegador preenchendo o select oculto de [selector] com [valor].
Future<void> _preencherSelectOculto(
    Page page, String selector, String valor) async {
  await page.evaluate(r'''(css, value) => {
    const field = document.querySelector(css);
    field.value = value;
    field.dispatchEvent(new Event('input', {bubbles: true}));
    field.dispatchEvent(new Event('change', {bubbles: true}));
  }''', args: [selector, valor]);
  await aguarde(300);
}

void main() {
  group('nome acessivel e autocomplete de select e multi-select', () {
    late Page page;

    setUp(() async {
      page = await setupExampleBrowser();
    });

    tearDown(() async {
      await page.browser.close();
    });

    test('select: label for, ariaLabelledBy, ariaLabel e autocomplete',
        () async {
      await gotoExample(page, 'select');
      await _abrirAbaAcessibilidade(page);
      await waitForSelectorMatching(
          page, '[data-label="select_name_autofill_demo"]');

      // label for + inputId
      await waitForSelectorMatching(page, '#demo-uf[role="combobox"]');
      expect(await attributeValue(page, '#demo-uf', 'aria-labelledby'),
          'demo-uf-label');
      expect(await _nomeAcessivel(page, '#demo-uf'), matches(RegExp('UF|State')));

      // ariaLabelledBy
      const city = '[data-label="demo_city_select"] [role="combobox"]';
      expect(await attributeValue(page, city, 'aria-labelledby'),
          'demo-city-label');
      expect(await _nomeAcessivel(page, city), matches(RegExp('Munic|City')));

      // ariaLabel
      const country = '[data-label="demo_country_select"] [role="combobox"]';
      expect(await _nomeAcessivel(page, country), matches(RegExp('País|Country')));

      // autocomplete
      const ufAutofill =
          '[data-label="demo_uf_select"] [data-label="li_select_autofill"]';
      expect(await attributeValue(page, ufAutofill, 'autocomplete'),
          'address-level1');
      await _preencherSelectOculto(page, ufAutofill, 'RJ');
      expect(
        await waitForAttributeMatching(
          page,
          '[data-label="demo_uf_select"] [data-label="li_select"]',
          'data-value',
          (value) => value == 'RJ',
        ),
        'RJ',
      );
      final texto = await page.evaluate<String>(
          '() => document.querySelector("#demo-uf").textContent');
      expect(texto, contains('Rio de Janeiro'));
    }, skip: skipExampleE2eReason());

    test('multi-select: label for, ariaLabelledBy, ariaLabel e autocomplete',
        () async {
      await gotoExample(page, 'multi-select');
      await _abrirAbaAcessibilidade(page);
      await waitForSelectorMatching(
          page, '[data-label="multi_select_name_autofill_demo"]');

      await waitForSelectorMatching(
          page, '#demo-ms-channels[role="combobox"]');
      expect(await attributeValue(page, '#demo-ms-channels', 'aria-labelledby'),
          'demo-ms-channels-label');
      expect(await _nomeAcessivel(page, '#demo-ms-channels'),
          matches(RegExp('Canais|Channels')));

      final autofill = await page.evaluate<String>(r'''() => {
        const demo = document.querySelector('[data-label="multi_select_name_autofill_demo"]');
        const field = demo.querySelector('[data-label="li_ms_autofill"]');
        return field.getAttribute('autocomplete');
      }''');
      expect(autofill, 'address-level2');

      await page.evaluate(r'''() => {
        const demo = document.querySelector('[data-label="multi_select_name_autofill_demo"]');
        const field = demo.querySelector('[data-label="li_ms_autofill"]');
        field.value = 'Niterói';
        field.dispatchEvent(new Event('change', {bubbles: true}));
      }''');
      await aguarde(300);
      final estado = await page.evaluate<String>(
          '() => document.querySelector(\'[data-label="demo_ms_name_autofill_state"]\').textContent');
      expect(estado, contains('Niterói'));
    }, skip: skipExampleE2eReason());
  });
}
