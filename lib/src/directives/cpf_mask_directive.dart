import 'dart:html';

import 'package:essential_core/essential_core.dart';
import 'package:ngdart/angular.dart';

/// Applies a CPF mask to a text input as the user types.
///
/// The directive expects to run on an [InputElement] and delegates the
/// `000.000.000-00` mask and cursor handling to `essential_core`.
///
/// A CPF only has digits, so the directive writes `inputmode="numeric"` and
/// mobile browsers open the numeric keypad. An `inputmode` already written by
/// the page is kept.
@Directive(selector: '[liCpfMask]')
class LiCpfMaskDirective implements OnDestroy {
  final InteractiveTextMask _mask = InteractiveTextMask.cpf();
  late InputElement inputElement;
  final Element _el;
  late final EventListener _inputListener;
  var _lastValue = MaskedTextValue.collapsed('');

  LiCpfMaskDirective(this._el) {
    if (_el is! InputElement) {
      throw Exception(
          'LiCpfMaskDirective has to be applied to an InputElement');
    }
    inputElement = _el;
    if (!inputElement.attributes.containsKey('inputmode')) {
      inputElement.setAttribute('inputmode', 'numeric');
    }
    _lastValue = MaskedTextValue.collapsed(inputElement.value ?? '');
    _inputListener = (event) => _onChange();
    inputElement.addEventListener('input', _inputListener, true);
  }

  /// Applies the CPF mask to the current input value.
  void _onChange() {
    final result = _mask.applyEdit(
      oldValue: _lastValue,
      newValue: MaskedTextValue(
        text: inputElement.value ?? '',
        selectionStart: inputElement.selectionStart,
        selectionEnd: inputElement.selectionEnd,
      ),
    );

    inputElement.value = result.text;
    inputElement.setSelectionRange(result.selectionStart, result.selectionEnd);
    _lastValue = result;
  }

  @override
  void ngOnDestroy() {
    inputElement.removeEventListener('input', _inputListener, true);
  }
}
