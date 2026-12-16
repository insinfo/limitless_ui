import 'dart:async';
import 'dart:html' as html;

import 'package:essential_core/essential_core.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:popper/popper.dart';
import '../../core/aria.dart';
import '../../core/overlay_layers.dart';

import '../../core/li_before_open_event.dart';
import '../../core/overlay_positioning.dart';
import '../../directives/li_form_directive.dart';
import '../../exceptions/invalid_argument_exception.dart';
import '../../validation/li_validated_field.dart';
import 'li_option.dart';
import '../../core/outside_click.dart';

class CustomSelectItem {
  String text;
  dynamic value;
  bool disabled;
  bool selected = false;
  bool hover = false;
  bool visible = true;
  dynamic instanceObj;

  CustomSelectItem({
    required this.text,
    this.value,
    this.instanceObj,
    this.disabled = false,
  });
}

class LiSelectTriggerContext {
  LiSelectTriggerContext._(this._component);

  final LiSelectComponent _component;

  CustomSelectItem? get selectedItem => _component.currentValue;

  dynamic get selectedValue => _component.currentValue?.value;

  String get selectedLabel => _component.currentValue?.text ?? '';

  String get displayValue =>
      _component.currentValue?.text ?? _component.placeholder;

  String get placeholder => _component.placeholder;

  bool get hasSelection => _component.hasSelection;

  bool get disabled => _component.isDisabled;

  bool get readonly => _component.readonly;

  bool get isOpen => _component.dropdownOpen;

  void open() => _component.openDropdown();

  void close() => _component.closeDropdown();

  void toggle() => _component.toggleDropdown();

  void clear([html.Event? event]) => _component.clearSelection(event);
}

@Directive(selector: 'template[liSelectTrigger]')
class LiSelectTriggerDirective {
  LiSelectTriggerDirective(this.templateRef);

  final TemplateRef templateRef;
}

