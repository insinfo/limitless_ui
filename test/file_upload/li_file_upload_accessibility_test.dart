// Run this browser test from the package root with:
// dart run build_runner test -- -p chrome -j 1 test/file_upload/li_file_upload_accessibility_test.dart
// ignore_for_file: uri_has_not_been_generated

@TestOn('browser')
library;

import 'dart:html' as html;

import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:ngtest/ngtest.dart';
import 'package:test/test.dart';

import 'li_file_upload_accessibility_test.template.dart' as ng;

@Component(
  selector: 'file-upload-a11y-host',
  template: '''
    <li-file-upload
        #upload
        [locale]="locale"
        [multiple]="true"
        [allowedTypes]="allowedTypes"
        [invalid]="invalid"
        [errorText]="errorText"
        [helperText]="helperText">
    </li-file-upload>
  ''',
  directives: [coreDirectives, LiFileUploadComponent],
)
class FileUploadA11yHostComponent {
  @ViewChild('upload')
  LiFileUploadComponent? upload;

  String locale = 'pt_BR';
  List<String> allowedTypes = const <String>[];
  bool invalid = false;
  String errorText = '';
  String helperText = '';
}

html.File _text(String name) =>
    html.File(<Object>['text'], name, <String, String>{'type': 'text/plain'});

html.File _image(String name) =>
    html.File(<Object>['png'], name, <String, String>{'type': 'image/png'});

void main() {
  tearDown(disposeAnyRunningTest);

  final testBed = NgTestBed<FileUploadA11yHostComponent>(
    ng.FileUploadA11yHostComponentNgFactory,
  );

  Future<void> settle(NgTestFixture<FileUploadA11yHostComponent> f) async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await f.update((_) {});
  }

  html.Element live(NgTestFixture<FileUploadA11yHostComponent> f) =>
      f.rootElement.querySelector('[data-label="li_file_upload_live"]')!;

  html.Element dropzone(NgTestFixture<FileUploadA11yHostComponent> f) =>
      f.rootElement.querySelector('.li-file-upload__dropzone')!;

  test('links error and helper messages to the dropzone', () async {
    final fixture = await testBed.create(beforeChangeDetection: (host) {
      host.invalid = true;
      host.errorText = 'Anexe o contrato';
      host.helperText = 'PDF até 5 MB';
    });
    await settle(fixture);

    final ids = dropzone(fixture).getAttribute('aria-describedby')!.split(' ');
    expect(ids, hasLength(2));
    expect(fixture.rootElement.querySelector('#${ids[0]}')!.text!.trim(),
        'Anexe o contrato');
    expect(fixture.rootElement.querySelector('#${ids[1]}')!.text!.trim(),
        'PDF até 5 MB');
    expect(dropzone(fixture).getAttribute('aria-invalid'), 'true');
  });

  test('announces added, invalid, removed and cleared files in Portuguese',
      () async {
    final fixture = await testBed.create(beforeChangeDetection: (host) {
      host.allowedTypes = const <String>['image/png'];
    });
    await settle(fixture);
    final upload = fixture.assertOnlyInstance.upload!;

    final region = live(fixture);
    expect(region.getAttribute('role'), 'status');
    expect(region.getAttribute('aria-live'), 'polite');
    expect(region.text!.trim(), isEmpty);

    await fixture.update(
        (_) => upload.onFilesSelected(<html.File>[_image('b.png'), _text('a.txt')]));
    await settle(fixture);
    expect(live(fixture).text!.trim(),
        '2 arquivos adicionados: b.png, a.txt. a.txt: Tipo de arquivo não permitido.');
    // The per-file errors describe the dropzone too.
    final ids = dropzone(fixture).getAttribute('aria-describedby')!.split(' ');
    expect(fixture.rootElement.querySelector('#${ids.first}')!.text,
        contains('a.txt'));

    await fixture.update((_) => upload.removeAt(1));
    await settle(fixture);
    expect(live(fixture).text!.trim(), 'Arquivo removido: a.txt');

    await fixture.update((_) => upload.clear());
    await settle(fixture);
    expect(live(fixture).text!.trim(), 'Todos os arquivos foram removidos');
  });

  test('announces in English with locale en', () async {
    final fixture = await testBed.create(beforeChangeDetection: (host) {
      host.locale = 'en';
    });
    await settle(fixture);
    final upload = fixture.assertOnlyInstance.upload!;

    await fixture
        .update((_) => upload.onFilesSelected(<html.File>[_image('b.png')]));
    await settle(fixture);
    expect(live(fixture).text!.trim(), 'File added: b.png');

    expect(
        fixture.rootElement
            .querySelectorAll('button[aria-label="Remove file: b.png"]'),
        isNotEmpty);

    await fixture.update((_) => upload.removeAt(0));
    await settle(fixture);
    expect(live(fixture).text!.trim(), 'File removed: b.png');
  });

  test('dropzone is a button only while it lists no file', () async {
    final fixture = await testBed.create();
    await settle(fixture);
    final upload = fixture.assertOnlyInstance.upload!;

    expect(dropzone(fixture).getAttribute('role'), 'button');
    expect(dropzone(fixture).getAttribute('tabindex'), '0');
    expect(dropzone(fixture).getAttribute('aria-label'), isNull);

    await fixture
        .update((_) => upload.onFilesSelected(<html.File>[_image('b.png')]));
    await settle(fixture);
    expect(dropzone(fixture).getAttribute('role'), 'group');
    expect(dropzone(fixture).getAttribute('aria-label'),
        'Arraste arquivos aqui');
    for (final icon
        in dropzone(fixture).querySelectorAll('button i').toList()) {
      expect(icon.getAttribute('aria-hidden'), 'true');
    }
  });
}
