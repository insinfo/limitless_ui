import 'dart:convert';
import 'dart:io';

import 'package:puppeteer/puppeteer.dart';
import 'package:test/test.dart';

import 'puppeteer_setup.dart';

/// E2E do fundo das colunas fixadas do `li-datatable`, em todos os temas do
/// exemplo, no card da página e dentro de um `li-modal`.
///
/// A coluna fixada precisa ser opaca e ter a cor da superfície onde a tabela
/// está. Até a dev.53 o datatable lia essa cor por script e a gravava como um
/// valor fixo; trocar o tema não refazia a leitura, e a coluna ficava com a
/// cor do tema anterior (rosa claro no tema escuro, por exemplo) até a tabela
/// ser redesenhada. Agora a cor vem só do CSS, por referência às variáveis do
/// tema, e o teste troca o tema do jeito que o seletor de tema troca — só o
/// atributo `data-color-theme` do `<html>`, sem redesenhar nada — e confere a
/// coluna logo em seguida.
///
/// As capturas vão para `UI_SCREENSHOT_DIR` (padrão
/// `.dart_tool/ui_test_screenshots`), para conferência visual.
void main() {
  const temas = <String>[
    'light',
    'dark',
    'blu',
    'pink',
    'orange',
    'retro',
    'old',
  ];

  final pastaDasCapturas = Directory(
    Platform.environment['UI_SCREENSHOT_DIR'] ??
        '.dart_tool/ui_test_screenshots',
  );

  group('datatable sticky background Puppeteer E2E', () {
    late Page page;

    setUp(() async {
      page = await setupExampleBrowser();
      await pastaDasCapturas.create(recursive: true);
    });

    tearDown(() async {
      await page.browser.close();
    });

    /// Troca o tema como o seletor do exemplo: só o atributo do `<html>`.
    Future<void> usarTema(String tema) async {
      await page.evaluate(
        '(tema) => document.documentElement.setAttribute("data-color-theme", tema)',
        args: [tema],
      );
      // Um quadro para o navegador recalcular os estilos.
      await page.evaluate(
          '() => new Promise(r => requestAnimationFrame(() => r(true)))');
    }

    /// Compara cada célula fixada visível da tabela em [escopo] com o que as
    /// células que rolam na mesma linha mostram: a cor delas, se pintam um
    /// fundo (o cabeçalho do tema "old", por exemplo), ou a superfície pintada
    /// atrás da tabela ([superficie], o ancestral mais próximo que casa com o
    /// seletor), se são transparentes. Devolve as divergências.
    Future<Map<String, dynamic>> lerCores(
        String escopo, String superficie) async {
      final json = await page.evaluate(
        '''(escopo, superficie) => {
          const raiz = document.querySelector(escopo);
          const tabela = raiz && raiz.querySelector('li-datatable');
          if (!tabela) return null;
          // Cor que a célula mostra: a camada de gradiente (o `--table-bg`
          // pintado sobre a superfície), se for opaca, senão o fundo.
          const fundo = (el) => {
            const s = getComputedStyle(el);
            const camada = /^linear-gradient\\((rgba?\\([^)]*\\))/.exec(s.backgroundImage);
            if (camada && !/rgba\\([^)]*,\\s*0(\\.\\d+)?\\)\$/.test(camada[1])) {
              return camada[1];
            }
            return s.backgroundColor;
          };
          const transparente = (c) => c === 'transparent' ||
              /rgba\\([^)]*,\\s*0\\)\$/.test(c);
          const corDaSuperficie = fundo(tabela.closest(superficie));
          const visivel = (el) => el.offsetParent !== null;
          const celulas = [...tabela.querySelectorAll(
              'tbody td.datatable-fixed-col, thead th.datatable-fixed-col')]
            .filter(visivel);
          const divergencias = [];
          for (const celula of celulas) {
            const vizinha = [...celula.parentElement.children]
              .find(c => c !== celula && visivel(c) &&
                         !c.classList.contains('datatable-fixed-col'));
            const daVizinha = vizinha ? fundo(vizinha) : 'transparent';
            const esperada = transparente(daVizinha) ? corDaSuperficie : daVizinha;
            const atual = fundo(celula);
            if (atual !== esperada) {
              divergencias.push(celula.tagName + ' ' + atual + ' em vez de ' + esperada);
            }
          }
          return JSON.stringify({
            superficie: corDaSuperficie,
            divergencias: [...new Set(divergencias)],
            quantas: celulas.length,
            inline: tabela.style.getPropertyValue('--li-datatable-sticky-bg'),
          });
        }''',
        args: [escopo, superficie],
      );
      expect(json, isNotNull, reason: 'Tabela não encontrada em \$escopo.');
      return jsonDecode(json as String) as Map<String, dynamic>;
    }

    /// Rola a tabela para o meio, para as colunas que rolam passarem por
    /// baixo das fixadas na captura.
    Future<void> rolarParaOMeio(String escopo) async {
      await page.evaluate(
        '''(escopo) => {
          const s = document.querySelector(escopo + ' li-datatable .datatable-scroll');
          if (s) s.scrollLeft = (s.scrollWidth - s.clientWidth) / 2;
        }''',
        args: [escopo],
      );
    }

    Future<void> capturar(String nome, String seletor) async {
      final alvo = await page.$OrNull(seletor);
      final bytes =
          alvo == null ? await page.screenshot() : await alvo.screenshot();
      await File('${pastaDasCapturas.path}/$nome.png').writeAsBytes(bytes);
    }

    void conferir(Map<String, dynamic> cores, String onde, String tema) {
      expect(cores['quantas'], greaterThan(0),
          reason: 'Nenhuma coluna fixada visível $onde.');
      expect(cores['inline'], isEmpty,
          reason: 'Nenhuma cor calculada deve ser gravada no elemento.');
      expect(cores['divergencias'], isEmpty,
          reason: 'Coluna fixada $onde, no tema $tema, sobre a superfície '
              '${cores['superficie']}.');
    }

    /// Expande o item do accordion da página cujo título é um de [titulos].
    Future<void> expandir(List<String> titulos) async {
      await page.evaluate(
        '''(titulos) => {
          const item = [...document.querySelectorAll('li-accordion-item')]
            .find(i => titulos.some(t => i.textContent.includes(t)));
          item.querySelector('[data-label="li_accordion_button"]').click();
        }''',
        args: [titulos],
      );
    }

    /// Abre a demo das colunas fixadas, dentro do card da página.
    Future<void> abrirDemoNoCard() async {
      await gotoExample(page, 'datatable');
      await expandir(const [
        'Colunas fixadas com rolagem horizontal',
        'Frozen columns with horizontal scroll',
      ]);
      await waitForSelectorMatching(page,
          '.datatable-sticky-demo-shell li-datatable td.datatable-fixed-col');
      await aguarde(400);
    }

    test('no card da página, a coluna fixada acompanha cada tema',
        timeout: const Timeout(Duration(minutes: 2)), () async {
      await abrirDemoNoCard();
      await rolarParaOMeio('.datatable-sticky-demo-shell');

      for (final tema in temas) {
        await usarTema(tema);
        final cores = await lerCores('.datatable-sticky-demo-shell', '.card');
        await capturar('card_$tema', '.datatable-sticky-demo-shell');
        conferir(cores, 'no card', tema);
      }
    });

    test('no modal, a coluna fixada acompanha cada tema',
        timeout: const Timeout(Duration(minutes: 2)), () async {
      await gotoExample(page, 'datatable');
      await expandir(const [
        'Colunas fixadas dentro de um modal',
        'Fixed columns inside a modal',
      ]);
      await waitForSelectorMatching(page, 'button.btn-primary');
      await aguarde(300);
      await page.evaluate('''() => {
        const rotulos = ['Abrir no modal', 'Open in a modal'];
        [...document.querySelectorAll('button')]
          .find(b => rotulos.includes(b.textContent.trim())).click();
      }''');
      await waitForSelectorMatching(
          page, '.modal li-datatable td.datatable-fixed-col');
      await aguarde(400);
      await rolarParaOMeio('.modal');

      for (final tema in temas) {
        await usarTema(tema);
        final cores = await lerCores('.modal', '.modal-content');
        await capturar('modal_$tema', '.modal .modal-content');
        conferir(cores, 'no modal', tema);
      }
    });
  }, skip: skipExampleE2eReason());
}
