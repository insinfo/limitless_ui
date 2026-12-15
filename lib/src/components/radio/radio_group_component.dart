import 'package:ngdart/angular.dart';

import '../../core/aria.dart';
import '../../directives/li_form_directive.dart';
import '../../validation/li_validated_field.dart';

@Component(
  selector: 'li-radio-group',
  templateUrl: 'radio_group_component.html',
  directives: [coreDirectives],
  changeDetection: ChangeDetectionStrategy.onPush,
)
class LiRadioGroupComponent
    with LiValidatedField
    implements AfterChanges, OnDestroy {
  LiRadioGroupComponent(
    this._changeDetectorRef, [
    @Optional() this._formDirective,
  ]) : _generatedId = 'li-radio-group-${_nextId++}';

  static int _nextId = 0;

  final String _generatedId;
  final ChangeDetectorRef _changeDetectorRef;
  final LiFormDirective? _formDirective;
  bool _hasTrackedValue = false;
  dynamic _lastValue;

  @Input()
  String legend = '';

  @Input()
  String helperText = '';

  @Input()
  String errorText = '';

  @Input()
  String feedbackClass = '';

  @Input()
  String describedBy = '';

  @Input()
  String containerClass = '';

  @override
  @Input()
  String locale = 'pt_BR';

  @Input()
  dynamic value;

  @Input()
  String legendClass = '';

  @Input()
  bool valid = false;

  @override
  dynamic get validationValue => value;

  @override
  String get externalErrorText => errorText;

  @override
  String? get validationFieldName =>
      legend.trim().isEmpty ? null : legend.trim();

  @override
  bool get externalValid => valid;

  @override
  void didChangeFormSubmission() {
    _markForCheck();
  }

  bool get hasLegend => legend.trim().isNotEmpty;

  bool get hasHelperText => helperText.trim().isNotEmpty;

  /// Id of the error message of the group, unique per instance.
  String get errorTextId => '$_generatedId-invalid-feedback';

  /// Id of the [helperText] of the group, unique per instance.
  String get helperTextId => '$_generatedId-helper';

  /// Accessible name of the group when there is no [legend] on screen.
  @Input()
  String ariaLabel = '';

  /// [ariaLabel], or `null` when it is blank (the [legend] names the group).
  String? get resolvedAriaLabel =>
      ariaLabel.trim().isEmpty ? null : ariaLabel.trim();

  /// The `aria-describedby` of the group: the error message and the
  /// [helperText] while they are on screen, then [describedBy]. `null` when
  /// there is none, so the attribute is left out.
  String? get resolvedDescribedBy => liJoinDescribedBy(<String?>[
        if (showErrorFeedback) errorTextId,
        if (hasHelperText) helperTextId,
        describedBy,
      ]);

  String get resolvedContainerClass => _joinClasses(<String>[
        'li-selection-group',
        effectiveInvalid ? 'is-invalid' : '',
        effectiveValid ? 'is-valid' : '',
        containerClass,
      ]);

  String get resolvedLegendClass => _joinClasses(<String>[
        'li-selection-group__legend',
        legendClass,
      ]);

  String get resolvedFeedbackClass => _joinClasses(<String>[
        'invalid-feedback',
        'd-block',
        feedbackClass,
      ]);

  @override
  void ngAfterChanges() {
    connectValidationForm(_formDirective);
    rebuildValidationConfig();

    if (_hasTrackedValue && !_areValuesEqual(_lastValue, value)) {
      validationDirty = true;
    }
    _hasTrackedValue = true;
    _lastValue = value;

    if (shouldRevalidate) {
      runValidation();
    }
    _markForCheck();
  }

  @HostListener('focusout')
  void handleFocusOut() {
    validationTouched = true;
    runValidation();
    _markForCheck();
  }

  void _markForCheck() {
    _changeDetectorRef.markForCheck();
  }

  bool _areValuesEqual(dynamic left, dynamic right) => left == right;

  String _joinClasses(List<String> values) {
    return values
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(' ');
  }

  @override
  void ngOnDestroy() {
    disconnectValidationForm();
  }
}
