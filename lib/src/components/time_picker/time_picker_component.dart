import 'dart:async';
import 'dart:html' as html;
import '../../core/overlay_layers.dart';
import 'dart:math' as math;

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

enum TimePickerDialMode { hour, minute }

class TimePickerDialLabel {
  final int value;
  final String label;
  final double leftPercent;
  final double topPercent;
  final bool isInnerRing;

  const TimePickerDialLabel({
    required this.value,
    required this.label,
    required this.leftPercent,
    required this.topPercent,
    this.isInnerRing = false,
  });
}

class LiTimePickerTriggerContext {
  LiTimePickerTriggerContext._(this._component);

  final LiTimePickerComponent _component;

  Duration? get value => _component.value;

  String get displayValue => _component.displayValue;

  String get placeholder => _component.effectivePlaceholder;

  bool get hasValue => _component.hasValue;

  bool get disabled => _component.isDisabled;

  bool get isOpen => _component.isOpen;

  bool get use24Hour => _component.use24Hour;

  void open() => _component.open();

  void close() => _component.close();

  void toggle() => _component.toggleOpen();

  void clear([html.Event? event]) => _component.clearFromTriggerTemplate(event);
}

@Directive(selector: 'template[liTimePickerTrigger]')
class LiTimePickerTriggerDirective {
  LiTimePickerTriggerDirective(this.templateRef);

  final TemplateRef templateRef;
}

