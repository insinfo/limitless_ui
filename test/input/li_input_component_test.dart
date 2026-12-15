// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/input/li_input_component_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;
import 'dart:js';

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngforms/ngforms.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_input_component_test.template.dart' as ng;

@Component(
  selector: 'li-input-test-host',
  template: '''
    <li-input
        id="name-input"
        label="Name"
        helperText="Required field"
        invalidFeedbackText="Name is required"
        validFeedbackText="Looks good"
        [required]="true"
        (inputBlur)="onBlur(\$event)"
        (inputFocus)="onFocus(\$event)"
        (inputClick)="onClick(\$event)"
        (inputKeydown)="onKeydown(\$event)"
        (inputEnter)="onEnter(\$event)"
        [(ngModel)]="name">
    </li-input>

    <li-input
        id="search-input"
        label="Search"
        [floatingLabel]="true"
        prefixIconClass="ph-magnifying-glass"
        [(ngModel)]="search">
    </li-input>

    <li-input
        id="cpf-input"
        label="CPF"
        mask="xxx.xxx.xxx-xx"
        inputMode="numeric"
        [maxLength]="14"
        [(ngModel)]="cpf">
    </li-input>

    <li-input
        id="quantity-input"
        label="Quantity"
        type="number"
        min="1"
        max="99"
        step="1"
        [(ngModel)]="quantity">
    </li-input>

    <li-input
      id="password-input"
      label="Password"
      type="password"
      [passwordToggle]="true"
      [passwordToggleOverlay]="true"
      autocomplete="new-password"
      autocorrect="off"
      autocapitalize="off"
      spellcheck="false"
      dataLpignore="true"
      data1pIgnore="true"
      dataBwignore="true"
      enterKeyHint="done"
      titleText="Password field"
      [minLength]="8"
      [(ngModel)]="password">
    </li-input>

    <li-password-input
      id="signature-password-input"
      label="Signature password"
      helperText="Chrome-safe password input"
      [(ngModel)]="signaturePassword">
    </li-password-input>

    <li-password-input
      id="validated-password-input"
      label="Validated password"
      [required]="true"
      pattern="^(?=.*[A-Z])(?=.*\\d).+\$"
      [liRules]="validatedPasswordRules"
      [liMessages]="validatedPasswordMessages"
      [validateOnInput]="false"
      liValidationMode="submittedOrTouchedOrDirty"
      [(ngModel)]="validatedPassword">
    </li-password-input>

    <li-password-input
      id="deferred-password-input"
      label="Deferred password"
      pattern="^(?=.*[A-Z]).+\$"
      [liMessages]="deferredPasswordMessages"
      [validateOnInput]="false"
      liValidationMode="touched"
      [(ngModel)]="deferredPassword">
    </li-password-input>

    <li-input
        id="protocol-input"
        label="Protocol"
        [maskFormatter]="formatProtocol"
        [validator]="validateProtocol"
        [(ngModel)]="protocol">
    </li-input>

    <li-input
      id="validation-cpf-input"
      label="CPF validation"
      liType="cpf"
      [liMessages]="cpfValidationMessages"
      liValidationMode="dirty"
      [(ngModel)]="validatedCpf">
    </li-input>

    <li-input
      id="default-validation-cpf-input"
      label="CPF default validation"
      liType="cpf"
      [liMessages]="cpfValidationMessages"
      [(ngModel)]="defaultValidatedCpf">
    </li-input>

    <li-input
      label="Notes"
      [multiline]="true"
      helperText="Up to 200 characters"
      describedBy="notes-extra"
      [(ngModel)]="notes">
    </li-input>

    <li-input
      id="floating-notes"
      label="Floating notes"
      [floatingLabel]="true"
      [multiline]="true"
      helperText="Floating helper"
      [(ngModel)]="floatingNotes">
    </li-input>

    <li-input
      id="addon-masked"
      label="Phone"
      mask="(xx) xxxxx-xxxx"
      prefixText="+55"
      helperText="Mobile number"
      invalidFeedbackText="Phone is required"
      [required]="true"
      [(ngModel)]="phone">
    </li-input>

    <li-input
      label="Plain without helper"
      [(ngModel)]="plain">
    </li-input>
  ''',
  directives: [
    coreDirectives,
    formDirectives,
    LiInputComponent,
    LiPasswordInputComponent,
  ],
)
class InputTestHostComponent {
  String name = '';
  String search = '';
  String cpf = '';
  String quantity = '1';
  String password = 'Secret@123';
  String signaturePassword = 'Queue#2026';
  String validatedPassword = '';
  String deferredPassword = '';
  String protocol = '';
  String validatedCpf = '';
  String defaultValidatedCpf = '';
  String notes = '';
  String floatingNotes = '';
  String phone = '';
  String plain = '';
  int blurCount = 0;
  int focusCount = 0;
  int clickCount = 0;
  int keydownCount = 0;
  int enterCount = 0;

