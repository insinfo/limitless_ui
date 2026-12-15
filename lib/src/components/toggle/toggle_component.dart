import 'package:ngdart/angular.dart';
import '../../core/aria.dart';
import 'package:ngforms/ngforms.dart'
    show ChangeFunction, ControlValueAccessor, TouchFunction, ngValueAccessor;

@Component(
  selector: 'li-toggle',
  templateUrl: 'toggle_component.html',
  directives: [coreDirectives],
  providers: [
    ExistingProvider.forToken(ngValueAccessor, LiToggleComponent),
  ],
  changeDetection: ChangeDetectionStrategy.onPush,
)
class LiToggleComponent implements ControlValueAccessor<dynamic> {
  LiToggleComponent(this._changeDetectorRef)
      : _generatedId = 'li-toggle-${_nextId++}';

  static int _nextId = 0;

  final ChangeDetectorRef _changeDetectorRef;
  final String _generatedId;

  dynamic _value = false;

  @Input()
  dynamic trueValue = true;

  @Input()
  dynamic falseValue = false;

  @Input()
  String id = '';

  @Input()
  String? name;

  @Input()
  String label = '';

  @Input()
  String helperText = '';

  @Input()
  String errorText = '';

  @Input()
  String feedbackClass = '';

  @Input()
  String describedBy = '';

  @Input()
  String ariaLabel = '';

  @Input()
  String inputClass = '';

  @Input()
  String labelClass = '';

  @Input()
  String containerClass = '';

  @Input()
  String variant = '';

  @Input()
  bool invalid = false;

  @Input()
  bool valid = false;

  @Input()
  bool dataInvalid = false;

  @Input()
  bool inline = false;

  @Input()
  bool reverse = false;

  @Input()
  bool disabled = false;

  @Input()
  bool required = false;

  ChangeFunction<dynamic> _onChange = (dynamic _, {String? rawValue}) {};
  TouchFunction _onTouched = () {};

  String get resolvedId => id.trim().isEmpty ? _generatedId : id.trim();

  String? get resolvedName => name;

  String? get resolvedAriaLabel =>
      ariaLabel.trim().isNotEmpty ? ariaLabel.trim() : null;

  bool get checked => _value == trueValue;

  bool get hasHelperText => helperText.trim().isNotEmpty;

  bool get hasErrorText => errorText.trim().isNotEmpty;

  bool get showErrorFeedback => hasErrorText && effectiveInvalid;

  bool get effectiveInvalid => invalid || dataInvalid;

  bool get effectiveValid => !effectiveInvalid && valid;

  /// Id of the error message under the field, derived from [resolvedId].
  String get errorTextId => '$resolvedId-invalid-feedback';

  /// Id of the [helperText] under the field, derived from [resolvedId].
  String get helperTextId => '$resolvedId-helper';

  /// The `aria-describedby` of the native field: the error message and the
  /// [helperText] while they are on screen, then [describedBy]. `null` when
  /// there is none, so the attribute is left out.
  String? get resolvedDescribedBy => liJoinDescribedBy(<String?>[
        if (showErrorFeedback) errorTextId,
        if (hasHelperText) helperTextId,
        describedBy,
      ]);

  String? get resolvedAriaInvalid => effectiveInvalid ? 'true' : null;

  String? get resolvedDataInvalidAttr => effectiveInvalid ? 'true' : null;

  String? get currentDataValue => _value?.toString();

  String? get trueDataValue => trueValue?.toString();

  String? get falseDataValue => falseValue?.toString();

  /// Classes of the `<label>` that wraps the switch. A `<label>` toggles its input on a
  /// click anywhere inside it, and Bootstrap's `.form-check` is `display: block`, so
  /// the clickable area used to be the whole row: a stray click next to the switch
  /// flipped the value. `d-inline-block` keeps the area to the switch and its text
  /// (the reverse layout keeps the block, since it aligns to the right).
  String get resolvedContainerClass => _joinClasses(<String>[
        'form-check',
        'form-switch',
        inline ? 'form-check-inline' : '',
        reverse ? 'form-check-reverse' : '',
        !inline && !reverse ? 'd-inline-block' : '',
        containerClass,
      ]);

  String get resolvedInputClass => _joinClasses(<String>[
        'form-check-input',
        variant.trim().isNotEmpty ? 'form-check-input-${variant.trim()}' : '',
        effectiveInvalid ? 'is-invalid' : '',
        effectiveValid ? 'is-valid' : '',
        inputClass,
      ]);

  String get resolvedLabelClass => _joinClasses(<String>[
        'form-check-label',
        labelClass,
      ]);

  String get resolvedFeedbackClass => _joinClasses(<String>[
        'invalid-feedback',
        'd-block',
        feedbackClass,
      ]);

  @HostBinding('class.d-block')
  bool get hostClass => true;

  void handleChange(bool? nextChecked) {
    if (disabled) {
      return;
    }

    _value = (nextChecked ?? false) ? trueValue : falseValue;
    _onChange(_value, rawValue: _value?.toString() ?? '');
    _markForCheck();
  }

  void handleBlur() {
    _onTouched();
  }

  @override
  void registerOnChange(ChangeFunction<dynamic> fn) {
    _onChange = fn;
  }

  @override
  void registerOnTouched(TouchFunction fn) {
    _onTouched = fn;
  }

  @override
  void writeValue(value) {
    _value = value;
    _markForCheck();
  }

  @override
  void onDisabledChanged(bool isDisabled) {
    disabled = isDisabled;
    _markForCheck();
  }

  String _joinClasses(List<String> values) {
    return values
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .join(' ');
  }

  void _markForCheck() {
    _changeDetectorRef.markForCheck();
  }
}
