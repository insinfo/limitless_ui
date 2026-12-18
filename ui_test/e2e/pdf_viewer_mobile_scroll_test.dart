import 'dart:convert';

import 'package:puppeteer/puppeteer.dart';
import 'package:test/test.dart';

import 'puppeteer_setup.dart';

/// E2E da rolagem do `li-pdf-viewer` na largura de celular, com o PDF.js de
/// verdade e o card "Rolagem, celular e rotação" da página do exemplo.
///
/// Até a dev.54, abaixo de 768 px o `.li-pdf-viewer__content-shell` virava
/// `display: block`: a pilha do documento perdia a altura, a área de rolagem
/// crescia até o tamanho do PDF inteiro e o `overflow: hidden` do viewer
/// cortava o resto, sem rolagem. A barra da área também sumia sobre o fundo
/// escuro quando a página tinha uma folha de estilo de barra fina e escura
/// (a do portal do SALI, que a opção do card simula).
void main() {
  const escopo = '#pdf-viewer-scroll-demo';

  group('li-pdf-viewer no celular', () {
    late Page page;

    setUp(() async {
      page = await setupExampleBrowser();
      await page.setViewport(DeviceViewport(
        width: 390,
        height: 844,
        isMobile: true,
        hasTouch: true,
        deviceScaleFactor: 2,
      ));
    });

    tearDown(() async {
      await page.browser.close();
    });

    /// Medidas da área do documento do card de rolagem.
    Future<Map<String, dynamic>> medir() async {
      final json = await page.evaluate(
        '''(escopo) => {
          const raiz = document.querySelector(escopo);
          const shell = raiz.querySelector('.demo-pdf-viewer-scroll-shell');
          const area = raiz.querySelector('#viewerContainer');
          const toolbar = raiz.querySelector('#toolbarContainer');
          const conteudo = raiz.querySelector('.li-pdf-viewer__content-shell');
          const paginas = [...raiz.querySelectorAll('.page')];
          const estilo = getComputedStyle(area);
          const r = (el) => el.getBoundingClientRect();
          return JSON.stringify({
            shell: shell.clientHeight,
            area: area.offsetHeight,
            toolbar: toolbar ? toolbar.offsetHeight : 0,
            scrollHeight: area.scrollHeight,
            clientHeight: area.clientHeight,
            scrollWidth: area.scrollWidth,
            clientWidth: area.clientWidth,
            displayConteudo: getComputedStyle(conteudo).display,
            corDaBarra: estilo.getPropertyValue('scrollbar-color'),
            larguraDaBarra: estilo.getPropertyValue('scrollbar-width'),
            paginas: paginas.length,
            pagina3: paginas[2] ? [r(paginas[2]).width, r(paginas[2]).height] : null,
            pagina5: paginas[4] ? [r(paginas[4]).width, r(paginas[4]).height] : null,
          });
        }''',
        args: [escopo],
      );
      return jsonDecode(json as String) as Map<String, dynamic>;
    }

    test('a área do documento tem a altura do viewer e rola até o fim',
        () async {
      await gotoExample(page, 'pdf-viewer');
      await waitForSelectorCountAtLeast(page, '$escopo .page', 12,
          timeout: const Duration(seconds: 20));
      await waitForSelectorMatching(page, '$escopo .page canvas',
          timeout: const Duration(seconds: 20));

      // A folha de estilo hostil, como a do portal.
      await page.click('#pdf-viewer-hostile-scrollbars');
      await aguarde(300);

      final medida = await medir();
      expect(medida['displayConteudo'], 'flex');
      expect(medida['area'] + medida['toolbar'], closeTo(medida['shell'], 2),
          reason: 'toolbar + área do documento = altura do viewer: $medida');
      expect(medida['scrollHeight'], greaterThan(medida['clientHeight']),
          reason: 'doze páginas não cabem: a área precisa rolar. $medida');
      expect(medida['corDaBarra'],
          startsWith('rgba(255, 255, 255, 0.55)'),
          reason: 'a barra clara do viewer, não a escura da página');
      expect(medida['larguraDaBarra'], 'auto');

      // Página 3 tem /Rotate 90 no PDF: deitada; a 5 é retrato.
      final pagina3 = (medida['pagina3'] as List).cast<num>();
      final pagina5 = (medida['pagina5'] as List).cast<num>();
      expect(pagina3[0], greaterThan(pagina3[1]));
      expect(pagina5[0], lessThan(pagina5[1]));
      // "Largura da página" vale pela página 1 (retrato): as páginas retrato
      // cabem na largura; a deitada passa dela e a área rola na horizontal.
      expect(pagina5[0], lessThanOrEqualTo(medida['clientWidth']),
          reason: '"Largura da página" sem cortar a página retrato: $medida');
      expect(medida['scrollWidth'], greaterThan(medida['clientWidth']),
          reason: 'a página deitada é mais larga: rolagem horizontal. $medida');

      // Rola até o fim: a última página fica visível dentro da área.
      final fim = await page.evaluate(
        '''(escopo) => {
          const area = document.querySelector(escopo + ' #viewerContainer');
          area.scrollTop = area.scrollHeight;
          const paginas = area.querySelectorAll('.page');
          const ultima = paginas[paginas.length - 1].getBoundingClientRect();
          const caixa = area.getBoundingClientRect();
          return area.scrollTop > 0 && ultima.bottom <= caixa.bottom + 1 &&
              ultima.bottom > caixa.top;
        }''',
        args: [escopo],
      );
      expect(fim, isTrue,
          reason: 'a última página precisa ser alcançável rolando a área');
    }, skip: skipExampleE2eReason(), timeout: const Timeout(Duration(minutes: 2)));
  });
}
