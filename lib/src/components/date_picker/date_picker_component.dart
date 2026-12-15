import 'dart:async';
import 'dart:html' as html;
import '../../core/overlay_layers.dart';

import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart'
    show ChangeFunction, ControlValueAccessor, TouchFunction, ngValueAccessor;
import 'package:popper/popper.dart';

import '../../core/overlay_positioning.dart';
import '../../directives/li_form_directive.dart';
import '../../validation/li_rule.dart';
import '../../validation/li_validated_field.dart';
import '../../core/outside_click.dart';
import '../../core/aria.dart';
import 'li_calendar_a11y.dart';

enum DatePickerViewMode { day, month, year }

class DatePickerMonthOption {
  final int month;
  final String label;

  const DatePickerMonthOption({
    required this.month,
    required this.label,
  });
}

class DatePickerCalendarCell {
  final DateTime date;
  final bool isCurrentMonth;

  const DatePickerCalendarCell({
    required this.date,
    required this.isCurrentMonth,
  });
}

class LiDatePickerTriggerContext {
  LiDatePickerTriggerContext._(this._component);

  final LiDatePickerComponent _component;

  DateTime? get value => _component.value;

  DateTime? get draftValue => _component.draftValue;

  String get displayValue => _component.displayValue;

  String get draftDisplayValue => _component.draftDisplayValue;

  String get placeholder => _component.effectivePlaceholder;

  bool get hasValue => _component.hasValue;

  bool get disabled => _component.isDisabled;

  bool get isOpen => _component.isOpen;

  void open() => _component.open();

  void close() => _component.close();

  void toggle() => _component.toggleOpen();

  void clear([html.Event? event]) => _component.clearFromTriggerTemplate(event);
}

@Directive(selector: 'template[liDatePickerTrigger]')
class LiDatePickerTriggerDirective {
  LiDatePickerTriggerDirective(this.templateRef);

  final TemplateRef templateRef;
}

