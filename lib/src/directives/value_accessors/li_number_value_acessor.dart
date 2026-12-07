// ignore_for_file: implementation_imports

import 'package:ngdart/angular.dart';

import 'dart:html';

import 'package:ngforms/src/directives/control_value_accessor.dart'
    show ChangeHandler, ControlValueAccessor, ngValueAccessor, TouchHandler;

const liNumberValueAccessor = ExistingProvider.forToken(
  ngValueAccessor,
  LiNumberValueAccessor,
);

/// Writes `double` values to `<input type="number">` elements and listens to
/// user changes for AngularDart forms.
///
/// Example:
/// ```html
/// <input type="number" [(ngModel)]="age">
/// ```
@Directive(
  selector: 'input[type=number][ngControl],'
      'input[type=number][ngFormControl],'
      'input[type=number][ngModel]',
  providers: [liNumberValueAccessor],
)
class LiNumberValueAccessor extends Object
    with TouchHandler, ChangeHandler<double?>
    implements ControlValueAccessor<Object?> {
  final InputElement _element;

  LiNumberValueAccessor(HtmlElement element)
      : _element = element as InputElement;

  @HostListener('change', ['\$event.target.value'])
  @HostListener('input', ['\$event.target.value'])

  /// Parses the raw input string and notifies AngularDart forms.
  void handleChange(String value) {
    onChange(value == '' ? null : double.parse(value), rawValue: value);
  }

  /// Controls the significant digits used when [writeValue] renders doubles.
  @Input('liPrecision')
  int? liPrecision;

  @override

  /// Writes the current model value into the native input element.
  void writeValue(value) {
    // A null model leaves the field empty: writing '$value' would set the text
    // "null", which the browser rejects with "The specified value "null" cannot
    // be parsed, or is out of range".
    if (value == null) {
      _element.value = '';
    } else if (value is double) {
      final val = value;

      if (liPrecision != null) {
        _element.value = val.toStringAsPrecision(liPrecision!);
      } else {
        _element.value = '$value';
      }
    } else {
      _element.value = '$value';
    }
  }

  @override

  /// Enables or disables the backing input element.
  void onDisabledChanged(bool isDisabled) {
    _element.disabled = isDisabled;
  }
}
