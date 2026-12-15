import 'dart:math' as math;

import 'package:limitless_ui_example/limitless_ui_example.dart';

@Component(
  selector: 'pagination-page',
  templateUrl: 'pagination_page.html',
  styleUrls: ['pagination_page.css'],
  directives: [
    coreDirectives,
    DemoPageBreadcrumbComponent,
    LiHighlightComponent,
    LiTabsComponent,
    LiTabxDirective,
    liPaginationDirectives,
    DemoA11yCardComponent,
  ],
)
class PaginationPageComponent {
  PaginationPageComponent(this.i18n)
      : eventLog = i18n.isPortuguese
            ? 'Troque de página para validar layouts, estilos, tamanhos e a variação usada no Datatable.'
            : 'Change pages to validate layouts, styles, sizes, and the variation used in the Datatable.';

  static const String apiSnippet = '''
<li-pagination
  appearance="datatable"
  variant="flat"
  linkClass="rounded"
  [collectionSize]="totalRecords"
  [pageSize]="10"
  [page]="page"
  [maxSize]="5"
  [rotate]="true"
  [ellipses]="false"
  [boundaryLinks]="true"
  (pageChange)="page = \$event">
  <template liPaginationFirst>
    <i class="ph ph-arrow-line-left"></i>
  </template>
  <template liPaginationPrevious>
    <i class="ph ph-caret-left"></i>
  </template>
  <template liPaginationNext>
    <i class="ph ph-caret-right"></i>
  </template>
  <template liPaginationLast>
    <i class="ph ph-arrow-line-right"></i>
  </template>
</li-pagination>''';

  final DemoI18nService i18n;

  /// Idioma dos textos de leitor de tela do exemplo de acessibilidade.
  String a11yLocale = 'pt_BR';

  /// Página atual do exemplo de acessibilidade.
  int a11yPage = 3;

  static const List<DemoA11yItem> a11yAria = <DemoA11yItem>[
    DemoA11yItem('nav[aria-label]', 'landmark "Paginação" / "Pagination".', 'landmark "Paginação" / "Pagination".'),
    DemoA11yItem('aria-current="page"', 'na página atual.', 'on the current page.'),
    DemoA11yItem('aria-label', 'primeira/anterior/próxima/última página e "Página N" em cada número.',
        'first/previous/next/last page and "Page N" on each number.'),
    DemoA11yItem('aria-disabled', 'nos links desabilitados, que também saem do Tab.', 'on disabled links, which also leave the Tab order.'),
  ];

  static const List<DemoA11yKey> a11yKeyboard = <DemoA11yKey>[
    DemoA11yKey('Tab', 'Percorre os links habilitados.', 'Goes through the enabled links.'),
    DemoA11yKey('Enter', 'Abre a página do link focado.', 'Opens the page of the focused link.'),
  ];

  static const List<DemoA11yItem> a11yOptions = <DemoA11yItem>[
    DemoA11yItem('locale', 'idioma dos textos de leitor de tela (pt_BR padrão; en*).', 'language of the screen reader texts (pt_BR default; en*).'),
    DemoA11yItem('aria-label, firstAriaLabel, previousAriaLabel, nextAriaLabel, lastAriaLabel',
        'vazios usam o texto do locale; o valor da aplicação vence.', 'blank uses the locale text; the application value wins.'),
  ];
  Messages get t => i18n.t;
  bool get isPt => i18n.isPortuguese;

  int borderedPage = 1;
  int flatPage = 4;
  int spacedPage = 8;
  int roundedPage = 6;
  int toolbarPage = 2;
  int simplePagerPage = 4;
  int linkedPagerPage = 5;
  int dottedPage = 3;
  int borderlessPage = 2;
  int datatablePage = 3;
  int sizedBorderedPage = 2;
  int sizedFlatPage = 2;
  int sizedSpacedPage = 2;
  int leftAlignedPage = 2;
  int centerAlignedPage = 2;
  int rightAlignedPage = 2;

  int get toolbarStart => ((toolbarPage - 1) * 10) + 1;
  int get toolbarEnd => math.min(toolbarPage * 10, 120);
  int get datatableStart => ((datatablePage - 1) * 10) + 1;
  int get datatableEnd => math.min(datatablePage * 10, 96);

  String get pageTitle => isPt ? 'Navegação' : 'Navigation';
  String get pageSubtitle => 'Pagination';
  String get breadcrumb => isPt
      ? 'Paginação para listas, grids e rodapés de datatable'
      : 'Pagination for lists, grids, and datatable footers';
  String get simplePreviousLabel => isPt ? 'Anterior' : 'Previous';
  String get simpleNextLabel => isPt ? 'Próxima' : 'Next';
  String get linkedPreviousLabel => isPt ? 'Mais antigas' : 'Older';
  String get linkedNextLabel => isPt ? 'Mais recentes' : 'Newer';

  String eventLog;

  void updatePage(String demo, int page) {
    switch (demo) {
      case 'bordered':
        borderedPage = page;
        break;
      case 'flat':
        flatPage = page;
        break;
      case 'spaced':
        spacedPage = page;
        break;
      case 'rounded':
        roundedPage = page;
        break;
      case 'toolbar':
        toolbarPage = page;
        break;
      case 'simplePager':
        simplePagerPage = page;
        break;
      case 'linkedPager':
        linkedPagerPage = page;
        break;
      case 'dotted':
        dottedPage = page;
        break;
      case 'borderless':
        borderlessPage = page;
        break;
      case 'datatable':
        datatablePage = page;
        break;
      case 'sizedBordered':
        sizedBorderedPage = page;
        break;
      case 'sizedFlat':
        sizedFlatPage = page;
        break;
      case 'sizedSpaced':
        sizedSpacedPage = page;
        break;
      case 'leftAligned':
        leftAlignedPage = page;
        break;
      case 'centerAligned':
        centerAlignedPage = page;
        break;
      case 'rightAligned':
        rightAlignedPage = page;
        break;
    }

    eventLog = isPt
        ? 'Demo "$demo" mudou para a página $page.'
        : 'Demo "$demo" changed to page $page.';
  }
}