/// Single-date picker built from the same visual and behavioral foundation as
/// `LiDateRangePickerComponent`.
///
/// The component supports both explicit `[value]`/`(valueChange)` bindings and
/// AngularDart forms via `[(ngModel)]` through `ControlValueAccessor`.
@Component(
  selector: 'li-date-picker',
  styleUrls: ['date_picker_component.css'],
  templateUrl: 'date_picker_component.html',
  directives: [coreDirectives, LiDatePickerTriggerDirective],
  providers: [
    ExistingProvider.forToken(ngValueAccessor, LiDatePickerComponent),
  ],
  changeDetection: ChangeDetectionStrategy.onPush,
)
class LiDatePickerComponent
    with LiValidatedField
    implements ControlValueAccessor<DateTime?>, AfterChanges, OnDestroy {
  LiDatePickerComponent(
    this._changeDetectorRef, [
    @Optional() this._formDirective,
  ]) : _baseId = 'li-date-picker-${_nextId++}' {
    _refreshCalendar();
  }

  static int _nextId = 0;

  final String _baseId;

  static const List<String> _weekdayLabelsPt = <String>[
    'Dom',
    'Seg',
    'Ter',
    'Qua',
    'Qui',
    'Sex',
    'Sab',
  ];

  static const List<String> _monthLabelsPt = <String>[
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];

  static const List<String> _weekdayLabelsEn = <String>[
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  static const List<String> _monthLabelsEn = <String>[
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const List<String> _monthShortLabelsPt = <String>[
    'Jan',
    'Fev',
    'Mar',
    'Abr',
    'Mai',
    'Jun',
    'Jul',
    'Ago',
    'Set',
    'Out',
    'Nov',
    'Dez',
  ];

  static const List<String> _monthShortLabelsEn = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  final ChangeDetectorRef _changeDetectorRef;
  final LiFormDirective? _formDirective;
  final StreamController<DateTime?> _valueChangeController =
      StreamController<DateTime?>.broadcast();
  final StreamController<DateTime?> _userValueChangeController =
      StreamController<DateTime?>.broadcast();
  final StreamController<bool> _openChangeController =
      StreamController<bool>.broadcast();

  PopperAnchoredOverlay? _overlay;

  /// Re-runs the layout when the panel or the field changes size while open.
  late final LiOverlayResizeWatch _resizeWatch =
      LiOverlayResizeWatch(() => _overlay?.update());
  StreamSubscription<html.Event>? _documentClickSubscription;
  StreamSubscription<html.KeyboardEvent>? _documentKeySubscription;

  @Input()
  DateTime? value;

  @Input()
  DateTime? minDate;

  @Input()
  DateTime? maxDate;

  @Input('disabled')
  bool isDisabled = false;

  @Input()
  String? placeholder;

  @Input()
  String? name;

  @override
  @Input()
  String locale = 'pt_BR';

  @Input()
  String size = '';

  @Input()
  bool valid = false;

  @Input()
  bool required = false;

  @Input()
  String errorText = '';

  @Input()
  String helperText = '';

  @Input()
  String feedbackClass = '';

  /// Extra ids appended to the `aria-describedby` of the field, after the
  /// error message and the helper text the component renders itself.
  @Input()
  String describedBy = '';

  /// Id of the native text field (or of the custom trigger), so a `<label
  /// for>` outside the component can name it. Empty uses a generated id.
  @Input()
  String inputId = '';

  /// Accessible name of the field when there is no visible `<label>`.
  @Input()
  String ariaLabel = '';

  /// Controls how the trigger icon is rendered.
  ///
  /// Supported values:
  /// - `default`: current appended trigger button
  /// - `overlay`: icon inside the input, like password/search fields
  /// - `addon`: alias of `default`
  /// - `hidden`: hides the trigger icon
  @Input()
  String triggerIconMode = 'default';

  /// Custom icon class for the trigger icon.
  @Input()
  String triggerIconClass = '';

  /// Whether the clear button should be rendered when a value exists.
  @Input()
  bool showClearButton = true;

  /// Mobile presentation for small viewports.
  ///
  /// `dropdown` keeps the normal anchored overlay. `modal` shows a fixed
  /// dialog with a backdrop, and `sheet` shows a bottom sheet.
  @Input()
  String mobilePresentation = 'modal';

  /// CSS `max-width` media-query used by [mobilePresentation].
  @Input()
  String mobileBreakpoint = '767.98px';

  /// Optional CSS `max-height` media-query used by [mobilePresentation].
  @Input()
  String mobileHeightBreakpoint = '';

  @Output()
  Stream<DateTime?> get valueChange => _valueChangeController.stream;

  @Output('userValueChange')
  Stream<DateTime?> get userValueChange => _userValueChangeController.stream;

  /// Emits `true` when the picker panel opens and `false` when it closes.
  ///
  /// Only real transitions are emitted, so repeated `open()` calls on an
  /// already open picker stay silent.
  @Output()
  Stream<bool> get openChange => _openChangeController.stream;

  @ViewChild('triggerElement')
  html.Element? triggerElement;

  @ViewChild('panelElement')
  html.Element? panelElement;

  @ContentChild(LiDatePickerTriggerDirective)
  LiDatePickerTriggerDirective? triggerTemplate;

  DateTime? draftValue;
  DateTime visibleMonth = _monthStart(DateTime.now());
  late List<List<DatePickerCalendarCell>> calendar;
  bool isOpen = false;
  DatePickerViewMode viewMode = DatePickerViewMode.day;
  late final LiDatePickerTriggerContext triggerContext =
      LiDatePickerTriggerContext._(this);

  ChangeFunction<DateTime?> _onChange = (DateTime? _, {String? rawValue}) {};
  TouchFunction _onTouched = () {};

  bool get _isEnglishLocale => locale.toLowerCase().startsWith('en');

  @override
  dynamic get validationValue => value;

  @override
  String get externalErrorText => errorText;

  @override
  String? get validationFieldName => 'datePicker';

  @override
  bool get externalValid => valid;

  @override
  List<LiRule> buildValidationRules() => <LiRule>[
        if (required) const LiRequiredRule(),
        ...liRules,
      ];

  @override
  void didChangeFormSubmission() {
    _markForCheck();
  }

  bool get hasHelperText => helperText.trim().isNotEmpty;

  /// Id of the native field or custom trigger.
  String get resolvedInputId =>
      inputId.trim().isEmpty ? '$_baseId-input' : inputId.trim();

  /// Id of the error message under the field.
  String get errorFeedbackId => '$resolvedInputId-invalid-feedback';

  /// Id of the [helperText] under the field.
  String get helperTextId => '$resolvedInputId-helper';

  /// Id of the calendar dialog, referenced by `aria-controls`.
  String get panelId => '$_baseId-panel';

  /// Id of the live heading that names the calendar grid.
  String get headingId => '$_baseId-heading';

  String? get resolvedAriaLabel =>
      ariaLabel.trim().isEmpty ? null : ariaLabel.trim();

  /// The `aria-describedby` of the field: the messages on screen right now,
  /// then [describedBy]. `null` when there is none.
  String? get resolvedDescribedBy => liJoinDescribedBy(<String>[
        if (showErrorFeedback) errorFeedbackId,
        if (hasHelperText) helperTextId,
        describedBy,
      ]);

  LiCalendarTexts get _calendarTexts => LiCalendarTexts.of(locale);

  /// Accessible name of the calendar dialog.
  String get dialogAriaLabel => _calendarTexts.chooseDate;

  /// Name of the "previous" button for the current view.
  String get previousAriaLabel => _calendarTexts.previousLabel(
      monthView: isMonthView, yearView: isYearView);

  /// Name of the "next" button for the current view.
  String get nextAriaLabel =>
      _calendarTexts.nextLabel(monthView: isMonthView, yearView: isYearView);

  /// Name of the view switch button, starting with its visible text.
  String get viewSwitchAriaLabel => _calendarTexts.viewSwitchLabel(
      currentHeaderLabel,
      monthView: isMonthView,
      yearView: isYearView);

  /// Text of the polite live heading announced when the month changes.
  String get headingLiveText => isDayView
      ? _calendarTexts.monthYear(visibleMonth.month, visibleMonth.year)
      : currentHeaderLabel;

  /// Full weekday names, used as `abbr` of the column headers.
  List<String> get weekdayFullLabels =>
      List<String>.generate(7, (int index) => _calendarTexts.weekday(index));

  /// Long date read for a day cell.
  String dayAriaLabel(DateTime date) => _calendarTexts.longDate(date);

  /// Full month name and year read for a month button.
  String monthAriaLabel(int month) =>
      _calendarTexts.monthYear(month, visibleMonth.year);

  /// Day that keyboard navigation moves; the only cell with `tabindex=0`.
  DateTime? focusedDate;

  /// The cell with `tabindex=0`: [focusedDate] when it is in the visible
  /// month, else the selected day, today or the first day of the month.
  DateTime get activeDate {
    bool inMonth(DateTime? date) =>
        date != null &&
        date.year == visibleMonth.year &&
        date.month == visibleMonth.month;
    if (inMonth(focusedDate)) return _normalize(focusedDate)!;
    if (inMonth(draftValue)) return _normalize(draftValue)!;
    final today = _normalize(DateTime.now())!;
    if (inMonth(today)) return today;
    return visibleMonth;
  }

  /// `tabindex` of a day cell (roving tabindex).
  String dayTabIndex(DateTime date) =>
      _isSameDate(date, activeDate) ? '0' : '-1';

  String? get resolvedName => name;

  String get resolvedInputClass => _joinClasses(<String>[
        'form-control',
        _formControlSizeClass,
        'date-picker-field',
        effectiveInvalid ? 'is-invalid' : '',
        effectiveValid ? 'is-valid' : '',
      ]);

  String get resolvedInputGroupClass => _joinClasses(<String>[
        'input-group',
        _inputGroupSizeClass,
        isDisabled ? 'disabled' : '',
      ]);

  String get resolvedFeedbackClass => _joinClasses(<String>[
        'invalid-feedback',
        'd-block',
        feedbackClass,
      ]);

  List<String> get weekdayLabels =>
      _isEnglishLocale ? _weekdayLabelsEn : _weekdayLabelsPt;

  List<DatePickerMonthOption> get monthOptions {
    final labels = _isEnglishLocale ? _monthShortLabelsEn : _monthShortLabelsPt;
    return List<DatePickerMonthOption>.generate(
      12,
      (int index) => DatePickerMonthOption(
        month: index + 1,
        label: labels[index].toUpperCase(),
      ),
    );
  }

  List<int> get visibleYearRange => _buildYearRange(visibleMonth.year);

  bool get isDayView => viewMode == DatePickerViewMode.day;

  bool get isMonthView => viewMode == DatePickerViewMode.month;

  bool get isYearView => viewMode == DatePickerViewMode.year;

  String get displayValue => _formatDate(value);

  String get draftDisplayValue => _formatDate(draftValue);

  String get effectivePlaceholder =>
      placeholder ?? (_isEnglishLocale ? 'Select a date' : 'Selecione a data');

  String get emptySelectionLabel =>
      _isEnglishLocale ? 'No date selected' : 'Nenhuma data selecionada';

  String get clearLabel => _isEnglishLocale ? 'Clear' : 'Limpar';

  String get clearAriaLabel =>
      _isEnglishLocale ? 'Clear selected date' : 'Limpar data selecionada';

  bool get hasValue => value != null;

  String get normalizedTriggerIconMode {
    switch (triggerIconMode.trim().toLowerCase()) {
      case 'overlay':
        return 'overlay';
      case 'hidden':
        return 'hidden';
      case 'addon':
        return 'addon';
      default:
        return 'default';
    }
  }

  bool get usesOverlayTriggerIcon => normalizedTriggerIconMode == 'overlay';

  bool get showsTriggerIcon => normalizedTriggerIconMode != 'hidden';

  bool get showsClearButton => showClearButton && hasValue;

  String get resolvedTriggerIconClass {
    final custom = triggerIconClass.trim();
    return custom.isNotEmpty ? custom : 'ph ph-calendar-blank';
  }

  String get resolvedOverlayInputClass => _joinClasses(<String>[
        resolvedInputClass,
        'date-picker-field--overlay',
        showsClearButton ? 'date-picker-field--overlay-clear' : '',
        showsTriggerIcon ? 'date-picker-field--overlay-trigger' : '',
      ]);

  bool get usesMobileModal =>
      isOpen &&
      matchesResponsivePresentation(
        configuredPresentation: mobilePresentation,
        presentation: 'modal',
        widthBreakpoint: mobileBreakpoint,
        heightBreakpoint: mobileHeightBreakpoint,
      );

  bool get usesMobileSheet =>
      isOpen &&
      matchesResponsivePresentation(
        configuredPresentation: mobilePresentation,
        presentation: 'sheet',
        widthBreakpoint: mobileBreakpoint,
        heightBreakpoint: mobileHeightBreakpoint,
      );

  bool get usesMobilePresentation => usesMobileModal || usesMobileSheet;

  String get cancelLabel => _isEnglishLocale ? 'Cancel' : 'Cancelar';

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

  @override
  void ngAfterChanges() {
    connectValidationForm(_formDirective);
    rebuildValidationConfig();
    runValidation();
    _markForCheck();
  }

  String get currentHeaderLabel {
    if (isYearView) {
      return '${visibleYearRange.first} - ${visibleYearRange.last}';
    }

    if (isMonthView) {
      return '${visibleMonth.year}';
    }

    return monthLabel(visibleMonth);
  }

  void toggleOpen() {
    if (isDisabled) {
      return;
    }

    if (isOpen) {
      close();
      return;
    }

    _open();
    _focusActiveDayLater();
  }

  void open() {
    if (isDisabled || isOpen) {
      return;
    }

    _open();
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
      toggleOpen();
      return;
    }

    if (event.key == 'ArrowDown' && !isOpen) {
      event.preventDefault();
      toggleOpen();
      return;
    }

    if (event.key == 'Escape' && isOpen) {
      event.preventDefault();
      event.stopPropagation();
      close();
    }
  }

  /// Keyboard of the calendar grid (APG "Date Picker Dialog"): arrows,
  /// Home/End, PageUp/PageDown (Shift = year) move the focused day; Enter and
  /// Space select it.
  void handleGridKeydown(html.Event event) {
    if (event is! html.KeyboardEvent) {
      return;
    }

    if (liIsActivationKey(event)) {
      event.preventDefault();
      selectDay(activeDate);
      return;
    }

    final target = liCalendarKeyTarget(activeDate, event);
    if (target == null) {
      return;
    }

    event.preventDefault();
    focusedDate = target;
    if (target.year != visibleMonth.year || target.month != visibleMonth.month) {
      visibleMonth = _monthStart(target);
      _refreshCalendar();
    }
    _markForCheck();
    _focusActiveDayLater();
  }

  /// Escape closes the dialog without reaching other Escape handlers (such
  /// as an enclosing modal); Tab stays inside the dialog.
  void handlePanelKeydown(html.Event event) {
    if (event is! html.KeyboardEvent || !isOpen) {
      return;
    }

    if (event.key == 'Escape') {
      event.preventDefault();
      event.stopPropagation();
      close();
      return;
    }

    if (event.key == 'Tab') {
      final panel = panelElement;
      if (panel == null) return;
      final tabbables = liTabbableElements(panel);
      if (tabbables.isEmpty) {
        event.preventDefault();
        return;
      }
      final active = html.document.activeElement;
      final index = active == null ? -1 : tabbables.indexOf(active);
      if (event.shiftKey && index <= 0) {
        event.preventDefault();
        (tabbables.last as html.HtmlElement).focus();
      } else if (!event.shiftKey &&
          (index == -1 || index == tabbables.length - 1)) {
        event.preventDefault();
        (tabbables.first as html.HtmlElement).focus();
      }
    }
  }

  void _focusActiveDayLater() {
    Timer.run(() {
      if (!isOpen) return;
      final cell = panelElement?.querySelector('td[tabindex="0"]');
      if (cell is html.HtmlElement) {
        cell.focus();
      }
    });
  }

  /// Gives the focus back to the field when it was inside the dialog.
  void _restoreFocusToTrigger() {
    final panel = panelElement;
    final active = html.document.activeElement;
    if (panel == null || active == null || !panel.contains(active)) {
      return;
    }
    final trigger = triggerElement;
    if (trigger == null) return;
    final target = trigger.hasAttribute('data-li-form-focus-target')
        ? trigger
        : trigger.querySelector('[data-li-form-focus-target]');
    if (target is html.HtmlElement) {
      target.focus();
    }
  }

  void _open() {
    final wasOpen = isOpen;

    draftValue = _normalize(value);
    focusedDate = null;
    _syncVisibleMonth();
    viewMode = DatePickerViewMode.day;
    isOpen = true;
    if (!usesMobilePresentation) {
      _ensureOverlay();
      resetOverlayViewportConstraints(floatingElement: panelElement);
      _overlay?.startAutoUpdate();
      _overlay?.update();
      _resizeWatch.observe(<html.Element?>[triggerElement, panelElement]);
    } else {
      _overlay?.stopAutoUpdate();
      _resizeWatch.disconnect();
    }
    _bindDocumentListeners();

    if (!wasOpen) {
      _openChangeController.add(true);
    }

    _markForCheck();
  }

  void toggleViewMode() {
    if (isDayView) {
      viewMode = DatePickerViewMode.month;
    } else if (isMonthView) {
      viewMode = DatePickerViewMode.year;
    } else {
      viewMode = DatePickerViewMode.day;
    }
    _markForCheck();
  }

  void navigateBackward() {
    if (isYearView) {
      visibleMonth = DateTime(
          visibleMonth.year - visibleYearRange.length, visibleMonth.month, 1);
    } else if (isMonthView) {
      visibleMonth = DateTime(visibleMonth.year - 1, visibleMonth.month, 1);
    } else {
      visibleMonth = DateTime(visibleMonth.year, visibleMonth.month - 1, 1);
    }
    _refreshCalendar();
    _markForCheck();
  }

  void navigateForward() {
    if (isYearView) {
      visibleMonth = DateTime(
          visibleMonth.year + visibleYearRange.length, visibleMonth.month, 1);
    } else if (isMonthView) {
      visibleMonth = DateTime(visibleMonth.year + 1, visibleMonth.month, 1);
    } else {
      visibleMonth = DateTime(visibleMonth.year, visibleMonth.month + 1, 1);
    }
    _refreshCalendar();
    _markForCheck();
  }

  void selectMonth(int month) {
    if (isMonthDisabled(visibleMonth.year, month)) {
      return;
    }

    visibleMonth = DateTime(visibleMonth.year, month, 1);
    viewMode = DatePickerViewMode.day;
    _refreshCalendar();
    _markForCheck();
  }

  void selectYear(int year) {
    if (isYearDisabled(year)) {
      return;
    }

    visibleMonth = DateTime(year, visibleMonth.month, 1);
    viewMode = DatePickerViewMode.month;
    _refreshCalendar();
    _markForCheck();
  }

  void selectDay(DateTime date) {
    final normalized = _normalize(date);
    if (normalized == null || isDisabledDate(normalized)) {
      return;
    }

    final previousValue = value;
    draftValue = normalized;
    value = _normalize(draftValue);
    validationDirty = true;
    _valueChangeController.add(value);
    if (!_isSameDate(previousValue, value)) {
      _userValueChangeController.add(value);
    }
    _onChange(value);
    _markTouched();
    runValidation();
    close();
    _markForCheck();
  }

  void clear() {
    final hadValue = value != null;
    draftValue = null;
    value = null;
    validationDirty = true;
    _valueChangeController.add(null);
    if (hadValue) {
      _userValueChangeController.add(null);
    }
    _onChange(null);
    _markTouched();
    runValidation();
    close();
    _markForCheck();
  }

  void clearFromTriggerTemplate([html.Event? event]) {
    event?.preventDefault();
    event?.stopPropagation();
    if (isDisabled) {
      return;
    }
    clear();
  }

  void clearFromTrigger(html.MouseEvent event) {
    clearFromTriggerTemplate(event);
  }

  void close() {
    final wasOpen = isOpen;

    if (isOpen) {
      _markTouched();
      _restoreFocusToTrigger();
    }
    _unbindDocumentListeners();
    _overlay?.stopAutoUpdate();
    _resizeWatch.disconnect();
    isOpen = false;
    viewMode = DatePickerViewMode.day;
    _markTouched();

    if (wasOpen) {
      _openChangeController.add(false);
    }

    _markForCheck();
  }

  @override
  void writeValue(DateTime? value) {
    this.value = _normalize(value);
    draftValue = this.value;
    _syncVisibleMonth();
    runValidation();
    _markForCheck();
  }

  @override
  void registerOnChange(ChangeFunction<DateTime?> fn) {
    _onChange = fn;
  }

  @override
  void registerOnTouched(TouchFunction fn) {
    _onTouched = fn;
  }

  @override
  void onDisabledChanged(bool isDisabled) {
    this.isDisabled = isDisabled;
    if (isDisabled && isOpen) {
      close();
    }
    _markForCheck();
  }

  void _ensureOverlay() {
    final reference = triggerElement;
    final floating = panelElement;

    if (_overlay != null || reference == null || floating == null) {
      return;
    }

    _overlay = PopperAnchoredOverlay.attach(
      referenceElement: reference,
      floatingElement: floating,
      portalOptions: resolveModalAwarePortalOptions(
        hostClassName: 'LiDatePickerComponent',
        referenceElement: reference,
        baseHostZIndex: LiOverlayLayers.anchoredPicker,
        baseFloatingZIndex: LiOverlayLayers.anchoredPicker + 1,
      ),
      popperOptions: PopperOptions(
        placement: 'bottom-start',
        fallbackPlacements: <String>[
          'top-start',
          'bottom-end',
          'top-end',
        ],
        strategy: PopperStrategy.fixed,
        // The panel is portalled to the body, so only the viewport can clip
        // it. Left to `clippingAncestors`, popper 1.3.0 also honoured the
        // trigger's overflow ancestors: inside a right-hand offcanvas the
        // panel was squeezed into the offcanvas column and, being wider than
        // it, pushed off the right edge of the screen.
        boundary: PopperBoundary.viewport,
        padding: PopperInsets.all(8),
        offset: PopperOffset(mainAxis: 8),
        onLayout: _handleOverlayLayout,
      ),
    );
  }

  /// Puts the panel below the field, or above it when it only fits there, or
  /// on the roomier side capped and scrolling; always glued to the field.
  void _handleOverlayLayout(PopperLayout layout) {
    placeAnchoredOverlay(floatingElement: panelElement, layout: layout);
  }

  void _bindDocumentListeners() {
    _documentClickSubscription ??= listenOutsideClick((event) {
      if (!isOpen) {
        return;
      }

      final target = event.target;
      if (target is! html.Node) {
        close();
        _markForCheck();
        return;
      }

      final clickedTrigger = triggerElement?.contains(target) ?? false;
      final clickedPanel = panelElement?.contains(target) ?? false;

      if (!clickedTrigger && !clickedPanel) {
        close();
        _markForCheck();
      }
    });

    _documentKeySubscription ??= html.document.onKeyDown.listen((event) {
      if (isOpen && event.key == 'Escape' && !event.defaultPrevented) {
        event.preventDefault();
        close();
        _markForCheck();
      }
    });
  }

  void onPanelClick(html.Event event) {
    event.stopPropagation();
  }

  void _unbindDocumentListeners() {
    _documentClickSubscription?.cancel();
    _documentClickSubscription = null;
    _documentKeySubscription?.cancel();
    _documentKeySubscription = null;
  }

  bool isDisabledDate(DateTime date) {
    final normalized = _normalize(date);
    if (normalized == null) {
      return true;
    }

    if (minDate != null && normalized.isBefore(_normalize(minDate!)!)) {
      return true;
    }

    if (maxDate != null && normalized.isAfter(_normalize(maxDate!)!)) {
      return true;
    }

    return false;
  }

  bool isToday(DateTime date) => _isSameDate(date, DateTime.now());

  bool isSelectedDate(DateTime date) => _isSameDate(date, draftValue);

  bool isMonthDisabled(int year, int month) {
    final firstDay = DateTime(year, month, 1);
    final lastDay = DateTime(year, month + 1, 0);

    final normalizedMinDate = _normalize(minDate);
    if (normalizedMinDate != null && lastDay.isBefore(normalizedMinDate)) {
      return true;
    }

    final normalizedMaxDate = _normalize(maxDate);
    if (normalizedMaxDate != null && firstDay.isAfter(normalizedMaxDate)) {
      return true;
    }

    return false;
  }

  bool isYearDisabled(int year) {
    for (var month = 1; month <= 12; month++) {
      if (!isMonthDisabled(year, month)) {
        return false;
      }
    }

    return true;
  }

  String monthLabel(DateTime month) {
    final labels = _isEnglishLocale ? _monthLabelsEn : _monthLabelsPt;
    final label = labels[month.month - 1];
    return '$label ${month.year}';
  }

  String dateDataValue(DateTime date) {
    final normalized = _normalize(date)!;
    return '${normalized.year}-${_twoDigits(normalized.month)}-${_twoDigits(normalized.day)}';
  }

  List<List<DatePickerCalendarCell>> _buildCalendar(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    final startOffset = firstDay.weekday % 7;
    var cursor = firstDay.subtract(Duration(days: startOffset));
    final weeks = <List<DatePickerCalendarCell>>[];

    for (var row = 0; row < 6; row++) {
      final week = <DatePickerCalendarCell>[];
      for (var col = 0; col < 7; col++) {
        week.add(DatePickerCalendarCell(
          date: cursor,
          isCurrentMonth: cursor.month == month.month,
        ));
        cursor = cursor.add(Duration(days: 1));
      }
      weeks.add(week);
    }

    return weeks;
  }

  void _syncVisibleMonth() {
    visibleMonth = _monthStart(draftValue ?? value ?? DateTime.now());
    _refreshCalendar();
  }

  void _refreshCalendar() {
    calendar = _buildCalendar(visibleMonth);
  }

  void _markForCheck() {
    _changeDetectorRef.markForCheck();
  }

  void _markTouched() {
    if (validationTouched) {
      _onTouched();
      if (shouldShowValidation || validationIssue != null) {
        runValidation();
      }
      return;
    }
    validationTouched = true;
    _onTouched();
    runValidation();
  }

  String _joinClasses(List<String> values) {
    return values
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(' ');
  }

  String _formatDate(DateTime? value) {
    if (value == null) {
      return '';
    }

    final normalized = _normalize(value)!;
    if (_isEnglishLocale) {
      return '${_twoDigits(normalized.month)}/${_twoDigits(normalized.day)}/${normalized.year}';
    }
    return '${_twoDigits(normalized.day)}/${_twoDigits(normalized.month)}/${normalized.year}';
  }

  static DateTime _monthStart(DateTime value) =>
      DateTime(value.year, value.month, 1);

  DateTime? _normalize(DateTime? value) {
    if (value == null) {
      return null;
    }
    return DateTime(value.year, value.month, value.day);
  }

  bool _isSameDate(DateTime? left, DateTime? right) {
    if (left == null || right == null) {
      return false;
    }

    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }

  String _twoDigits(int value) {
    if (value < 10) {
      return '0$value';
    }
    return '$value';
  }

  List<int> _buildYearRange(int year) {
    final startYear = year - (year % 24);
    return List<int>.generate(24, (int index) => startYear + index);
  }

  Object? trackByMonthOption(int index, dynamic option) =>
      (option as DatePickerMonthOption).month;

  Object? trackByYear(int index, dynamic year) => year;

  Object? trackByWeek(int index, dynamic week) {
    final typedWeek = week as List<DatePickerCalendarCell>;
    return '${typedWeek.first.date.year}-${typedWeek.first.date.month}-${typedWeek.first.date.day}';
  }

  Object? trackByCell(int index, dynamic cell) =>
      (cell as DatePickerCalendarCell).date.millisecondsSinceEpoch;

  @override
  void ngOnDestroy() {
    _unbindDocumentListeners();
    _resizeWatch.disconnect();
    _overlay?.dispose();
    disconnectValidationForm();
    _valueChangeController.close();
    _userValueChangeController.close();
    _openChangeController.close();
  }
}
