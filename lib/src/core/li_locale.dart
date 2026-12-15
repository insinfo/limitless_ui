/// Language of the texts the library writes for assistive technologies.
///
/// Every component that writes such texts has a `locale` input
/// (`pt_BR` by default) and picks English when it starts with `en`. The APIs
/// that have no component — `SweetAlert`, `SweetAlertPopover`,
/// `LiSimpleLoading`, the toast services — read [LiLocale.defaultLocale]
/// instead.
library;

/// Library-wide language for the APIs that have no `locale` input.
///
/// ```dart
/// void main() {
///   LiLocale.defaultLocale = 'en_US';
///   runApp(ng.AppComponentNgFactory);
/// }
/// ```
class LiLocale {
  LiLocale._();

  /// Language used by `SweetAlert`, `SweetAlertPopover`, `LiSimpleLoading`
  /// and the toast services when a call does not pass its own text. Any value
  /// starting with `en` (case-insensitive) selects English; anything else
  /// selects Brazilian Portuguese.
  static String defaultLocale = 'pt_BR';

  /// Whether [locale] selects English. `null` or blank reads
  /// [defaultLocale].
  static bool isEnglish([String? locale]) {
    final value = (locale == null || locale.trim().isEmpty)
        ? defaultLocale
        : locale;
    return value.trim().toLowerCase().startsWith('en');
  }
}

/// Texts the components write for screen readers, in English and Brazilian
/// Portuguese.
///
/// Components pick one with [LiA11yTexts.of] and their `locale` input; an
/// input set by the application (such as `closeButtonAriaLabel`) still wins
/// over the text from this table.
class LiA11yTexts {
  const LiA11yTexts._(this.isEnglish);

  /// English texts.
  static const LiA11yTexts en = LiA11yTexts._(true);

  /// Brazilian Portuguese texts.
  static const LiA11yTexts ptBr = LiA11yTexts._(false);

  /// The table for [locale]; `null` or blank follows
  /// [LiLocale.defaultLocale].
  static LiA11yTexts of([String? locale]) =>
      LiLocale.isEnglish(locale) ? en : ptBr;

  /// Whether this is the English table.
  final bool isEnglish;

  String _t(String en, String pt) => isEnglish ? en : pt;

  // Generic actions.
  String get close => _t('Close', 'Fechar');
  String get loading => _t('Loading', 'Carregando');
  String get clear => _t('Clear', 'Limpar');
  String get clearSelection => _t('Clear selection', 'Limpar seleção');
  String get search => _t('Search', 'Pesquisar');
  String get previous => _t('Previous', 'Anterior');
  String get next => _t('Next', 'Próximo');
  String get finish => _t('Finish', 'Concluir');
  String get pause => _t('Pause', 'Pausar');
  String get play => _t('Play', 'Reproduzir');
  String get expand => _t('Expand', 'Expandir');
  String get collapse => _t('Collapse', 'Recolher');
  String get openOptions => _t('Open options', 'Abrir opções');
  String get actions => _t('Actions', 'Ações');
  String get required => _t('required', 'obrigatório');
  String get noResults => _t('No results', 'Nenhum resultado');
  String get notifications => _t('Notifications', 'Notificações');
  String get warning => _t('Warning', 'Atenção');
  String get home => _t('Home', 'Início');
  String removeItem(String item) => _t('Remove $item', 'Remover $item');
  String resultsCount(int count) => isEnglish
      ? (count == 1 ? '1 result' : '$count results')
      : (count == 1 ? '1 resultado' : '$count resultados');
  String selectedCount(int count) => isEnglish
      ? (count == 1 ? '1 selected' : '$count selected')
      : (count == 1 ? '1 selecionado' : '$count selecionados');

  // Navigation.
  String get breadcrumb => _t('Breadcrumb', 'Trilha de navegação');
  String get pagination => _t('Pagination', 'Paginação');
  String get firstPage => _t('First page', 'Primeira página');
  String get previousPage => _t('Previous page', 'Página anterior');
  String get nextPage => _t('Next page', 'Próxima página');
  String get lastPage => _t('Last page', 'Última página');
  String goToPage(int page) => _t('Page $page', 'Página $page');
  String pageOf(int page, int total) =>
      _t('Page $page of $total', 'Página $page de $total');

  // Tables.
  String get selectAllRows =>
      _t('Select all rows', 'Selecionar todas as linhas');
  String selectRow(int row) => _t('Select row $row', 'Selecionar linha $row');
  String get sortAscending => _t('ascending', 'crescente');
  String get sortDescending => _t('descending', 'decrescente');
  String get noRecords => _t('No records found', 'Nenhum registro encontrado');

  // Carousel and steps.
  String slideOf(int slide, int total) =>
      _t('Slide $slide of $total', 'Slide $slide de $total');
  String get carousel => _t('carousel', 'carrossel');
  String get slide => _t('slide', 'slide');
  String stepOf(int step, int total, String title) => _t(
      'Step $step of $total${title.isEmpty ? '' : ': $title'}',
      'Etapa $step de $total${title.isEmpty ? '' : ': $title'}');
  String get completed => _t('completed', 'concluída');
  String get withError => _t('with error', 'com erro');
  String get steps => _t('Steps', 'Etapas');
}
