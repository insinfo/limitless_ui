import 'dart:async';
import 'dart:html' as html;
import '../../core/aria.dart';
import '../../core/li_locale.dart';
import '../../core/overlay_layers.dart';

import 'package:essential_core/essential_core.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart'
    show ChangeFunction, ControlValueAccessor, TouchFunction, ngValueAccessor;
import 'package:popper/popper.dart';

import '../../core/overlay_positioning.dart';
import '../../directives/css_style_directive.dart';
import 'tag_models.dart';
import '../../core/outside_click.dart';

class LiTagFilterOptionView {
  LiTagFilterOptionView({
    required this.label,
    required this.value,
    required this.color,
    required this.model,
    required this.sourceMap,
    required this.badgeStyle,
    required this.swatchStyle,
    this.disabled = false,
  });

  final String label;
  final dynamic value;
  final String color;
  final dynamic model;
  final Map<String, dynamic> sourceMap;
  final String badgeStyle;
  final String swatchStyle;
  bool disabled;
  bool selected = false;
  bool visible = true;
}

@Component(
  selector: 'li-tag-filter',
  templateUrl: 'tag_filter_component.html',
  styleUrls: ['tag_filter_component.css'],
  directives: [coreDirectives, LiCssStyleDirective],
  providers: [
    ExistingProvider.forToken(ngValueAccessor, LiTagFilterComponent),
  ],
  changeDetection: ChangeDetectionStrategy.onPush,
)
class LiTagFilterComponent
    implements ControlValueAccessor<List<dynamic>>, OnDestroy {
  LiTagFilterComponent(this.nativeElement, this._changeDetectorRef) {
    final sequence = _nextSequence++;
    listboxId = 'li-tag-filter-listbox-$sequence';
    hintId = 'li-tag-filter-hint-$sequence';
    _optionIdPrefix = 'li-tag-filter-option-$sequence';
  }

  static int _nextSequence = 0;

  final html.Element nativeElement;
  final ChangeDetectorRef _changeDetectorRef;

  final StreamController<List<dynamic>> _valueChangeController =
      StreamController<List<dynamic>>.broadcast();
  final StreamController<List<dynamic>> _modelChangeController =
      StreamController<List<dynamic>>.broadcast();
  final StreamController<LiTagSelectionChange> _selectionChangeController =
      StreamController<LiTagSelectionChange>.broadcast();
  final StreamController<void> _reloadRequestController =
      StreamController<void>.broadcast();
  final StreamController<bool> _openChangeController =
      StreamController<bool>.broadcast();
  bool _destroyed = false;

  PopperAnchoredOverlay? _overlay;

  /// Re-runs the layout when the panel or the field changes size while open.
  late final LiOverlayResizeWatch _resizeWatch =
      LiOverlayResizeWatch(() => _overlay?.update());
  StreamSubscription<html.Event>? _documentClickSubscription;
  StreamSubscription<html.Event>? _documentFocusInSubscription;
  void Function()? _removeEscapeListener;
  ChangeFunction<List<dynamic>>? _onChange;
  TouchFunction _onTouched = () {};
  bool _touched = false;
  bool _overlayRelayoutPending = false;
  List<dynamic> _boundValues = <dynamic>[];
  String _searchQuery = '';
  late final String listboxId;

  /// Id of the hidden keyboard hint that describes the combobox.
  late final String hintId;

  /// Index in [options] of the option highlighted by the arrow keys, exposed
  /// through `aria-activedescendant`; `-1` for none.
  int activeIndex = -1;
  late final String _optionIdPrefix;

  @Input('disabled')
  bool isDisabled = false;

  @Input()
  String placeholder = 'Filtrar por etiquetas';

  @Input()
  String searchPlaceholder = '';

  @Input()
  String emptyText = '';

  @Input()
  String locale = 'pt_BR';

  @Input()
  String size = '';

  @Input()
  String? name;

  @Input()
  String labelKey = 'label';

  @Input()
  String valueKey = 'value';

  @Input()
  String colorKey = 'color';

  @Input()
  String disabledKey = 'disabled';

  @Input()
  bool searchable = true;

  @Input()
  bool showClearButton = true;

  @Input()
  bool showFooterClearAction = true;

  @Input()
  bool showReloadButton = false;

  @Input()
  bool closeOnSelect = false;

  @Input()
  bool showInlineRemove = true;

  @Input()
  bool wrapSelectedBadges = true;

  @Input()
  bool Function(dynamic optionValue, dynamic modelValue)? compareWith;

  @Input()
  set dataSource(dynamic value) {
    _applyDataSource(_buildOptions(value));
  }

  @Output('currentValueChange')
  Stream<List<dynamic>> get onValueChange => _valueChangeController.stream;

  @Output('modelChange')
  Stream<List<dynamic>> get onModelChange => _modelChangeController.stream;

  @Output('selectionChange')
  Stream<LiTagSelectionChange> get onSelectionChange =>
      _selectionChangeController.stream;

  @Output('reloadRequest')
  Stream<void> get onReloadRequest => _reloadRequestController.stream;

  /// Emits `true` when the dropdown opens and `false` when it closes.
  ///
  /// Only real transitions are emitted, so repeated `openDropdown()` calls on
  /// an already open dropdown stay silent. Nothing is emitted while the
  /// component is being destroyed.
  ///
  /// Useful to defer loading the tag list until the user actually opens the
  /// filter.
  @Output()
  Stream<bool> get openChange => _openChangeController.stream;

  @ViewChild('dropdownButton')
  html.Element? dropdownButtonElement;

  @ViewChild('dropdownContainer')
  html.Element? dropdownContainerElement;

  @ViewChild('searchInput')
  html.InputElement? searchInputElement;

  List<LiTagFilterOptionView> options = <LiTagFilterOptionView>[];
  List<LiTagFilterOptionView> selectedOptions = <LiTagFilterOptionView>[];
  List<dynamic> _selectedValues = <dynamic>[];
  List<dynamic> _selectedModels = <dynamic>[];
  int visibleOptionCount = 0;
  bool dropdownOpen = false;

  bool get hasSelection => selectedOptions.isNotEmpty;

  String get selectedDataValue => _selectedValues.join(',');

  bool get _isEnglishLocale => locale.toLowerCase().startsWith('en');

  String get resolvedPlaceholder {
    final value = placeholder.trim();
    if (value.isNotEmpty) {
      return value;
    }
    return _isEnglishLocale ? 'Filter tags' : 'Filtrar etiquetas';
  }

  String get resolvedSearchPlaceholder {
    final value = searchPlaceholder.trim();
    if (value.isNotEmpty) {
      return value;
    }
    return _isEnglishLocale ? 'Search tags...' : 'Buscar etiquetas...';
  }

  String get resolvedEmptyText {
    final value = emptyText.trim();
    if (value.isNotEmpty) {
      return value;
    }
    return _isEnglishLocale ? 'No tags found.' : 'Nenhuma etiqueta encontrada.';
  }

  String? get resolvedName => name;

  String get resolvedClearButtonLabel =>
      _isEnglishLocale ? 'Clear selection' : 'Limpar seleção';

  String get resolvedReloadButtonLabel =>
      _isEnglishLocale ? 'Reload tags' : 'Recarregar etiquetas';

  /// Accessible name of the search field (its placeholder is not a label).
  String get resolvedSearchAriaLabel =>
      _isEnglishLocale ? 'Search tags' : 'Buscar etiquetas';

  /// The tooltip of the inline remove icon of [option].
  String removeLabel(LiTagFilterOptionView option) =>
      LiA11yTexts.of(locale).removeItem(option.label);

  /// Read with the combobox while there is a selection: the remove icons
  /// inside the button cannot take the focus, so the keyboard path is told.
  String get resolvedKeyboardHint => _isEnglishLocale
      ? 'Backspace removes the last tag; Delete clears the selection.'
      : 'Backspace remove a última etiqueta; Delete limpa a seleção.';

  /// The polite live region of the panel: "no tags found" when nothing is
  /// listed, the number of results while searching, otherwise empty.
  String get statusMessage {
    if (!dropdownOpen) {
      return '';
    }
    if (visibleOptionCount == 0) {
      return resolvedEmptyText;
    }
    if (_searchQuery.isNotEmpty) {
      return LiA11yTexts.of(locale).resultsCount(visibleOptionCount);
    }
    return '';
  }

  /// `aria-activedescendant` of the search field (or of the listbox when
  /// there is no search).
  String? get activeDescendantId =>
      dropdownOpen && activeIndex >= 0 && activeIndex < options.length
          ? optionId(activeIndex)
          : null;

  String get resolvedButtonClass => _joinClasses(<String>[
        'form-select',
        _formSelectSizeClass,
        'li-tag-filter__button',
        wrapSelectedBadges ? 'li-tag-filter__button--wrapped' : '',
        hasSelection && showClearButton
            ? 'li-tag-filter__button--with-clear'
            : '',
      ]);

  String get resolvedSearchInputClass => _joinClasses(<String>[
        'form-control',
        _formControlSizeClass,
      ]);

  String optionId(int index) => '$_optionIdPrefix-$index';

  String? optionDataValue(LiTagFilterOptionView option) =>
      option.value?.toString();

  @override
  void writeValue(List<dynamic>? value) {
    _boundValues = List<dynamic>.from(value ?? const <dynamic>[]);
    _applySelection(_boundValues, emit: false, markForCheck: true);
  }

  @override
  void registerOnChange(ChangeFunction<List<dynamic>> callback) {
    _onChange = callback;
  }

  @override
  void registerOnTouched(TouchFunction callback) {
    _onTouched = callback;
  }

  @override
  void onDisabledChanged(bool state) {
    isDisabled = state;
    _markForCheck();
  }

  void toggleDropdown() {
    if (isDisabled) {
      return;
    }

    if (dropdownOpen) {
      closeDropdown(restoreFocus: true);
      return;
    }

    openDropdown();
  }

  void openDropdown() {
    if (isDisabled || dropdownOpen) {
      return;
    }

    _ensureOverlay();
    _bindDocumentListeners();
    dropdownOpen = true;
    _overlay?.startAutoUpdate();
    _resizeWatch.observe(
        <html.Element?>[dropdownButtonElement, dropdownContainerElement]);
    activeIndex = -1;
    Future<void>.delayed(const Duration(milliseconds: 20), () {
      _overlay?.update();
      if (!dropdownOpen) {
        return;
      }
      if (searchable) {
        searchInputElement?.focus();
      } else {
        dropdownContainerElement
            ?.querySelector('.li-tag-filter__list')
            ?.focus();
      }
    });
    _openChangeController.add(true);
    _markForCheck();
  }

  void closeDropdown({bool restoreFocus = false}) {
    if (!dropdownOpen) {
      return;
    }

    dropdownOpen = false;
    activeIndex = -1;
    _overlayRelayoutPending = false;
    _overlay?.stopAutoUpdate();
    _resizeWatch.disconnect();
    _unbindDocumentListeners();
    _resetSearch(markForCheck: false);
    _markTouched();

    if (restoreFocus) {
      dropdownButtonElement?.focus();
    }

    if (!_destroyed) {
      _openChangeController.add(false);
    }

    _markForCheck();
  }

  void onSearchInput(String? value) {
    _searchQuery = value?.trim() ?? '';
    activeIndex = -1;
    _applySearchQuery(_searchQuery, markForCheck: true);
  }

  /// Keyboard of the closed or open combobox button: ArrowDown/ArrowUp open
  /// the list; Backspace removes the last selected tag and Delete clears the
  /// selection — the remove icons inside the button cannot take the focus.
  void onTriggerKeydown(html.KeyboardEvent event) {
    if (isDisabled || event.ctrlKey || event.metaKey || event.altKey) {
      return;
    }
    switch (event.key) {
      case 'Backspace':
        if (selectedOptions.isEmpty) {
          return;
        }
        event.preventDefault();
        final last = selectedOptions.lastWhere(
          (option) => !option.disabled,
          orElse: () => selectedOptions.last,
        );
        if (last.disabled) {
          return;
        }
        last.selected = false;
        _rebuildSelectionState(emit: true);
        return;
      case 'Delete':
        if (selectedOptions.isEmpty) {
          return;
        }
        event.preventDefault();
        reset();
        return;
      case 'ArrowDown':
      case 'ArrowUp':
        event.preventDefault();
        openDropdown();
        return;
    }
  }

  /// Keyboard of the open panel (WAI-ARIA listbox): ArrowDown/ArrowUp move
  /// the highlighted option, Home/End go to the first/last one, Enter (and
  /// Space outside the search field) toggles it. In the panel, which is
  /// portaled to the body, Shift+Tab on the first control goes back to the
  /// trigger and Tab on the last one closes and goes on past the trigger.
  void onPanelKeydown(html.KeyboardEvent event) {
    if (!dropdownOpen) {
      return;
    }
    final inSearch = identical(event.target, searchInputElement);
    switch (event.key) {
      case 'ArrowDown':
        event.preventDefault();
        _moveActive(_nextNavigableIndex(activeIndex, 1));
        return;
      case 'ArrowUp':
        event.preventDefault();
        _moveActive(_nextNavigableIndex(
            activeIndex < 0 ? options.length : activeIndex, -1));
        return;
      case 'Home':
        if (inSearch) {
          // Home/End keep moving the caret while the user is typing.
          if ((searchInputElement?.value ?? '').isNotEmpty) return;
        }
        event.preventDefault();
        _moveActive(_nextNavigableIndex(-1, 1));
        return;
      case 'End':
        if (inSearch && (searchInputElement?.value ?? '').isNotEmpty) return;
        event.preventDefault();
        _moveActive(_nextNavigableIndex(options.length, -1));
        return;
      case 'Enter':
      case ' ':
        if (event.key == ' ' && inSearch) {
          return;
        }
        final target = event.target;
        final onActiveList = inSearch ||
            (target is html.Element &&
                target.classes.contains('li-tag-filter__list'));
        if (!onActiveList || activeIndex < 0) {
          return;
        }
        event.preventDefault();
        _toggleOption(options[activeIndex]);
        return;
      case 'Tab':
        _handlePanelTab(event);
        return;
    }
  }

  void _handlePanelTab(html.KeyboardEvent event) {
    final panel = dropdownContainerElement;
    final trigger = dropdownButtonElement;
    final active = html.document.activeElement;
    if (panel == null || trigger == null || active == null) {
      return;
    }
    final tabbables = liTabbableElements(panel);
    if (tabbables.isEmpty) {
      return;
    }
    if (event.shiftKey && identical(active, tabbables.first)) {
      event.preventDefault();
      closeDropdown(restoreFocus: true);
    } else if (!event.shiftKey && identical(active, tabbables.last)) {
      event.preventDefault();
      final next = liTabbableAfter(trigger, skip: panel);
      closeDropdown();
      (next ?? trigger).focus();
    }
  }

  int _nextNavigableIndex(int from, int step) {
    var index = from + step;
    while (index >= 0 && index < options.length) {
      final option = options[index];
      if (option.visible && !option.disabled) {
        return index;
      }
      index += step;
    }
    return activeIndex;
  }

  void _moveActive(int index) {
    if (index < 0 || index >= options.length) {
      return;
    }
    activeIndex = index;
    _markForCheck();
    final element = dropdownContainerElement
        ?.querySelector('#${optionId(index)}');
    element?.scrollIntoView(html.ScrollAlignment.CENTER);
    // An option focused by a click keeps the focus moving with the arrows.
    final focused = html.document.activeElement;
    if (focused != null &&
        focused.classes.contains('li-tag-filter__option') &&
        element is html.HtmlElement) {
      element.focus();
    }
  }

  void _toggleOption(LiTagFilterOptionView option) {
    if (isDisabled || option.disabled) {
      return;
    }
    option.selected = !option.selected;
    _rebuildSelectionState(emit: true);
    if (closeOnSelect) {
      closeDropdown(restoreFocus: true);
    }
  }

  void toggleOptionFromUi(LiTagFilterOptionView option, html.Event event) {
    event.preventDefault();
    event.stopPropagation();
    if (isDisabled || option.disabled) {
      return;
    }

    activeIndex = options.indexOf(option);
    option.selected = !option.selected;
    _rebuildSelectionState(emit: true);
    if (closeOnSelect) {
      closeDropdown();
    }
  }

  void removeSelection(LiTagFilterOptionView option, html.Event event) {
    event.preventDefault();
    event.stopPropagation();
    if (isDisabled || option.disabled) {
      return;
    }

    option.selected = false;
    _rebuildSelectionState(emit: true);
  }

  void clearSelectionFromUi(html.Event event) {
    event.preventDefault();
    event.stopPropagation();
    reset();
    dropdownButtonElement?.focus();
  }

  void requestReload(html.Event event) {
    event.preventDefault();
    event.stopPropagation();
    if (isDisabled) {
      return;
    }

    _reloadRequestController.add(null);
  }

  void reset() {
    for (final option in options) {
      option.selected = false;
    }
    _boundValues = <dynamic>[];
    _rebuildSelectionState(emit: true);
  }

  @override
  void ngOnDestroy() {
    _destroyed = true;
    _unbindDocumentListeners();
    closeDropdown();
    _resizeWatch.disconnect();
    _overlay?.dispose();
    _valueChangeController.close();
    _modelChangeController.close();
    _selectionChangeController.close();
    _reloadRequestController.close();
    _openChangeController.close();
  }

  void _applyDataSource(List<LiTagFilterOptionView> nextOptions) {
    options = nextOptions;
    _applySelection(_boundValues, emit: false, markForCheck: false);
    _applySearchQuery(_searchQuery, markForCheck: false);
    _markForCheck();
  }

  List<LiTagFilterOptionView> _buildOptions(dynamic source) {
    final nextOptions = <LiTagFilterOptionView>[];

    if (source == null) {
      return nextOptions;
    }

    if (source is DataFrame) {
      final itemsAsMap = source.itemsAsMap;
      for (var index = 0; index < source.length; index++) {
        final model = source[index];
        final map = _coerceMap(itemsAsMap[index]);
        nextOptions.add(_buildOption(model, map));
      }
      return nextOptions;
    }

    if (source is List) {
      for (final item in source) {
        if (item is Map) {
          nextOptions.add(_buildOption(item, _coerceMap(item)));
          continue;
        }

        nextOptions.add(
          _buildOption(
            item,
            <String, dynamic>{
              labelKey: item?.toString() ?? '',
              valueKey: item,
              colorKey: liDefaultTagColor,
            },
          ),
        );
      }
    }

    return nextOptions;
  }

  LiTagFilterOptionView _buildOption(
    dynamic model,
    Map<String, dynamic> sourceMap,
  ) {
    final rawLabel = sourceMap[labelKey] ?? model;
    final rawValue =
        sourceMap.containsKey(valueKey) ? sourceMap[valueKey] : model;
    final color = _normalizeColor(sourceMap[colorKey]?.toString());
    final disabled = _parseBool(sourceMap[disabledKey]);
    final label = rawLabel?.toString().trim() ?? '';

    return LiTagFilterOptionView(
      label: label.isNotEmpty ? label : rawValue?.toString() ?? '',
      value: rawValue,
      color: color,
      model: model,
      sourceMap: sourceMap,
      badgeStyle: _buildBadgeStyle(color),
      swatchStyle: _buildSwatchStyle(color),
      disabled: disabled,
    );
  }

  Map<String, dynamic> _coerceMap(dynamic value) {
    if (value is Map<String, dynamic>) {
      return Map<String, dynamic>.from(value);
    }
    if (value is Map) {
      return value.map(
        (dynamic key, dynamic item) => MapEntry(key.toString(), item),
      );
    }
    return <String, dynamic>{};
  }

  void _applySelection(
    List<dynamic> selectedValues, {
    required bool emit,
    required bool markForCheck,
  }) {
    for (final option in options) {
      option.selected = selectedValues.any(
        (dynamic selectedValue) => _areValuesEqual(option.value, selectedValue),
      );
    }
    _rebuildSelectionState(emit: emit, markForCheck: markForCheck);
  }

  void _rebuildSelectionState({
    required bool emit,
    bool markForCheck = true,
  }) {
    final nextSelectedOptions = <LiTagFilterOptionView>[];
    final nextSelectedValues = <dynamic>[];
    final nextSelectedModels = <dynamic>[];

    for (final option in options) {
      if (!option.selected) {
        continue;
      }
      nextSelectedOptions.add(option);
      nextSelectedValues.add(option.value);
      nextSelectedModels.add(option.model);
    }

    selectedOptions = nextSelectedOptions;
    _selectedValues = nextSelectedValues;
    _selectedModels = nextSelectedModels;

    if (emit) {
      // Mirror the bound value back only when the selection itself changed.
      // `emit: false` means an existing bound value is being applied to the
      // options (writeValue, or a dataSource that just arrived): deriving from
      // `options` there yields [] whenever the options are not loaded yet, and
      // would discard the very value that must be replayed once they are.
      _boundValues = List<dynamic>.from(nextSelectedValues);

      final emittedValues = List<dynamic>.unmodifiable(_selectedValues);
      final emittedModels = List<dynamic>.unmodifiable(_selectedModels);
      _valueChangeController.add(emittedValues);
      _modelChangeController.add(emittedModels);
      _selectionChangeController.add(
        LiTagSelectionChange(values: emittedValues, models: emittedModels),
      );
      _onChange?.call(emittedValues);
      _markTouched();
    }

    if (markForCheck) {
      _markForCheck();
      if (dropdownOpen) {
        _scheduleOverlayUpdate();
      }
    }
  }

  void _applySearchQuery(String query, {required bool markForCheck}) {
    if (query.isEmpty) {
      for (final option in options) {
        option.visible = true;
      }
    } else {
      for (final option in options) {
        option.visible = option.label.containsIgnoreAccents(query) ||
            (option.value?.toString() ?? '').containsIgnoreAccents(query);
      }
    }

    visibleOptionCount = 0;
    for (final option in options) {
      if (option.visible) {
        visibleOptionCount++;
      }
    }

    if (markForCheck) {
      _markForCheck();
      if (dropdownOpen) {
        _scheduleOverlayUpdate();
      }
    }
  }

  void _resetSearch({required bool markForCheck}) {
    _searchQuery = '';
    searchInputElement?.value = '';
    _applySearchQuery('', markForCheck: markForCheck);
  }

  bool _areValuesEqual(dynamic optionValue, dynamic modelValue) {
    final comparator = compareWith;
    if (comparator != null) {
      return comparator(optionValue, modelValue);
    }
    return optionValue == modelValue;
  }

  bool _parseBool(dynamic value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value != 0;
    }
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      return normalized == 'true' || normalized == '1';
    }
    return false;
  }

  String _normalizeColor(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return liDefaultTagColor;
    }
    if (trimmed.startsWith('#') || trimmed.startsWith('rgb')) {
      return trimmed;
    }
    return '#$trimmed';
  }

  String _buildBadgeStyle(String color) {
    final textColor = _resolveContrastColor(color);
    return 'background-color: $color; color: $textColor;';
  }

  String _buildSwatchStyle(String color) {
    final borderColor = 'color-mix(in srgb, $color 72%, #111827 28%)';
    return 'background-color: $color; box-shadow: inset 0 0 0 1px $borderColor;';
  }

  String _resolveContrastColor(String color) {
    final hex = color.trim();
    if (!hex.startsWith('#')) {
      return '#ffffff';
    }

    final normalized = hex.length == 4
        ? '#${hex[1]}${hex[1]}${hex[2]}${hex[2]}${hex[3]}${hex[3]}'
        : hex;
    if (normalized.length != 7) {
      return '#ffffff';
    }

    final red = int.tryParse(normalized.substring(1, 3), radix: 16);
    final green = int.tryParse(normalized.substring(3, 5), radix: 16);
    final blue = int.tryParse(normalized.substring(5, 7), radix: 16);
    if (red == null || green == null || blue == null) {
      return '#ffffff';
    }

    final luminance = ((red * 299) + (green * 587) + (blue * 114)) / 1000;
    return luminance >= 160 ? '#111827' : '#ffffff';
  }

  void _ensureOverlay() {
    final reference = dropdownButtonElement;
    final floating = dropdownContainerElement;
    if (_overlay != null || reference == null || floating == null) {
      return;
    }

    _overlay = PopperAnchoredOverlay.attach(
      referenceElement: reference,
      floatingElement: floating,
      portalOptions: resolveModalAwarePortalOptions(
        hostClassName: 'LiTagFilterComponent',
        referenceElement: reference,
        baseHostZIndex: LiOverlayLayers.anchored,
        baseFloatingZIndex: LiOverlayLayers.anchored,
      ),
      popperOptions: PopperOptions(
        placement: 'bottom-start',
        fallbackPlacements: const <String>[
          'top-start',
          'bottom-end',
          'top-end',
        ],
        strategy: PopperStrategy.fixed,
        padding: const PopperInsets.all(8),
        offset: const PopperOffset(mainAxis: 4),
        matchReferenceWidth: true,
        onLayout: _handleOverlayLayout,
      ),
    );
  }

  /// Puts the panel below the trigger, or above when it only fits there, or
  /// on the roomier side; the tag list is what gets capped and scrolls, never
  /// shorter than 64px and never taller than its own 15rem.
  void _handleOverlayLayout(PopperLayout layout) {
    placeAnchoredOverlay(
      floatingElement: dropdownContainerElement,
      layout: layout,
      scrollElement:
          dropdownContainerElement?.querySelector('.li-tag-filter__list'),
      minScrollHeight: 64,
    );
  }

  void _bindDocumentListeners() {
    _documentClickSubscription ??= listenOutsideClick((event) {
      if (!dropdownOpen) {
        return;
      }

      final target = event.target;
      if (target is! html.Node) {
        closeDropdown();
        return;
      }

      final clickedTrigger = dropdownButtonElement?.contains(target) ?? false;
      final clickedPanel = dropdownContainerElement?.contains(target) ?? false;
      if (!clickedTrigger && !clickedPanel) {
        closeDropdown();
      }
    });

    // Closes the panel when the focus goes elsewhere, without pulling it.
    _documentFocusInSubscription ??=
        html.document.on['focusin'].listen((event) {
      final target = event.target;
      if (!dropdownOpen || target is! html.Node) {
        return;
      }
      final inTrigger = dropdownButtonElement?.contains(target) ?? false;
      final inPanel = dropdownContainerElement?.contains(target) ?? false;
      if (!inTrigger && !inPanel) {
        closeDropdown();
      }
    });

    // On the window, in the capture phase: the Escape that closes the panel
    // must not also close an enclosing modal or offcanvas.
    _removeEscapeListener ??= liListenKeydownFirst((event) {
      if (!dropdownOpen || event.key != 'Escape') {
        return false;
      }
      final active = html.document.activeElement;
      final focusWasHere = active == null ||
          identical(active, html.document.body) ||
          (dropdownButtonElement?.contains(active) ?? false) ||
          (dropdownContainerElement?.contains(active) ?? false);
      closeDropdown(restoreFocus: focusWasHere);
      return true;
    });
  }

  void _unbindDocumentListeners() {
    _documentClickSubscription?.cancel();
    _documentClickSubscription = null;
    _documentFocusInSubscription?.cancel();
    _documentFocusInSubscription = null;
    _removeEscapeListener?.call();
    _removeEscapeListener = null;
  }

  void _scheduleOverlayUpdate() {
    if (_overlayRelayoutPending || !dropdownOpen) {
      return;
    }

    _overlayRelayoutPending = true;
    html.window.requestAnimationFrame((_) {
      _overlayRelayoutPending = false;
      if (!dropdownOpen) {
        return;
      }
      _overlay?.update();
    });
  }

  void _markTouched() {
    if (_touched) {
      return;
    }
    _touched = true;
    _onTouched();
  }

  void _markForCheck() {
    _changeDetectorRef.markForCheck();
  }

  String get _normalizedSize {
    final normalized = size.trim().toLowerCase();
    return normalized == 'sm' || normalized == 'lg' ? normalized : '';
  }

  String get _formControlSizeClass {
    switch (_normalizedSize) {
      case 'sm':
        return 'form-control-sm';
      case 'lg':
        return 'form-control-lg';
      default:
        return '';
    }
  }

  String get _formSelectSizeClass {
    switch (_normalizedSize) {
      case 'sm':
        return 'form-select-sm';
      case 'lg':
        return 'form-select-lg';
      default:
        return '';
    }
  }

  String _joinClasses(List<String> classes) {
    return classes.where((String value) => value.trim().isNotEmpty).join(' ');
  }
}