/// Limitless-inspired time picker with a clock dial overlay.
///
/// The component exposes `Duration?` through both `[value]`/`(valueChange)` and
/// AngularDart forms with `[(ngModel)]`.
@Component(
  selector: 'li-time-picker',
  styleUrls: ['time_picker_component.css'],
  templateUrl: 'time_picker_component.html',
  directives: [coreDirectives, LiTimePickerTriggerDirective],
  providers: [
    ExistingProvider.forToken(ngValueAccessor, LiTimePickerComponent),
  ],
  changeDetection: ChangeDetectionStrategy.onPush,
)
class LiTimePickerComponent
    with LiValidatedField
    implements ControlValueAccessor<Duration?>, AfterChanges, OnDestroy {
  LiTimePickerComponent(
    this._changeDetectorRef, [
    @Optional() this._formDirective,
  ]) : _baseId = 'li-time-picker-${_nextId++}';

  static int _nextId = 0;

  final String _baseId;

  final ChangeDetectorRef _changeDetectorRef;
  final LiFormDirective? _formDirective;
  final StreamController<Duration?> _valueChangeController =
      StreamController<Duration?>.broadcast();
  final StreamController<Duration?> _userValueChangeController =
      StreamController<Duration?>.broadcast();
  final StreamController<bool> _openChangeController =
      StreamController<bool>.broadcast();

  PopperAnchoredOverlay? _overlay;

  /// Re-runs the layout when the panel or the field changes size while open.
  late final LiOverlayResizeWatch _resizeWatch =
      LiOverlayResizeWatch(() => _overlay?.update());
  StreamSubscription<html.Event>? _documentClickSubscription;
  StreamSubscription<html.KeyboardEvent>? _documentKeySubscription;
  StreamSubscription<html.MouseEvent>? _documentMouseMoveSubscription;
  StreamSubscription<html.MouseEvent>? _documentMouseUpSubscription;
  StreamSubscription<html.TouchEvent>? _documentTouchMoveSubscription;
  StreamSubscription<html.TouchEvent>? _documentTouchEndSubscription;

  @Input()
  Duration? value;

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
  bool use24Hour = false;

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

  /// Supported values: `default`, `overlay`, `addon`, `hidden`.
  @Input()
  String triggerIconMode = 'default';

  @Input()
  String triggerIconClass = '';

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
  Stream<Duration?> get valueChange => _valueChangeController.stream;

  @Output('userValueChange')
  Stream<Duration?> get userValueChange => _userValueChangeController.stream;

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

  @ViewChild('clockFaceElement')
  html.Element? clockFaceElement;

  @ContentChild(LiTimePickerTriggerDirective)
  LiTimePickerTriggerDirective? triggerTemplate;

  @ViewChild('hourInput')
  html.InputElement? hourInputElement;

  @ViewChild('minuteInput')
  html.InputElement? minuteInputElement;

  bool isOpen = false;
  TimePickerDialMode dialMode = TimePickerDialMode.hour;
  int draftHour24 = 0;
  int draftMinute = 0;
  String _hourInputText = '';
  String _minuteInputText = '';
  bool _isEditingHour = false;
  bool _isEditingMinute = false;
  bool _isDraggingClock = false;
  int? _dragAnimationFrameId;
  double? _pendingPointerX;
  double? _pendingPointerY;
  late final LiTimePickerTriggerContext triggerContext =
      LiTimePickerTriggerContext._(this);

  ChangeFunction<Duration?> _onChange = (Duration? _, {String? rawValue}) {};
  TouchFunction _onTouched = () {};

  bool get _isEnglishLocale => locale.toLowerCase().startsWith('en');

  @override
  dynamic get validationValue => value;

  @override
  String get externalErrorText => errorText;

  @override
  String? get validationFieldName => 'timePicker';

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

  /// Id of the dialog, referenced by `aria-controls`.
  String get panelId => '$_baseId-panel';

  /// Id of the dialog title, which names the dialog.
  String get titleId => '$_baseId-title';

  String? get resolvedAriaLabel =>
      ariaLabel.trim().isEmpty ? null : ariaLabel.trim();

  /// The `aria-describedby` of the field: the messages on screen right now,
  /// then [describedBy]. `null` when there is none.
  String? get resolvedDescribedBy => liJoinDescribedBy(<String>[
        if (showErrorFeedback) errorFeedbackId,
        if (hasHelperText) helperTextId,
        describedBy,
      ]);

  /// Name of the hour spin button.
  String get hourAriaLabel => _isEnglishLocale ? 'Hours' : 'Horas';

  /// Name of the minute spin button.
  String get minuteAriaLabel => _isEnglishLocale ? 'Minutes' : 'Minutos';

  /// Name of the AM/PM group.
  String get meridiemAriaLabel => _isEnglishLocale ? 'Period' : 'Período';

  /// `aria-valuenow` of the hour spin button.
  String get hourValueNow =>
      (use24Hour ? draftHour24 : displayHour12).toString();

  /// `aria-valuemin` of the hour spin button.
  String get hourValueMin => use24Hour ? '0' : '1';

  /// `aria-valuemax` of the hour spin button.
  String get hourValueMax => use24Hour ? '23' : '12';

  /// `aria-valuetext` of the hour spin button; adds AM/PM on the 12-hour
  /// clock.
  String get hourValueText => use24Hour
      ? displayHourText
      : '$displayHourText ${isPm ? pmLabel : amLabel}';

  String? get resolvedName => name;

  String get resolvedInputClass => _joinClasses(<String>[
        'form-control',
        _formControlSizeClass,
        'time-picker-field',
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

  bool get isHourMode => dialMode == TimePickerDialMode.hour;

  bool get isMinuteMode => dialMode == TimePickerDialMode.minute;

  bool get isPm => draftHour24 >= 12;

  bool get showMeridiem => !use24Hour;

  bool get _isInnerHourSelection =>
      use24Hour && (draftHour24 == 0 || draftHour24 >= 13);

  int get displayHour12 {
    final hour = draftHour24 % 12;
    return hour == 0 ? 12 : hour;
  }

  String get displayHourText =>
      use24Hour ? _twoDigits(draftHour24) : _twoDigits(displayHour12);

  String get displayMinuteText => _twoDigits(draftMinute);

  String get editableHourText =>
      _isEditingHour ? _hourInputText : displayHourText;

  String get editableMinuteText =>
      _isEditingMinute ? _minuteInputText : displayMinuteText;

  String get displayValue => _formatDuration(value);

  String get effectivePlaceholder =>
      placeholder ?? (_isEnglishLocale ? 'Select time' : 'Selecione o horario');

  String get titleLabel =>
      _isEnglishLocale ? 'Select time' : 'Selecionar horario';

  String get cancelLabel => _isEnglishLocale ? 'Cancel' : 'Cancelar';

  String get okLabel => _isEnglishLocale ? 'OK' : 'OK';

  String get clearLabel => _isEnglishLocale ? 'Clear' : 'Limpar';

  String get clearAriaLabel =>
      _isEnglishLocale ? 'Clear selected time' : 'Limpar horário selecionado';

  String get amLabel => 'AM';

  String get pmLabel => 'PM';

  bool get hasValue => value != null;

  @override
  void ngAfterChanges() {
    connectValidationForm(_formDirective);
    rebuildValidationConfig();
    runValidation();
    _markForCheck();
  }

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
    return custom.isNotEmpty ? custom : 'ph ph-clock';
  }

  String get resolvedOverlayInputClass => _joinClasses(<String>[
        resolvedInputClass,
        'time-picker-field--overlay',
        showsClearButton ? 'time-picker-field--overlay-clear' : '',
        showsTriggerIcon ? 'time-picker-field--overlay-trigger' : '',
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

  double get handDegrees => isHourMode
      ? ((use24Hour ? draftHour24 % 12 : displayHour12 % 12) * 30).toDouble()
      : draftMinute * 6.0;

  double get handTransformDegrees => handDegrees;

  /// Comprimento do ponteiro, igual ao raio do anel em que o valor está.
  ///
  /// O disco do seletor é centrado na ponta do ponteiro (veja
  /// `.time-picker-selector`), então ponteiro no raio do anel faz o disco cair
  /// exatamente sobre a etiqueta, sem número mágico e sem depender do tamanho
  /// do relógio nem do disco.
  double get handLengthPercent {
    if (isMinuteMode) {
      return _outerDialRadiusPercent;
    }

    return _isInnerHourSelection
        ? _innerDialRadiusPercent
        : _outerDialRadiusPercent;
  }

  bool get showFloatingSelector => true;

  bool get selectorHasText => isMinuteMode && draftMinute % 5 != 0;

  bool get useCompactSelector => isHourMode && _isInnerHourSelection;

  String get floatingSelectorText =>
      isHourMode ? displayHourText : displayMinuteText;

  String get floatingSelectorLabelTransform =>
      'rotate(${(-handTransformDegrees).toString()}deg)';

  List<TimePickerDialLabel> get visibleDialLabels => isHourMode
      ? (use24Hour ? _hourDialLabels24 : _hourDialLabels)
      : _minuteDialLabels;

  /// Raio do anel externo, em porcentagem da largura do relógio.
  static const double _outerDialRadiusPercent = 40;

  /// Raio do anel interno (horas 0 e 13–23 no modo 24h).
  ///
  /// Puxado para dentro o bastante para os dois anéis não se encostarem: as
  /// etiquetas externas têm 2.5rem e as internas 2rem, então a distância entre
  /// os raios precisa passar de ~2.25rem.
  static const double _innerDialRadiusPercent = 21;

  /// Fronteira entre os anéis para o hit-test, no meio do caminho entre os
  /// dois raios. Derivada dos raios de propósito: com um valor solto aqui, um
  /// clique podia cair no anel interno estando visualmente mais perto do
  /// externo.
  static const double _dialRingBoundaryPercent =
      (_outerDialRadiusPercent + _innerDialRadiusPercent) / 2;

  List<TimePickerDialLabel> get _hourDialLabels => _buildDialLabels(
        const <int>[12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
        (int value) => '$value',
        radiusPercent: _outerDialRadiusPercent,
      );

  List<TimePickerDialLabel> get _hourDialLabels24 => <TimePickerDialLabel>[
        ..._buildDialLabels(
          const <int>[12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
          (int value) => _twoDigits(value),
          radiusPercent: _outerDialRadiusPercent,
        ),
        ..._buildDialLabels(
          const <int>[0, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23],
          (int value) => _twoDigits(value),
          radiusPercent: _innerDialRadiusPercent,
          isInnerRing: true,
        ),
      ];

  List<TimePickerDialLabel> get _minuteDialLabels => _buildDialLabels(
        List<int>.generate(12, (int index) => index * 5),
        (int value) => _twoDigits(value),
        radiusPercent: _outerDialRadiusPercent,
      );

  void toggleOpen() {
    if (isDisabled) {
      return;
    }

    if (isOpen) {
      close();
      return;
    }

    _open();
    _focusHourLater();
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

  void _focusHourLater() {
    Timer.run(() {
      if (!isOpen) return;
      hourInputElement?.focus();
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

  void _stepHour(int delta) {
    if (use24Hour) {
      draftHour24 = (draftHour24 + delta) % 24;
    } else {
      _setHourFrom12Hour((displayHour12 - 1 + delta) % 12 + 1);
    }
  }

  void _setHourBound(bool max) {
    if (use24Hour) {
      draftHour24 = max ? 23 : 0;
    } else {
      _setHourFrom12Hour(max ? 12 : 1);
    }
  }

  void _open() {
    final wasOpen = isOpen;

    _syncDraftFromValue();
    _syncInputTexts();
    dialMode = TimePickerDialMode.hour;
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

  void setHourMode() {
    dialMode = TimePickerDialMode.hour;
    _markForCheck();
  }

  void setMinuteMode() {
    dialMode = TimePickerDialMode.minute;
    _markForCheck();
  }

  void onHourFocus() {
    _isEditingHour = true;
    _hourInputText = displayHourText;
    setHourMode();
    _selectAllText(hourInputElement);
  }

  void onMinuteFocus() {
    _isEditingMinute = true;
    _minuteInputText = displayMinuteText;
    setMinuteMode();
    _selectAllText(minuteInputElement);
  }

  void onHourInput(String? rawValue) {
    _isEditingHour = true;
    _hourInputText = _sanitizeNumericInput(rawValue);

    final parsed = int.tryParse(_hourInputText);
    if (parsed == null) {
      _markForCheck();
      return;
    }

    if (use24Hour) {
      if (parsed <= 23) {
        draftHour24 = parsed;
      }
    } else if (parsed >= 1 && parsed <= 12) {
      _setHourFrom12Hour(parsed);
    }

    if (_hourInputText.length == 2) {
      _moveFocusToMinute();
    }

    _markForCheck();
  }

  void onMinuteInput(String? rawValue) {
    _isEditingMinute = true;
    _minuteInputText = _sanitizeNumericInput(rawValue);

    final parsed = int.tryParse(_minuteInputText);
    if (parsed == null) {
      _markForCheck();
      return;
    }

    if (parsed <= 59) {
      draftMinute = parsed;
    }

    _markForCheck();
  }

  void onHourBlur() {
    _commitHourInput();
  }

  void onMinuteBlur() {
    _commitMinuteInput();
  }

  void onChipKeyDown(html.Event event, bool isHourField) {
    if (event is! html.KeyboardEvent) {
      return;
    }

    if (event.key == 'Enter') {
      event.preventDefault();
      if (isHourField) {
        _commitHourInput();
      } else {
        _commitMinuteInput();
      }
      return;
    }

    if (event.key == 'Escape') {
      event.preventDefault();
      _syncInputTexts();
      _isEditingHour = false;
      _isEditingMinute = false;
      _markForCheck();
      return;
    }

    // Spin button keyboard (APG): arrows step by one, PageUp/PageDown by
    // five minutes or three hours, Home/End go to the limits.
    int? delta;
    var bound = 0;
    switch (event.key) {
      case 'ArrowUp':
        delta = 1;
        break;
      case 'ArrowDown':
        delta = -1;
        break;
      case 'PageUp':
        delta = isHourField ? 3 : 5;
        break;
      case 'PageDown':
        delta = isHourField ? -3 : -5;
        break;
      case 'Home':
        bound = -1;
        break;
      case 'End':
        bound = 1;
        break;
      default:
        return;
    }

    event.preventDefault();
    if (isHourField) {
      if (delta != null) {
        _stepHour(delta);
      } else {
        _setHourBound(bound > 0);
      }
    } else {
      if (delta != null) {
        draftMinute = (draftMinute + delta) % 60;
      } else {
        draftMinute = bound > 0 ? 59 : 0;
      }
    }
    _syncInputTexts();
    final input = isHourField ? hourInputElement : minuteInputElement;
    if (input != null) {
      input.value = isHourField ? displayHourText : displayMinuteText;
      _selectAllText(input);
    }
    _markForCheck();
  }

  void setMeridiem(bool pm) {
    if (use24Hour) {
      return;
    }

    if (pm == isPm) {
      return;
    }

    if (pm) {
      draftHour24 = draftHour24 < 12 ? draftHour24 + 12 : draftHour24;
    } else {
      draftHour24 = draftHour24 >= 12 ? draftHour24 - 12 : draftHour24;
    }

    _syncInputTexts();
    _markForCheck();
  }

  void onClockMouseDown(html.MouseEvent event) {
    event.preventDefault();
    _beginClockDrag(event.client.x.toDouble(), event.client.y.toDouble());
  }

  void onClockTouchStart(html.TouchEvent event) {
    final touches = event.touches;
    if (touches == null || touches.isEmpty) {
      return;
    }

    event.preventDefault();
    final touch = touches.first;
    _beginClockDrag(touch.client.x.toDouble(), touch.client.y.toDouble());
  }

  void onDialLabelClick(TimePickerDialLabel label, html.MouseEvent event) {
    event.preventDefault();
    event.stopPropagation();

    if (isHourMode) {
      if (use24Hour) {
        draftHour24 = label.value;
      } else {
        _setHourFrom12Hour(label.value);
      }
    } else {
      draftMinute = label.value;
    }

    _syncInputTexts();
    _markForCheck();
  }

  void apply() {
    final previousValue = value;
    value = _normalizeDuration(
      Duration(hours: draftHour24, minutes: draftMinute),
    );
    validationDirty = true;
    _valueChangeController.add(value);
    if (previousValue != value) {
      _userValueChangeController.add(value);
    }
    _onChange(value);
    _markTouched();
    runValidation();
    close();
  }

  void clear() {
    final hadValue = value != null;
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
    _stopClockDrag();
    _overlay?.stopAutoUpdate();
    _resizeWatch.disconnect();
    isOpen = false;
    dialMode = TimePickerDialMode.hour;
    _syncInputTexts();
    _isEditingHour = false;
    _isEditingMinute = false;
    _markTouched();

    if (wasOpen) {
      _openChangeController.add(false);
    }

    _markForCheck();
  }

  @override
  void writeValue(Duration? value) {
    this.value = _normalizeDuration(value);
    _syncDraftFromValue();
    _syncInputTexts();
    runValidation();
    _markForCheck();
  }

  @override
  void registerOnChange(ChangeFunction<Duration?> fn) {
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
    _syncInputTexts();
    _markForCheck();
  }

  bool isDialLabelActive(TimePickerDialLabel label) {
    if (isHourMode) {
      return label.value == (use24Hour ? draftHour24 : displayHour12);
    }

    return label.value == draftMinute;
  }

  Object? trackByDialLabel(int index, dynamic label) =>
      (label as TimePickerDialLabel).value;

  String dialLabelClass(TimePickerDialLabel label) {
    final isActive = isDialLabelActive(label);

    final classes = <String>['time-picker-dial-label'];
    if (label.isInnerRing) {
      classes.add('time-picker-dial-label-inner');
    }

    if (isActive) {
      classes.add('active');
    }

    return classes.join(' ');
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
        hostClassName: 'LiTimePickerComponent',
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
        return;
      }

      final clickedTrigger = triggerElement?.contains(target) ?? false;
      final clickedPanel = panelElement?.contains(target) ?? false;
      if (!clickedTrigger && !clickedPanel) {
        close();
      }
    });

    _documentKeySubscription ??= html.document.onKeyDown.listen((event) {
      if (isOpen && event.key == 'Escape' && !event.defaultPrevented) {
        event.preventDefault();
        close();
      }
    });
  }

  void _unbindDocumentListeners() {
    _documentClickSubscription?.cancel();
    _documentClickSubscription = null;
    _documentKeySubscription?.cancel();
    _documentKeySubscription = null;
    _detachClockDragListeners();
  }

  void _beginClockDrag(double clientX, double clientY) {
    _isDraggingClock = true;
    _attachClockDragListeners();
    _updateSelectionFromClientOffset(clientX, clientY);
  }

  void _attachClockDragListeners() {
    _documentMouseMoveSubscription ??=
        html.document.onMouseMove.listen((html.MouseEvent event) {
      if (!_isDraggingClock) {
        return;
      }

      event.preventDefault();
      _queuePointerUpdate(event.client.x.toDouble(), event.client.y.toDouble());
    });

    _documentMouseUpSubscription ??=
        html.document.onMouseUp.listen((html.MouseEvent event) {
      if (!_isDraggingClock) {
        return;
      }

      event.preventDefault();
      _stopClockDrag();
    });

    _documentTouchMoveSubscription ??=
        html.document.onTouchMove.listen((html.TouchEvent event) {
      if (!_isDraggingClock) {
        return;
      }

      final touches = event.touches;
      if (touches == null || touches.isEmpty) {
        return;
      }

      // No `preventDefault()`: a document `touchmove` listener is passive in
      // Chrome, so the call only logged an "[Intervention]" warning per move.
      // `touch-action: none` on the clock face is what stops the scroll.
      final touch = touches.first;
      _queuePointerUpdate(touch.client.x.toDouble(), touch.client.y.toDouble());
    });

    _documentTouchEndSubscription ??=
        html.document.onTouchEnd.listen((html.TouchEvent event) {
      if (!_isDraggingClock) {
        return;
      }

      event.preventDefault();
      _stopClockDrag();
    });
  }

  void _detachClockDragListeners() {
    _documentMouseMoveSubscription?.cancel();
    _documentMouseMoveSubscription = null;
    _documentMouseUpSubscription?.cancel();
    _documentMouseUpSubscription = null;
    _documentTouchMoveSubscription?.cancel();
    _documentTouchMoveSubscription = null;
    _documentTouchEndSubscription?.cancel();
    _documentTouchEndSubscription = null;
  }

  void _queuePointerUpdate(double clientX, double clientY) {
    _pendingPointerX = clientX;
    _pendingPointerY = clientY;

    if (_dragAnimationFrameId != null) {
      return;
    }

    _dragAnimationFrameId = html.window.requestAnimationFrame((_) {
      _dragAnimationFrameId = null;

      final pendingX = _pendingPointerX;
      final pendingY = _pendingPointerY;
      if (pendingX == null || pendingY == null) {
        return;
      }

      _updateSelectionFromClientOffset(pendingX, pendingY);
    });
  }

  void _stopClockDrag() {
    _isDraggingClock = false;
    _pendingPointerX = null;
    _pendingPointerY = null;

    if (_dragAnimationFrameId != null) {
      html.window.cancelAnimationFrame(_dragAnimationFrameId!);
      _dragAnimationFrameId = null;
    }

    _detachClockDragListeners();
  }

  void _updateSelectionFromClientOffset(double clientX, double clientY) {
    final face = clockFaceElement;
    if (face == null) {
      return;
    }

    final rect = face.getBoundingClientRect();
    final dx = clientX - rect.left - (rect.width / 2);
    final dy = clientY - rect.top - (rect.height / 2);
    final angleDegrees = math.atan2(dy, dx) * 180 / math.pi;
    final normalizedDegrees = (angleDegrees + 90 + 360) % 360;
    final distance = math.sqrt(dx * dx + dy * dy);
    // `radiusPercent` é porcentagem da largura, então em frações do raio a
    // fronteira é `percent / 50`.
    final isInnerCircle =
        distance < (rect.width / 2) * (_dialRingBoundaryPercent / 50);

    if (isHourMode) {
      final rawHour = (normalizedDegrees / 30).round() % 12;

      if (use24Hour) {
        draftHour24 = _hour24FromDialIndex(rawHour, isInnerCircle);
      } else {
        final selectedHour = rawHour == 0 ? 12 : rawHour;
        _setHourFrom12Hour(selectedHour);
      }
    } else {
      draftMinute = (normalizedDegrees / 6).round() % 60;
    }

    _syncInputTexts();
    _markForCheck();
  }

  void _syncDraftFromValue() {
    final currentValue = _normalizeDuration(value);
    if (currentValue == null) {
      final now = DateTime.now();
      draftHour24 = now.hour;
      draftMinute = now.minute;
      _syncInputTexts();
      return;
    }

    draftHour24 = currentValue.inHours % 24;
    draftMinute = currentValue.inMinutes % 60;
    _syncInputTexts();
  }

  void _setHourFrom12Hour(int hour12) {
    if (hour12 == 12) {
      draftHour24 = isPm ? 12 : 0;
      return;
    }

    draftHour24 = isPm ? hour12 + 12 : hour12;
  }

  void _commitHourInput() {
    final parsed = int.tryParse(_hourInputText);
    if (parsed != null) {
      if (use24Hour) {
        draftHour24 = parsed.clamp(0, 23);
      } else {
        final normalized = parsed.clamp(1, 12);
        _setHourFrom12Hour(normalized);
      }
    }

    _isEditingHour = false;
    _hourInputText = displayHourText;
    _markForCheck();
  }

  void _commitMinuteInput() {
    final parsed = int.tryParse(_minuteInputText);
    if (parsed != null) {
      draftMinute = parsed.clamp(0, 59);
    }

    _isEditingMinute = false;
    _minuteInputText = displayMinuteText;
    _markForCheck();
  }

  void _syncInputTexts() {
    _hourInputText = displayHourText;
    _minuteInputText = displayMinuteText;
  }

  void _moveFocusToMinute() {
    Future<void>.microtask(() {
      setMinuteMode();
      final minuteInput = minuteInputElement;
      if (minuteInput == null) {
        _markForCheck();
        return;
      }

      minuteInput.focus();
      _selectAllText(minuteInput);
      _markForCheck();
    });
  }

  void _selectAllText(html.InputElement? input) {
    if (input == null) {
      return;
    }

    final valueLength = input.value?.length ?? 0;
    input.setSelectionRange(0, valueLength);
  }

  String _sanitizeNumericInput(String? rawValue) {
    final normalizedRawValue = rawValue ?? '';
    final digitsOnly = normalizedRawValue.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length <= 2) {
      return digitsOnly;
    }
    return digitsOnly.substring(0, 2);
  }

  List<TimePickerDialLabel> _buildDialLabels(
    List<int> values,
    String Function(int value) labelBuilder, {
    double radiusPercent = 38,
    bool isInnerRing = false,
  }) {
    final count = values.length;

    return values.asMap().entries.map((entry) {
      final angleDegrees = (entry.key * (360 / count)) - 90;
      final radians = angleDegrees * math.pi / 180;
      return TimePickerDialLabel(
        value: entry.value,
        label: labelBuilder(entry.value),
        leftPercent: 50 + math.cos(radians) * radiusPercent,
        topPercent: 50 + math.sin(radians) * radiusPercent,
        isInnerRing: isInnerRing,
      );
    }).toList(growable: false);
  }

  int _hour24FromDialIndex(int rawHour, bool isInnerCircle) {
    if (isInnerCircle) {
      return rawHour == 0 ? 0 : rawHour + 12;
    }

    return rawHour == 0 ? 12 : rawHour;
  }

  Duration? _normalizeDuration(Duration? value) {
    if (value == null) {
      return null;
    }

    final totalMinutes = value.inMinutes % (24 * 60);
    final normalizedMinutes =
        totalMinutes < 0 ? totalMinutes + (24 * 60) : totalMinutes;
    return Duration(minutes: normalizedMinutes);
  }

  String _formatDuration(Duration? value) {
    final normalized = _normalizeDuration(value);
    if (normalized == null) {
      return '';
    }

    final hours = normalized.inHours % 24;
    final minutes = normalized.inMinutes % 60;

    if (use24Hour) {
      return '${_twoDigits(hours)}:${_twoDigits(minutes)}';
    }

    final period = hours >= 12 ? 'PM' : 'AM';
    final hour12 = hours % 12 == 0 ? 12 : hours % 12;
    return '${_twoDigits(hour12)}:${_twoDigits(minutes)} $period';
  }

  String _twoDigits(int value) {
    if (value < 10) {
      return '0$value';
    }
    return '$value';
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

  @override
  void ngOnDestroy() {
    _unbindDocumentListeners();
    _stopClockDrag();
    _resizeWatch.disconnect();
    _overlay?.dispose();
    disconnectValidationForm();
    _valueChangeController.close();
    _userValueChangeController.close();
    _openChangeController.close();
  }
}
