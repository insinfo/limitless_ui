import 'dart:async';
import 'dart:html' as html;
import '../../core/aria.dart';
import '../../core/overlay_layers.dart';
import 'dart:math' as math;

import 'package:essential_core/essential_core.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:popper/popper.dart';

import '../../core/li_before_open_event.dart';
import '../../core/overlay_positioning.dart';
import '../../directives/click_outside.dart';
import '../../directives/li_form_directive.dart';
import '../../exceptions/invalid_argument_exception.dart';
import '../../validation/li_validated_field.dart';
import 'li_multi_option.dart';

class CustomMultiSelectItem {
  String text;
  dynamic value;
  bool selected = false;
  bool hover = false;
  bool visible = true;
  //Map<String, dynamic>? instanceMap;
  dynamic instanceObj;
  CustomMultiSelectItem(
      {required this.text,
      this.value,
      // this.selected = false,
      // this.hover = false,
      // this.instanceMap,
      this.instanceObj});
}

class LiMultiSelectTriggerContext {
  LiMultiSelectTriggerContext._(this._component);

  final LiMultiSelectComponent _component;
  int? _selectionSignature;
  List<dynamic> _selectedValues = const <dynamic>[];
  List<dynamic> _selectedModels = const <dynamic>[];
  List<String> _selectedLabels = const <String>[];

  List<dynamic> get selectedValues {
    _ensureSelectionCache();
    return _selectedValues;
  }

  List<dynamic> get selectedModels {
    _ensureSelectionCache();
    return _selectedModels;
  }

  List<String> get selectedLabels {
    _ensureSelectionCache();
    return _selectedLabels;
  }

  String get displayValue {
    _ensureSelectionCache();
    return _selectedLabels.isEmpty
        ? _component.placeholder
        : _selectedLabels.join(', ');
  }

  String get placeholder => _component.placeholder;

  bool get hasSelection => _component.hasSelection;

  bool get disabled => _component.isDisabled;

  bool get isOpen => _component.dropdownOpen;

  void open() => _component.openDropdown();

  void close() => _component.closeDropdown(restoreFocus: true);

  void toggle() => _component.toggleDropdown();

  void clear([html.Event? event]) => _component.clearFromTriggerTemplate(event);

  void _ensureSelectionCache() {
    final signature = _currentSelectionSignature();
    if (_selectionSignature == signature) {
      return;
    }

    final values = <dynamic>[];
    final models = <dynamic>[];
    final labels = <String>[];
    for (final option in _component.options) {
      if (!option.selected) {
        continue;
      }
      values.add(option.value);
      models.add(option.instanceObj);
      labels.add(option.text);
    }

    _selectionSignature = signature;
    _selectedValues = List<dynamic>.unmodifiable(values);
    _selectedModels = List<dynamic>.unmodifiable(models);
    _selectedLabels = List<String>.unmodifiable(labels);
  }

  int _currentSelectionSignature() {
    var hash = _component.options.length;
    for (var index = 0; index < _component.options.length; index++) {
      final option = _component.options[index];
      if (!option.selected) {
        continue;
      }
      hash = Object.hash(
        hash,
        index,
        option.text,
        identityHashCode(option.value),
        identityHashCode(option.instanceObj),
      );
    }
    return hash;
  }
}

@Directive(selector: 'template[liMultiSelectTrigger]')
class LiMultiSelectTriggerDirective {
  LiMultiSelectTriggerDirective(this.templateRef);

  final TemplateRef templateRef;
}