  final Map<String, String> cpfValidationMessages = const <String, String>{
    'required': 'Informe o CPF.',
    'cpf': 'CPF invalido customizado',
  };

  final Map<String, String> validatedPasswordMessages = const <String, String>{
    'required': 'Informe a senha.',
    'pattern': 'Use ao menos uma letra maiuscula e um numero.',
    'passwordSymbol': 'Adicione um caractere ! na senha.',
  };

  final List<LiRule> validatedPasswordRules = <LiRule>[
    LiRule.custom(
      (value) {
        final normalized = '${value ?? ''}';
        if (normalized.contains('!')) {
          return null;
        }
        return 'Adicione um caractere ! na senha.';
      },
      code: 'passwordSymbol',
    ),
  ];

  final Map<String, String> deferredPasswordMessages = const <String, String>{
    'pattern': 'Use ao menos uma letra maiuscula.',
  };

  void onBlur(dynamic _) => blurCount++;

  void onFocus(dynamic _) => focusCount++;

  void onClick(dynamic _) => clickCount++;

  void onKeydown(dynamic _) => keydownCount++;

  void onEnter(dynamic _) => enterCount++;

  String formatProtocol(String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return '';
    }
    if (digits.length <= 3) {
      return digits;
    }
    final limited = digits.substring(0, digits.length > 6 ? 6 : digits.length);
    return '${limited.substring(0, 3)}-${limited.substring(3)}';
  }

  String? validateProtocol(String value) {
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length == 6) {
      return null;
    }
    return 'Protocol must contain 6 digits';
  }
}

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<InputTestHostComponent>(
    ng.InputTestHostComponentNgFactory,
  );

  test('updates ngModel when the user types', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final input =
        fixture.rootElement.querySelector('input#name-input') as dynamic;

    await fixture.update((_) {
      input.value = 'Maria';
      input.dispatchEvent(html.Event('input', canBubble: true));
    });
    await _settle(fixture);

    expect(host.name, 'Maria');
    expect(fixture.rootElement.text, contains('Required field'));
  });

  test('applies and clears required validation classes after blur', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final input =
        fixture.rootElement.querySelector('input#name-input') as dynamic;

    await fixture.update((_) {
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(input.classes.contains('is-invalid'), isTrue);
    expect(fixture.rootElement.text, contains('Name is required'));

    await fixture.update((_) {
      input.value = 'Joao';
      input.dispatchEvent(html.Event('input', canBubble: true));
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(input.classes.contains('is-invalid'), isFalse);
    expect(fixture.rootElement.text, contains('Looks good'));
  });

  test('applies the declarative mask while updating ngModel', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final input =
        fixture.rootElement.querySelector('input#cpf-input') as dynamic;

    await fixture.update((_) {
      input.value = '12345678901';
      input.dispatchEvent(html.Event('input', canBubble: true));
    });
    await _settle(fixture);

    expect(host.cpf, '123.456.789-01');
    expect(input.value, '123.456.789-01');
  });

  test('supports a custom mask formatter callback', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final input =
        fixture.rootElement.querySelector('input#protocol-input') as dynamic;

    await fixture.update((_) {
      input.value = '123456';
      input.dispatchEvent(html.Event('input', canBubble: true));
    });
    await _settle(fixture);

    expect(host.protocol, '123-456');
    expect(input.value, '123-456');
  });

  test('supports a custom validator callback', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final input = fixture.rootElement.querySelector('input#protocol-input')
        as html.InputElement;

    await fixture.update((_) {
      input.value = '123';
      input.dispatchEvent(html.Event('input', canBubble: true));
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(input.classes.contains('is-invalid'), isTrue);
    expect(
        fixture.rootElement.text, contains('Protocol must contain 6 digits'));

    await fixture.update((_) {
      input.value = '123456';
      input.dispatchEvent(html.Event('input', canBubble: true));
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(input.classes.contains('is-invalid'), isFalse);
  });

  test('applies declarative liType and liMessages validation rules', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final input = fixture.rootElement
        .querySelector('input#validation-cpf-input') as html.InputElement;

    await fixture.update((_) {
      input.value = '123';
      input.dispatchEvent(html.Event('input', canBubble: true));
    });
    await _settle(fixture);

    expect(host.validatedCpf, '123');
    expect(input.classes.contains('is-invalid'), isTrue);
    expect(fixture.rootElement.text, contains('CPF invalido customizado'));

    await fixture.update((_) {
      input.value = '52998224725';
      input.dispatchEvent(html.Event('input', canBubble: true));
    });
    await _settle(fixture);

    expect(host.validatedCpf, '529.982.247-25');
    expect(input.classes.contains('is-invalid'), isFalse);
  });

  test(
      'uses submittedOrTouchedOrDirty as the default declarative validation mode',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final input =
        fixture.rootElement.querySelector('input#default-validation-cpf-input')
            as html.InputElement;

    await fixture.update((_) {
      input.value = '123';
      input.dispatchEvent(html.Event('input', canBubble: true));
    });
    await _settle(fixture);

    expect(host.defaultValidatedCpf, '123');
    expect(input.classes.contains('is-invalid'), isTrue);
    expect(fixture.rootElement.text, contains('CPF invalido customizado'));
  });

  test('renders numeric attributes for number inputs', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final input = fixture.rootElement.querySelector('input#quantity-input')
        as html.InputElement;

    expect(input.getAttribute('min'), '1');
    expect(input.getAttribute('max'), '99');
    expect(input.getAttribute('step'), '1');

    await fixture.update((_) {
      input.value = '12';
      input.dispatchEvent(html.Event('input', canBubble: true));
    });
    await _settle(fixture);

    expect(host.quantity, '12');
  });

  test('toggles password visibility when configured', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final input = fixture.rootElement.querySelector('input#password-input')
        as html.InputElement;
    final toggle = fixture.rootElement
        .querySelector('.li-input__password-toggle') as html.ButtonElement;

    expect(input.type, 'password');
    expect(toggle.getAttribute('aria-label'), 'Mostrar senha');
    expect(input.getAttribute('autocomplete'), 'new-password');
    expect(input.getAttribute('autocorrect'), 'off');
    expect(input.getAttribute('autocapitalize'), 'off');
    expect(input.getAttribute('spellcheck'), 'false');
    expect(input.getAttribute('data-lpignore'), 'true');
    expect(input.getAttribute('data-1p-ignore'), 'true');
    expect(input.getAttribute('data-bwignore'), 'true');
    expect(input.getAttribute('enterkeyhint'), 'done');
    expect(input.getAttribute('title'), 'Password field');
    expect(input.getAttribute('minlength'), '8');
    expect(
        toggle.classes.contains('li-input__password-toggle--overlay'), isTrue);

    await fixture.update((_) {
      toggle.dispatchEvent(html.MouseEvent('click', canBubble: true));
    });
    await _settle(fixture);

    expect(input.type, 'text');
    expect(toggle.getAttribute('aria-label'), 'Ocultar senha');
  });

  test('delegates host focus to the inner control', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final input = fixture.rootElement.querySelector('input#password-input')
        as html.InputElement;
    final hostElement = input.closest('li-input')!;

    await fixture.update((_) {
      hostElement.focus();
    });
    await _settle(fixture);

    final activeElement = html.document.activeElement;
    expect(activeElement?.id, 'password-input');
  });

  test(
      'li-password-input masks in Dart while preserving the real ngModel value',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final input = fixture.rootElement
        .querySelector('input#signature-password-input') as html.InputElement;
    final toggle = input.parent!.querySelector('.li-input__password-toggle')
        as html.ButtonElement;

    expect(input.type, 'text');
    expect(input.getAttribute('autocomplete'), 'new-password');
    expect(input.getAttribute('autocorrect'), 'off');
    expect(input.getAttribute('autocapitalize'), 'off');
    expect(input.getAttribute('spellcheck'), 'false');
    expect(input.getAttribute('data-lpignore'), 'true');
    expect(input.getAttribute('data-1p-ignore'), 'true');
    expect(input.getAttribute('data-bwignore'), 'true');
    expect(input.getAttribute('name'), isNull);
    expect(input.value, '•' * host.signaturePassword.length);

    await fixture.update((_) {
      input.value = 'Token#2040';
      input.dispatchEvent(html.Event('input', canBubble: true));
    });
    await _settle(fixture);

    expect(host.signaturePassword, 'Token#2040');
    expect(input.value, '•' * host.signaturePassword.length);

    await fixture.update((_) {
      toggle.dispatchEvent(html.MouseEvent('click', canBubble: true));
    });
    await _settle(fixture);

    expect(input.value, host.signaturePassword);
    expect(toggle.getAttribute('aria-label'), 'Ocultar senha');
  });

  test('li-password-input respects validateOnInput false until blur', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final input = fixture.rootElement
        .querySelector('input#deferred-password-input') as html.InputElement;

    await fixture.update((_) {
      input.value = 'abc';
      input.dispatchEvent(html.Event('input', canBubble: true));
    });
    await _settle(fixture);

    expect(host.deferredPassword, 'abc');
    expect(input.classes.contains('is-invalid'), isFalse);
    expect(fixture.rootElement.text,
        isNot(contains('Use ao menos uma letra maiuscula.')));

    await fixture.update((_) {
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(input.classes.contains('is-invalid'), isTrue);
    expect(fixture.rootElement.text,
        contains('Use ao menos uma letra maiuscula.'));
  });

  test('li-password-input applies required, pattern and liRules validation',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final input = fixture.rootElement
        .querySelector('input#validated-password-input') as html.InputElement;

    await fixture.update((_) {
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(input.classes.contains('is-invalid'), isTrue);
    expect(fixture.rootElement.text, contains('Informe a senha.'));

    await fixture.update((_) {
      input.value = 'abc123';
      input.dispatchEvent(html.Event('input', canBubble: true));
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(host.validatedPassword, 'abc123');
    expect(fixture.rootElement.text,
        contains('Use ao menos uma letra maiuscula e um numero.'));

    await fixture.update((_) {
      input.value = 'Abc123';
      input.dispatchEvent(html.Event('input', canBubble: true));
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(host.validatedPassword, 'Abc123');
    expect(fixture.rootElement.text,
        contains('Adicione um caractere ! na senha.'));

    await fixture.update((_) {
      input.value = 'Abc123!';
      input.dispatchEvent(html.Event('input', canBubble: true));
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(host.validatedPassword, 'Abc123!');
    expect(input.classes.contains('is-invalid'), isFalse);
  });

  test('emits focus, click, blur, keydown and enter outputs', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final host = fixture.assertOnlyInstance;
    final input = fixture.rootElement.querySelector('input#name-input')
        as html.InputElement;

    await fixture.update((_) {
      input.dispatchEvent(html.Event('focus', canBubble: true));
      input.dispatchEvent(html.MouseEvent('click', canBubble: true));
      input.dispatchEvent(createKeyEvent('keydown', key: 'A'));
      input.dispatchEvent(
          createKeyEvent('keydown', key: 'Enter', code: 'Enter'));
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(host.focusCount, greaterThanOrEqualTo(1));
    expect(host.clickCount, 1);
    expect(host.keydownCount, 2);
    expect(host.enterCount, 1);
    expect(host.blurCount, 1);
  });
  test('links helper, error and valid messages to the field through aria',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final input = fixture.rootElement.querySelector('input#name-input')
        as html.InputElement;

    final helper = fixture.rootElement.querySelector('#name-input-helper');
    expect(helper, isNotNull, reason: 'helper text needs a stable id');
    expect(helper!.text, contains('Required field'));
    expect(input.getAttribute('aria-describedby'), 'name-input-helper');
    expect(input.getAttribute('aria-invalid'), isNull);

    await fixture.update((_) {
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    final error =
        fixture.rootElement.querySelector('#name-input-invalid-feedback');
    expect(error, isNotNull);
    expect(error!.text, contains('Name is required'));
    expect(input.getAttribute('aria-invalid'), 'true');
    expect(input.getAttribute('aria-describedby'),
        'name-input-invalid-feedback name-input-helper');

    await fixture.update((_) {
      input.value = 'Joao';
      input.dispatchEvent(html.Event('input', canBubble: true));
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(input.getAttribute('aria-invalid'), isNull);
    expect(
        fixture.rootElement.querySelector('#name-input-invalid-feedback'),
        isNull);
    expect(
        fixture.rootElement.querySelector('#name-input-valid-feedback')?.text,
        contains('Looks good'));
    expect(input.getAttribute('aria-describedby'),
        'name-input-valid-feedback name-input-helper');
  });

  test('leaves aria-describedby out when no message is visible', () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final inputs = fixture.rootElement
        .querySelectorAll('li-input')
        .where((host) => host.text!.contains('Plain without helper'))
        .map((host) => host.querySelector('input'))
        .toList();
    expect(inputs, hasLength(1));
    expect(inputs.single!.getAttribute('aria-describedby'), isNull);
    expect(inputs.single!.getAttribute('aria-invalid'), isNull);
  });

  test('links messages in textarea, floating and masked addon variants',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);

    // Textarea with a generated id and an extra describedBy.
    final notes = fixture.rootElement
        .querySelectorAll('textarea')
        .firstWhere((element) =>
            (element.getAttribute('aria-describedby') ?? '')
                .contains('notes-extra'));
    final notesId = notes.id;
    expect(notesId, startsWith('li-input-'));
    expect(notes.getAttribute('aria-describedby'),
        '$notesId-helper notes-extra');
    expect(fixture.rootElement.querySelector('#$notesId-helper')?.text,
        contains('Up to 200 characters'));

    // Floating-label textarea.
    final floating = fixture.rootElement
        .querySelector('textarea#floating-notes') as html.TextAreaElement;
    expect(floating.getAttribute('aria-describedby'), 'floating-notes-helper');
    expect(fixture.rootElement.querySelector('#floating-notes-helper'),
        isNotNull);

    // Masked input inside an input group.
    final phone = fixture.rootElement.querySelector('input#addon-masked')
        as html.InputElement;
    expect(phone.getAttribute('aria-describedby'), 'addon-masked-helper');

    await fixture.update((_) {
      phone.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(phone.getAttribute('aria-invalid'), 'true');
    expect(phone.getAttribute('aria-describedby'),
        'addon-masked-invalid-feedback addon-masked-helper');
    expect(
        fixture.rootElement.querySelector('#addon-masked-invalid-feedback')
            ?.text,
        contains('Phone is required'));

    await fixture.update((_) {
      phone.value = '21987654321';
      phone.dispatchEvent(html.Event('input', canBubble: true));
      phone.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(phone.value, '(21) 98765-4321');
    expect(phone.getAttribute('aria-invalid'), isNull);
    expect(phone.getAttribute('aria-describedby'), 'addon-masked-helper');
  });

  test('li-password-input links its messages to the field through aria',
      () async {
    final fixture = await testBed.create();
    await _settle(fixture);
    final signature = fixture.rootElement
        .querySelector('input#signature-password-input') as html.InputElement;
    expect(signature.getAttribute('aria-describedby'),
        'signature-password-input-helper');
    expect(
        fixture.rootElement
            .querySelector('#signature-password-input-helper')
            ?.text,
        contains('Chrome-safe password input'));

    final input = fixture.rootElement
        .querySelector('input#validated-password-input') as html.InputElement;
    expect(input.getAttribute('aria-describedby'), isNull);

    await fixture.update((_) {
      input.dispatchEvent(html.Event('blur', canBubble: true));
    });
    await _settle(fixture);

    expect(input.getAttribute('aria-invalid'), 'true');
    expect(input.getAttribute('aria-describedby'),
        'validated-password-input-invalid-feedback');
    expect(
        fixture.rootElement
            .querySelector('#validated-password-input-invalid-feedback')
            ?.text,
        contains('Informe a senha.'));
  });
}

Future<void> _settle(NgTestFixture<InputTestHostComponent> fixture) async {
  await Future<void>.delayed(const Duration(milliseconds: 20));
  await fixture.update((_) {});
}

const _createKeyEventName = '__dart_createLiInputKeyboardEvent';
const _createKeyEventScript = '''
window['$_createKeyEventName'] = function(type, key, code) {
  return new KeyboardEvent(type, {
    key: key,
    code: code || key,
    bubbles: true
  });
}
''';

html.Event createKeyEvent(
  String type, {
  required String key,
  String? code,
}) {
  if (!context.hasProperty(_createKeyEventName)) {
    final script = html.document.createElement('script')
      ..setAttribute('type', 'text/javascript')
      ..text = _createKeyEventScript;
    html.document.body!.append(script);
  }

  return context.callMethod(
    _createKeyEventName,
    <Object>[type, key, code ?? key],
  ) as html.Event;
}
