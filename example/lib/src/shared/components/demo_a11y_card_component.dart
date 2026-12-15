import 'dart:async';

import 'package:limitless_ui_example/limitless_ui_example.dart';

/// Um atributo, papel, estado ou opção exibido no card de acessibilidade.
class DemoA11yItem {
  const DemoA11yItem(this.code, this.pt, this.en);

  /// O que aparece em `<code>`: `role="tablist"`, `aria-expanded`, `locale`.
  final String code;

  /// Explicação em português.
  final String pt;

  /// Explicação em inglês.
  final String en;
}

/// Uma linha da tabela de teclado do card de acessibilidade.
class DemoA11yKey {
  const DemoA11yKey(this.keys, this.pt, this.en);

  /// Teclas, separadas por ` / ` quando forem alternativas: `Home / End`.
  final String keys;

  /// Efeito em português.
  final String pt;

  /// Efeito em inglês.
  final String en;
}

/// Card "Acessibilidade" das páginas de componente.
///
/// Mostra o padrão WAI-ARIA seguido, os papéis e estados expostos, a tabela de
/// teclado, as opções de acessibilidade e um seletor de idioma (pt/en) para
/// ouvir os textos de leitor de tela nos dois idiomas. O exemplo vivo é
/// projetado no card; um elemento com o atributo `a11y-state` é projetado na
/// área de "estado atual", para quem não usa leitor de tela enxergar os
/// atributos mudando.
@Component(
  selector: 'demo-a11y-card',
  template: '''
<div class="card demo-a11y-card" [attr.data-demo-a11y]="'true'">
  <div class="card-header d-flex flex-wrap align-items-center gap-2">
    <h5 class="mb-0 me-auto">
      <i class="ph-wheelchair me-2" [attr.aria-hidden]="'true'"></i>{{ isPt ? 'Acessibilidade' : 'Accessibility' }}
    </h5>
    <div *ngIf="showLocaleSwitch" class="btn-group btn-group-sm" [attr.role]="'group'"
        [attr.aria-label]="isPt ? 'Idioma dos textos de leitor de tela' : 'Language of the screen reader texts'">
      <button type="button" class="btn" [class.btn-primary]="!isEnglishLocale"
          [class.btn-outline-primary]="isEnglishLocale"
          [attr.aria-pressed]="isEnglishLocale ? 'false' : 'true'" (click)="selectLocale('pt_BR')">pt_BR</button>
      <button type="button" class="btn" [class.btn-primary]="isEnglishLocale"
          [class.btn-outline-primary]="!isEnglishLocale"
          [attr.aria-pressed]="isEnglishLocale ? 'true' : 'false'" (click)="selectLocale('en')">en</button>
    </div>
  </div>
  <div class="card-body">
    <p *ngIf="hasPattern" class="mb-3">
      {{ isPt ? 'Padrão WAI-ARIA APG:' : 'WAI-ARIA APG pattern:' }}
      <a *ngIf="hasApgUrl" [attr.href]="apgUrl" target="_blank" rel="noopener">{{ patternName }}</a>
      <span *ngIf="!hasApgUrl">{{ patternName }}</span>
    </p>
    <p *ngIf="hasNote" class="text-muted">{{ note }}</p>

    <div class="row g-3">
      <div *ngIf="aria.isNotEmpty" class="col-lg-6">
        <h6>{{ isPt ? 'Papéis, atributos e estados' : 'Roles, attributes and states' }}</h6>
        <ul class="list-unstyled mb-0">
          <li *ngFor="let item of aria" class="mb-1"><code>{{ item.code }}</code> — {{ isPt ? item.pt : item.en }}</li>
        </ul>
      </div>
      <div *ngIf="keyboard.isNotEmpty" class="col-lg-6">
        <h6>{{ isPt ? 'Teclado' : 'Keyboard' }}</h6>
        <div class="table-responsive">
          <table class="table table-sm table-bordered mb-0">
            <thead>
              <tr>
                <th scope="col">{{ isPt ? 'Tecla' : 'Key' }}</th>
                <th scope="col">{{ isPt ? 'Efeito' : 'Effect' }}</th>
              </tr>
            </thead>
            <tbody>
              <tr *ngFor="let key of keyboard">
                <td class="text-nowrap"><kbd>{{ key.keys }}</kbd></td>
                <td>{{ isPt ? key.pt : key.en }}</td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
      <div *ngIf="options.isNotEmpty" class="col-12">
        <h6>{{ isPt ? 'Opções de acessibilidade' : 'Accessibility options' }}</h6>
        <ul class="list-unstyled mb-0">
          <li *ngFor="let item of options" class="mb-1"><code>{{ item.code }}</code> — {{ isPt ? item.pt : item.en }}</li>
        </ul>
      </div>
    </div>

    <h6 class="mt-3">{{ isPt ? 'Exemplo para testar com Tab e leitor de tela' : 'Example to try with Tab and a screen reader' }}</h6>
    <div class="border rounded p-3">
      <ng-content></ng-content>
    </div>
    <div class="mt-2 fs-sm text-muted demo-a11y-card__state">
      <ng-content select="[a11y-state]"></ng-content>
    </div>
  </div>
</div>
''',
  directives: [coreDirectives],
)
class DemoA11yCardComponent {
  DemoA11yCardComponent(this.i18n);

  final DemoI18nService i18n;

  bool get isPt => i18n.isPortuguese;

  /// Nome do padrão APG em português.
  @Input()
  String patternPt = '';

  /// Nome do padrão APG em inglês.
  @Input()
  String patternEn = '';

  /// Endereço do padrão na APG.
  @Input()
  String apgUrl = '';

  /// Observação em português, exibida abaixo do padrão.
  @Input()
  String notePt = '';

  /// Observação em inglês.
  @Input()
  String noteEn = '';

  @Input()
  List<DemoA11yItem> aria = const <DemoA11yItem>[];

  @Input()
  List<DemoA11yKey> keyboard = const <DemoA11yKey>[];

  @Input()
  List<DemoA11yItem> options = const <DemoA11yItem>[];

  /// Exibe o seletor pt/en, que emite [localeChange].
  @Input()
  bool showLocaleSwitch = true;

  /// Idioma atual da demonstração.
  @Input()
  String locale = 'pt_BR';

  final _localeChange = StreamController<String>.broadcast();

  /// Emitido quando o seletor pt/en troca o idioma.
  @Output()
  Stream<String> get localeChange => _localeChange.stream;

  bool get isEnglishLocale => locale.toLowerCase().startsWith('en');

  bool get hasPattern => patternPt.isNotEmpty || patternEn.isNotEmpty;

  bool get hasApgUrl => apgUrl.isNotEmpty;

  String get patternName => isPt ? patternPt : patternEn;

  bool get hasNote => note.isNotEmpty;

  String get note => isPt ? notePt : noteEn;

  void selectLocale(String value) {
    locale = value;
    _localeChange.add(value);
  }
}