@Component(
  selector: 'li-select',
  changeDetection: ChangeDetectionStrategy.onPush,
  templateUrl: 'li_select.html',
  styleUrls: ['li_select.css'],
  directives: [
    coreDirectives,
    formDirectives,
    LiSelectTriggerDirective,
  ],
  providers: [
    ExistingProvider.forToken(ngValueAccessor, LiSelectComponent),
  ],
)
class LiSelectComponent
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

  LiSelectComponent(
    this.nativeElement,
    this._changeDetectorRef, [
    @Optional() this._formDirective,
  ]) {
    final seq = _nextSequence++;
    listboxId = 'li-select-listbox-$seq';
    _idPrefix = 'li-select-opt-$seq';
    errorTextId = 'li-select-$seq-invalid-feedback';
    helperTextId = 'li-select-$seq-helper';
    _generatedInputId = 'li-select-$seq-combobox';
  }

  /// Id of the error message under the field, unique per instance.
  late final String errorTextId;

  /// Id of the [helperText] under the field, unique per instance.
  late final String helperTextId;

  static int _nextSequence = 0;

  PopperAnchoredOverlay? _overlay;

  /// Re-runs the layout when the panel or the field changes size while open.
  late final LiOverlayResizeWatch _resizeWatch =
      LiOverlayResizeWatch(() => _overlay?.update());
  final StreamController<dynamic> _changeController =
      StreamController<dynamic>();
  final StreamController<dynamic> _modelChangeController =
      StreamController<dynamic>();
  final StreamController<dynamic> _userChangeController =
      StreamController<dynamic>();
  final StreamController<bool> _openChangeController =
      StreamController<bool>.broadcast();

  /// Synchronous so `preventDefault()` runs before the dropdown opens.
  final StreamController<LiBeforeOpenEvent> _beforeOpenController =
      StreamController<LiBeforeOpenEvent>.broadcast(sync: true);
  bool _destroyed = false;
  StreamSubscription<html.Event>? _documentClickSubscription;
  StreamSubscription<html.KeyboardEvent>? _documentKeySubscription;
  bool _overlayRelayoutPending = false;
  dynamic _lastWrittenValue;

  dynamic Function(dynamic, {String rawValue})? _ngModelValueChangeCallback;
  TouchFunction _onTouched = () {};

  @Input('disabled')
  bool isDisabled = false;

  /// Shows the selected value without letting the user change it.
  ///
  /// Unlike [isDisabled], the trigger stays focusable and keeps the regular
  /// field colours, so the value can still be read, tabbed to and announced by
  /// a screen reader (`aria-readonly`). The panel does not open, the clear
  /// button is hidden and the caret is dropped so the field does not invite a
  /// click. Programmatic writes through `ngModel` still go through.
  @Input()
  bool readonly = false;

  /// Whether the user can open the panel or change the value.
  bool get isInteractive => !isDisabled && !readonly;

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
  /// listbox of the panel, as in the APG select-only combobox. Takes
  /// precedence over [ariaLabel] and over a `<label for>` of [inputId].
  @Input()
  String? ariaLabelledBy;

  /// Id of the focusable combobox element (the trigger button, or the custom
  /// trigger), so a `<label for="...">` of the page can name it. Empty uses
  /// a generated id.
  ///
  /// Do not reuse the host `id` here: the host element keeps that attribute
  /// and the page would end up with two elements with the same id.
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

  /// Autofill token of the field (`address-level1`, `address-level2`,
  /// `country`...), as in the `autocomplete` attribute of a native control.
  ///
  /// The combobox is not a form control, so the browser cannot fill it. When
  /// this is set (and is not `off`), the component renders a visually hidden
  /// native `<select>` with the same options and this token — out of the tab
  /// order and hidden from assistive technologies — and, when the browser
  /// autofills it, selects the matching option as a user selection
  /// (`ngModel`, `currentValueChange`, `userValueChange`). Chromium browsers
  /// fill hidden native selects; browsers that only fill visible fields leave
  /// it alone, and the field is chosen by hand as before.
  @Input()
  String autocomplete = '';

  @Input()
  bool showClearButton = false;

  /// Supported values: `default`, `overlay`, `addon`, `hidden`.
  @Input()
  String triggerIconMode = 'default';

  @Input()
  String triggerIconClass = '';

  @override
  @Input()
  String locale = 'pt_BR';

  @Input()
  String size = '';

  /// Whether the search input is displayed in the dropdown.
  ///
  /// **CRITICAL — DO NOT set this to `false` by default.**
  /// The inline search box is the primary reason this custom select exists.
  /// Without it, this component offers no advantage over a plain `<select>`.
  /// Removing or hiding it by default will break every consumer that relies
  /// on filtering through long option lists (e.g. Unidades, Órgãos, Bancos).
  @Input()
  bool searchable = true;

  /// Selects the first enabled option when the written model value is `null`.
  ///
  /// The default is `false` so optional fields can keep an explicit empty
  /// state instead of visually selecting the first business option.
  @Input()
  bool autoSelectFirstOption = false;

  @Input()
  bool Function(dynamic optionValue, dynamic modelValue)? compareWith;

  @Output('currentValueChange')
  Stream<dynamic> get onValueChange => _changeController.stream;

  @Output('modelChange')
  Stream<dynamic> get onModelChange => _modelChangeController.stream;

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

  @ContentChildren(LiOptionComponent)
  List<LiOptionComponent> childrenSelectOptions = [];

  @ContentChild(LiSelectTriggerDirective)
  LiSelectTriggerDirective? triggerTemplate;

  @ViewChild('dropdownContainer')
  html.Element? dropdownContainerEle;

  @ViewChild('inputSearch')
  html.InputElement? inputSearch;

  @ViewChild('dropdownButton')
  html.Element? dropdownButtonElement;

  int currentIndex = -1;
  CustomSelectItem? currentValue;
  bool dropdownOpen = false;

  /// Typed characters of the current type-to-select run (see
  /// [_typeaheadIndex]), reset after [_typeaheadResetMs] without typing.
  String _typeaheadBuffer = '';
  int _typeaheadLastKeyAt = 0;
  static const int _typeaheadResetMs = 1000;
  late final LiSelectTriggerContext triggerContext =
      LiSelectTriggerContext._(this);

  late final String listboxId;
  late final String _idPrefix;

  String optionId(int index) => '$_idPrefix-$index';

  String? get activeDescendantId {
    if (!dropdownOpen || currentIndex < 0 || currentIndex >= options.length) {
      return null;
    }
    return optionId(currentIndex);
  }

  bool get _isEnglishLocale => locale.toLowerCase().startsWith('en');

  @override
  dynamic get validationValue => currentValue?.value;

  @override
  String get externalErrorText => errorText;

  @override
  String? get validationFieldName => id.trim().isEmpty ? null : id.trim();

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
  /// when it is a plain value, otherwise its label, so the browser can match
  /// either the code (`RJ`) or the name (`Rio de Janeiro`).
  String autofillOptionValue(CustomSelectItem option) {
    final value = option.value;
    if (value is String || value is num || value is bool) {
      return value.toString();
    }
    return option.text;
  }

  /// Handles the browser filling the hidden autofill `<select>`: selects the
  /// option at the same position, like a user selection.
  void handleAutofillChange(html.Event event) {
    final target = event.target;
    if (target is! html.SelectElement) return;
    final index = (target.selectedIndex ?? 0) - 1;
    if (isInteractive && index >= 0 && index < options.length) {
      final option = options[index];
      if (!option.disabled) {
        if (!identical(option, currentValue)) {
          select(option);
        }
        return;
      }
    }
    // Nothing to select: put the hidden field back on the current value.
    final current = currentValue;
    target.selectedIndex = current == null ? 0 : options.indexOf(current) + 1;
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

  String get resolvedClearButtonLabel =>
      _isEnglishLocale ? 'Clear selection' : 'Limpar seleção';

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

  bool get hasSelection => currentValue != null;

  bool get showsClearButton => showClearButton && hasSelection && !readonly;

  String? get selectedDataValue => currentValue?.value?.toString();

  String? optionDataValue(CustomSelectItem option) => option.value?.toString();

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
        showsClearButton ? 'dropdown-button--with-clear' : '',
        readonly ? 'dropdown-button--readonly' : '',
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

  @Input('id')
  String id = 'li_select_1';

  @Input()
  String? name;

  /// Key of each option map that holds the visible text.
  ///
  /// Changing it rebuilds the options from the last [dataSource], so the order of
  /// the bindings in the template does not matter: `[dataSource]` may come before
  /// `[labelKey]`/`[valueKey]` even when the data source is a constant.
  @Input('labelKey')
  set labelKey(String value) {
    if (value == _labelKey) return;
    _labelKey = value;
    _rebuildFromLastDataSource();
  }

  String get labelKey => _labelKey;
  String _labelKey = 'label';

  /// Key of each option map that holds the value; `null` uses the whole item.
  /// Changing it rebuilds the options, like [labelKey].
  @Input('valueKey')
  set valueKey(String? value) {
    if (value == _valueKey) return;
    _valueKey = value;
    _rebuildFromLastDataSource();
  }

  String? get valueKey => _valueKey;
  String? _valueKey;

  /// Key of each option map that marks it as disabled. Changing it rebuilds the
  /// options, like [labelKey].
  @Input('disabledKey')
  set disabledKey(String? value) {
    if (value == _disabledKey) return;
    _disabledKey = value;
    _rebuildFromLastDataSource();
  }

  String? get disabledKey => _disabledKey;
  String? _disabledKey;

  /// The last value given to [dataSource], kept to rebuild the options when a key
  /// input arrives after it.
  dynamic _lastDataSource;

  List<CustomSelectItem> options = [];

  int get minHeight {
    final visibleOptions = options.length < 5 ? options.length : 5;
    return visibleOptions * 25;
  }

  html.Element get listElement => dropdownContainerEle!.querySelector('ul')!;

  @override
  void ngAfterContentInit() {
    for (final opt in childrenSelectOptions) {
      opt.parent = this;
    }

    // Projected li-option content may not be fully reflected in the DOM text
    // at the exact moment ngAfterContentInit runs. Read it on the next microtask
    // so projected labels are captured correctly.
    Future.microtask(_syncProjectedOptions);
  }

  @override
  void ngAfterChanges() {
    _rebuildValidationConfig();
    _markForCheck();
  }

  @override
  void writeValue(dynamic newVal) {
    _lastWrittenValue = newVal;
    if (newVal == null) {
      currentValue = null;
      if (autoSelectFirstOption) {
        currentValue = options.where((option) => !option.disabled).firstOrNull;
      }
      runValidation();
      _markForCheck();
      return;
    }

    _selectCurrentValue(newVal);
    runValidation();
    _markForCheck();
  }

  @override
  void registerOnChange(callback) {
    _ngModelValueChangeCallback = callback;
  }

  @override
  void registerOnTouched(TouchFunction callback) {
    _onTouched = callback;
  }

  @override
  void onDisabledChanged(bool isDisabled) {
    this.isDisabled = isDisabled;
    _markForCheck();
  }

  @Input()
  set dataSource(dynamic ops) {
    _lastDataSource = ops;
    _buildOptionsFrom(ops);
  }

  /// Rebuilds the options from [_lastDataSource] after a key input changed; does
  /// nothing before the first [dataSource].
  void _rebuildFromLastDataSource() {
    final ops = _lastDataSource;
    if (ops == null) return;
    _buildOptionsFrom(ops);
  }

  /// Turns [ops] (a `List<Map<String, dynamic>>` or a `DataFrame`) into options,
  /// reading [labelKey], [valueKey] and [disabledKey].
  void _buildOptionsFrom(dynamic ops) {
    final nextOptions = <CustomSelectItem>[];

    if (ops is List<Map<String, dynamic>>) {
      for (final map in ops) {
        nextOptions.add(
          CustomSelectItem(
            value: valueKey != null ? map[valueKey] : map,
            text: map[labelKey]?.toString() ?? '',
            instanceObj: map,
            disabled: disabledKey != null ? map[disabledKey] == true : false,
          ),
        );
      }
      _applyDataSource(nextOptions);
      return;
    }

    if (ops is DataFrame) {
      final opAsMap = ops.itemsAsMap;
      for (var i = 0; i < ops.length; i++) {
        final map = opAsMap[i];
        nextOptions.add(
          CustomSelectItem(
            value: valueKey != null ? map[valueKey] : ops[i],
            text: map[labelKey] ?? '',
            instanceObj: ops[i],
            disabled: disabledKey != null ? map[disabledKey] == true : false,
          ),
        );
      }
      _applyDataSource(nextOptions);
      return;
    }

    throw InvalidArgumentException(LiSelectComponent, ops);
  }

  /// Text rendered in the trigger while no option is selected.
  ///
  /// Set it to an empty string, for example `[placeholder]="''"`, when the
  /// empty state should be visually blank.
  @Input()
  String placeholder = 'Selecione';

  @override
  void ngOnInit() {
    connectValidationForm(_formDirective);
    _rebuildValidationConfig();
    if (_lastWrittenValue != null) {
      _selectCurrentValue(_lastWrittenValue);
    } else if (autoSelectFirstOption) {
      currentValue = options.where((option) => !option.disabled).firstOrNull;
    } else {
      currentValue = null;
    }
    runValidation();
    _markForCheck();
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
        hostClassName: 'LiSelectComponent',
        referenceElement: reference,
        baseHostZIndex: LiOverlayLayers.anchoredMenu,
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
        offset: const PopperOffset(mainAxis: 8),
        matchReferenceWidth: triggerTemplate == null,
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

  void closeDropdown({bool markForCheck = true}) {
    final wasOpen = dropdownOpen;

    for (final element in dropdownContainerEle!.querySelectorAll('li')) {
      element.classes.remove('dropdown-item-hover');
    }
    currentIndex = -1;
    dropdownOpen = false;
    _overlayRelayoutPending = false;

    for (final option in options) {
      option.visible = true;
    }

    inputSearch?.value = '';
    _overlay?.stopAutoUpdate();
    _resizeWatch.disconnect();
    _unbindDocumentListeners();

    if (wasOpen) {
      _markTouched();
    }

    if (wasOpen) {
      dropdownButtonElement?.focus();
    }

    if (wasOpen && !_destroyed) {
      _openChangeController.add(false);
    }

    if (markForCheck) {
      _markForCheck();
    }
  }

  void openDropdown() {
    if (!isInteractive) {
      return;
    }

    final wasOpen = dropdownOpen;

    if (!wasOpen && !_dispatchBeforeOpen()) {
      return;
    }

    if (childrenSelectOptions.isNotEmpty) {
      _syncProjectedOptions(markForCheck: false);
    }

    _ensureOverlay();
    currentIndex = currentValue == null ? -1 : options.indexOf(currentValue!);
    dropdownOpen = true;
    _overlay?.startAutoUpdate();
    _resizeWatch.observe(
        <html.Element?>[dropdownButtonElement, dropdownContainerEle]);
    _bindDocumentListeners();

    Future.delayed(const Duration(milliseconds: 20), () {
      _overlay?.update();
      if (searchable) {
        inputSearch?.focus();
      }
    });

    if (!wasOpen) {
      _openChangeController.add(true);
    }

    _markForCheck();
  }

  void setSelectedItemByValue(
    dynamic value, {
    bool isCloseDropDown = true,
    bool isCallNgModelChange = true,
    bool isCallCurrentValueChange = true,
  }) {
    _lastWrittenValue = value;

    for (final option in options) {
      if (!_areValuesEqual(option.value, value) || option.disabled) {
        continue;
      }

      currentValue = option;
      runValidation();

      if (isCloseDropDown && dropdownOpen) {
        closeDropdown();
      }
      if (isCallCurrentValueChange) {
        _changeController.add(currentValue?.value);
        _modelChangeController.add(currentValue?.instanceObj);
      }
      if (isCallNgModelChange && _ngModelValueChangeCallback != null) {
        _ngModelValueChangeCallback!(currentValue?.value);
      }
      _markForCheck();
      return;
    }
  }

  void select(CustomSelectItem selItem) {
    if (selItem.disabled) {
      return;
    }

    final previousValue = currentValue?.value;
    validationDirty = true;
    currentValue = selItem;
    _lastWrittenValue = currentValue?.value;
    closeDropdown();
    _changeController.add(currentValue?.value);
    _modelChangeController.add(currentValue?.instanceObj);
    if (!_areOptionalValuesEqual(previousValue, currentValue?.value)) {
      _userChangeController.add(currentValue?.value);
    }
    _ngModelValueChangeCallback?.call(currentValue?.value);
    _markTouched();
    runValidation();
    _markForCheck();
  }

  void clearSelection([html.Event? event]) {
    event?.stopPropagation();
    if (!isInteractive || currentValue == null) {
      return;
    }

    _clearSelectedItem(isUserInteraction: true);
  }

  void clearSelectedItem({
    bool isCallNgModelChange = true,
    bool isCallCurrentValueChange = true,
  }) {
    _clearSelectedItem(
      isCallNgModelChange: isCallNgModelChange,
      isCallCurrentValueChange: isCallCurrentValueChange,
    );
  }

  void toggleDropdown() {
    if (!isInteractive) {
      return;
    }

    if (dropdownOpen) {
      closeDropdown();
    } else {
      openDropdown();
    }
  }

  void handleTriggerKeydown(html.Event event) {
    if (event is! html.KeyboardEvent) {
      return;
    }

    if (event.code == 'Enter' ||
        event.code == 'NumpadEnter' ||
        event.code == 'Space' ||
        event.key == ' ') {
      event.preventDefault();
      toggleDropdown();
    }
  }

  void _highlightOptionFromIndex() {
    if (currentIndex < 0 || currentIndex >= options.length) {
      return;
    }

    final option = options[currentIndex];
    if (option.disabled || !option.visible) {
      return;
    }

    for (var i = 0; i < options.length; i++) {
      options[i].hover = i == currentIndex;
    }

    final items = dropdownContainerEle!.querySelectorAll('li');
    for (final element in items) {
      element.classes.remove('dropdown-item-hover');
    }

    final item = items[currentIndex]..classes.add('dropdown-item-hover');
    _scrollOptionIntoView(item);
  }

  /// Scrolls the list just enough to show [item], like the native select does
  /// while the highlight moves with the keyboard.
  void _scrollOptionIntoView(html.Element item) {
    final list = listElement;
    final listRect = list.getBoundingClientRect();
    final itemRect = item.getBoundingClientRect();

    if (itemRect.top < listRect.top) {
      list.scrollTop -= (listRect.top - itemRect.top).ceil();
    } else if (itemRect.bottom > listRect.bottom) {
      list.scrollTop += (itemRect.bottom - listRect.bottom).ceil();
    }
  }

  /// Keys on the focused trigger while the panel is closed. The open panel is
  /// handled by the document listener (see [_bindDocumentListeners]).
  @HostListener('keydown')
  void handleKeydownEvents(html.Event event) {
    if (event is! html.KeyboardEvent) {
      return;
    }

    if (dropdownOpen) {
      return;
    }

    _handleClosedKeydown(event);
  }

  /// Mirrors a closed native `<select>` (Windows/Linux behavior):
  /// - ArrowDown/ArrowUp select the next/previous enabled option without
  ///   opening the panel, stopping at the ends;
  /// - Home/End select the first/last enabled option;
  /// - printable characters select by the start of the label (type-to-select);
  /// - Enter, F4 and Alt+ArrowDown/ArrowUp open the panel;
  /// - Space keeps opening the panel (the button's own click).
  ///
  /// Every selection goes through [select], so `ngModel`, `currentValueChange`,
  /// `modelChange` and `userValueChange` are emitted exactly as with a click.
  /// Nothing happens while disabled or [readonly].
  void _handleClosedKeydown(html.KeyboardEvent event) {
    final key = event.key;

    if (key == 'Escape') {
      event.preventDefault();
      closeDropdown();
      return;
    }

    if (!isInteractive || event.ctrlKey || event.metaKey) {
      return;
    }

    if (event.altKey) {
      if (key == 'ArrowDown' || key == 'ArrowUp') {
        event.preventDefault();
        openDropdown();
      }
      return;
    }

    switch (key) {
      case 'Delete':
      case 'Backspace':
        // Keyboard path to the clear button, which sits inside the trigger
        // and therefore cannot take the focus itself.
        if (showsClearButton) {
          event.preventDefault();
          clearSelection();
        }
        return;
      case 'Enter':
      case 'F4':
        event.preventDefault();
        openDropdown();
        return;
      case 'ArrowDown':
        event.preventDefault();
        _selectFromKeyboard(_nextEnabledIndex(_selectedIndex, 1));
        return;
      case 'ArrowUp':
        event.preventDefault();
        _selectFromKeyboard(_nextEnabledIndex(_selectedIndex, -1));
        return;
      case 'Home':
        event.preventDefault();
        _selectFromKeyboard(_nextEnabledIndex(-1, 1));
        return;
      case 'End':
        event.preventDefault();
        _selectFromKeyboard(_nextEnabledIndex(-1, -1));
        return;
    }

    if (_isTypeaheadKey(event)) {
      event.preventDefault();
      _selectFromKeyboard(_typeaheadIndex(key!, _selectedIndex));
    }
  }

  /// Keys while the panel is open:
  /// - ArrowDown/ArrowUp move the highlight, Home/End go to the ends (except
  ///   inside the search field, where they move the caret);
  /// - Enter and Alt+ArrowDown/ArrowUp select the highlighted option (or just
  ///   close when nothing is highlighted), Escape closes;
  /// - printable characters move the highlight by the start of the label when
  ///   the select is not [searchable] (with search they go to the field).
  ///
  /// Tab is handled in [_bindDocumentListeners].
  void _handleOpenKeydown(html.KeyboardEvent event) {
    final key = event.key;

    if (key == 'Escape') {
      event.preventDefault();
      closeDropdown();
      return;
    }

    if (event.ctrlKey || event.metaKey) {
      return;
    }

    if (key == 'Enter' ||
        (event.altKey && (key == 'ArrowDown' || key == 'ArrowUp'))) {
      event.preventDefault();
      if (currentIndex >= 0 && currentIndex < options.length) {
        select(options[currentIndex]);
      } else {
        closeDropdown();
      }
      return;
    }

    if (event.altKey) {
      return;
    }

    switch (key) {
      case 'ArrowUp':
        event.preventDefault();
        _highlightIndex(_nextEnabledIndex(currentIndex, -1));
        return;
      case 'ArrowDown':
        event.preventDefault();
        _highlightIndex(_nextEnabledIndex(currentIndex, 1));
        return;
      case 'Home':
      case 'End':
        if (event.target is html.InputElement) {
          return;
        }
        event.preventDefault();
        _highlightIndex(_nextEnabledIndex(-1, key == 'Home' ? 1 : -1));
        return;
    }

    if (!searchable && _isTypeaheadKey(event)) {
      event.preventDefault();
      _highlightIndex(_typeaheadIndex(key!, currentIndex));
    }
  }

  int get _selectedIndex {
    final selected = currentValue;
    return selected == null ? -1 : options.indexOf(selected);
  }

  bool _isSelectable(CustomSelectItem option) =>
      !option.disabled && option.visible;

  /// The next selectable option after [fromIndex] in [direction], or `-1` at
  /// the end of the list (no wrap, like the native select). With
  /// [fromIndex] `-1` the search starts at the first option going down, or at
  /// the last one going up.
  int _nextEnabledIndex(int fromIndex, int direction) {
    var index = fromIndex < 0
        ? (direction > 0 ? 0 : options.length - 1)
        : fromIndex + direction;

    while (index >= 0 && index < options.length) {
      if (_isSelectable(options[index])) {
        return index;
      }
      index += direction;
    }
    return -1;
  }

  bool _isTypeaheadKey(html.KeyboardEvent event) {
    final key = event.key;
    return key != null && key.length == 1 && key.trim().isNotEmpty;
  }

  /// Type-to-select, like the native select: the typed characters build a
  /// prefix, reset after [_typeaheadResetMs] without typing, and the first
  /// selectable option whose label starts with it wins, ignoring case and
  /// accents. Repeating the same character cycles through the options that
  /// start with it. The search starts at [fromIndex] (the current option may
  /// still match the longer prefix) and wraps around. Returns `-1` when
  /// nothing matches.
  int _typeaheadIndex(String char, int fromIndex) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _typeaheadLastKeyAt > _typeaheadResetMs) {
      _typeaheadBuffer = '';
    }
    _typeaheadLastKeyAt = now;

    final typed = char.withoutAccents.toLowerCase();
    _typeaheadBuffer += typed;

    final cycling = _typeaheadBuffer.split('').every((c) => c == typed);
    final prefix = cycling ? typed : _typeaheadBuffer;
    final start = cycling ? fromIndex + 1 : fromIndex;

    if (options.isEmpty) {
      return -1;
    }

    for (var offset = 0; offset < options.length; offset++) {
      final index = (start + offset) % options.length;
      final normalizedIndex = index < 0 ? index + options.length : index;
      final option = options[normalizedIndex];
      if (_isSelectable(option) &&
          option.text.withoutAccents.toLowerCase().startsWith(prefix)) {
        return normalizedIndex;
      }
    }
    return -1;
  }

  void _selectFromKeyboard(int index) {
    if (index < 0 || index >= options.length) {
      return;
    }

    final option = options[index];
    if (identical(option, currentValue)) {
      return;
    }

    select(option);
  }

  void _highlightIndex(int index) {
    if (index < 0) {
      return;
    }

    currentIndex = index;
    _highlightOptionFromIndex();
    _markForCheck();
  }

  void searchHandle(String? searchString) {
    if (searchString != null && searchString.trim().isNotEmpty) {
      for (final option in options) {
        if (option.text.containsIgnoreAccents(searchString) ||
            option.value.toString() == searchString) {
          option.visible = true;
        } else {
          option.visible = false;
        }
      }
      _markForCheck();
      if (dropdownOpen) {
        _scheduleOverlayUpdate();
      }
      return;
    }

    for (final option in options) {
      option.visible = true;
    }
    _markForCheck();
    if (dropdownOpen) {
      _scheduleOverlayUpdate();
    }
  }

  @override
  void ngOnDestroy() {
    _destroyed = true;
    _unbindDocumentListeners();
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

  /// Puts the panel below the trigger, or above when it only fits there, or
  /// on the roomier side; the list (not the search box) is what gets capped
  /// and scrolls, never shorter than 50px.
  void _handleOverlayLayout(PopperLayout layout) {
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
      final clickedPanel = dropdownContainerEle?.contains(target) ?? false;
      if (!clickedTrigger && !clickedPanel) {
        closeDropdown();
      }
    });

    _documentKeySubscription ??= html.document.onKeyDown.listen((event) {
      // The key that opened the panel (Enter, F4, Alt+ArrowDown) still
      // bubbles up to the document after this listener was added; it was
      // already handled (and default-prevented) by the trigger.
      if (!dropdownOpen || event.defaultPrevented) {
        return;
      }

      final target = event.target;
      final isInsideOverlay = target is html.Node &&
          ((dropdownButtonElement?.contains(target) ?? false) ||
              (dropdownContainerEle?.contains(target) ?? false));

      if (event.key == 'Escape') {
        _handleOpenKeydown(event);
        return;
      }

      if (!isInsideOverlay) {
        return;
      }

      // Tab leaves the field like a native select: the panel closes, the
      // focus goes back to the trigger and the default Tab action moves on to
      // the next (or previous) control from there.
      if (event.key == 'Tab') {
        closeDropdown();
        return;
      }

      _handleOpenKeydown(event);
    });
  }

  void _unbindDocumentListeners() {
    _documentClickSubscription?.cancel();
    _documentClickSubscription = null;
    _documentKeySubscription?.cancel();
    _documentKeySubscription = null;
  }

  void _applyDataSource(List<CustomSelectItem> nextOptions) {
    // Consumers often bind dataSource from parent components. If the parent
    // rebuilds an equivalent list on every change detection pass, blindly
    // replacing options and calling markForCheck() here creates a render loop.
    // Ignore semantically identical inputs and preserve the current selection.
    if (_sameOptions(options, nextOptions)) {
      return;
    }

    final currentSelectedValue = _lastWrittenValue ?? currentValue?.value;
    options = nextOptions;
    _selectCurrentValueOrFirstOption(currentSelectedValue);
    runValidation();
    _markForCheck();
  }

  void _syncProjectedOptions({bool markForCheck = true}) {
    if (childrenSelectOptions.isEmpty) {
      return;
    }

    final nextOptions = <CustomSelectItem>[];
    for (final opt in childrenSelectOptions) {
      nextOptions.add(
        CustomSelectItem(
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

    final currentSelectedValue = _lastWrittenValue ?? currentValue?.value;
    options = nextOptions;
    _selectCurrentValueOrFirstOption(currentSelectedValue);
    runValidation();

    if (markForCheck) {
      _markForCheck();
    }
  }

  bool _sameOptions(
    List<CustomSelectItem> currentOptions,
    List<CustomSelectItem> nextOptions,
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
      if (current.text != next.text ||
          current.value != next.value ||
          current.disabled != next.disabled) {
        return false;
      }
    }

    return true;
  }

  void _selectCurrentValue(dynamic value) {
    currentValue = null;
    if (value == null) {
      return;
    }

    for (final option in options) {
      if (_areValuesEqual(option.value, value)) {
        currentValue = option;
        return;
      }
    }
  }

  void _selectCurrentValueOrFirstOption(dynamic value) {
    _selectCurrentValue(value);
    if (currentValue == null && value == null && autoSelectFirstOption) {
      currentValue = options.where((option) => !option.disabled).firstOrNull;
    }
  }

  void _clearSelectedItem({
    bool isCallNgModelChange = true,
    bool isCallCurrentValueChange = true,
    bool isUserInteraction = false,
  }) {
    final hadSelection = currentValue != null;
    currentValue = null;
    _lastWrittenValue = null;

    if (isUserInteraction) {
      validationDirty = true;
    }

    if (isCallCurrentValueChange) {
      _changeController.add(null);
      _modelChangeController.add(null);
    }
    if (isUserInteraction && hadSelection) {
      _userChangeController.add(null);
    }
    if (isCallNgModelChange && _ngModelValueChangeCallback != null) {
      _ngModelValueChangeCallback!(null);
    }
    if (isUserInteraction) {
      _markTouched();
    }
    runValidation();
    _markForCheck();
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

  bool _areOptionalValuesEqual(dynamic optionValue, dynamic modelValue) {
    if (optionValue == null || modelValue == null) {
      return optionValue == modelValue;
    }
    return _areValuesEqual(optionValue, modelValue);
  }
}