/// Example:
/// `<li-multi-select [dataSource]="dropdownOptions" [fields]="{'text': 'name', 'value': 'value'}" (currentValueChange)="dropdownValueChanged($event)"></li-multi-select>`
@Component(
  selector: 'li-multi-select',
  templateUrl: 'li_multi_select.html',
  styleUrls: ['li_multi_select.css'],
  directives: [
    coreDirectives,
    formDirectives,
    LiClickOutsideDirective,
    LiMultiSelectTriggerDirective,
  ],
  changeDetection: ChangeDetectionStrategy.onPush,
  providers: [
    ExistingProvider.forToken(ngValueAccessor, LiMultiSelectComponent),
  ],
)
class LiMultiSelectComponent
    with LiValidatedField
    implements
        ControlValueAccessor<dynamic>,
        AfterChanges,
        OnInit,
        OnDestroy,
        AfterContentInit,
        AfterViewInit {
  final html.Element nativeElement;
  final ChangeDetectorRef _changeDetectorRef;
  final LiFormDirective? _formDirective;
  PopperAnchoredOverlay? _overlay;

  /// Re-runs the layout when the panel or the field changes size while open.
  late final LiOverlayResizeWatch _resizeWatch =
      LiOverlayResizeWatch(() => _overlay?.update());

  @Input('disabled')
  bool isDisabled = false;

  @Input()
  bool valid = false;

  @Input()
  String errorText = '';

  @Input()
  String helperText = '';

  @Input()
  String feedbackClass = '';

  @Input()
  String describedBy = '';

  /// Accessible name of the combobox (`aria-label`) when no visible label
  /// names it. Also names the listbox of the panel.
  ///
  /// Ignored when [ariaLabelledBy] is set. When both this and a
  /// `<label for>` matching [inputId] exist, this one wins, as `aria-label`
  /// wins over a native label.
  @Input()
  String ariaLabel = '';

  /// Ids of the elements that name the combobox (`aria-labelledby`),
  /// separated by spaces — usually the id of a visible label. Also names the
  /// listbox of the panel. Takes precedence over [ariaLabel] and over a
  /// `<label for>` of [inputId].
  @Input()
  String? ariaLabelledBy;

  /// Id of the focusable combobox element (the trigger button, or the custom
  /// trigger), so a `<label for="...">` of the page can name it. Empty uses
  /// a generated id.
  ///
  /// The trigger button is a labelable element, so the browser already names
  /// it from the label; the component also finds that label and points the
  /// combobox and its listbox at it through `aria-labelledby` (giving the
  /// label the id `<inputId>-label` when it has none), which covers the
  /// custom trigger — a `div`, not labelable — and the listbox in the panel.
  @Input()
  set inputId(String value) {
    if (value == _inputId) return;
    _inputId = value;
    _scheduleNativeLabelLookup();
  }

  String get inputId => _inputId;
  String _inputId = '';

  /// Autofill token of the field (`address-level2`, `country`...), as in the
  /// `autocomplete` attribute of a native control.
  ///
  /// The combobox is not a form control, so the browser cannot fill it. When
  /// this is set (and is not `off`), the component renders a visually hidden
  /// native `<select>` with the same options and this token — out of the tab
  /// order and hidden from assistive technologies — and, when the browser
  /// autofills it, adds the matching option to the selection (the current
  /// selection is kept), as a user selection. Chromium browsers fill hidden
  /// native selects; browsers that only fill visible fields leave it alone.
  @Input()
  String autocomplete = '';

  @override
  @Input()
  String locale = 'pt_BR';

  @Input()
  String size = '';

  @Input()
  bool showClearButton = true;

  @Input()
  String clearButtonLabel = '';

  @Input()
  String triggerIconMode = 'default';

  @Input()
  String triggerIconClass = '';

  @Input()
  bool searchable = true;

  @Input()
  bool Function(dynamic optionValue, dynamic modelValue)? compareWith;

  LiMultiSelectComponent(
    this.nativeElement,
    this._changeDetectorRef, [
    @Optional() this._formDirective,
  ]) {
    final seq = _nextSequence++;
    listboxId = 'li-multi-select-listbox-$seq';
    _idPrefix = 'li-multi-select-opt-$seq';
    errorTextId = 'li-multi-select-$seq-invalid-feedback';
    helperTextId = 'li-multi-select-$seq-helper';
    _generatedInputId = 'li-multi-select-$seq-combobox';
  }

  /// Id of the error message under the field, unique per instance.
  late final String errorTextId;

  /// Id of the [helperText] under the field, unique per instance.
  late final String helperTextId;

  /// Index in [options] of the option highlighted by the keyboard while the
  /// panel is open, or `-1`.
  int activeIndex = -1;

  /// The `aria-activedescendant` of the trigger: the highlighted option while
  /// the panel is open.
  String? get activeDescendantId {
    if (!dropdownOpen || activeIndex < 0 || activeIndex >= options.length) {
      return null;
    }
    return optionId(activeIndex);
  }

  static int _nextSequence = 0;
  late final String listboxId;
  late final String _idPrefix;
  TouchFunction _onTouched = () {};

  /// Last value written by the form model. `writeValue` can run before the
  /// options exist (projected `li-multi-option` children are only readable
  /// after `ngAfterContentInit`, and `dataSource` may resolve asynchronously),
  /// so the value is retained here and reapplied once options arrive.
  List<dynamic>? _lastWrittenValues;

  String optionId(int index) => '$_idPrefix-$index';

  bool get _isEnglishLocale => locale.toLowerCase().startsWith('en');

  @override
  dynamic get validationValue => selectedValues;

  @override
  String get externalErrorText => errorText;

  @override
  String? get validationFieldName => listboxId;

  @override
  bool get externalValid => valid;

  @override
  void didChangeFormSubmission() {
    _markForCheck();
  }

  bool get hasHelperText => helperText.trim().isNotEmpty;

  /// The `aria-describedby` of the trigger: the error message and the
  /// [helperText] while they are on screen, then [describedBy]. `null` when
  /// there is none, so the attribute is left out.
  String? get resolvedDescribedBy => liJoinDescribedBy(<String?>[
        if (showErrorFeedback) errorTextId,
        if (hasHelperText) helperTextId,
        describedBy,
      ]);

  String? get resolvedName => name;

  /// Id of the focusable combobox element: [inputId], or a generated one.
  String get resolvedInputId =>
      inputId.trim().isEmpty ? _generatedInputId : inputId.trim();
  late final String _generatedInputId;

  /// Id of the `<label for>` of [inputId] found in the page, if any.
  String? _nativeLabelId;
  bool _viewInitialized = false;

  /// The `aria-labelledby` of the combobox and of the listbox:
  /// [ariaLabelledBy], else the `<label for>` of [inputId] unless
  /// [ariaLabel] is set. `null` leaves the attribute out.
  String? get resolvedAriaLabelledBy {
    final own = ariaLabelledBy?.trim() ?? '';
    if (own.isNotEmpty) return own;
    if (ariaLabel.trim().isNotEmpty) return null;
    return _nativeLabelId;
  }

  /// The `aria-label` of the combobox and of the listbox: [ariaLabel] while
  /// [ariaLabelledBy] is not set. `null` leaves the attribute out.
  String? get resolvedAriaLabel {
    if ((ariaLabelledBy?.trim() ?? '').isNotEmpty) return null;
    final own = ariaLabel.trim();
    return own.isEmpty ? null : own;
  }

  /// The [autocomplete] token, or `null` when blank or `off`.
  String? get resolvedAutocomplete {
    final token = autocomplete.trim();
    if (token.isEmpty || token.toLowerCase() == 'off') return null;
    return token;
  }

  /// Whether the hidden native `<select>` used for autofill is rendered.
  bool get hasAutofillField => resolvedAutocomplete != null;

  /// Value of an option in the hidden autofill `<select>`: the option value
  /// when it is a plain value, otherwise its label.
  String autofillOptionValue(CustomMultiSelectItem option) {
    final value = option.value;
    if (value is String || value is num || value is bool) {
      return value.toString();
    }
    return option.text;
  }

  /// Handles the browser filling the hidden autofill `<select>`: adds the
  /// option at the same position to the selection, like a user selection,
  /// and empties the hidden field again.
  void handleAutofillChange(html.Event event) {
    final target = event.target;
    if (target is! html.SelectElement) return;
    final index = (target.selectedIndex ?? 0) - 1;
    target.selectedIndex = 0;
    if (isDisabled || index < 0 || index >= options.length) return;
    final option = options[index];
    if (!option.selected) {
      _toggleOptionSelection(option);
    }
  }

  void _scheduleNativeLabelLookup() {
    if (!_viewInitialized) return;
    Future<void>.microtask(_refreshNativeLabel);
  }

  /// Looks for the `<label for>` of [inputId]; runs after the first render,
  /// when [inputId] changes and when the field gets the focus (a label
  /// rendered later by an `*ngIf`).
  void _refreshNativeLabel() {
    if (_destroyed) return;
    final found = liLabelIdFor(nativeElement, inputId);
    if (found == _nativeLabelId) return;
    _nativeLabelId = found;
    _markForCheck();
  }

  @override
  void ngAfterViewInit() {
    _viewInitialized = true;
    _scheduleNativeLabelLookup();
  }

  @HostListener('focusin')
  void onHostFocusIn() {
    if (inputId.trim().isNotEmpty) {
      _refreshNativeLabel();
    }
  }

  String get searchPlaceholder => _isEnglishLocale ? 'Search' : 'Buscar';

  String get searchAriaLabel =>
      _isEnglishLocale ? 'Search options' : 'Buscar opções';

  String get resolvedClearButtonLabel => clearButtonLabel.trim().isNotEmpty
      ? clearButtonLabel.trim()
      : (_isEnglishLocale ? 'Clear selection' : 'Limpar seleção');

  String get normalizedTriggerIconMode {
    switch (triggerIconMode.trim().toLowerCase()) {
      case 'overlay':
        return 'overlay';
      case 'addon':
        return 'addon';
      case 'hidden':
        return 'hidden';
      default:
        return 'default';
    }
  }

  bool get usesOverlayTriggerIcon => normalizedTriggerIconMode == 'overlay';

  bool get usesAddonTriggerIcon => normalizedTriggerIconMode == 'addon';

  bool get hidesNativeIndicator => normalizedTriggerIconMode != 'default';

  bool get showsTriggerIcon =>
      normalizedTriggerIconMode == 'overlay' ||
      normalizedTriggerIconMode == 'addon';

  String get selectedDataValue => selectedValues.join(',');

  String? optionDataValue(CustomMultiSelectItem option) =>
      option.value?.toString();

  String get resolvedTriggerIconClass {
    final custom = triggerIconClass.trim();
    return custom.isNotEmpty ? custom : 'ph ph-caret-down';
  }

  String get resolvedButtonClass => _joinClasses(<String>[
        'form-select',
        _formSelectSizeClass,
        'dropdown-button',
        hidesNativeIndicator ? 'dropdown-button--no-native-indicator' : '',
        usesOverlayTriggerIcon ? 'dropdown-button--with-overlay-icon' : '',
        showClearButton && hasSelection ? 'dropdown-button--with-clear' : '',
        effectiveInvalid ? 'is-invalid' : '',
        effectiveValid ? 'is-valid' : '',
      ]);

  String get resolvedInputGroupClass => _joinClasses(<String>[
        'input-group',
        _inputGroupSizeClass,
      ]);

  String get resolvedSearchInputClass => _joinClasses(<String>[
        'form-control',
        _formControlSizeClass,
      ]);

  String get resolvedFeedbackClass => _joinClasses(<String>[
        'invalid-feedback',
        'd-block',
        feedbackClass,
      ]);

  final StreamController<dynamic> _changeController =
      StreamController<dynamic>();
  final StreamController<List<dynamic>> _modelChangeController =
      StreamController<List<dynamic>>();
  final StreamController<dynamic> _userChangeController =
      StreamController<dynamic>();
  final StreamController<bool> _openChangeController =
      StreamController<bool>.broadcast();

  /// Synchronous so `preventDefault()` runs before the dropdown opens.
  final StreamController<LiBeforeOpenEvent> _beforeOpenController =
      StreamController<LiBeforeOpenEvent>.broadcast(sync: true);
  bool _destroyed = false;
  bool _overlayRelayoutPending = false;

  @Output('currentValueChange')
  Stream<dynamic> get onValueChange => _changeController.stream;

  @Output('modelChange')
  Stream<List<dynamic>> get onModelChange => _modelChangeController.stream;

  @Output('userValueChange')
  Stream<dynamic> get onUserValueChange => _userChangeController.stream;

  /// Emits `true` when the dropdown opens and `false` when it closes.
  ///
  /// Only real transitions are emitted, so repeated `openDropdown()` calls on
  /// an already open dropdown stay silent. Nothing is emitted while the
  /// component is being destroyed.
  ///
  /// Useful to defer loading the option list until the user actually opens the
  /// select.
  @Output()
  Stream<bool> get openChange => _openChangeController.stream;

  /// Emitted right before the dropdown opens, while it is still closed.
  ///
  /// Calling `preventDefault()` on the event keeps the dropdown closed and
  /// suppresses the matching [openChange]. Only emitted for a real open, so an
  /// already open dropdown never re-emits it.
  ///
  /// The stream is synchronous: `preventDefault()` has to be called from the
  /// handler itself, not after an `await`.
  @Output()
  Stream<LiBeforeOpenEvent> get beforeOpen => _beforeOpenController.stream;

  @ContentChildren(LiMultiOptionComponent)
  List<LiMultiOptionComponent> childrenSelectOptions = [];

  @ContentChild(LiMultiSelectTriggerDirective)
  LiMultiSelectTriggerDirective? triggerTemplate;

  @override
  void ngAfterContentInit() {
    for (final opt in childrenSelectOptions) {
      opt.parent = this;
    }

    // Projected li-multi-option labels are safer to read after the current
    // rendering microtask, otherwise empty labels can be captured.
    Future.microtask(_syncProjectedOptions);
  }

  @override
  void ngAfterChanges() {
    _rebuildValidationConfig();
    _markForCheck();
  }

  @override
  void writeValue(dynamic newVal) {
    _lastWrittenValues =
        newVal is List ? List<dynamic>.from(newVal) : const <dynamic>[];
    _applySelectedValues(_lastWrittenValues!);
    runValidation();
    _markForCheck();
  }

  void _applySelectedValues(List<dynamic> values) {
    for (final option in options) {
      option.selected = values.any(
        (value) => _areValuesEqual(option.value, value),
      );
    }
  }

  dynamic Function(dynamic, {String rawValue})? _callback;

  @override
  void registerOnChange(callback) {
    _callback = callback;
  }

  // optionally you can implement the rest interface methods
  @override
  void registerOnTouched(TouchFunction callback) {
    _onTouched = callback;
  }

  @override
  void onDisabledChanged(bool state) {
    isDisabled = state;
    _markForCheck();
  }

  @ViewChild('dropdownContainer')
  html.Element? dropdownContainerEle;

  @ViewChild('inputSearch')
  html.InputElement? inputSearch;

  @ViewChild('dropdownButton')
  html.Element? dropdownButtonElement;

  List<dynamic> get selectedValues =>
      options.where((opt) => opt.selected).map((e) => e.value).toList();

  List<dynamic> get selectedModels =>
      options.where((opt) => opt.selected).map((e) => e.instanceObj).toList();

  List<String> get selectedLabels =>
      options.where((opt) => opt.selected).map((e) => e.text).toList();

  bool get hasSelection => options.any((option) => option.selected);

  bool dropdownOpen = false;
  late final LiMultiSelectTriggerContext triggerContext =
      LiMultiSelectTriggerContext._(this);

  @Input()
  String? name;

  /// define de key used get label to diplay from data source options
  @Input('labelKey')
  String labelKey = 'label';

  @Input('valueKey')
  String? valueKey;

  List<CustomMultiSelectItem> options = [];

  int get minHeight {
    var mh = options.length < 5 ? options.length * 25 : 5 * 25;
    return mh;
  }

  html.Element get listElement => dropdownContainerEle!.querySelector('ul')!;

  /// dataSource
  @Input()
  set dataSource(dynamic ops) {
    final nextOptions = <CustomMultiSelectItem>[];
    if (ops is List<Map<String, dynamic>>) {
      for (final map in ops) {
        nextOptions.add(
          CustomMultiSelectItem(
            value: valueKey != null ? map[valueKey] : map,
            text: map[labelKey],
            instanceObj: map,
          ),
        );
      }
      _applyDataSource(nextOptions);
    } else if (ops is DataFrame) {
      var opAsMap = ops.itemsAsMap;
      for (var i = 0; i < ops.length; i++) {
        var map = opAsMap[i];
        nextOptions.add(
          CustomMultiSelectItem(
            value: valueKey != null ? map[valueKey] : ops[i],
            text: map[labelKey] ?? '',
            instanceObj: ops[i],
          ),
        );
      }
      _applyDataSource(nextOptions);
    } else {
      throw InvalidArgumentException(LiMultiSelectComponent, ops);
    }
  }

  //placeholder
  @Input()
  String placeholder = 'Selecione';

  @override
  void ngOnInit() {
    connectValidationForm(_formDirective);
    _rebuildValidationConfig();
    final pendingValues = _lastWrittenValues;
    if (pendingValues != null) {
      _applySelectedValues(pendingValues);
      runValidation();
      _markForCheck();
    }
  }

  void _ensureOverlay() {
    final reference = dropdownButtonElement;
    final floating = dropdownContainerEle;

    if (_overlay != null || reference == null || floating == null) {
      return;
    }

    _overlay = PopperAnchoredOverlay.attach(
      referenceElement: reference,
      floatingElement: floating,
      portalOptions: resolveModalAwarePortalOptions(
        hostClassName: 'LiMultiSelectComponent',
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

  /// Emits [beforeOpen] and reports whether the open should go ahead.
  bool _dispatchBeforeOpen() {
    if (_destroyed) {
      return false;
    }

    final event = LiBeforeOpenEvent();
    _beforeOpenController.add(event);
    return !event.defaultPrevented;
  }

  void closeDropdown({
    bool markForCheck = true,
    bool restoreFocus = false,
    html.Element? preserveFocusTarget,
  }) {
    final wasOpen = dropdownOpen;

    for (final element in dropdownContainerEle?.querySelectorAll('li') ??
        const <html.Element>[]) {
      if (element.classes.contains('dropdown-item-hover')) {
        element.classes.remove('dropdown-item-hover');
      }
    }

    dropdownOpen = false;
    activeIndex = -1;
    _overlayRelayoutPending = false;

    for (final option in options) {
      option.visible = true;
    }
    inputSearch?.value = '';

    _overlay?.stopAutoUpdate();
    _resizeWatch.disconnect();

    if (wasOpen) {
      _markTouched();
    }

    if (restoreFocus && wasOpen) {
      dropdownButtonElement?.focus();
    } else if (_canPreserveFocus(preserveFocusTarget)) {
      Future<void>.microtask(() {
        final focusTarget = preserveFocusTarget;
        if (focusTarget is html.HtmlElement &&
            focusTarget.isConnected == true) {
          focusTarget.focus();
        }
      });
    }

    if (wasOpen && !_destroyed) {
      _openChangeController.add(false);
    }

    if (markForCheck) {
      _markForCheck();
    }
  }

  void openDropdown() {
    if (isDisabled) {
      return;
    }

    final wasOpen = dropdownOpen;

    if (!wasOpen && !_dispatchBeforeOpen()) {
      return;
    }

    _ensureOverlay();

    if (childrenSelectOptions.isNotEmpty) {
      _syncProjectedOptions(markForCheck: false);
    }

    dropdownContainerEle?.setAttribute('aria-expanded', 'true');

    dropdownOpen = true;
    _overlay?.startAutoUpdate();
    _resizeWatch.observe(
        <html.Element?>[dropdownButtonElement, dropdownContainerEle]);
    Future.delayed(const Duration(milliseconds: 20), () {
      _overlay?.update();
    });

    if (!wasOpen) {
      _openChangeController.add(true);
    }

    _markForCheck();
  }

  void onLiClickHandle(dynamic event, CustomMultiSelectItem value) {
    if (isDisabled) {
      return;
    }

    event.preventDefault();
    _toggleOptionSelection(value);
  }

  void onCheckboxClickHandle(dynamic event, CustomMultiSelectItem option) {
    if (isDisabled) {
      return;
    }

    event.stopPropagation();
    _toggleOptionSelection(option);
  }

  void toggleDropdown() {
    if (isDisabled) {
      return;
    }

    // openDropdown/closeDropdown own `dropdownOpen`; flipping it here first
    // made both of them read the already-updated state as their previous one.
    if (dropdownOpen) {
      closeDropdown(restoreFocus: true);
    } else {
      openDropdown();
    }
  }

  /// Keyboard of the trigger, following the WAI-ARIA APG select-only
  /// combobox with a multi-selectable listbox.
  ///
  /// Closed: Enter, Space, F4, ArrowDown and ArrowUp open the panel (the
  /// arrows also highlight the first/last option); Delete and Backspace clear
  /// the selection when [showClearButton] is on.
  ///
  /// Open: ArrowDown/ArrowUp move the highlight, Home/End go to the ends,
  /// Enter and Space toggle the highlighted option and keep the panel open,
  /// Escape closes and Tab closes and moves on. The highlighted option is
  /// exposed through `aria-activedescendant`, so the focus never leaves the
  /// trigger.
  void handleTriggerKeydown(html.Event event) {
    if (event is! html.KeyboardEvent) {
      return;
    }

    if (dropdownOpen) {
      _handleOpenKeydown(event, fromSearch: false);
      return;
    }

    if (isDisabled || event.ctrlKey || event.metaKey) {
      return;
    }

    final key = event.key;
    if (key == 'Enter' ||
        event.code == 'NumpadEnter' ||
        key == ' ' ||
        key == 'Spacebar' ||
        key == 'F4' ||
        key == 'ArrowDown' ||
        key == 'ArrowUp') {
      event.preventDefault();
      openDropdown();
      if (key == 'ArrowDown') {
        _highlightIndex(_nextVisibleIndex(-1, 1));
      } else if (key == 'ArrowUp') {
        _highlightIndex(_nextVisibleIndex(-1, -1));
      }
      return;
    }

    if ((key == 'Delete' || key == 'Backspace') &&
        showClearButton &&
        hasSelection) {
      event.preventDefault();
      reset(emitUserValueChange: true);
      _markForCheck();
    }
  }

  /// Keyboard of the search field inside the open panel: the arrows, Enter
  /// and Escape act on the list like on the trigger; Space, Home and End stay
  /// with the text.
  void handleSearchKeydown(html.Event event) {
    if (event is! html.KeyboardEvent || !dropdownOpen) {
      return;
    }
    _handleOpenKeydown(event, fromSearch: true);
  }

  void _handleOpenKeydown(html.KeyboardEvent event,
      {required bool fromSearch}) {
    final key = event.key;

    if (key == 'Escape') {
      event.preventDefault();
      closeDropdown(restoreFocus: true);
      return;
    }

    if (key == 'Tab') {
      closeDropdown();
      return;
    }

    if (event.ctrlKey || event.metaKey || event.altKey) {
      return;
    }

    switch (key) {
      case 'ArrowDown':
        event.preventDefault();
        _highlightIndex(_nextVisibleIndex(activeIndex, 1));
        return;
      case 'ArrowUp':
        event.preventDefault();
        _highlightIndex(_nextVisibleIndex(activeIndex, -1));
        return;
      case 'Home':
      case 'End':
        if (fromSearch) {
          return;
        }
        event.preventDefault();
        _highlightIndex(_nextVisibleIndex(-1, key == 'Home' ? 1 : -1));
        return;
      case 'Enter':
        event.preventDefault();
        _toggleActiveOptionOrClose();
        return;
      case ' ':
      case 'Spacebar':
        if (fromSearch) {
          return;
        }
        event.preventDefault();
        _toggleActiveOptionOrClose();
        return;
    }
  }

  void _toggleActiveOptionOrClose() {
    if (activeIndex >= 0 &&
        activeIndex < options.length &&
        options[activeIndex].visible) {
      _toggleOptionSelection(options[activeIndex]);
      return;
    }
    closeDropdown(restoreFocus: true);
  }

  /// The next visible option after [fromIndex] in [direction] (`1` or `-1`),
  /// or [fromIndex] itself at the end of the list (no wrap). With [fromIndex]
  /// `-1` the search starts at the first option going down or at the last
  /// one going up.
  int _nextVisibleIndex(int fromIndex, int direction) {
    if (options.isEmpty) {
      return -1;
    }
    var index = fromIndex < 0
        ? (direction > 0 ? 0 : options.length - 1)
        : fromIndex + direction;
    while (index >= 0 && index < options.length) {
      if (options[index].visible) {
        return index;
      }
      index += direction;
    }
    return fromIndex;
  }

  void _highlightIndex(int index) {
    if (index < 0 || index >= options.length) {
      return;
    }
    activeIndex = index;
    _markForCheck();
    final list = dropdownContainerEle?.querySelector('[role="listbox"]');
    final item = list?.querySelector('#${optionId(index)}');
    if (list == null || item == null) {
      return;
    }
    final listRect = list.getBoundingClientRect();
    final itemRect = item.getBoundingClientRect();
    if (itemRect.top < listRect.top) {
      list.scrollTop -= (listRect.top - itemRect.top).ceil();
    } else if (itemRect.bottom > listRect.bottom) {
      list.scrollTop += (itemRect.bottom - listRect.bottom).ceil();
    }
  }

  @override
  void ngOnDestroy() {
    _destroyed = true;
    closeDropdown(markForCheck: false);
    _resizeWatch.disconnect();
    _overlay?.dispose();
    disconnectValidationForm();
    _changeController.close();
    _modelChangeController.close();
    _userChangeController.close();
    _openChangeController.close();
    _beforeOpenController.close();
  }

  void reset({bool emitUserValueChange = false}) {
    validationDirty = true;
    for (final element in options) {
      element.selected = false;
    }
    _lastWrittenValues = <dynamic>[];
    _changeController.add(selectedValues);
    _modelChangeController.add(selectedModels);
    if (emitUserValueChange) {
      _userChangeController.add(selectedValues);
    }
    if (_callback != null) {
      _callback!(selectedValues);
    }
    _markTouched();
    runValidation();
    _markForCheck();
    _scheduleOverlayUpdate();
  }

  void clearFromTriggerTemplate([html.Event? event]) {
    event?.preventDefault();
    event?.stopPropagation();

    if (isDisabled || !hasSelection) {
      return;
    }

    reset(emitUserValueChange: true);
    dropdownButtonElement?.focus();
  }

  void clearSelection(html.Event event) {
    clearFromTriggerTemplate(event);
  }

  void _toggleOptionSelection(CustomMultiSelectItem option) {
    validationDirty = true;
    option.selected = !option.selected;
    _lastWrittenValues = selectedValues;

    _changeController.add(selectedValues);
    _modelChangeController.add(selectedModels);
    _userChangeController.add(selectedValues);
    if (_callback != null) {
      _callback!(selectedValues);
    }
    _markTouched();
    runValidation();
    _markForCheck();
    _scheduleOverlayUpdate();
  }

  bool _canPreserveFocus(html.Element? element) {
    if (element is! html.HtmlElement || element.isConnected != true) {
      return false;
    }

    final tabIndex = element.tabIndex;
    if (tabIndex != null && tabIndex >= 0) {
      return true;
    }

    return element is html.InputElement ||
        element is html.ButtonElement ||
        element is html.SelectElement ||
        element is html.TextAreaElement ||
        element.attributes.containsKey('contenteditable');
  }

  void searchHandle(String? searchString) {
    final query = searchString?.trim() ?? '';
    if (query.isEmpty) {
      for (final option in options) {
        option.visible = true;
      }
      _markForCheck();
      _scheduleOverlayUpdate();
      return;
    }

    for (final option in options) {
      option.visible = option.text.containsIgnoreAccents(query) ||
          option.value.toString() == query;
    }
    if (activeIndex >= 0 &&
        activeIndex < options.length &&
        !options[activeIndex].visible) {
      activeIndex = -1;
    }
    _markForCheck();
    _scheduleOverlayUpdate();
  }

  void _applyDataSource(List<CustomMultiSelectItem> nextOptions) {
    // Ignore equivalent option lists so parent change detection does not keep
    // rebuilding the same state and retriggering this component indefinitely.
    if (_sameOptions(options, nextOptions)) {
      return;
    }

    final valuesToRestore = _lastWrittenValues ?? selectedValues;
    options = nextOptions;
    _applySelectedValues(valuesToRestore);
    runValidation();
    _markForCheck();
  }

  void _syncProjectedOptions({bool markForCheck = true}) {
    if (childrenSelectOptions.isEmpty) {
      return;
    }

    final nextOptions = <CustomMultiSelectItem>[];
    for (final opt in childrenSelectOptions) {
      nextOptions.add(
        CustomMultiSelectItem(
          value: opt.value,
          text: opt.text,
          instanceObj: opt.value,
        ),
      );
    }

    final didChange = !_sameOptions(options, nextOptions);
    if (!didChange) {
      return;
    }

    final valuesToRestore = _lastWrittenValues ?? selectedValues;
    options = nextOptions;
    _applySelectedValues(valuesToRestore);

    runValidation();

    if (markForCheck) {
      _markForCheck();
    }
  }

  bool _sameOptions(
    List<CustomMultiSelectItem> currentOptions,
    List<CustomMultiSelectItem> nextOptions,
  ) {
    if (identical(currentOptions, nextOptions)) {
      return true;
    }

    if (currentOptions.length != nextOptions.length) {
      return false;
    }

    for (var i = 0; i < currentOptions.length; i++) {
      final current = currentOptions[i];
      final next = nextOptions[i];
      if (current.text != next.text || current.value != next.value) {
        return false;
      }
    }

    return true;
  }

  /// Puts the panel below the trigger, or above when it only fits there, or
  /// on the roomier side; the list is what gets capped and scrolls.
  ///
  /// The list also has a minimum height (room for up to five options), which
  /// CSS lets win over `max-height`: it is lowered to the cap when the cap is
  /// tighter, and the panel is placed again with the height that results.
  void _handleOverlayLayout(PopperLayout layout) {
    _placeOverlay(layout);

    final cap = double.tryParse(listElement.style.maxHeight.replaceAll('px', ''));
    final minListHeight =
        cap == null ? minHeight.toDouble() : math.min(minHeight.toDouble(), cap);
    final desiredMinHeight = '${minListHeight.floor()}px';
    if (listElement.style.minHeight != desiredMinHeight) {
      listElement.style.minHeight = desiredMinHeight;
      _placeOverlay(layout);
    }
  }

  /// One [placeAnchoredOverlay] pass with the list as the scroll element.
  void _placeOverlay(PopperLayout layout) {
    placeAnchoredOverlay(
      floatingElement: dropdownContainerEle,
      layout: layout,
      scrollElement: listElement,
      minScrollHeight: 50,
    );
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

  void _markForCheck() {
    _changeDetectorRef.markForCheck();
  }

  void _rebuildValidationConfig() {
    rebuildValidationConfig();
    runValidation();
  }

  void _markTouched() {
    if (validationTouched) {
      _onTouched();
      return;
    }
    validationTouched = true;
    _onTouched();
    runValidation();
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

  String get _inputGroupSizeClass {
    switch (_normalizedSize) {
      case 'sm':
        return 'input-group-sm';
      case 'lg':
        return 'input-group-lg';
      default:
        return '';
    }
  }

  String _joinClasses(List<String> values) {
    return values
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(' ');
  }

  bool _areValuesEqual(dynamic optionValue, dynamic modelValue) {
    final customCompare = compareWith;
    if (customCompare != null) {
      return customCompare(optionValue, modelValue);
    }
    return optionValue == modelValue;
  }
}
