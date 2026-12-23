# Building a Professional Full-Stack Dart Application with AngularDart, `limitless_ui`, `essential_core`, and `shelf`

This guide shows how to design and build a serious full-stack Dart application using:

- `ngdart: 8.0.0-dev.4`
- `ngforms: 5.0.0-dev.3`
- `ngrouter: 4.0.0-dev.3`
- `ngtest: ^5.0.0-dev.3`
- `build_runner: ^2.4.12`
- `build_test: ^2.2.2`
- `build_web_compilers: ^4.0.11`
- `limitless_ui`
- `essential_core: ^1.2.0`
- `shelf` on the backend
- optionally `shelf_router`, `shelf_cors_headers`, `eloquent`, and `get_it`



This is not a toy setup. The goal is a structure that can support real CRUD modules, shared DTOs and filters, route guards and auth middleware, browser tests and backend integration tests, multi-isolate production deployment, and long-term maintainability.

Important terminology note: in Dart servers, "multithreaded" usually means **multi-isolate**. Dart isolates do not share memory the way native OS threads do. That is the correct mental model for scalable Dart backend processes.

## Naming datatable exports in `1.0.0-dev.56`

### The defect

The built-in XLSX and PDF exports of `li-datatable` looked for `.card-title, .datatable-title` inside the table's own `#card` element (the internal `dataTables_wrapper`), which never holds a title. Every export came out as `Relatório.xlsx`/`Relatório.pdf`, with "Relatório" in the PDF header and as the worksheet name, in English as well, and the page had no way to choose another name.

### `exportFileName`

The DOM lookup is gone. The name comes from a new input:

```html
<li-datatable
  [settings]="settings"
  [data]="data"
  exportFileName="Active processes"
  locale="en">
</li-datatable>
```

- `exportFileName` (default `''`) names the `.xlsx`/`.pdf` file, the title in the PDF header and the worksheet.
- `resolvedExportFileName` returns the trimmed value, or the `locale` default when it is empty: "Relatório" in Portuguese, "Report" in English.
- The file name loses the characters that file systems reject (`\ / : * ? " < > |` and control characters), replaced by a space. The worksheet name follows the XLSX rules: no `[ ] : * ? / \`, no apostrophe at either end, at most 31 characters. The PDF header keeps the name as given. A name with nothing left after that falls back to the `locale` default.
- The "Issued on ... | Page n" line of the PDF header follows `locale` too: `MM/dd/yyyy 'at' HH:mm` in English, `dd/MM/yyyy 'às' HH:mm` ("Emitido em ... | Página n") in Portuguese, which is unchanged.

`onExportXlsx`/`onExportPdf` are not affected: a custom export still builds its own file.

### Tests

`test/datatable/li_datatable_component_test.dart` plants a `.card-title`/`.datatable-title` inside the table, exports through the component and checks the downloaded names: `Relatório` by default in `pt_BR`, `Report` in `en`, and a given `exportFileName` winning, with the forbidden characters removed. `test/datatable/datatable_exporter_test.dart` covers the file and worksheet name rules and the localized issue line. The overview tab of the datatable page of the example has an `exportFileName` field next to the XLSX and PDF buttons.

## Scrolling of `li-pdf-viewer` on phones in `1.0.0-dev.55`

Found in an application that opens PDFs in a `li-modal` full screen on phones, and reproduced in headless Chrome with the real theme stylesheet.

### Phones: the document area had no height

The viewer is a flex column: toolbar, then `.li-pdf-viewer__content-shell` (a flex row with the document stack and the optional side panel). `#viewerContainer`, the element that scrolls, has `height: 100%` of the stack, and the stack gets its height by being stretched as a flex item of the shell.

Below 768 px the stylesheet switched the shell to `display: block` (the side panel is hidden there anyway). The stack stopped being a flex item, its height became `auto`, the `100%` of `#viewerContainer` resolved to the height of its content, the whole PDF, and the host `overflow: hidden` cut everything below the fold. Nothing scrolled. The shell now stays a flex row at every width; only the side panel is hidden on phones.

### The scrollbar vanished over the dark area

The document area is dark in every theme (`--pdf-viewer-bg`), but it did not define its scrollbar, so the page stylesheet did. An application stylesheet with `::-webkit-scrollbar { width: 6px }` and a 15% black thumb, or `* { scrollbar-width: thin; scrollbar-color: <dark> transparent }`, left no visible bar at all.

`#viewerContainer` now sets `scrollbar-width` and `scrollbar-color` (Firefox, and Chrome 121+, where a non-`auto` value also switches the page `::-webkit-scrollbar` rules off for that element) plus `::-webkit-scrollbar` pseudo-elements for Safari and older Chromium. The id selector with the encapsulation attribute outweighs global rules. The values come from CSS variables declared on the host, so an application restyles the bar without `::ng-deep`:

```css
li-pdf-viewer {
  --pdf-scrollbar-width: auto;
  --pdf-scrollbar-size: 12px;
  --pdf-scrollbar-thumb: rgba(255, 255, 255, 0.55);
  --pdf-scrollbar-thumb-hover: rgba(255, 255, 255, 0.75);
  --pdf-scrollbar-track: var(--pdf-viewer-bg);
}
```

`--pdf-viewer-bg` now has fallbacks for `--body-bg` and `--dark`: without them, on a page without the Limitless variables, the track resolved to an invalid value and the whole `scrollbar-color` declaration fell back to the inherited one.

### Rotation stored in the PDF

PDF.js `getViewport({rotation})` replaces the page `/Rotate` instead of adding to it. The viewer passed its own rotation (0 by default), so a page stored sideways, common in scanned attachments, showed sideways. The page view now reads `PDFPageProxy.rotate` and hands `(viewer rotation + page rotation) % 360` to PDF.js, as the PDF.js viewer does; `getPageInfo` reports the page rotation and the width and height that go with it. While a rotation is being redrawn, the bitmap of the old orientation is hidden: scaled to the new box it spilled over the neighbour pages.

### Pages not loaded yet

Only the first page got a size when the document loaded; the others kept the 816x1056 px of the stylesheet until their own `PDFPageProxy` loaded, at any zoom. The scroll height was wrong, "Go to page" landed on wrong offsets, and on a phone at "Fit width" the 816 px placeholders forced a horizontal scroll. Every page now starts with the size of the first one at the current zoom, corrected when it loads (PDF.js does the same). On phones the side gap comes from the padding of `.pdfViewer` instead of fixed page margins, so a zoomed-out page stays centred.

### Tests

`test/pdf_viewer/li_pdf_viewer_layout_test.dart` checks the height and scroll of the document area, and at phone width copies the rendered viewer, with every stylesheet of the page, into a 390 px iframe (media queries follow the window width) and checks the same there; it also checks the scrollbar under a hostile page stylesheet, `/Rotate`, the placeholder size and "page-width". `ui_test/e2e/pdf_viewer_mobile_scroll_test.dart` opens the example at 390x844 with PDF.js and the hostile stylesheet on, and scrolls to the last page.

## Background of the fixed datatable columns in `1.0.0-dev.54`

### The defect

After a theme switch, the fixed columns of `li-datatable` (and the sticky header of the virtual scroll) kept the colour of the previous theme — a light pink column in the dark theme, for example — until something redrew the table: a filter, a page change, a resize.

### The cause

A sticky cell has to be opaque, or the cells that scroll under it show through, and it has to have the colour of the surface the table sits on. Since `1.0.0-dev.40` the datatable got that colour by script: on every layout of the fixed columns it walked up from the scroll container to the first ancestor that painted a background, read it with `getComputedStyle` and wrote it on its element as `--li-datatable-sticky-bg`. `getComputedStyle` returns a literal colour (`rgb(253, 242, 246)`), not a reference to the theme. A theme switch only changes the `data-color-theme` attribute of `<html>`; it does not lay out the fixed columns again, so the literal from the old theme stayed. Watching the attribute would have patched the symptom while keeping a script that reads styles on every layout.

### The fix: the surface is declared, the colour stays a reference

The Limitless theme already models surfaces with variables. Each one declares its colour on its own element and each theme redefines it there:

```css
.card { --card-bg: var(--white); }
.modal { --modal-bg: var(--white); }
.offcanvas { --offcanvas-bg: var(--white); }
[data-color-theme=dark] .card:not([data-color-theme]) { --card-bg: #2c2d33; }
```

and the theme's own fixed columns of DataTables (`.dtfc-fixed-left`/`.dtfc-fixed-right`) are painted by a component variable, `--dtfc-bg`, redefined per theme the same way. So the datatable only has to say which surface it is on, in its stylesheet:

```scss
:host { --li-datatable-surface-bg: var(--body-bg, #fff); }
:host-context(.offcanvas) { --li-datatable-surface-bg: var(--offcanvas-bg, var(--body-bg, #fff)); }
:host-context(.modal) { --li-datatable-surface-bg: var(--modal-bg, var(--body-bg, #fff)); }
:host-context(.card) { --li-datatable-surface-bg: var(--card-bg, var(--body-bg, #fff)); }

td.datatable-fixed-col {
    background-color: var(--li-datatable-sticky-bg, var(--li-datatable-surface-bg));
    background-image: linear-gradient(var(--table-bg, transparent), var(--table-bg, transparent));
}
```

The value is a chain of references resolved by the browser, so it follows the theme the moment the attribute changes, with no script and nothing to keep in sync. It also works for a card with its own `data-color-theme`, since the theme redefines `--card-bg` on that card.

Why each surface is named, rather than a fallback chain such as `var(--card-bg, var(--modal-bg, ...))`: custom themes (blue, pink, orange...) declare `--card-bg` on the root as well, so inside a modal the chain would find the root `--card-bg` and paint the card's colour over the modal's. With `:host-context`, the surface the table is in decides. `.card` comes last, so in a card inside a modal the card wins, and it is the card that is behind the table there; `li-modal` and `li-offcanvas` are appended to the `body`, so the reverse nesting does not happen.

The cell's `--table-bg` is painted over the surface as a gradient layer, so `.table-light`/`.table-dark` keep their colour in the fixed columns, and striped, hover and active rows still paint on top through the theme's inset `box-shadow`.

### Forcing a colour

`--li-datatable-sticky-bg` is still honoured, and as a custom property it is inherited, so it can be set on any ancestor — for a table on a surface the theme does not model with a variable, such as a `.bg-light` block:

```css
.my-panel.bg-light {
    --li-datatable-sticky-bg: var(--light);
}
```

### Tests

`test/datatable/li_datatable_component_test.dart` checks the page, card, modal (with a root `--card-bg`, as in the custom themes), card inside a modal, offcanvas, the override and the `--table-bg` layer, and that changing `--card-bg` repaints the column with no change detection. `ui_test/e2e/datatable_sticky_background_test.dart` opens the frozen columns demo in the example, scrolls it, and switches through every theme of the example by setting only `data-color-theme`, checking the fixed column against the card and then against the `li-modal`; it saves a screenshot per theme and surface.

## Accessible name and autofill of `li-select` and `li-multi-select` in `1.0.0-dev.53`

Both components render a `role="combobox"` element (a `<button>`, or a `div` when the page projects its own trigger)
that controls a `role="listbox"` in a panel portaled to the body. Up to dev.52 neither had a way to receive a name:
the host `id` stayed on the host, which is not a labelable element, so `<label for>` named nothing, and there was no
`aria-label`/`aria-labelledby` input. A screen reader announced only the value ("Rio de Janeiro, combobox"), and
axe-core reported `aria-input-field-name` (serious) — role `combobox` does not take its name from its content, so the
visible value is not a name.

### Inputs

| input | goes to | notes |
|---|---|---|
| `inputId` | `id` of the combobox element | generated (`li-select-<n>-combobox`) when empty |
| `ariaLabelledBy` | `aria-labelledby` of the combobox and of the listbox | wins over `ariaLabel` and over the `<label for>` |
| `ariaLabel` | `aria-label` of the combobox and of the listbox | only while `ariaLabelledBy` is empty |
| `autocomplete` | `autocomplete` of a hidden native `<select>` | see below; empty or `off` renders nothing |

The names follow the library: `ariaLabelledBy` as in `li-modal`, `li-offcanvas`, `li-progress-bar` and
`li-quill-text-editor`; `inputId` as in `li-date-picker` and `li-time-picker`; `ariaLabel` as everywhere.

### Why `inputId` and not the host `id`

Angular renders a static `id="x"` on the host element and also passes it to the input, so copying it to the
combobox would leave two elements with the same id. `inputId` puts the id only on the focusable element.

### `<label for>`: native association plus `aria-labelledby`

The trigger `<button>` is a labelable element, so `<label for="<inputId>">` already names it in the browser (and a
click on the label activates it, opening the panel, as a click on the field does). That is not enough on its own:
the custom trigger is a `div`, which a label cannot name, and the listbox in the panel — the APG select-only combobox
labels it with the same label — would stay unnamed. So the component looks for `label[for="<inputId>"]` in the same
tree (after the first render, when `inputId` changes, and when the field gets the focus, which covers a label rendered
later by an `*ngIf`) and points both the combobox and the listbox at it through `aria-labelledby`. A label without an
id gets `<inputId>-label`. An explicit `ariaLabel` still wins, as `aria-label` wins over a native label in the
accessible name computation.

Order of preference for a page: a visible `<label for>` + `inputId`; `ariaLabelledBy` when the visible text is not a
`<label>` (a heading, a table header); `ariaLabel` only when there is no visible text.

### What `autocomplete` can do in a custom combobox

The browser autofills form controls only. A `<button role="combobox">` has no `autocomplete` attribute, and the search
field of the panel is not an option: it is hidden while the panel is closed (browsers do not fill hidden text fields),
it filters instead of choosing, and filling it would leave the value unselected.

So `autocomplete` renders a native `<select>` next to the trigger with the token, an empty first option and one option
per item (value = the item value when it is a string, number or bool, otherwise its label; text = the label). It is
clipped to 1px (not `display: none`, so it stays a form field), `tabindex="-1"` and `aria-hidden="true"`, disabled
while the component is disabled or read-only, and it is not submitted (no `name`). When the browser fills it, the
component reads the position of the chosen option and:

- `li-select` selects that option through `select()`, so `ngModel`, `currentValueChange`, `modelChange` and
  `userValueChange` fire as for a click; a disabled option is refused and the hidden field goes back to the current
  value;
- `li-multi-select` adds the option to the selection (the current selection is kept) and empties the hidden field for
  the next fill.

Chromium browsers (Chrome, Edge) fill hidden native selects, the same mechanism custom selects such as Select2 rely
on, matching the saved value against the option value or text — so a state list with `RJ` as value and
`Rio de Janeiro` as label matches either form. Browsers that only fill visible fields leave the hidden select alone,
and the field is chosen by hand as before. The hidden select is kept in sync with the selection of `li-select`.

The example app shows a small address form (street, postal code, state with `address-level1`, city with
`address-level2`, country with `country`) in the Accessibility tab of the select page, and the three naming forms plus
`address-level2` in the multi-select page, each with the live `id`, `aria-labelledby` and `aria-label`.

## Accessibility fixes in `1.0.0-dev.52`

An audit of every component and directive for screen reader and keyboard users, aimed at WCAG 2.2 AA, e-MAG 3.1
and the WAI-ARIA Authoring Practices (APG) pattern of each widget. It started from the components used by a public
portal built on the library and was then extended to the whole catalogue. No input changed meaning; the new inputs
and parameters are optional and their defaults keep the current look, except where a section below says otherwise
(see "Visible and behaviour changes").

The example app documents all of it: the "Accessibility" page (standards, common patterns, language, a summary table
by component) and an "Accessibility" tab or card on each component page, with the role, states, keyboard table,
options, a live example to try with Tab and a screen reader, the ARIA state shown in real time and a pt/en switch.

### `li-input` and `li-password-input`: messages linked to the field

The error message, the valid message and `helperText` were plain `div`s under the field, with no id, and the native
field had neither `aria-invalid` nor `aria-describedby`. A screen reader focusing the field read the label and
nothing else, so the error was only visible (WCAG 1.3.1, 3.3.1).

Each message now has an id derived from the field id, and the native field — input or textarea, top or floating
label, inside an input group, with or without a mask — points at the ones on screen:

| Element         | Id                        | In `aria-describedby`                  |
|-----------------|---------------------------|----------------------------------------|
| error message   | `<id>-invalid-feedback`   | while it is shown                      |
| valid message   | `<id>-valid-feedback`     | while it is shown                      |
| `helperText`    | `<id>-helper`             | when it is not empty                   |
| `describedBy`   | ids given by the page     | always, after the three above          |

`<id>` is the `id` input or, without it, the generated `li-input-N`/`li-password-input-N`, so the ids are unique per
instance. With nothing to describe, the attribute is left out instead of pointing at missing elements.
`aria-invalid="true"` follows the same state that draws `is-invalid`, and is removed when the field becomes valid.
The other fields got the same treatment; see "Fields: messages linked to the control" below.

```html
<li-input id="cpf" label="CPF" liType="cpf" helperText="Numbers only" describedBy="cpf-where-to-find"></li-input>
<p id="cpf-where-to-find">It is printed on your ID card.</p>
```

### `SweetAlertPopover.showPopover`: the refusal is spoken

The popover is how a page says why a button "did nothing" — nothing selected, a required field empty. It had no role,
no live region and no link to the button, so a screen reader user pressed the button and heard silence (WCAG 4.1.3).

The popover is now `role="alert"` with `aria-live="assertive"` and `aria-atomic="true"`, and the target gets the
popover id in its `aria-describedby` while it is open; ids already there are kept. The id is removed on every way of
closing: click on the popover, click outside, Escape, `timeout`, or a new popover.

`alert` is the default because the usual call is a refusal: the reason has to be spoken right away, and with the
default timeout of 3 s a polite announcement can be queued behind other speech and lost when the popover goes away.
A region inserted with its text already inside is also only reliably announced with `alert`. For a neutral note that
can wait, pass `role: 'status'` (polite):

```dart
SweetAlertPopover.showPopover(button, 'Select at least one row.', timeout: null);
SweetAlertPopover.showPopover(button, 'Saved as draft.', role: 'status');
```

Only one popover exists at a time (they share an id). A new one used to remove the previous element and leave its
timer and listeners running — the timer later removed the body classes of the popover on screen. A new popover now
closes the previous one properly, which is also what takes the `aria-describedby` away from the previous target.
`timeout: null` and the positioning are unchanged.

### `LiSimpleLoading`: the curtain is announced

The curtain was a mute `div`: a screen reader user had no way to know the page was busy, nor why clicks did nothing
(WCAG 4.1.3). Every presentation (`show`, `showOnBody`, `showSimple`, `showHorizontal`, `showHorizontal2`) is now a
`role="status"`, `aria-live="polite"`, `aria-busy="true"` region holding a `visually-hidden` (Bootstrap 5) label, and
the spinner and bars are `aria-hidden`. `LiNarratedFullScreenLoading` already worked this way.

The label is written `LiSimpleLoading.labelDelay` (100 ms) after the curtain is mounted. Screen readers announce
changes inside a live region that already exists; a region inserted with its text in place is often not read. As a
side effect a load shorter than the delay is not announced, which spares the user a word for every quick request.

```dart
final loading = LiSimpleLoading(label: 'Sending the file'); // or LiSimpleLoading() → "Carregando"/"Loading"
loading.show();
try { await upload(); } finally { loading.hide(); }

// in main(): the language of every curtain without a label of its own
LiLocale.defaultLocale = 'en_US';         // → "Loading"
// or a fixed text, which wins over the language
LiSimpleLoading.defaultLabel = 'Please wait';
```

`show`/`hide` keep their semantics: one instance per load, and `hide` removes only the current root (it also cancels
a label still pending). The English `aria-label="loading"` and `"active progress 0 secondary progress 0"` of the
`showHorizontal2` bar were removed; the status label speaks for it.

Note: `aria-busy="true"` follows the reference set by `LiNarratedFullScreenLoading`. NVDA ignores `aria-busy`; JAWS
may hold back announcements of a busy region, so with JAWS the label may not be read.

### `SweetAlert`: the close button follows the language

The close button (`showCloseButton`) had `aria-label="Close"` hard-coded. It now resolves its name in this order:

1. `closeButtonAriaLabel` of the call (`SweetAlert.show`, `confirm`, `prompt`, `SweetAlertService`, or
   `liSweetAlertCloseButtonAriaLabel` in the directive);
2. `SweetAlert.defaultCloseButtonAriaLabel`, a nullable static field (`null` by default) for an application that wants
   one fixed text everywhere;
3. the text of `LiLocale.defaultLocale`: `Close` in English, `Fechar` in Portuguese.

`SweetAlert.resolveCloseButtonAriaLabel(String?)` exposes the same resolution. `LiSimpleLoading.defaultLabel` works the
same way. The visible button texts (`OK`, `Cancel`, `Confirm`) were not touched. The rest of the `SweetAlert` fixes are
under "Overlays" below.

### `li-modal`: Tab stays in the dialog

`li-modal` already had `role="dialog"`, `aria-modal`, the focus moved in on open and back on close, and Escape. But
`aria-modal` only tells screen readers to ignore the page; the browser still tabs into it. The modal moves itself to
the end of the body, so Tab from its last element left the page and Shift+Tab from the first one landed on fields
covered by the backdrop (WCAG 2.4.3).

While the modal is the topmost one open, a keydown listener now wraps the focus: Tab on the last tabbable element goes
to the first, Shift+Tab on the first (or on the dialog itself, which has the focus right after opening) goes to the
last. Tabbable means not disabled, not `tabindex="-1"`, rendered and not inside `inert`. Between inner elements the
browser moves the focus as usual. Focus lost to the body comes back in; focus outside the dialog but somewhere real —
a dropdown panel portaled to the body, a SweetAlert on top — is left alone. `[trapFocus]="false"` turns it off.

### `liDropdown` and `li-dropdown-menu`: focus back to the toggle

Both had `aria-expanded` on the toggle and gave the focus back on Escape. Closing by activating an item did not: the
item was hidden with the focus on it, and the next Tab started from nowhere. Now:

- `liDropdown`: a click on an item that holds the focus gives it to the toggle. With Enter or Space the menu still
  closes at keydown, but the focus only moves after the key is released: the click of the item comes after the
  keydown (on keypress for Enter, on keyup for Space) and goes to the focused element, so moving the focus at keydown
  would click the toggle and reopen the menu. It only moves if the focus is still on the hidden item or lost to the
  body, so an item that took the user elsewhere (a route that focuses its heading) is respected. `close()` called by
  the page does the same.
- `li-dropdown-menu`: choosing an option that holds the focus gives it to the trigger.
- Outside clicks keep the focus where it goes.

The audit then went further; see "Dropdowns" below. In particular Tab no longer closes an open `liDropdown`: it walks
through the items, and the menu closes when the focus leaves it.

`aria-haspopup` was not added on purpose: the menu has no `role="menu"` and its items no `role="menuitem"` — it is the
disclosure pattern WAI recommends for navigation menus — and `aria-haspopup="menu"` would announce a menu the markup
does not deliver.

### Language of the screen reader texts

Every text the library writes for assistive technologies — the name of an icon-only button, "Close", "Loading",
"Page 2 of 10", "Select all rows", the announcements of live regions — exists in English and Brazilian Portuguese.

- **Components** pick the language from their `locale` input, which already existed in about twenty components and
  was added where a component started writing such texts (`li-modal`, `li-offcanvas`, `li-pagination`,
  `li-breadcrumb`, `li-page-header`, `li-alert`, `li-toast`, `li-slider`, `li-rating`, `li-carousel`, `li-wizard`,
  `li-button`, `li-progress-bar`, `li-dropdown-menu`, `li-highlight`, `li-pdf-viewer`, `li-quill-text-editor`...).
  The default stays `pt_BR`; a value starting with `en` (case-insensitive) selects English.
- **Inputs that held an English default** (`closeButtonAriaLabel = 'Close'` in `li-alert`, `li-toast` and the
  notification toast, `ariaLabel = 'Breadcrumb'`, the pagination labels, `li-slider`'s `'Slider'`, `li-rating`'s
  `'Rating'`...) now default to `''`, resolved by `locale`: `en` keeps the old English text, `pt_BR` gets Portuguese.
  The type is still `String` and a text set by the application still wins.
- **APIs without a component** (`SweetAlert`, `SweetAlertPopover`, `LiSimpleLoading`, `LiSimpleDialog`,
  `LiSimplePopover`, the toast services) read the new `LiLocale.defaultLocale` (`pt_BR` by default), exported from
  `limitless_ui.dart`. The order is: the parameter of the call, then the specific static field where there is one
  (`SweetAlert.defaultCloseButtonAriaLabel`, `LiSimpleLoading.defaultLabel`, both nullable and `null` by default),
  then the text of `LiLocale.defaultLocale`.
- The shared table is `LiA11yTexts` (`LiA11yTexts.of(locale)`), with `close`, `loading`, `pageOf(page, total)`,
  `selectAllRows`, `selectRow(n)`, `resultsCount(n)`, `removeItem(label)`, `slideOf(n, total)` and others.
  Components with texts of their own keep a local table (`li-file-upload`, `li-pdf-viewer`, `li-quill-text-editor`).

```dart
void main() {
  LiLocale.defaultLocale = 'en_US'; // SweetAlert, loading, dialogs, toasts by service
  runApp(ng.AppComponentNgFactory);
}
```

```html
<li-pagination locale="en" [collectionSize]="100" [(page)]="page"></li-pagination>
```

Visible default texts that had no language mechanism (the `OK`/`Cancel` buttons of `SweetAlert`, the datatable
placeholders, the `li-pdf-viewer` toolbar, which stays English by default) were not changed: changing them would
change the look of existing pages.

### Fields: messages linked to the control

`li-select`, `li-multi-select`, `li-checkbox`, `li-checkbox-group`, `li-radio`, `li-radio-group`, `li-toggle`,
`li-currency-input`, `li-datatable-select`, `li-typeahead`, `li-token-field`, `li-date-picker`,
`li-date-range-picker`, `li-time-picker` and `li-file-upload` had the defect fixed above in `li-input`: the error and
helper messages had no id and reached `aria-describedby` only if the page passed `describedBy`. They now get stable
ids, unique per instance, and are linked while visible, before the ids of `describedBy`; `aria-invalid` follows the
error. Groups accept `ariaLabel`; `li-radio-group` is a `radiogroup` and `li-toggle` a `switch` over the native
checkbox.

- `li-select`: Delete/Backspace with the combobox closed clears the selection when `showClearButton` is on (the clear
  `×` is nested in the combobox and cannot take the focus); the search field of the panel exposes `aria-controls`,
  `aria-autocomplete="list"` and `aria-activedescendant`.
- `li-multi-select` had no keyboard on the options at all (WCAG 2.1.1). ArrowDown/ArrowUp/F4/Enter/Space open; open,
  the arrows move the highlight (`aria-activedescendant`, drawn with `.dropdown-item-hover`), Home/End go to the ends,
  Space/Enter toggle without closing, Escape/Tab close, Delete/Backspace clear. The inner checkbox of each option is
  `aria-hidden`, so the option is read once.
- `li-typeahead`: `aria-autocomplete="list"`, new `ariaLabel` and `describedBy`, and a `role="status"` region
  announcing the number of suggestions, "No results" and loading.
- `li-token-field`: the remove button of each token is named "Remove <token>"/"Remover <token>"; new `ariaLabel`,
  `describedBy` and `actionMenuAriaLabel`.
- `li-slider`: the handles expose `aria-disabled`, `aria-orientation` and a numeric `aria-valuenow`; in a range each
  handle reports the bounds it can reach (APG multi-thumb: the first handle's `aria-valuemax` is the second one's
  value, and vice versa). `ariaLabel` (empty = "Slider"/"Controle deslizante") and the minimum/maximum names follow
  `locale`. The hit area of the handle grows to 24×24 px (WCAG 2.5.8) without changing the drawing.
- `li-rating`: the focus outline was removed with no replacement; keyboard focus now draws the theme ring.
  `aria-valuetext` reads "3 of 5 stars"/"3 de 5 estrelas"; `ariaLabel` (empty = "Rating"/"Avaliação") follows
  `locale`; the star buttons inside the `role="slider"` are `aria-hidden`.

### Date, time and colour pickers

- `li-date-picker` and `li-date-range-picker` follow the APG "Date Picker Dialog": the field is a combobox with
  `aria-haspopup="dialog"`, `aria-expanded` and `aria-controls`; the panel is a named dialog that keeps Tab inside;
  the calendar is a `role="grid"` with roving tabindex and days named in full ("Wednesday, April 15, 2026"), with
  `aria-selected` and `aria-current="date"`. Arrows move by day and week, Home/End to the start/end of the week,
  PageUp/PageDown by month (with Shift, by year), Enter/Space select, Escape closes without reaching a `li-modal`
  behind and gives the focus back to the field. The month heading is announced politely. The range picker moves
  across its two months, reads the draft period and puts its presets in a `role="group"` with `aria-pressed`. New
  `inputId` (for an external `<label for>`) and `ariaLabel`.
- `li-time-picker`: hours and minutes are `role="spinbutton"` with `aria-valuenow/min/max/valuetext`; arrows ±1,
  PageUp/PageDown ±3 h / ±5 min, Home/End to the limits. AM/PM is a group with `aria-pressed`, the clock face is
  `aria-hidden`, and the panel is a dialog with focus trap and focus return. New `inputId` and `ariaLabel`.
- `li-color-picker`: the swatches were `<span (click)>` and the colour area, hue and opacity worked only with a
  pointer. Swatches are now `role="button"` with `tabindex="0"`, a name and `aria-pressed`; hue (0–359°), opacity
  (0–100%) and the saturation/brightness area (←/→ saturation, ↑/↓ brightness) are keyboard `role="slider"`s
  (arrows ±1, PageUp/PageDown ±10, Home/End). The trigger announces the dialog, the text field ("Colour code") and
  Clear are named, the focus moves to the current colour on open and back to the trigger on Escape. The active swatch
  now updates on click, which it did not before.

### `li-file-upload`

A polite `role="status"` region announces every change to the file list: added, rejected (with the reason), removed
and replaced. `aria-describedby` joins the per-file errors, the general error, the helper text and `describedBy`. The
drop area is a button only while empty; with files listed it becomes a named group, so buttons are not nested. It
exposes `aria-disabled`, icon-only buttons are named after the file, and icons are `aria-hidden`.

### `li-datatable`

The selection checkboxes had `tabindex="-1"` and no name, and every header had `tabindex="0"` but could not be sorted
from the keyboard. Now:

- the "select all" and row checkboxes are in the Tab order, named "Select all rows"/"Select row n" (by `locale`), and
  "select all" shows the native mixed state on a partial selection;
- only sortable headers take Tab, sort with Enter/Space like a click (ignoring the help buttons inside the header) and
  carry `aria-sort="ascending|descending|none"`;
- a hidden `role="status"` region (`data-label="li_dt_live"`) announces "Loading", "No records found" and, with a
  custom footer, the count;
- the search field, the field selector and the page size selector are named; empty `searchLabel`,
  `searchButtonTitle`, `exportMenuButtonTitle`, `toggleViewModeButtonTitle`, `toggleColumnsButtonTitle`,
  `expandRowDetailsLabel` and `collapseRowDetailsLabel` use the `locale` text (Portuguese is unchanged);
- `locale` is forwarded to the inner `li-pagination`.

### Tabs, accordion, collapse and tree

- `li-tabs` (`li-tabsx`/`li-tabx`) did not implement the tabs pattern. It now has `tablist`/`tab`/`tabpanel`,
  `aria-selected`, `aria-controls`/`aria-labelledby` with generated ids, `aria-orientation`, roving tabindex, and
  arrows (by orientation), Home/End skipping disabled tabs. New `manualActivation` (default `false`): with it, the
  arrows only move the focus and Enter/Space activate.
- `liNav`: during keyboard navigation every tab had `tabindex="-1"`, the focused one included; the focused link now
  has `0`. Enter and Space activate a link in manual mode (Space does not click an `<a>`), and the `tabpanel` gets
  `tabindex="0"`.
- `li-accordion`: the panel is a `role="region"` labelled by its button (it pointed at the heading); new `ariaLevel`
  (a header host that is not an `<h*>` defaults to level 2); a `[liAccordionToggle]` that is not a `<button>` gets
  `role="button"`, `tabindex` and Enter/Space; disabled items expose `aria-disabled`. `liCollapseToggle` gets the
  same `role`/`tabindex`/keys on non-button hosts (`a[href]` keeps its native focus).
- `li-treeview`: each `treeitem` gets an id, `aria-labelledby`, `aria-level`, `aria-expanded` (only with children),
  `aria-selected`, `aria-disabled` and roving tabindex; keys follow the APG (↑ ↓ → ←, Home/End, Enter/Space, `*`).
  New `ariaLabel`; "Select all"/"Expand all" are `<button>`s with `aria-pressed`. `li-treeview-select` got
  `aria-level`/`aria-selected`, named expander and checkbox ("Expand X", "Select X"), hidden icons and leaf expanders,
  Delete/Backspace to clear, Escape returning the focus; its full tree keyboard is not done yet (see below).

### Navigation landmarks and wayfinding

- `li-pagination`: new `locale`; `ariaLabel`, `firstAriaLabel`, `previousAriaLabel`, `nextAriaLabel` and
  `lastAriaLabel` default to `''` resolved by `locale`; each number is named "Page N"/"Página N"; the ellipsis is
  `aria-hidden`.
- `li-breadcrumb` and `li-page-header`: new `locale`; `ariaLabel`/`breadcrumbAriaLabel` ("Breadcrumb"/"Trilha de
  navegação") and `homeAriaLabel` resolved by `locale`. The theme's separator was drawn by
  `.breadcrumb-item + .breadcrumb-item::before` inside the link, so the link was read as "/ Clients"; it now uses CSS
  alternative text (`content: var(--breadcrumb-divider, "/") / ""`). `role="list"` was not added: the item is the
  link itself and `listitem` would override it.
- `li-wizard`: new `locale`; step changes announced in a `role="status"` ("Step 2 of 4: Address"); each step carries
  "completed"/"with error" in hidden text; steps that cannot be opened have `aria-disabled` and `tabindex="-1"`; the
  step list is named.
- `liScrollspyItem`: `aria-current="true"` on the active item.

### `li-carousel`: pause and reduced motion

The host had `tabindex="0"` with `outline: none`, no role and no name, and auto-play could not be paused except by
hovering (WCAG 2.2.2). The host is now a `region` with `aria-roledescription` ("carousel"/"carrossel") and a name,
each slide a `group` named "Slide N of M". With `autoPlay`, a visible Pause/Play button (`showRotationControl`,
default `true`) with `aria-pressed` sits in the bottom-left corner; the rotation pauses when the focus enters the
carousel; `aria-live` is `off` while rotating and `polite` when stopped; Home/End go to the first/last slide. With
`prefers-reduced-motion: reduce` (`respectReducedMotion`, default `true`) the carousel starts paused and without
transitions. `previousLabel`/`nextLabel` follow `locale`, and the focus ring uses `:focus-visible`.

### Small components

- `li-fab`: the trigger is named "Open options" by `locale` when there is no `label`, has `aria-controls`, toggles from
  the keyboard in hover mode too, and Escape closes and returns the focus; icons are `aria-hidden`.
- `li-button`: new `ariaLabel` and `locale`; while `loading`, `aria-busy` and a hidden ", Loading"; `iconOnly` hid the
  text with `d-none`, which removed the name, and now uses `visually-hidden`.
- `li-progress-bar`: new `locale`, `ariaLabel` ("Progress"/"Progresso"), `ariaLabelledBy` and `aria-valuetext`.
- `li-timeline`: `list`/`listitem`; the image `alt` is only `iconImageAlt` (it fell back to the title or to
  "Timeline item icon"); `<i>` icons are `aria-hidden`.
- `li-highlight`: the code block scrolls sideways but could not be reached by keyboard; it is now a focusable
  `role="region"` named "<language> code" (new `locale` and `ariaLabel`) with a focus ring. The comment colour went
  from `#5c6370` (2.3:1 on `#282c34`) to `#9198a4` (4.8:1) and the tag colour from `#e06c75` (4.4:1) to `#e5737c`.

### Tags

`li-tag-filter` had `role="button"` spans to remove a tag and to clear, nested inside its combobox button where they
could not take the focus. They are now `aria-hidden`; Backspace removes the last tag and Delete clears, explained by a
hidden hint in the combobox's `aria-describedby`. The list follows the listbox pattern (options out of the Tab
order, arrows/Home/End through `aria-activedescendant`, Enter toggles), the search and reload are named, and a
`role="status"` announces "no tags" and the result count. `li-tag-manager` rows are `role="checkbox"` toggled with
Space/Enter, icon-only buttons are named ("Edit X", "Delete X", "Back", "Reload tags"), and the focus moves into the
editor and back to the button that opened it. `li-tag-editor` binds its labels and names each swatch ("Colour #hex")
with `aria-pressed`, inside a group labelled "Colour".

### Dropdowns

`liDropdown`, `li-dropdown-menu` and `liDropdownMenuPosition` are disclosures (a button that shows a list of buttons),
so none uses `role="menu"`. The toggle now references the menu through `aria-controls` (an id is generated when the
menu has none). Menus portaled to the end of `<body>` were unreachable with Tab, and their Escape also closed an
enclosing modal. Now Tab from the open toggle enters the menu, Tab on the last item continues after the toggle and
closes it, Shift+Tab on the first item goes back to the toggle; the menu closes when the focus leaves it; and Escape
is handled on the window in the capture phase, so it closes one layer only. `li-dropdown-menu` adds `locale`, a
default name for icon-only triggers ("More options"), `aria-current` on the chosen option, arrows/Home/End, focus on
the first item when opened from the keyboard (a mouse click does not move the focus), and its mobile dialog is
labelled by its title. Disabled `liDropdownItem`s that are not buttons expose `aria-disabled`.

### Overlays

- `li-modal`: the header close button showed only an `×` and had no name; new `closeButtonAriaLabel` and `locale`
  (`Fechar`/`Close`). Escape already handled (`defaultPrevented`) or pressed inside another dialog — an offcanvas
  opened from the modal — no longer closes the modal (it used to close the modal and leave the offcanvas open).
- `li-offcanvas`: `aria-labelledby` points at the title automatically; with a backdrop it is modal (`aria-modal`), so
  Tab is trapped (new `trapFocus`, default `true`); Escape closes only the topmost panel and ignores events already
  handled; `closeButtonAriaLabel` defaults to the `locale` text.
- `liTooltip`: it overwrote and then deleted any `aria-describedby` the element had; it now adds and removes only its
  id, on the focusable element (inside `<li-tooltip>`, the inner button, not the host). Escape always closes it (also
  with `autoClose=false`, WCAG 1.4.13) without closing an enclosing modal.
- `li-popover`: with `trigger="click"` it is a non-modal `role="dialog"` named by its title, and the trigger gets
  `aria-expanded` and `aria-controls`; hover/focus popovers stay `tooltip`. Escape always closes, and the focus goes
  back to the trigger if it was inside.
- `SweetAlert`: the modal was also an `aria-live="assertive"` region (read twice) and is not anymore; `aria-labelledby`
  and `aria-describedby` only point at a title and body that exist; the `!`/`i`/`?` icons are `aria-hidden`; Tab is
  trapped and the focus returns to the opener; Escape closes only the topmost alert and does not reach the page or a
  `li-modal` behind; Enter in the prompt field confirms even with `allowEscapeKey: false` (it was inside that `if`);
  validation is `role="alert"` with `aria-invalid`/`aria-describedby`; `inputLabel` names every kind of field, or the
  title does; radios form a `radiogroup` with a per-dialog `name`; toasts are `alert` for error/warning and `status`
  otherwise. `dismissAll` also ends the instances and their listeners.
- `LiSimpleDialog`: `alertdialog` for alert/confirm and `dialog` for prompt (the role was written twice), named by the
  title and described by the body; Tab trapped; Escape is OK in an alert and Cancel in confirm/prompt; the focus
  returns to the opener; "Details" is a `<button aria-expanded aria-controls>`; prompt validation uses `role="alert"`,
  `aria-invalid` and `aria-describedby`; default texts follow `LiLocale.defaultLocale`.
- `LiSimplePopover`: `role="alert"`, joins the target's `aria-describedby` while open, closes the previous one and on
  Escape, `timeout: null` keeps it open and the countdown pauses on hover; the default title ("Atenção"/"Warning")
  follows `LiLocale.defaultLocale` (it was "Warning").
- `LiTargetAlert`: the panel is a `role="group"` named by its title and described by its message, with title and
  message in a `role="alert"`; the covered content is `inert` while the panel is shown; focus that was in the covered
  area moves to the panel and back on close.

### Alerts and toasts

- `li-alert`: `role` defaults to `''`, resolved as `alert` for danger/warning and `status` for the other variants (a
  value set by the application wins); the close button is named by `locale`; icons are `aria-hidden`.
- `li-toast`: `ariaLive` maps to the role (`polite` → `status`, `assertive` → `alert`, `off` → none); the close button
  is named by `locale`; the countdown pauses with the pointer over it or the focus inside (WCAG 2.2.1), and
  `pauseOnHover` now defaults to `true` (also in `LiToastService`). The stack forwards `locale` and no longer wraps the
  toasts in a second live region.
- Notification toast: role by type, pause on hover/focus (progress bar included), countdown `aria-hidden`, `locale`
  in the outlet.

### PDF viewer and rich text editor

- `li-pdf-viewer`: the scrollable document area took the focus with `outline: none`, had no role or name, the
  overlays were silent, the pan toggle had no state, the "Go to page" field used fixed ids, and the arrow and page keys
  changed the page even from a select, editable content or a menu. The area is now a `role="region"` named by
  `labels.documentRegion` (or the new `locale`: "PDF document"/"Documento PDF"), with a `:focus-visible` ring and
  `aria-busy` while loading; the loading overlay is `role="status"` and the error `role="alert"`; the pan toggle has a
  constant name (`labels.panMode`) and `aria-pressed`; the "Go to page" ids come from `goToPageInputId` and
  `goToPageHintId`, unique per viewer; page keys are ignored when the focused element uses them itself or the event
  was already handled. Visible texts still come from `labels` (English by default). The structural ids
  (`viewerContainer`, `toolbarContainer`...) stayed: the stylesheet and applications' UI tests use them, and no ARIA
  relation points at them.
- `li-quill-text-editor`: Quill's `.ql-editor` had no role or name, the custom toolbar had no `role="toolbar"` and the
  snow pickers had no name. The editor now writes `role="textbox"`, `aria-multiline`, `aria-label` (`ariaLabel`, or
  `labels.editor`/`locale`: "Text editor"/"Editor de texto") or `aria-labelledby` (`ariaLabelledBy`),
  `aria-describedby` (`describedBy` plus the error id), `aria-readonly` and `aria-placeholder`. The toolbar is a named
  `role="toolbar"`; icon-only buttons, custom actions, selects and pickers are named by their title; format buttons
  start with `aria-pressed`, which Quill 2 keeps in sync; the error is `role="alert"` with a stable id.

### Directives

- `liEditableText`: with `liEditableTextMaxLength` reached it called `preventDefault` on every key outside a short
  list, Tab included — a keyboard trap (WCAG 2.1.2). It now refuses only keys that insert text; Tab and Ctrl/Cmd/Alt
  shortcuts pass. It gets `role="textbox"`, `aria-multiline="false"` and `aria-disabled`. New
  `liEditableTextCancelOnEscape` (default `false`) and `liEditableTextCancel`: with it, Escape restores the value;
  without it Escape still confirms, as before, because applications depend on that.
- `liOnlyNumber`: the input was read in the constructor, before the binding, so `[liOnlyNumber]="false"` was ignored;
  it is now read on every key and paste. A pasted formatted number ("123.456.789-09") keeps its digits instead of
  being refused, and the model is notified. Adds `inputmode="numeric"`.
- `liCpfMask` and `liTextMask` with digit-only masks write `inputmode="numeric"`, unless the page set one;
  `liCnpjMask` does not, because the CNPJ is alphanumeric.
- `liClickOutside` only reacts to clicks; its dartdoc now says that popups must also close on focus out and Escape.

### Internal helpers

`lib/src/core/aria.dart` (not exported) gained `liFocusTargetOf(element)` (the focusable element a description should
go to), `liListenKeydownFirst(handler)` (a keydown listener on the window in the capture phase, so an overlay handles
Escape before the ones under it; returns the function that removes it) and `liTabbableAfter(reference, {skip,
backwards})` (the next tabbable element after a trigger, skipping a menu portaled to the body).

### Visible and behaviour changes

- Keyboard focus rings (`:focus-visible`, theme variables `--focus-ring-color`/`--focus-ring-box-shadow`) where the
  library removed the outline: `li-rating`, `li-carousel`, `li-treeview` nodes, the calendar days, the colour picker
  controls, `li-highlight`, the `li-pdf-viewer` document area, the `li-wizard` body, the tag components.
- `li-carousel` with `autoPlay` shows a round Pause/Play button in the bottom-left corner; with reduced motion it
  starts paused and without transitions.
- `li-highlight` comment and tag colours.
- `li-treeview` "Select all"/"Expand all" are buttons (their look may vary with the theme); `LiSimpleDialog`'s
  "Details" is a `btn-link`.
- `li-multi-select` draws the highlighted option while navigating by keyboard.
- `LiSimplePopover` default title is "Atenção" in Portuguese (was "Warning"); `li-treeview-select` search placeholder
  got its accent ("Buscar nó").
- Behaviour: `li-toast` `pauseOnHover` defaults to `true`; Tab no longer closes an open `liDropdown`;
  `li-dropdown-menu` and `liDropdownMenuPosition` opened from the keyboard move the focus to the first item;
  `LiSimpleDialog` focuses OK in an alert and Cancel in a confirm; in `SweetAlert`, Enter in a textarea inserts a line
  instead of confirming and `dismissAll` resolves pending futures as `programmatic`; fields with `liOnlyNumber` open
  the numeric keypad on mobile.
- With `locale="en"`, the titles of the datatable buttons are in English; in `pt_BR` nothing changes.

### What is left

- `li-treeview-select`: the full tree keyboard. Each node holds two or three `<button>`s inside the `treeitem`; the
  pattern needs a roving tabindex on the `treeitem` itself, which is a rewrite of the template and the focus state.
- The clear `×` of `li-select`, `li-multi-select` and `li-datatable-select` is still nested in the combobox (moving it
  out means redoing its absolute positioning); Delete/Backspace clear in the first two.
- Arrow keys inside the `li-quill-text-editor` toolbar (roving tabindex) and the colour swatches of Quill's pickers.
- `li-accordion`: the optional APG arrows/Home/End between headers.
- `li-dropdown-menu` mobile dialog: `aria-modal` without a focus trap (it closes when the focus leaves).
- Visible default texts without a language mechanism (see "Language of the screen reader texts").

### Tests

Each component has `test/<component>/li_<component>_accessibility_test.dart` (the datatable, select, pickers,
dropdowns, tags, overlays and directives included), with English and Portuguese cases for every text. Behaviour
defects (keyboard, focus) were proven by running the new test against the old code before the fix. Plus the files of
the first round: `test/input/li_input_component_test.dart`, `test/sweet_alert/sweet_alert_popover_test.dart`,
`test/sweet_alert/sweet_alert_test.dart`, `test/helpers/li_simple_loading_accessibility_test.dart`,
`test/modal/li_modal_focus_trap_test.dart`, `test/modal/li_modal_nested_overlay_escape_test.dart`,
`test/dropdown/li_dropdown_directive_test.dart` and `test/dropdown_menu/li_dropdown_menu_component_test.dart`.
`test/support/key_events.dart` builds `KeyboardEvent`s with `key`/`code` for them.

## Anchored overlays near the edge of the window in `1.0.0-dev.50`

### The defect

In the Ciente "Solicitações - Pesquisa avançada" screen, the date fields are two `li-date-picker`s side by side, empty.
With a short window (DevTools open, about 600px of viewport), the calendar did not fit below the field, flipped up
and was drawn at the top of the window: away from the field, over the navbar, and cut, with the month row and its
"<" ">" arrows above the edge, so only "Dom Seg Ter..." onwards showed. With room below (the "Fechamento" field, lower
down, with a tall window) the panel opened below, whole and right. Resizing the window with the calendar open put it
in the right place, glued above the field.

### The cause

The four pickers (date, date range, time, colour), the datatable column menu and `liDropdownMenuPosition` ran two
helpers from popper's `onLayout`:

1. `normalizeOverlayVerticalPosition` glued the panel to the side popper had picked, using the height popper measured:
   above the field, `top = field.top - naturalHeight`;
2. `constrainOverlayHeightToViewport` then capped `max-height` to the room on that side, **without moving the panel**.

When the natural height is larger than the room above, step 1 gives a negative `top` (the header goes off the top of
the window) and step 2 shrinks the panel from the bottom, so its lower edge ends `naturalHeight - roomAbove` pixels
above the field. A browser test measured it with an empty picker, a field at 422px and a panel 414px tall: the panel
went from -133.6 to 280.4, 142px away from the field.

Why only the first open, and why resizing fixed it: the next layout measures the panel *already capped*, takes that
height as the panel's, and glues it correctly. Opening runs two layouts, both measured before the cap, and nothing ran
a third: popper's auto update follows scroll, resize and `childList`/`characterData` mutations, and opening an empty
picker changes no text in the panel. With a value, the footer switches from "no date" to the date on open, that
mutation runs a third layout and the defect disappears — which is why the existing test, with a value, never saw it.
Popper itself measures a `display: none` panel correctly (it shows it invisibly for the measurement); the panel was
not measured too early, it was capped too late.

Two more things were wrong in the same place. Popper decides the side by the *smaller overflow* and then its `shift`
clamps the panel into the viewport, so an overlay with no helper on top (`li-typeahead`, `li-dropdown-menu` and
`liDropdown` in the body) was pushed over its own field when it fitted on neither side. And a change of size that is
not a DOM mutation — a class, a stylesheet, a web font arriving — left the panel where it was.

### The fix: `placeAnchoredOverlay` and `LiOverlayResizeWatch`

`placeAnchoredOverlay` (in `lib/src/core/overlay_positioning.dart`, exported) replaces the two helpers and does, in
one synchronous pass from `onLayout`, what Floating UI does with `flip` + `shift` + `size`:

1. measures the natural height with the cap of the previous pass lifted (stylesheet limits, like the `15rem` of the
   tag filter list, still count; the scroll position is kept). A panel still `display: none` is measured shown and
   invisible, like popper does;
2. picks the side: the preferred one (`bottom`, or `top` for a `dropup`/`top-*` placement) if it fits, the other if it
   fits there, otherwise the side with more room;
3. caps: the panel itself (`max-height`, `overflow-y: auto`), or, with `scrollElement`, only the list inside it, never
   below `minScrollHeight`;
4. measures again and writes `transform` so the edge touches the field: the top at `field.bottom + gap` or the bottom at
   `field.top - gap`;
5. keeps the panel horizontally over the field (popper's shift keeps it in the viewport; this is `limitShift`).

It rewrites `data-popper-placement` when the side differs from popper's and returns a `LiOverlayPlacement` (`side`,
`availableHeight`, `naturalHeight`, `capped`). Popper keeps deciding the horizontal alignment.

`LiOverlayResizeWatch` puts a `ResizeObserver` on the field and the panel while open and runs the layout again on the
next frame (one per frame, never inside the observer's own delivery, so the browser never reports a
`ResizeObserver loop`). Switching to the month or year view, a stylesheet that makes the panel taller, or the panel
appearing after the first layout all reposition it.

`normalizeOverlayVerticalPosition` and `constrainOverlayHeightToViewport` stay public but deprecated (removal in
`2.0.0`); the second now moves a capped panel above the field back down onto it, so code outside the library that pairs
them no longer leaves the gap.

### Which components had it, and what they do now

| component | before | now |
|---|---|---|
| `li-date-picker`, `li-date-range-picker`, `li-time-picker` | header off the top and the panel away from the field on the first open (measured) | glued, capped, scrolling |
| `li-color-picker`, datatable column menu, `liDropdownMenuPosition` | same code; hidden by a second layout (a text mutation or a frame-delayed update) | same helper |
| `li-select`, `li-multi-select`, `li-tag-filter`, `li-treeview-select` | list cap from a fixed estimate of the chrome after popper picked the side; mostly hidden by the update 20ms after opening | the list is the `scrollElement` (minimum 50, 50, 64 and 160px) |
| `li-typeahead` | popup clamped over the input being typed in (input at 20px, popup from 8 to 722px) | glued 4px away, the result list scrolls |
| `li-dropdown-menu` in the body | menu clamped over its trigger (trigger at 422px, menu from 8 to 760px) | roomier side, cap on the menu; the items keep `menuMaxHeight` |
| `liDropdown` with `container="body"` | wrapper clamped over the anchor | wrapper placed and capped; the menu's own viewport clamp is off in the body, so there is a single scrollbar |

Not affected: `li-datatable-select` opens a modal; `li-popover` and `li-tooltip` are not anchored to a field and keep
popper's `flip`/`shift`; `liDropdown` without `container="body"` keeps its previous behaviour.

### Tests and example

- `test/date_picker/li_date_picker_placement_test.dart`: opens below when it fits; opens above and glued when it does
  not fit below, checked on the first frame with no resize; with no room on either side it takes the roomier side,
  glued, capped, scrolling, the month header visible and hit at its centre by `elementFromPoint`; follows a change of
  content and a change of size with no DOM mutation; follows a scroll container. The host is empty, as in the Ciente;
  the "no room" case and the size case fail on `1.0.0-dev.49`.
- `test/core/anchored_overlay_placement_test.dart`: the same two cases (no room on either side; near the top of the
  window) for select, multi-select, time picker, date range picker, colour picker, typeahead, `li-dropdown-menu`,
  `liDropdownMenuPosition` and `liDropdown` in the body. On `1.0.0-dev.49` the time picker, date range picker,
  typeahead and `li-dropdown-menu` fail.
- A viewport this short cannot be had by resizing the test window, so the field sits on a `position: fixed` strip
  whose `top` the test sets, and a stylesheet makes the panel taller than either side when the content is not a long
  list.
- The date picker page of the example app has a "Near the bottom of the screen" card: two empty fields inside a box
  with its own scroll.

## `li-toggle` click area in `1.0.0-dev.50`

The switch is an `<input>` inside a `<label class="form-check form-switch">`. A label toggles its input on a click
anywhere inside it, and Bootstrap's `.form-check` is `display: block`, so the clickable area was the whole row: a
stray click in the empty space beside the switch flipped the value. The label now also gets `d-inline-block`, which
keeps the area to the switch and its text. The `inline` (`form-check-inline`) and `reverse` (`form-check-reverse`,
right-aligned) layouts are left as they were. Covered in `test/forms/li_selection_controls_components_test.dart`.

## `li-select` keyboard in `1.0.0-dev.50`

With native fields the keyboard is enough to fill a form: Tab goes from field to field and, on a focused `<select>`,
the arrows change the option without opening the list. `li-select` was already in the Tab order (the trigger is a
`<button>`), but closed it only reacted to Enter and Space; the arrows moved a highlight nobody could see. It now
follows the closed native select on Windows/Linux:

| Panel  | Key                                   | Effect                                                                    |
|--------|---------------------------------------|---------------------------------------------------------------------------|
| closed | ArrowDown / ArrowUp                   | selects the next/previous enabled option, stops at the ends, no wrap      |
| closed | Home / End                            | selects the first/last enabled option                                     |
| closed | letters, digits                       | selects by the start of the label (type-to-select)                        |
| closed | Enter, Space, F4, Alt+ArrowDown/Up    | opens the panel                                                           |
| open   | ArrowDown / ArrowUp                   | moves the highlight (the list scrolls to keep it visible)                 |
| open   | Home / End                            | first/last option (inside the search field they move the caret)           |
| open   | letters, digits                       | moves the highlight by the start of the label, only without `searchable`  |
| open   | Enter, Alt+ArrowDown/Up               | selects the highlighted option                                            |
| open   | Escape                                | closes without selecting                                                  |
| open   | Tab / Shift+Tab                       | closes without selecting and moves on to the next/previous field          |

Type-to-select ignores case and accents ("a" finds "Ácido"), builds a prefix while the keys come less than one second
apart ("bo" goes to "Bota" past "Bairro"), and repeating the same letter cycles through the options that start with
it. Disabled options are skipped everywhere.

A selection from the keyboard goes through the same path as a click, so `ngModel`, `currentValueChange`, `modelChange`
and `userValueChange` are emitted as usual, and `userValueChange` only when the value really changes (an arrow at the
end of the list is silent). `readonly` and disabled selects ignore all of it. macOS opens the list on the arrows
instead; the Windows behavior was chosen because it is the one the users of these systems know.

The key that opens the panel (Enter, F4, Alt+ArrowDown) used to reach the document listener the panel had just
registered; that listener now skips events already handled (`defaultPrevented`). Covered by
`test/select/li_select_keyboard_test.dart`.

## Search focus in `li-datatable-select` in `1.0.0-dev.50`

New optional input `[autofocusSearch]` (default `false`): when `true`, the search field of the inner datatable gets
the focus every time the modal opens, so the user can type right away. There is also a public method,
`setInputSearchFocus()`, like the one `li-datatable` already had, for the cases where the decision is the page's:

```html
<li-datatable-select #eventoSelect [autofocusSearch]="true" ...></li-datatable-select>

<!-- or, on demand -->
<li-datatable-select #eventoSelect (openChange)="onEventoOpenChange($event)" ...></li-datatable-select>
```

```dart
@ViewChild('eventoSelect')
LiDatatableSelectComponent? eventoSelect;

void onEventoOpenChange(bool open) {
  if (open && searchFirst) {
    eventoSelect?.setInputSearchFocus();
  }
}
```

Why it could not be done from the page without a timer: the inner `li-datatable` is projected into a `li-modal` with
`lazyContent`. In AngularDart projected content is created by its owner together with the owner, even when the
`<ng-content>` is inside an `*ngIf`; `lazyContent` only decides when its nodes enter the document. So when
`(openChange)` fires the field still lives outside the document, and `focus()` does nothing. `li-datatable-select` now
keeps the request and fulfills it in `ngAfterViewChecked`, the first moment the modal is open and the field is in the
document. A request made with the modal closed waits for the next open; a request still pending is dropped when the
modal closes. With a custom modal content (`liDatatableSelectModalContent`) or without `searchInFields` there is no
field and nothing happens.

`li-modal` also stopped stealing the focus: on open it schedules a microtask that focuses the dialog root, which could
run after the content had focused one of its fields. It now only focuses the root when the focus is not already inside
the dialog. Covered by `test/datatable_select/li_datatable_select_focus_test.dart`.

## `li-select` keys and constant data sources in `1.0.0-dev.49`

The label and value keys are component configuration, not data, so the usual form is a plain attribute:
`labelKey="rotulo" valueKey="valor"`, like `bindLabel="name"` in ng-select or `optionLabel="name"` in PrimeNG.
Those libraries also accept a binding (`[bindLabel]="field"`) because they react when the input changes.

Up to `1.0.0-dev.48`, `li-select` accepted `[labelKey]`/`[valueKey]` bindings but read them only when `dataSource`
arrived and never rebuilt the options afterwards. ngdart sets a constant data source (an enum list, a `static final`
`DataFrame`) in the first-check block, before any other binding and whatever the order in the template, so with
`[labelKey]="Model.rotuloCol"` every option got an empty label and the wrong value, and the list showed up empty. A data
source loaded from the server arrives later, with the keys already set, so the problem went unnoticed there.

From `1.0.0-dev.49` changing `labelKey`, `valueKey` or `disabledKey` rebuilds the options from the last `dataSource`,
and the order of the bindings no longer matters. A plain attribute is still the recommended form.

## `li-pdf-viewer` in a modal: full screen, toolbar, "Go to page" and print in `1.0.0-dev.48`

Five defects showed up with the viewer inside a `li-modal` (`size="xxx-large"`, `[enableModalBodyClass]="false"`), the way applications open a document.

### Full screen when the Fullscreen API is refused

The application ran inside an iframe without `allow="fullscreen"`. The viewer called `requestFullscreen()` anyway, Chrome logged `[Violation] Permissions policy violation: fullscreen is not allowed in this document`, the promise was rejected and the viewer fell back to its CSS full screen. That fallback already moved the host to `<body>`, which is right: inside the modal, `.modal-dialog` has a `transform`, which makes it the containing block of any `position: fixed` descendant, so a "fixed" viewer would stay inside the dialog. What was wrong was the layer: `:host(.pdf-viewer-viewport-fullscreen)` used `z-index: 1080`, and `li-modal` draws at 1200 (plus 10 per stacked modal). The viewer covered the page, but under the modal and its translucent backdrop.

A browser test measured it before the fix: host in `<body>` at z-index 1080, `.modal` at 1200, and the element at the centre of the screen was `li-modal-backdrop`. It also counted the DOM before, during and after: one toolbar, one viewer and the same pages throughout. The "toolbar and pages repeated several times" were not copies in the DOM: it was the viewer painted under the modal, seen through the backdrop and around the empty dialog, with a transparent toolbar (next section).

What changed:

- the viewer asks for the Fullscreen API only when `document.fullscreenEnabled` is `true`, so the violation is no longer logged; a rejected promise still falls back;
- the CSS mode sits at the new `LiOverlayLayers.fullscreenFallback` (1900), set inline when it starts: above every stacked modal, below `dialog` (2000), so a question asked over it still shows;
- Escape leaves the CSS mode. The listener is on the capture phase of `window`, so it runs before the `document` listener with which `li-modal` closes, and stops the key there: Escape leaves full screen and the modal stays open;
- a viewer destroyed while in the CSS mode (an `*ngIf`, a modal with `lazyContent` closing) used to be put back in its old parent by `ngOnDestroy`, after Angular had already removed it, leaving an orphan copy in the page. It is now only taken out of `<body>`.

### The toolbar background

`--pdf-toolbar-bg` was `color-mix(in srgb, var(--card-bg) 88%, var(--body-bg) 12%)`. The Limitless theme defines `--card-bg` only inside `.card` (and `--modal-bg` only inside `.modal`). In a card the toolbar was light; in a modal `var(--card-bg)` resolved to nothing, the whole `color-mix` became invalid and the background transparent. Out of full screen the white of the modal showed through and nobody noticed; in full screen the dark viewer background showed, and the title and "/ 14" became almost unreadable.

The host now defines `--pdf-surface-bg: var(--card-bg, var(--modal-bg, var(--white)))`, and in the dark theme (`:host-context([data-color-theme=dark])`) the last fallback is the theme's dark card colour, `#2c2d33`, because `--white` stays white there. The toolbar and the page field use that surface, and the toolbar border uses `--border-color`. It no longer depends on what is around the viewer: card, modal, `<body>` or the top layer of `:fullscreen`.

### "Go to page"

The field is `<input type="number" [(ngModel)]>`. ngforms puts a `NumberValueAccessor` on it, which delivers a `num` (or `null`), and the field of the component was a `String`: every key threw `TypeError: type 'int' is not a subtype of type 'String'`. It is now `num? goToPageValue`, and `goToPageTarget` turns it into a page only when it is an integer between 1 and the page count. Otherwise the field gets `is-invalid`, the hint turns red with `labels.invalidPage`, and OK is disabled. Enter confirms. The other `type="number"` fields of the package and the example were checked: `li-input` has its own value accessor and the example converts with `toString()`.

The modal uses `[compactHeader]="true"`, like the side panel modal, the only other internal dialog of the viewer.

### Print

`IFrameElement.contentWindow` in `dart:html` is a Dart wrapper (`WindowBase`), not the JS window, and `js_util.callMethod(wrapper, 'print', [])` failed with `NoSuchMethodError: tried to call a non-function`. On top of that the failure went to `_setError`, the state of a failed load, which replaced the document with the red "Unable to load PDF" panel.

The window is now read on the JS side, from the element's `contentWindow` or by name in `window.frames` (as new_sali does); it gets `focus()` and then `print()`. A failure, of printing or of downloading, no longer touches the loaded document: it shows `labels.printFailed` or `labels.downloadFailed` in a notice over the document that closes by itself after six seconds or by its button, and emits the technical message on the new `actionError` output. The print iframe and its object URL are removed on failure too, not only after `afterprint`.

### `showTitle`

The title at the left of the toolbar has had an input since `1.0.0-dev.22`, `[showTitle]`, never documented. With `false` the title is not rendered and the controls take the space. Inside a modal whose header already shows the file name, that is the expected setting.

### Tests and example

`test/pdf_viewer/li_pdf_viewer_fullscreen_test.dart` puts the viewer in a `li-modal` like the applications do. It covers the Fullscreen API unavailable (the API is not called; the host goes to `<body>` above the modal, is what sits at the centre of the screen, keeps one toolbar and the same pages, and goes back to its slot), a refused request, entering and leaving twice, Escape leaving full screen with the modal still open, a viewer destroyed in full screen leaving nothing behind, the toolbar background, `showTitle`, typing and confirming "Go to page" with Enter and OK (and the invalid values), the JS window with `print` reaching the bridge, and a failed print that shows the notice and keeps the document. The test page has no theme, so the test injects the Limitless variables as the theme defines them, with `--card-bg` only inside `.card`. The Fullscreen API goes through `LiPdfViewerBrowserBridge` (`fullscreenEnabled`, `requestFullscreen`) so the test can deny it.

The PDF viewer page of the example has a "Viewer inside a modal" card that opens the viewer in an `xxx-large` modal, with `showTitle` off by default.

## A configurable `li-file-upload` with cancelable actions in `1.0.0-dev.48`

Until now `li-file-upload` always drew the same parts and ran every action without asking the application. Pages that had to hide the browse button, keep a mandatory attachment from being removed, or ask before clearing the queue ended up with `::ng-deep` and `display: none`, or replaced the component with the low-level directives. `1.0.0-dev.48` adds an input for each visible part and events before and after each action. The defaults reproduce what the component already did, so a page that uses none of this does not change.

### Inputs

| input | default | what it does |
|---|---|---|
| `showCaption` | `true` | read-only caption field of the bottom bar and its icon |
| `showBrowseButton` | `true` | blue browse button; off, the `input[type=file]` stays in the component, outside the bar, and the dropzone click and `browse()` still open the picker |
| `browseLabel` | `''` (text of `locale`) | label of the browse button |
| `browseIcon` | `'ph-file-plus'` | icon class of the browse button; empty drops the icon |
| `showClearButton` | `false` | "Clear" button of the bar, which removes every file; shown only while there are files |
| `clearLabel` | `''` (text of `locale`) | label of the clear button and accessible name of the dropzone "X" |
| `showDropzoneClearButton` | `true` | "X" at the corner of the dropzone; with files, removes them all, like the clear button |
| `showPreviewButton` | `true` | magnifier that opens the modal, in the `thumbnails` and `limitless` cards |
| `showRemoveButton` | `true` | remove button of each file, in the cards and in the `compact` list |
| `showFileSize` | `true` | size of each file, in the cards and in the list |
| `showFileName` | `true` | name of each file, in the cards and in the list |
| `showUploadIndicator` | `true` | green icon of each card |
| `dropzoneClickOpensPicker` | `true` | a click (or Enter/Space) on the empty dropzone opens the picker; dropping files keeps working |
| `itemClickAction` | `LiFileItemClickAction.dropzone` | what a click on the card, thumbnail or row does |
| `confirmAction` | `null` | `Future<bool> Function(LiFileUploadActionEvent)`; when set, the component waits for it before each action and cancels on `false` |

Three parts had a behavior written down nowhere:

- **The "Clear" button of the bar never showed.** The component always puts `file-input-ajax-new` on its root, and the Limitless theme has `.file-input-ajax-new .fileinput-remove-button { display: none }`. The button was in the DOM but hidden; people only saw the dropzone "X". That is why `showClearButton` defaults to `false`: by default the screen stays the same, and the button is no longer rendered at all. With `true` it gets `li-file-upload__clear-button`, which beats the theme rule.
- **The dropzone "X"** runs the same clear as the bar button: removes every file and closes the modal. It now goes through `beforeClear` and `confirmAction`.
- **The green card icon** (`.file-upload-indicator`, `ph-file-arrow-up`) is not a button. It comes from the Krajee fileinput markup, where it marks a file not uploaded yet; this component uploads nothing, and the icon was always `aria-hidden` with no click. Hence the name `showUploadIndicator`, and the icon now has the title "Not uploaded yet".

With caption, browse and clear all off (or clear on but no files), the bar is not rendered and the root gets `li-file-upload--without-bar`, which drops the margin the dropzone kept for it. The `input[type=file]` lives outside the bar, `visually-hidden`, and is still what the dropzone click and `browse()` trigger.

With the browse button off and the caption on, the bar gets `li-file-upload__caption--no-browse`: the field no longer joins a button on its right and keeps its own corners.

### Clicking a file

`LiFileItemClickAction` has four values:

- `dropzone` (default): the click bubbles to the dropzone and opens the picker to **add** files, when `dropzoneClickOpensPicker` is on. This is what happened before, because the card sits inside the dropzone and only buttons were excluded from its click.
- `none`: nothing happens.
- `preview`: opens the modal for that file, when it can be previewed (image or PDF, with `enablePreviewModal`).
- `replace`: opens the picker to **replace that file**. The picker opens with `multiple` off; the first file picked takes the old one's position, and `replaced` carries both.

With `preview` or `replace` the item gets `cursor: pointer` and a PDF thumbnail stops taking the click (`pointer-events: none`), since the `iframe` would swallow it. The card buttons keep doing only their own thing.

### Events

Every user action emits a cancelable event before it and another after it. All carry a `LiFileUploadActionEvent` with `action` (`LiFileUploadAction.add`, `remove`, `clear`, `preview`, `replace` or `browse`), `file`, `index`, `files` and, in `replaced`, `previousFile`.

| action | before | after |
|---|---|---|
| add (drop or pick) | `beforeAdd` | `added`, with only the files that entered |
| remove one | `beforeRemove` | `removed` |
| clear all (bar button or "X") | `beforeClear` | `cleared`, with the files removed |
| open the modal | `beforePreview` | `previewOpened` |
| replace one (`itemClickAction` `replace`) | `beforeReplace`, before the picker opens | `replaced`, with the new `file` and the old `previousFile` |
| open the picker to add | `beforeBrowse` | — |

`filesChange` and `ngModel` are unchanged and still fire on every change of the list.

**Cancelling through the event is synchronous.** The `before*` streams are `StreamController.broadcast(sync: true)`: the handler runs inside the component's call, which reads `defaultPrevented` as soon as it returns. `preventDefault()` has to come before the first `await`; after it, the action has already run.

```dart
void beforeRemove(LiFileUploadActionEvent event) {
  if (event.index == 0) {
    event.preventDefault(); // the first attachment is mandatory
  }
}
```

```html
<li-file-upload [(ngModel)]="attachments" (beforeRemove)="beforeRemove($event)">
</li-file-upload>
```

**To cancel on something asynchronous, use `confirmAction`.** After the `before*` event (and only if nobody cancelled), the component calls the function and waits for the `Future`: `true` runs the action, `false` cancels it. An error cancels too and goes to the zone. The function receives every action; complete with `true` for the ones that need no confirmation.

```dart
Future<bool> confirm(LiFileUploadActionEvent event) async {
  if (event.action != LiFileUploadAction.remove) {
    return true;
  }
  final result = await SweetAlert.confirm(
    title: 'Remove ${event.file!.name}?',
    confirmButtonText: 'Remove',
    cancelButtonText: 'Cancel',
  );
  return result.isConfirmed;
}
```

```html
<li-file-upload [(ngModel)]="attachments" [confirmAction]="confirm"></li-file-upload>
```

Without `confirmAction` the action runs inside the same click, as before. With it, opening the picker (`browse` and `replace`) waits for the answer: browsers open the file dialog only during a user gesture, and the click on the SweetAlert button is a new one, but a slow check with no interaction may get the picker blocked.

**`beforeAdd` filters too.** `event.files` holds the files offered (only the first without `multiple`), before the duplicate filter and `maxFiles`. Whatever the handler (or `confirmAction`) leaves in that list is what enters; it may remove items or assign another list. An empty list adds nothing.

```dart
void beforeAdd(LiFileUploadActionEvent event) {
  event.files.removeWhere((file) => file.size > 5 * 1024 * 1024);
}
```

### Methods

Actions have two doors. `browse()`, `requestRemove(index)`, `requestClear()`, `requestPreview(item)` and `requestReplace(index)` do what the buttons do: they go through `before*` and `confirmAction` and return a `Future<bool>` telling whether the action ran. `openPicker()`, `removeAt(index)`, `clear()`, `openPreview(item)` and `replaceAt(index, file)` run at once, for when the application already decided; they still emit the after event.

### Two fixes that came along

- The remove button of each card had the clear text ("Clear") as its `title`; it is now "Remove".
- Enter or Space on a button inside the dropzone (remove, preview) bubbled to the dropzone, which cancelled the key and opened the picker. The key now stays with the button.

### Tests

`test/file_upload/li_file_upload_actions_test.dart` covers the defaults, every display input in the three modes, the bar going away, `dropzoneClickOpensPicker`, the four `itemClickAction` values, cancelled `beforeRemove` and `beforeClear`, `confirmAction` with `false` and with `true`, and the `beforeAdd` filter. So the OS file dialog never opens, the test cancels the click on the `input[type=file]` and counts how many times it happened.

The example app has a "Full control" card on the file upload page: toggles for every input, a choice of `previewMode` and `itemClickAction`, a log of every event, removing the first file blocked in `beforeRemove`, clearing confirmed by SweetAlert in `confirmAction`, and an images-and-PDFs filter in `beforeAdd`.

## `li-file-upload` in English and Portuguese in `1.0.0-dev.48`

`limitless_ui` has no global language service: each component takes `@Input() locale` (default `'pt_BR'`), uses English when the value starts with `en` and Portuguese otherwise. `li-file-upload` already followed that, but the example page did not pass `[locale]` to it. With the top selector on EN the page was in English and the uploader still said "Arraste arquivos aqui", "Selecionar arquivos ..." and "Limpar".

Every default text of the component now lives in one table per language, English and Brazilian Portuguese, and `locale` picks the table. That covers the dropzone title and subtitle, the caption placeholder, the labels of the browse, clear and cancel buttons, the `title`/`aria-label` of the card buttons (preview, remove and the upload indicator), the modal, PDF, document, previous and next titles, the zoom, rotate, full screen and borderless buttons, and the size and type error messages. The Portuguese texts got their missing accents: "Visualização do PDF", "Abrir visualização", "Visualizar próximo arquivo", "Girar 90 graus no sentido horário", "Pré-visualização", "tamanho máximo", "Tipo de arquivo não permitido". "Resetar zoom" became "Restaurar zoom".

What the application passes as an input still wins over the default text: `title`, `subtitle`, `browseLabel`, `clearLabel`, `pdfPreviewTitle`, `documentPreviewTitle`, `previousFileTitle` and `nextFileTitle`.

The switch is live: changing `[locale]` re-renders, and the error messages of files already in the queue are rebuilt in the new language without recreating the preview URLs. The required-field message comes from the validation layer, which already followed `locale`. The component has no file-count message: above `maxFiles` the extra files are dropped silently, as before.

The example page passes `[locale]="uploadLocale"` (`'pt_BR'` or `'en_US'`, following the top selector) to every uploader and translates its own texts (card titles, "Summary", helper texts and the API tab list). `test/file_upload/li_file_upload_locale_test.dart` switches the `locale` of an uploader already on screen between `pt_BR` and `en_US` and checks the title, subtitle, placeholder, buttons, card `title` and `aria-label`, and the size error of a file already queued; another case checks that a `browseLabel` set by the application wins over the language.

## `li-file-upload` without the caption field in `1.0.0-dev.48`

The bottom bar of `li-file-upload` mirrors the Krajee fileinput that the Limitless theme styles: a read-only input (`.file-caption-name`, placeholder "Select files ...") that lists the names of the selected files, its icon (`.file-caption-icon`), the clear button and the browse button. In the `compact` mode the list is the only place where several names fit in one line, but in `thumbnails` and `limitless` every card already shows the name under its thumbnail, so the field repeats them in a box that looks editable and is not. Applications were hiding it with `::ng-deep` from the page.

`[showCaption]="false"` stops rendering the field and the icon. The default stays `true`, so existing pages do not change.

```html
<li-file-upload
  [(ngModel)]="attachments"
  accept="image/*,application/pdf"
  previewMode="limitless"
  [showCaption]="false">
</li-file-upload>
```

Without the field the bar holds only buttons, and the `input-group` rules of Bootstrap would square their corners: they test `:first-child`/`:last-child` counting hidden siblings too (the cancel button always stays in the DOM with `display: none`, and until this version so did the clear button, hidden by the theme), so the browse button would lose its corners. With `showCaption` off the bar gets `li-file-upload__caption--buttons-only`, and in it each button keeps its own radius, a gap separates them, and the browse button grows to the free width. The overriding rules use `!important` because the `input-group` selectors weigh 0,7,0.

`test/file_upload/li_file_upload_caption_test.dart` renders one uploader with the default and one with `[showCaption]="false"`, with and without files, and checks that the field and the icon exist only in the first, that the browse button and its `input[type=file]` stay in both, and that the class of the buttons-only bar appears only in the second.

## One validation mixin for every field in `1.0.0-dev.47`

Until `1.0.0-dev.46` each form component carried its own copy of the declarative validation layer: building the effective rules, deciding when to show them (`liValidationMode` against touched, dirty and the `liForm` submission), honouring the external `invalid`/`dataInvalid`/`errorText`, resolving `liMessages`, and registering with `liForm`. Fourteen copies drifted apart, which is how `li-checkbox-group` and `li-typeahead` shipped without validation for so long.

`1.0.0-dev.47` moves that layer into one mixin, `LiValidatedField` (`lib/src/validation/li_validated_field.dart`, exported). The fourteen components — `li-input`, `li-password-input`, `li-currency-input`, `li-select`, `li-multi-select`, `li-checkbox`, `li-checkbox-group`, `li-radio-group`, `li-typeahead`, `li-date-picker`, `li-time-picker`, `li-datatable-select`, `li-treeview-select` and `li-file-upload` — now use it. Their public API is unchanged: the same inputs, outputs, CSS classes, `data-*` attributes and messages.

What lives where:

- **Mixin:** the `liRules`, `liMessages`, `liValidationMode`, `validateOnInput`, `invalid` and `dataInvalid` inputs (ngdart collects `@Input`s from mixins); the touched/dirty/submitted state; the current failure; the getters a template paints from (`effectiveInvalid`, `effectiveValid`, `effectiveErrorText`, `showErrorFeedback`, `resolvedAriaInvalid`, `resolvedDataInvalidAttr`); and `connectValidationForm`, `rebuildValidationConfig` and `runValidation`.
- **Component:** `locale` and the external message (`errorText` mostly; `validationErrorText` on the typeahead, whose `errorText` is the failed-search message), the value the rules see (`validationValue`), and when to call the mixin in its lifecycle.

The refactor deliberately kept behaviour that differs between components rather than unifying it, since unifying would change what users see. The main differences, worth knowing when writing a custom rule:

- when a component subscribes to the `liForm` (constructor, `ngOnInit`, `ngAfterChanges` or `ngAfterViewInit`);
- whether touching the field again re-validates;
- `validateOnInput` is accepted but ignored by the selects, the pickers, the currency input, the datatable and treeview selects and the file upload;
- the `fieldName` handed to `LiRuleContext` is the `name` on text inputs, the `legend` on groups, and an id, title or placeholder elsewhere.

An application field gets the whole layer by mixing `LiValidatedField` in; see "Building a validated custom field" in the README for a complete component. Covered by `test/forms/li_validated_field_test.dart`.

## Declarative validation in `1.0.0-dev.46`

Three components were left out of the declarative layer described in the
README: `li-checkbox-group` only took a hand-wired `[invalid]`/`[errorText]`,
`li-typeahead` had no validation at all, and `li-input` could only hand text to
the model. `1.0.0-dev.46` brings the three to the same contract as
`li-radio-group` and `li-select`: `liRules`, `liMessages`, `liValidationMode`,
`validateOnInput` and `locale`, the external `invalid`/`dataInvalid`/message
inputs winning over the rules, and the `liForm` submit marking and focusing the
field.

### `li-checkbox-group`: what the rules see

A checkbox group usually binds each box to a `bool` field of its own, so there
is no collection on the page for the rules to read. The group builds one: each
projected `li-checkbox` finds its group through DI (the group is declared with
`visibility: Visibility.all`, so boxes from an `*ngFor` or from a child
component are found too), registers itself, and reports every change of its
checked state — a click marks the group dirty, a value written by `ngModel`
does not. Without `[value]`, the rules receive a list with the `trueValue` of
every checked box.

When the page does keep the selection as a collection, bind it to `[value]`.
The setter records that it was bound, so a bound `null` means "nothing
selected" rather than "read the boxes". The group compares the list by content
on `ngAfterChanges`, so a new list marks it dirty; a list mutated in place does
not trigger `ngAfterChanges` at all, so replace it.

- `LiRule.required()` on a group means "at least one checked": an empty list
  fails `required`.
- `LiRule.minSelected(n)` and `LiRule.maxSelected(n)` count the items of an
  `Iterable` or `Map` (a non-empty scalar counts as one). Like every rule other
  than `required`/`requiredTrue`, `minSelected` passes on an empty selection,
  which keeps "optional, but at least two when filled" expressible; combine it
  with `required` when the group is mandatory.

The group paints `is-invalid`/`is-valid`, `aria-invalid` and `data-invalid` on
its `fieldset`. `liForm` finds invalid fields through the DOM, so
`validateAndFocusFirstInvalid()` lands on the first focusable element inside
the invalid `fieldset` — the first enabled checkbox.

### `li-typeahead`: `validationErrorText`, not `errorText`

`errorText` already exists on `li-typeahead`, with a different meaning: the
message the popup shows when `searchCallback` throws. Reusing it for the field
error would make every page that customizes the search failure suddenly paint
the field red. The external field error is therefore a new input,
`validationErrorText`. `invalidFeedbackText` was considered, since `li-input`
has it, but there it is a legacy alias that `errorText` overrides; naming a new
input after a legacy one would have been misleading.

The rules run on the model value — what `ngModel` holds — not on the visible
text: the `value` of the chosen suggestion, the typed text when `editable` is
on, or `null`. With `[editable]="false"`, typing without picking a suggestion
emits `null`, so `LiRule.required()` fails until a suggestion is chosen even
though the input shows text. A value written by the model before an
asynchronous `dataSource` arrives counts as filled, because it is a real model
value.

Typing and choosing a suggestion mark the field dirty; blur marks it touched.
The inner input carries `is-invalid`/`is-valid`, `aria-invalid` and
`data-invalid`, and the message renders under the input with
`data-label="li_ta_feedback"`.

### `li-input`: `valueType`

`writeValue` used to turn everything into a `String`, and `handleInput` handed
that text to the model. Bound to a `num?` field, the generated template casts
the `ngModelChange` value to the field type, and the first keystroke throws
`TypeError: type 'String' is not a subtype of type 'num?'`. `valueType` adds
two numeric modes beside the default `text`:

| `valueType` | model | typing |
|---|---|---|
| `text` (default) | `String` | unchanged |
| `integer` | `int?` | digits; a leading `-` with `allowNegative` |
| `decimal` | `double?` | digits, a leading `-` with `allowNegative`, one decimal separator of `locale`, at most `decimalPlaces` digits after it |

Details of the numeric modes:

- Empty is `null`, and so is a lone `-` or separator.
- The native input stays `type="text"`. A `type="number"` input would refuse
  the `,` of `pt_BR` and report an empty `value` for anything it cannot parse.
- The decimal separator comes from the `intl` number symbols of `locale`, with
  a fallback of `.` for English locales and `,` otherwise. Only that separator
  is accepted: in `pt_BR` a typed `.` is dropped, so a pasted `1.234,56` reads
  as `1234,56`.
- Typing is filtered in one left-to-right pass on every `input` event, and the
  caret is put back where it was relative to the kept characters.
- `writeValue` accepts `num`, `String` or `null`. Strings are read in machine
  format first (`3.5`), then in the format of `locale` (`3,5`). Display is
  without grouping, whole numbers without a fractional part, and rounded to
  `decimalPlaces` when it is set. A fractional value written into an `integer`
  field is kept as it is — the model is not changed behind the page's back —
  and `LiRule.integer()` reports it.
- `inputmode` defaults to `numeric` (`integer`) or `decimal`. With
  `allowNegative`, it is left unset, because the numeric keypads of iOS have no
  minus key; an explicit `inputMode` always wins.
- `min` and `max` hold numbers for the native `type="number"` input. Since the
  numeric modes render `type="text"`, they become `LiRule.min`/`LiRule.max`
  instead, in the same compatibility slot as `required` and `minLength`.
- Masks, `maskFormatter` and `liType` normalizers do not apply.
- A change of `valueType`, `locale`, `decimalPlaces` or `allowNegative`
  re-renders the text from the current number; other input changes leave a
  half-typed `3,` alone.

`LiInputComponent` now implements `ControlValueAccessor<dynamic>` instead of
`ControlValueAccessor<String?>`. Text mode behaves exactly as before.

### The numeric rules

`LiRule.min(n)`, `LiRule.max(n)` and `LiRule.integer()` read `num` values
directly and strings the same way `writeValue` does, so they also work on a
text `li-input`. Text that is not a number passes `min`/`max` (it is not their
concern) and fails `integer`. Bounds in the messages are written with the
decimal separator of the locale (`2,5` in `pt_BR`).

Default messages:

| code | `pt_BR` | English |
|---|---|---|
| `min` | Informe um valor maior ou igual a {n}. | Enter a value greater than or equal to {n}. |
| `max` | Informe um valor menor ou igual a {n}. | Enter a value less than or equal to {n}. |
| `integer` | Informe um número inteiro. | Enter a whole number. |
| `minSelected` | Selecione pelo menos {n} opções. | Select at least {n} options. |
| `maxSelected` | Selecione no máximo {n} opções. | Select no more than {n} options. |

### Tests

- `test/checkbox/li_checkbox_group_validation_test.dart`
- `test/typeahead/li_typeahead_validation_test.dart`
- `test/input/li_input_numeric_test.dart`
- `test/forms/li_numeric_and_selection_rules_test.dart`

Each covers a rule failing and passing, a validation mode, the external error
winning, `validateAndFocusFirstInvalid()` marking and focusing, and the field
inside a child component of a page with `liForm`.

## PDF text encoding in `1.0.0-dev.44`

### The defect

`TinePDF` declares its only font as `/BaseFont /Helvetica` with
`/Encoding /WinAnsiEncoding`, but wrote every string with
`latin1.encode(str)`. WinAnsiEncoding is Windows-1252, which differs from
ISO-8859-1 exactly in 0x80–0x9F: that is where `€ … — – “ ” ‘ ’ • ™` live.
`latin1.encode` throws for all of them, and for anything above U+00FF, so a
single typographic dash or curly quote in one cell aborted the whole
`li-datatable` PDF export with `Invalid argument (string): Contains invalid
characters`.

### The encoder

`TinePDF.encodeWinAnsi(String)` turns text into the bytes the font expects and
never throws because of the content. Code point by code point:

| input | output |
|---|---|
| U+0000–U+007F and U+00A0–U+00FF | the same byte (Latin-1 direct) |
| `€ ‚ ƒ „ … † ‡ ˆ ‰ Š ‹ Œ Ž ‘ ’ “ ” • – — ˜ ™ š › œ ž Ÿ` | their 1252 byte, 0x80–0x9F |
| combining mark after a letter (`e` + U+0301) | the precomposed 1252 letter (`é`) when it exists, otherwise the mark is dropped |
| Latin Extended-A (`ă ą ć č đ ę ğ ı ł ń ő ř ś ş ţ ů ű ź ż`…), `ș ț` | the base letter; `Ĳ ĳ` become `IJ ij` |
| `‐ ‑ ‒ ⁃ −` | `-`; `―` becomes `—` |
| U+2000–U+200A, U+202F, U+205F, U+3000, U+2028, U+2029 | a plain space |
| `‛ ′ ‵ ʼ ʹ ❛ ❜` / `‟ ″ ‶ ʺ ❝ ❞` | `'` / `"` |
| `→ ← ↔ ⇒ ≤ ≥ ≠ ≈ ⁄ ∕ ∗ ∙ ‧ ‣ № μ` | `-> <- <-> => <= >= != ~ / / * · · • No µ` |
| fullwidth forms U+FF01–U+FF5E | the ASCII character |
| zero-width space/joiners, word joiner, BOM, variation selectors | dropped |
| anything else: emoji, CJK, other scripts, C1 controls, lone surrogates | `?` |

U+00A0 (no-break space) and U+00AD (soft hyphen) exist in WinAnsi and are kept
as they are. The C1 controls U+0080–U+009F are **not** passed through: in 1252
those bytes are other characters. The PDF string escapes for `(`, `)`, `\`,
CR and LF are unchanged; every byte outside 0x20–0x7E is written as an octal
escape, so the content stream stays ASCII.

### Widths

`TinePDF.measureText` used the Helvetica table only for 0x20–0x7E and counted
556 for everything else. It now measures the encoded bytes, with the Helvetica
AFM widths for the whole 0x80–0xFF range: `—` and `…` are 1000, `í` is 278,
`“` is 333. A substituted character measures as its replacement (`→` as `->`),
a dropped one as nothing. The datatable column widths and line wrapping use
these numbers, and the wrapper no longer splits a surrogate pair across two
lines.

### Links

URI actions in a PDF must be 7-bit ASCII. `PageContext.link` now
percent-encodes non-ASCII characters and spaces as UTF-8, keeping existing
`%XX` escapes, and the URI is always written as a PDF string — a relative URL
starting with `/` used to be emitted as a PDF name.

### HTML in exported cells

To get the text of a cell whose value contains HTML, the exporter parsed it
with `setInnerHtml(raw, treeSanitizer: NodeTreeSanitizer.trusted)` on a
`DivElement`. Even detached, that element belongs to the live document: an
`<img src=x onerror=...>` in the data was fetched and its handler ran when the
user clicked "export". The value is now parsed with
`DomParser().parseFromString(raw, 'text/html')`, a document without browsing
context — no script runs, no handler fires, no resource is requested — and the
text is read from its `<body>`.

### Tests

- `test/tine_pdf_test.dart` (VM): every 1252 byte in 0x80–0x9F, Latin-1 and
  Brazilian Portuguese accents, NFD composition, base-letter reduction,
  typographic substitutions, `?` for emoji/CJK/C1/lone surrogates, a PDF with
  `“ — … €` containing the expected octal escapes, link URIs and widths.
- `test/datatable/datatable_exporter_test.dart` (Chrome): HTML values are
  reduced to text without running `onerror`/`onload`/`<script>` and without
  requesting the image; `exportPdf` completes with `“ — … € 😀 中文` in the
  rows. Both tests fail against the previous implementation.

## The overlay stacking scale in `1.0.0-dev.42`

A UI library with ten kinds of overlay needs **one** answer to "what sits on
top". Up to `dev.41` `limitless_ui` had several, and they disagreed.

### What was there

The scale lived as loose numbers across about fifteen files and three languages
— Dart, SCSS and an inline `style=` in the notification toast template. Nobody
could answer "what is above what" without grepping, and every new overlay was a
guess. Two guesses had already collided:

| collision | value | winner |
|---|---|---|
| `li-toast-stack` × `LiSimpleDialogComponent` | 2000 | whichever node came later in the DOM |
| `li-notification-toast` × `SweetAlert` | 3000 | same |

Anchored overlays ran in **two regimes**. Seven of them — tooltip, the three
pickers, multi-select, tag filter and the datatable column menu — went through
`resolveModalAwarePortalOptions` and rose above an open modal. Seven others —
`li-dropdown-menu` as component and as directive, `li-select`, `li-typeahead`,
`li-treeview-select`, the alert popover and `li-simple-popover` — pinned
`hostZIndex: '10000'` and rose above nothing, which also left them floating over
dialogs and alerts they had nothing to do with.

`li-offcanvas` sat at 1201: above the first modal (1200) and **below** the second
(1210) — an order nobody chose, visible only when an offcanvas was opened from
inside the second stacked modal.

### What exists now

One class, `LiOverlayLayers`, holding the whole scale and the reason for each
layer:

| layer | value | why there |
|---|---|---|
| `anchored` | 1000 | attached to a field: above the page, below anything blocking |
| `anchoredMenu` | 1056 | one above the theme's modal, so a menu inside a modal is usable |
| `anchoredTooltip` | 1080 | the theme's own tooltip level |
| `anchoredPicker` | 1085 | above the tooltip, because a picker takes clicks and a tooltip does not |
| `offcanvas` | 1150 | slides over the page, goes under a modal |
| `modal` | 1200 | plus `modalStep` for each stacked modal |
| `fullscreenFallback` | 1900 | added in `1.0.0-dev.48`: the CSS full screen of `li-pdf-viewer`, over every stacked modal and under dialogs |
| `dialog` | 2000 | a question, so it comes over any modal |
| `toastStack` | 2100 | a notice has to be readable over the dialog it refers to |
| `alert` | 3000 | interrupts everything below to be answered |
| `notificationToast` | 3100 | same reasoning as `toastStack`, one level up |
| `loadingTarget` | 50000 | covers its own container only |
| `loadingBody` | 500000 | covers the page, above everything, on purpose |

Every field is mutable, so an application with its own scale aligns the library
from `main()` without touching any call site:

```dart
void main() {
  LiOverlayLayers.modal = 3200;
  LiOverlayLayers.dialog = 3400;
  runApp(...);
}
```

### One rule for anchored overlays

`LiOverlayStack.resolve` answers "what z-index does this overlay need": never
below the requested base, above the blocking container that holds the reference,
or — when the reference is not inside one — above the topmost blocking container
on screen.

What counts as blocking lives in `LiOverlayStack.blockingSelectors`, and the list
is mutable: an application that draws a blocking layer of its own can have the
library's overlays clear it too.

```dart
LiOverlayStack.blockingSelectors.add('.my-signing-curtain');
```

`resolveModalAwarePortalOptions` keeps its signature and now uses that rule — the
name says "modal" for compatibility, but it finally does what the name always
promised. It used to scan `.modal[data-status="open"]`, which **never** matched
`LiSimpleDialogComponent`: the dialog carries `.modal` on its root but
`data-open`, not `data-status`. Nor `SweetAlert`, nor the offcanvas.

### The loading curtain is not part of the calculation

`loadingBody` is above everything by decision, not by oversight: the curtain
exists to keep the operator from navigating, clicking a save button twice or
opening another modal while an operation runs. A curtain that yielded to a dialog
would let exactly those clicks through.

The price is real: a dialog raised while the curtain is up is born **underneath**
it, unreadable and unable to receive a click — and with `await` that becomes a
dead screen, because the `finally` that would hide the curtain only runs once the
operator answers.

The library does **not** resolve this on the caller's behalf. A component
reaching into another component's state and dismissing it is a side effect nobody
asked for, and it would unblock the page in the middle of the very operation the
curtain is there to protect. Hiding the curtain where the operation ends is the
application's call; `LiSimpleLoading.hideAll()` is there for anyone who wants to
enforce that in one place.

### The one thing that does go above the curtain: `LiTargetAlert`

There is exactly one layer above `loadingBody`, and it is `targetAlert` (500100).
`LiTargetAlert` is a contextual error panel pinned to an element, and it is what
*replaces* a curtain that failed — the load ended badly and the panel says so.
Underneath the curtain it would be invisible, and the operator would be left
watching a spinner that never stops, which is the very failure the ordering
exists to prevent.

```dart
class MinhaTelaComponent implements OnDestroy {
  // One instance per SCREEN — `show` hides the previous panel first, so the
  // same instance serves every attempt that fails here. This is the opposite
  // of LiSimpleLoading, which is created per operation.
  final LiTargetAlert _erroDaLista = LiTargetAlert();

  @ViewChild('areaDaLista')
  html.Element? areaDaLista;

  Future<void> carregar() async {
    final loading = LiSimpleLoading()..showOnBody();
    try {
      _erroDaLista.hide();
      itens = await servico.listar();
    } catch (e) {
      loading.hide();            // curtain out, panel in
      _erroDaLista.show(
        target: areaDaLista,
        title: 'Não foi possível carregar a lista',
        message: 'Verifique a conexão e tente de novo.',
        detail: e.toString(),    // collapsed: it is what goes into a ticket
        onRetry: carregar,
      );
    } finally {
      loading.hide();
    }
  }

  @override
  void ngOnDestroy() => _erroDaLista.hide();
}
```

`onAction` adds a second button for the case where the error has a known fix that
lives somewhere else — "Open mappings", "Go to step 4" — so the operator is not
left reading what to do and then hunting for where to do it. Both buttons hide
the panel before running the callback, because the callback usually starts a new
load, and its curtain would otherwise be born underneath the panel. Without a
`target` the panel covers the page (`position: fixed`); with one it is appended
inside the target and follows it on scroll and resize, which is why `hide()`
belongs in `ngOnDestroy` — it is what cancels those subscriptions and the
`ResizeObserver`.

### The defect the measurement turned up

`resolveModalAwarePortalOptions` discarded a `baseFloatingZIndex` **lower** than
`baseHostZIndex`: only a positive delta survived. The datatable column menu asked
for host 10000 and floating 1080 and got 10000 for both — that second argument did
nothing at that call site. The distance between host and floating panel is now
kept in either direction.

### What a consumer may notice

- `li-toast-stack` and `li-notification-toast` now sit **above** the dialog and
  the alert instead of tying with them;
- `li-offcanvas` now sits **under** the modal — but follows the anchored rule
  too: opened while a modal, dialog or alert is already up, it resolves its
  z-index on the spot and clears it (see below);
- `liDropdown` with `container="body"` and `li-popover` joined the scale: the
  first pinned its wrapper at 1055, under any modal, so a menu opened inside a
  modal could not be seen; the second ran a scan of its own that only knew
  `li-modal`;
- the former fixed-`10000` group resolves its z-index when it opens, so it comes
  above the modal, dialog or alert that owns it and stops floating over unrelated
  ones.

Applications that already pinned their own values through the parameters these
components accept are unaffected.

### The offcanvas opened from inside a modal

On the scale the offcanvas (1150) sits under the modal (1200): an offcanvas is
navigation, a modal is a task. That is what Bootstrap 5 does — `.offcanvas` at
1045, `.modal` at 1055 — and an offcanvas opened while a modal is up is born
behind it. PrimeNG and Angular's CDK do the opposite: opening order wins, and
whoever opens last is on top.

`limitless_ui` went with the second rule, for a practical reason: the only way
to open an offcanvas while a modal is up is from inside that modal, and nobody
wants it born behind — the modal's backdrop would not even let it be closed.
The offcanvas is born at 1150, but if something blocking is up when it opens it
resolves its z-index through `LiOverlayStack.resolve` like any anchored overlay
and clears it. A modal opened afterwards, from inside the offcanvas, still lands
on top, because the modal stack starts higher.

The node that carries the z-index is the shell, `.li-offcanvas-shell`, which got
a `data-status` to be listed in `LiOverlayStack.blockingSelectors`. The selector
first written for that list, `.li-offcanvas[data-status="open"]`, named a class
the component never had — the lab on the **Overlay layers** page showed a
`li-select` opened inside the offcanvas at 1056, under it.

### The combination lab

The example app's **Overlay layers** page mounts the same kit — every anchored
overlay in the library plus the blocking ones fired from inside a container —
on the page, inside a modal, inside a second stacked modal, inside an offcanvas
and inside a modal opened over an offcanvas. Each instance measures what
`LiOverlayStack.resolve` returns from there and names the blocking container
around it. The E2E `ui_test/e2e/overlay_layers_test.dart` runs the whole matrix
in Chrome: it opens every overlay inside every container and checks with
`elementFromPoint` that the panel is the thing on top. The unit-level version,
with `ngtest`, is `test/core/overlay_stacking_in_containers_test.dart`: it mounts
the real components and reads the z-index each one writes — every case there was
a defect seen in the lab first.

It is what surfaced the rest of this release: `li-typeahead` opening its popup
in `ngOnInit` (with `openOnFocus`, an empty term is already a search),
`li-dropdown-menu` crashing the tab when `options` came from a getter (a new
list on every change detection, the `ngFor` rebuilding the items, popper's
observer answering each rebuild with a relayout), and `li-date-range-picker`
leaving the screen inside a right-hand offcanvas, because popper 1.3.0 also
clipped the panel by the reference's overflow ancestors.

### The narrated loading without a card

`LiNarratedFullScreenLoading` got a `presentation`. The default, `card`, is
what was there: spinner, title, message and track on a card with a shadow.
`plain` draws only the title, message and track straight on the blurred
backdrop — the look SALI had before it moved to this library, where the
overlay reads as a veil over the page rather than a dialog in front of it.

```dart
// At one call site:
LiNarratedFullScreenLoading(
  title: 'Loading attachment',
  messages: const ['Reading the selected file...'],
  presentation: LiNarratedLoadingPresentation.plain,
).showOnBody();

// Or for the whole application, from main():
LiNarratedFullScreenLoading.defaultPresentation =
    LiNarratedLoadingPresentation.plain;
```

### Running the E2E against the release build

`webdev serve` compiles with DDC and serves hundreds of modules; a page load
takes seconds, and Puppeteer opens a fresh browser per test.
`tool/serve_example.dart` serves the release build (`build_runner build --release`) from
memory, pre-gzipped:

```bash
cd example && dart run build_runner build --release --output web:build --delete-conflicting-outputs && cd ..
dart run tool/serve_example.dart --dir example/build --port 8081
RUN_EXAMPLE_E2E=true UI_EXAMPLE_BASE_URL=http://127.0.0.1:8081 dart test ui_test/e2e/ -j 1
```

## The datatable layout loop in `1.0.0-dev.41`

SALI's **Protocolo > Acompanhamento Especial** screen froze at 110% browser zoom: the table flickered without stopping, around 30 redraws a second, and the page became unusable. At 100% and at 125% nothing happened.

### The cycle

`li-datatable` with `[responsiveAutoHideColumns]="true"` measures the available space on every draw and hides the lowest-priority column when the columns do not fit. The next draw measures again, and that is where the cycle closes:

1. The columns overflow the available space by a few pixels. Auto-hide hides one.
2. Without that column the table gets shorter. The page gets shorter with it and the **vertical scrollbar retracts**.
3. Without the scrollbar the container gains back the ~16px it occupied. Now every column fits.
4. Auto-hide restores the hidden column. The table grows, the scrollbar returns, and step 1 starts over.

No event is needed to keep this alive: each draw schedules two measurement passes (`postRenderSync` and `responsiveAutoHideSync`), and any measurement that differs from the last schedules another draw. The chain feeds itself, frame by frame.

The cycle only exists in a narrow band — when the columns' overflow is **smaller than the scrollbar's width**. With a large overflow the columns stay hidden in both states; with room to spare they fit in both. That is why only 110% zoom exposed it: it put the screen exactly in that band. On the example page the band runs from 632px to 640px of container width; outside it the layout converges on its own.

### The fix

Three layers, from the cause to the safety net.

**1. Hysteresis in auto-hide.** The threshold is no longer symmetric: a column disappears as soon as it overflows, but only comes back when there is `DatatableResponsiveController.autoHideRestoreMargin` (24px) to spare. Since the scrollbar hands back ~16px, that gain alone no longer undoes the decision — and the cycle does not close.

```dart
// datatable_responsive_controller.dart
final fitWidth = _autoHiddenColumnKeys.isEmpty
    ? availableWidth
    : _restoreThreshold(availableWidth); // availableWidth - 24
```

The margin never exceeds half the container, otherwise on a very narrow container it would eat the whole budget and hide everything.

**2. A stable measured width.** `getBoundingClientRect().width` drifts in its last decimals at fractional zoom (110%, 125%), and the comparison was `!=` between doubles — every frame looked like a new layout and forced a redraw. The width is now rounded, and differences below half a pixel return the previous value instead of a new one, so the baseline does not slide half a pixel per frame until it crosses the epsilon.

**3. A reflow guard.** After 8 consecutive responsive redraws — counted within a 1s window, because a quiet frame in the middle of a loop is not convergence — the datatable stops measuring and keeps the last layout. Only a real event re-arms it: a window `resize`, new `data` or `settings`, a grid-mode switch, a column toggled by hand, or the container itself changing width. This is the safety net: no CSS arrangement can freeze the screen any more, even one carrying a cycle the hysteresis does not cover.

The guard emits `responsiveReflow.suspended`, `responsiveReflow.containerChanged` and `responsiveReflow.resumed` on the instrumentation stream (`[debugInstrumentation]="true"`), so you can see when it acts.

### The container is now observed

A window `resize` misses every container that resizes on its own — a sidebar collapsing, a card changing size, the page scrollbar coming and going. The datatable used to re-measure only after a draw, so a container that shrank kept the wrong columns until something else happened to redraw it. And while the guard held the chain nothing was drawn, therefore nothing was measured: the table could sit in the wrong layout indefinitely.

A `ResizeObserver` now watches the container. Two traps showed up on the way, and both are covered by tests:

**The target cannot be the host.** `li-datatable` is a custom element with no `display` of its own — neither the component's SCSS nor the theme's `all.css` declares one — so it computes to `inline`, and a `ResizeObserver` reports nothing for a non-replaced inline box. It would sit there silent. What gets observed is the scroll container, which is block-level and is the very element the measurement reads. Since `*ngIf` swaps the table and grid viewports, the target is re-checked after every draw.

**The zone.** `dart:html` builds its `ResizeObserver` with `convertDartClosureToJS` and **no** `_wrapZone`, unlike every event stream it exposes. The callback arrives in the root zone, outside Angular, where `markForCheck` marks nothing. Worse: `requestAnimationFrame` captures `Zone.current` when it is called, so a frame scheduled from inside that callback would inherit the wrong zone too. The zone is captured when the observer is created, where it is still Angular's, and the work is handed back into it with `runGuarded`:

```dart
final angularZone = Zone.current;
_containerResizeObserver = ResizeObserver(
  (List<dynamic> entries, ResizeObserver observer) {
    angularZone.runGuarded(_scheduleContainerResizeSync);
  },
);
```

Height-only changes are discarded — rows expanding, content arriving, none of which changes which columns fit — and the observer's deliveries are collapsed into one measurement per frame.

### How columns are measured now

Two field findings changed how auto-hide measures widths.

**Measuring the rendered table does not work.** A hidden column is not in the layout — measuring it there yields zero, and zero enters the calculation as "takes no space", restoring the column too early and bringing back the horizontal scrollbar. A visible column with hidden neighbours stretches to fill the gap — measuring it there inflates the total, and auto-hide starts hiding columns that fit (that is what ate one column per tab switch). There is no moment when the rendered table shows every column at its minimum size.

The solution is DataTables Responsive's own (`_resizeAuto`): clone the table, bring every column back into flow, and measure the clone inside a 1×1px `overflow: hidden` holder with `width: auto` — with no room to stretch, each column shrinks to the true minimum its content allows, and all of them are read in one pass, in one state. Two details bit:

- Hiding a column applies **three** classes (`hide`, `datatable-mobile-hidden`, `dtr-hidden`). Removing only the first left the others holding `display: none`, and the column still measured zero.
- The clone must drop the collapsed-mode classes (`collapsed`, `dtr-inline`): it represents the all-visible state, which by definition is not the collapsed one — and keeping them dragged in the theme's `nowrap`, nearly doubling the measured total.

**The theme forbids wrapping on mobile.** At its breakpoints (576/768/992px), `all.css` sets `white-space: nowrap` on every cell of `.datatable-scroll` — the Limitless pattern of "on a phone the table scrolls horizontally". Responsive mode does the opposite: wrap, hide by priority, never scroll. With the theme's `nowrap` in force, each column measured its full text on one line, auto-hide concluded almost nothing fit, and the table collapsed to one or two columns with empty space beside them — 5 columns at 810px dropped to 2 at 710px, exactly at the 768 breakpoint.

The scroll container now carries `datatable-scroll--responsive` whenever auto-hide or collapse is on, and the component stylesheet restores `white-space: normal` there. Per-column `DatatableCol.nowrap` is inline style and unaffected; fixed-layout ellipsis rules still win; and tables using the theme's horizontal-scroll pattern are untouched. Measured on the example page, the 5→2 jump became 5→4→3, with no horizontal scrollbar at any of the twelve widths swept.

One note on a symptom that is **not** a bug: switching tabs (or pages) can shift columns by a few pixels even with identical headers. That is `table-layout: auto` — width distribution depends on the content of every visible row, and different row sets settle differently. Measured on the same tab, changing only the page: `assunto` went from 148.1px to 142.3px.

### The two responsive mechanisms, and what each one measures

It is worth knowing there are two, because they answer different questions:

| | question | measures |
|---|---|---|
| `responsiveAutoHideColumns` | "do the columns fit?" | the container |
| `responsiveCollapse` | "am I on mobile?" | the window (`window.innerWidth`) |

Auto-hide has always measured the container, and is now driven by a `ResizeObserver`. Collapse — the mode that hides columns marked `hideOnMobile` — decides from `window.innerWidth` against `responsiveCollapseMaxWidth`.

The difference shows up when the datatable has less room than the window suggests: inside a narrow modal, in a grid column, or with the application's sidebar open. On a 1920px screen with the container at 1350px, `innerWidth` is still 1920 and collapse does not engage, even with the table squeezed. Columns hidden by auto-hide still become row details as usual — no information is lost — but `hideOnMobile` is not honoured.

The application decides, through `responsiveCollapseByContainer`:

```html
<li-datatable
    [responsiveCollapse]="true"
    [responsiveCollapseByContainer]="true"
    [responsiveCollapseContainerMaxWidth]="991"
    [responsiveAutoHideColumns]="true">
</li-datatable>
```

With it on, collapse looks at the same space auto-hide looks at. The flag is opt-in on purpose: both readings are legitimate — a screen that fills the page really does want the window breakpoint — and flipping the default would change the layout of everything already using the library.

### On the application side: `scrollbar-gutter`

It is worth killing the cause at the source. `scrollbar-gutter: stable` on `html` reserves the scrollbar's space permanently, so it appearing or retracting stops moving the width of everything on the page:

```css
html {
    scrollbar-gutter: stable;
}
```

This does not replace the hysteresis — containers change size for other reasons, and a library does not get to dictate its consumer's CSS — but it removes the concrete trigger that froze the SALI screen. It is one line, and support is broad today.

### Where to see it working

The example app's **Loop de layout** page (`example/lib/src/pages/datatable_layout_loop/`) replicates the SALI screen — tabs, card, pagination, the same responsive inputs — and closes the same cycle through a width control and a switch that simulates the scrollbar. The counters show redraws per second, auto-hide changes, and which columns are hidden.

Measured there, with the browser at `deviceScaleFactor` 1.1 and the container at 636px: **90 redraws in 3s before the fix, 0 after**. `ui_test/e2e/datatable_layout_loop_test.dart` verifies this in a real browser.

## Responsive datatable, fixed columns and menus in `1.0.0-dev.40`

`li-datatable` already collapsed columns on narrow screens, but three details of that mode only showed up in real phone use — and one of them came from the way the Limitless theme declares its variables.

### Where the expand control lives

When columns collapse, the datatable has to put the expand control (the triangle) in some visible cell of the row. The old rule preferred the first column marked `responsiveAutoHideRequired` — a flag `DatatableActionColumn` sets to `true` by default, precisely so the actions never disappear into auto-hide.

The side effect was bad: on every table built with the declarative action column, the control landed **in the actions cell**. Since each action button calls `stopPropagation()` on click, the only part of the cell that still opened the row was the sliver of padding holding the triangle — a few pixels, right next to the buttons. On a phone it was nearly impossible to hit without firing an action by mistake.

The rule now matches DataTables' own `inline` mode: **first visible column**, skipping columns that declare themselves ineligible through the new `DatatableCol.responsiveControlEligible`:

```dart
/// Whether the column can host the responsive expand/collapse control.
///
/// Columns packed with interactive content — action columns above all — opt
/// out so the control never has to share its hit area with a button.
bool responsiveControlEligible = true;
```

`DatatableActionColumn` passes `false`. The control then lands on a data cell (typically the record number), and its full width becomes the hit area. To pick the cell by hand, `DatatableSettings.responsiveControlColumnKey` still takes priority over everything.

### `responsiveControlMode`: a column just for the control

Sharing the cell with content covers the common case but not every one: if the first column also holds a link or a clickable badge, the competition is back. That is what `DatatableResponsiveControlMode.column` is for, the equivalent of DataTables' `responsive.details.type: 'column'`:

```dart
DatatableSettings(
  colsDefinitions: columns,
  responsiveControlMode: DatatableResponsiveControlMode.column,
);
```

The datatable then renders a dedicated column, **ahead of the selection checkbox**, with a 2.75rem hit area (3rem on phones) centred on the cell. The column only exists while something is collapsed, so the table keeps its full width on desktop; the details row's `colspan` and the virtual-scroll spacers already account for it.

The cell keeps its native `cell` role — as DataTables does — and is keyboard reachable (`tabindex="0"`, Enter/Space), carrying `aria-expanded` and an accessible name from two new inputs:

```html
<li-datatable
  [settings]="settings"
  [data]="data"
  expandRowDetailsLabel="Show the remaining row data"
  collapseRowDetailsLabel="Hide the remaining row data">
</li-datatable>
```

### `responsiveDetailsTrigger`: what opens the details

By default only the control opens the details row, which leaves a click anywhere else in the row free for the screen's own `onRowClick` — opening the record, for instance. When the screen has no use for the row click, the whole row can become the hit area:

```dart
DatatableSettings(
  colsDefinitions: columns,
  responsiveDetailsTrigger: DatatableResponsiveDetailsTrigger.row,
);
```

Both modes coexist with `onRowClick`: in `row`, a row with **nothing** collapsed still reports through `onRowClick`, so desktop behaviour is unchanged — only a collapsed row trades the click for expansion. The pointer cursor shows even with `disableRowClick` set, because expanding is still available.

The two settings are independent: the dedicated column can run with `control` (the control is the only way in, and the row click stays with the screen) or with `row` (the dedicated column is just a more visible target, and the whole row opens too).

### The grey block behind a fixed column

A fixed cell (`fixedPosition`) needs an opaque background to occlude the columns passing under it during horizontal scrolling. That background used to be guessed:

```css
background-color: var(--card-bg, var(--body-bg, #fff));
```

The guess works inside a card and fails everywhere else. The Limitless theme declares `--card-bg` **inside its own `.card` rule**, not on `:root`:

```css
.card {
    --card-bg: var(--white);
    /* ... */
}
```

So the variable only exists in the scope of a `.card`. A table inside a `li-modal` has no `.card` ancestor, the chain falls through to `--body-bg` — `#f1f4f9` in the light theme — and the fixed column paints the page's grey over the modal's white. The same holds for `--modal-bg`, scoped to `.modal`, and for any other surface the theme resolves through a scoped variable.

That is why the fix does not swap one variable for another: the datatable walks up from its scroll container to the first ancestor that **actually paints** a background and publishes that colour as `--li-datatable-sticky-bg`, used by the fixed columns and the sticky header. Reading the painted colour is what makes this follow the theme instead of guessing at it: it lands on `--card-bg` in a card, `--modal-bg` in a modal, a `.bg-light` utility's colour where one is used, and the dark-mode values of all of them — without the datatable having to know which surface it was dropped into.

> Replaced in `1.0.0-dev.54`: the literal colour this script wrote did not follow a theme switch. The surface is now declared in CSS and the colour stays a reference to the theme; see "Background of the fixed datatable columns in `1.0.0-dev.54`".

To force a specific colour, set the variable:

```css
.my-screen li-datatable {
    --li-datatable-sticky-bg: var(--card-bg);
}
```

### Menus that do not fit the screen

The column-visibility menu, the export menu and the row action menu are portaled to the `body` when they open, and nothing capped their height: on a short screen the menu ran past the edge and the entries outside it were unreachable — the reported case being the column list's "Exibir tudo" button ending up above the top of the window.

All three are now fitted to the space available next to their trigger and scroll internally. The row action menu also gained placement fallbacks (it was pinned to `bottom-end` with no flip) and modal-aware stacking, so it no longer opens behind the modal that contains the table.

### Opening one overlay now closes the others

The reported case was the column list and a row's action menu sitting on screen together, but the problem applied to **every** overlay in the library.

All of them detected outside clicks in the *bubble* phase. A trigger that calls `stopPropagation()` on its own click is therefore invisible to any overlay already open — and both datatable menus do exactly that, the action menu because the click must not become a row click. Nothing closed anything.

Detection now goes through a single helper, `listenOutsideClick`, subscribing in the **capture** phase. Capture walks document → target ahead of bubbling, so the click is seen regardless of what the target does with propagation afterwards:

```dart
StreamSubscription<html.MouseEvent> listenOutsideClick(
  void Function(html.MouseEvent event) onClick,
) {
  return const html.EventStreamProvider<html.MouseEvent>('click')
      .forTarget(html.document, useCapture: true)
      .listen(onClick);
}
```

It covers `li-select`, `li-multi-select` (through `liClickOutside`), `li-treeview-select`, `li-tag-filter`, `li-typeahead`, `li-dropdown-menu`, `liDropdown` and its submenus, `li-date-picker`, `li-date-range-picker`, `li-time-picker`, `li-color-picker`, `li-popover`, `li-tooltip`, `li-simple-popover`, the sweet-alert popover, and the datatable's own menus.

Clicking an overlay's own trigger or panel is unchanged: every handler already started by asking "was the click inside me?", so running ahead of the target changes nothing — toggling from the trigger still toggles instead of closing and reopening.

The height fitting applies to every overlay in the library:

The height fitting applies to every overlay in the library: `constrainOverlayHeightToViewport` used to cancel itself out one layout pass after it applied — it measured the **already capped** height, concluded the panel fitted, and removed the cap, letting it overflow again. This affected `li-color-picker`, `li-date-picker`, `li-date-range-picker` and `li-time-picker` whenever the panel had no CSS-fixed height. The natural height is now taken from the element's `scrollHeight` when that is larger, so the decision is stable across passes.

### Where to see it running

On the `Dados > Datatable` page of the example app, the "Ações via DatatableActionColumn (Dart)" accordion carries a switch for `responsiveControlMode` and another for `responsiveDetailsTrigger` — narrow the window and toggle both live. The "Colunas fixadas dentro de um modal" accordion shows a fixed column over a modal's background.

## 1. What you are building

The target system has three packages:

```text
my_app/
  backend/
  frontend/
  core/
```

Each package has a clear purpose:

- `core`: shared contracts, DTOs, serialization helpers, generic filters, table response objects, shared exceptions, and low-level reusable models.
- `frontend`: AngularDart web application using `limitless_ui` and `essential_core`.
- `backend`: `shelf` REST API, route registration, middleware, database access, auth, and production bootstrap.

This separation solves a common problem in full-stack projects: frontend and backend drift apart when request and response contracts are duplicated manually. With a shared `core`, the same types can be reused in both layers.

## 2. Why this stack is strong

This stack is a good fit when you want:

- one language across the whole system;
- strongly typed request and response contracts;
- a clean separation between transport, domain logic, and persistence;
- a component-based frontend with real business UI widgets;
- a backend that stays explicit and debuggable instead of hiding too much behind framework magic.

What each piece contributes:

- `ngdart`: Angular-style component architecture for Dart in the browser.
- `ngforms`: AngularDart forms and value accessors.
- `ngrouter`: route definitions, navigation, and route guards.
- `limitless_ui`: reusable application UI such as datatables, selects, typeahead, modals, tabs, toasts, wizards, pagination, and more.
- `essential_core`: generic reusable models such as `Filters`, `DataFrame<T>`, and shared low-level contracts.
- `shelf`: a small and explicit HTTP transport layer.
- `shelf_router`: organized route mapping.
- `eloquent`: a SQL-oriented repository layer when you want a Laravel-style query builder in Dart.
- `get_it`: pragmatic dependency injection and service registration.

The result is a stack that remains understandable even as the application grows.

## 3. Recommended monorepo structure

Start with this layout:

```text
my_app/
  backend/
    bin/
    lib/
    test/
    pubspec.yaml
  frontend/
    web/
    lib/
    test/
    build.yaml
    dart_test.yaml
    pubspec.yaml
  core/
    lib/
    test/
    pubspec.yaml
```

As the application grows, evolve to:

```text
my_app/
  backend/
    bin/server.dart
    lib/src/
      shared/
        app_config.dart
        bootstrap.dart
        routes.dart
        middleware/
        di/
        extensions/
      modules/
        projects/
          projects_routes.dart
          controllers/
          repositories/
          services/
        users/
          users_routes.dart
          controllers/
          repositories/
          services/
    test/
  frontend/
    web/
      main.dart
      index.html
      style.scss
    lib/src/
      app/
      routes/
      shared/
        di/
        services/
        guards/
        components/
        pipes/
        directives/
      modules/
        dashboard/
        projects/
        users/
    test/
  core/
    lib/
      src/
        dto/
        models/
        filters/
        exceptions/
        utils/
      core.dart
    test/
```

That layout maps cleanly to ownership boundaries and is easy to scale.

## 4. Step-by-step package setup

Create the three packages and wire them together.

Recommended order:

1. Create `core` first.
2. Add shared DTOs and filters.
3. Create `backend` and depend on `core`.
4. Create `frontend` and depend on `core`, `limitless_ui`, and `essential_core`.
5. Add one vertical slice end to end before expanding to more modules.

The first vertical slice is more valuable than scaffolding ten empty modules. A slice such as `projects` or `users` forces you to validate the shared DTO shape, backend route design, repository API, frontend service design, AngularDart route integration, `limitless_ui` page composition, and test strategy.

## 5. Designing the shared `core` package

The shared `core` package is one of the most important structural decisions in this architecture.

It should contain:

- DTOs that go over HTTP;
- lightweight domain models safe for both frontend and backend;
- serialization contracts;
- typed API errors;
- reusable filters;
- paginated or tabular response wrappers;
- utilities that are not browser-only or server-only.

It should not contain:

- `dart:html`;
- `dart:io`;
- direct database code;
- AngularDart components;
- `shelf` request/response objects;
- backend-only config or frontend-only browser helpers.

Example `core/pubspec.yaml`:

```yaml
name: my_app_core
description: Shared contracts for frontend and backend.
version: 1.0.0

environment:
  sdk: ^3.6.0

dependencies:
  essential_core: ^1.2.0

dev_dependencies:
  test: ^1.25.9
```

Example DTO:

```dart
class ProjectDto {
  final int? id;
  final String name;
  final String status;
  final DateTime? createdAt;

  ProjectDto({
    this.id,
    required this.name,
    required this.status,
    this.createdAt,
  });

  factory ProjectDto.fromMap(Map<String, dynamic> map) {
    return ProjectDto(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      status: map['status'] as String? ?? '',
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'status': status,
        'createdAt': createdAt?.toIso8601String(),
      };
}
```

Example typed API problem:

```dart
class ApiProblem {
  final int status;
  final String title;
  final String detail;

  ApiProblem({
    required this.status,
    required this.title,
    required this.detail,
  });

  factory ApiProblem.fromMap(Map<String, dynamic> map) {
    return ApiProblem(
      status: map['status'] as int? ?? 500,
      title: map['title'] as String? ?? 'Unexpected error',
      detail: map['detail'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'status': status,
        'title': title,
        'detail': detail,
      };
}
```

Example export barrel:

```dart
library my_app_core;

export 'src/dto/project_dto.dart';
export 'src/exceptions/api_problem.dart';
```

## 6. Frontend package setup

Example `frontend/pubspec.yaml`:

```yaml
name: my_app_frontend
publish_to: none

environment:
  sdk: ^3.6.0

dependencies:
  ngdart: 8.0.0-dev.4
  ngforms: 5.0.0-dev.3
  ngrouter: 4.0.0-dev.3
  limitless_ui: ^1.0.0-dev.10
  essential_core: ^1.2.0
  my_app_core:
    path: ../core

dev_dependencies:
  build_runner: ^2.4.12
  build_test: ^2.2.2
  build_web_compilers: ^4.0.11
  ngtest: ^5.0.0-dev.3
  test: ^1.25.9
  sass_builder: ^2.2.1
```

If you are developing against a local checkout of `limitless_ui`:

```yaml
dependencies:
  limitless_ui:
    path: ../limitless_ui
```

Why these dependencies are grouped this way:

- AngularDart runtime packages go in `dependencies`.
- Browser build and test tools go in `dev_dependencies`.
- `sass_builder` remains a development dependency for the application root because the app is compiling its own Sass.

## 7. Frontend entry point and root app

Minimal entry point:

```dart
import 'package:ngdart/angular.dart';
import 'package:my_app_frontend/src/app/app_component.template.dart' as ng;

void main() {
  runApp(ng.AppComponentNgFactory);
}
```

If you need locale setup, global DI, or app configuration, do that here before calling `runApp`.

Example with locale initialization:

```dart
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:ngdart/angular.dart';
import 'package:my_app_frontend/src/app/app_component.template.dart' as ng;
import 'package:my_app_frontend/src/shared/di/di.dart';

Future<void> main() async {
  await initializeDateFormatting('en_US');
  Intl.defaultLocale = 'en_US';
  runApp(ng.AppComponentNgFactory, createInjector: injector);
}
```

Root component:

```dart
import 'package:ngdart/angular.dart';
import 'package:ngrouter/ngrouter.dart';
import 'package:my_app_frontend/src/routes/app_routes.dart';

@Component(
  selector: 'my-app',
  templateUrl: 'app_component.html',
  styleUrls: ['app_component.css'],
  directives: [coreDirectives, RouterOutlet],
  exports: [AppRoutes],
)
class AppComponent {}
```

Template:

```html
<router-outlet [routes]="AppRoutes.all"></router-outlet>
```

That is intentionally small. Keep the root component thin and move real business UI into route pages or shell components.

## 8. AngularDart routing for real applications

For non-trivial AngularDart applications, use explicit `RouteDefinition` objects and generated component factories.

Example route registry:

```dart
import 'package:ngrouter/ngrouter.dart';
import 'package:my_app_frontend/src/pages/dashboard/dashboard_page.template.dart'
    as dashboard_template;
import 'package:my_app_frontend/src/pages/projects/projects_page.template.dart'
    as projects_template;
import 'package:my_app_frontend/src/pages/not_found/not_found_page.template.dart'
    as not_found_template;

class AppRoutes {
  static final dashboard = RouteDefinition(
    routePath: RoutePath(path: 'dashboard'),
    component: dashboard_template.DashboardPageNgFactory,
    useAsDefault: true,
  );

  static final projects = RouteDefinition(
    routePath: RoutePath(path: 'projects'),
    component: projects_template.ProjectsPageNgFactory,
  );

  static final notFound = RouteDefinition(
    routePath: RoutePath(path: 'not-found'),
    component: not_found_template.NotFoundPageNgFactory,
  );

  static final all = <RouteDefinition>[
    dashboard,
    projects,
    notFound,
    RouteDefinition.redirect(path: '.+', redirectTo: 'not-found'),
  ];
}
```

Why this pattern is preferable:

- route ownership stays explicit;
- build-time generated factories remain visible and debuggable;
- large applications can segment route maps by module;
- it works cleanly with guards and nested route shells.

## 9. Dependency injection on the frontend

As the application grows, do not instantiate services manually inside components. Use AngularDart dependency injection or an application injector factory.

Typical frontend DI responsibilities:

- API client;
- auth service;
- feature services;
- route hooks;
- app config.

Example injector:

```dart
import 'package:ngdart/angular.dart';
import 'package:ngrouter/ngrouter.dart';
import 'package:my_app_frontend/src/shared/guards/auth_guard.dart';
import 'package:my_app_frontend/src/shared/services/api_client.dart';
import 'package:my_app_frontend/src/modules/projects/services/project_service.dart';

@GenerateInjector([
  ClassProvider(ApiClient),
  ClassProvider(ProjectService),
  ClassProvider(RouterHook, useClass: AuthGuard),
])
final InjectorFactory injector = self.injector$Injector;
```

## 10. Styling and Sass in AngularDart

AngularDart components should point to generated `.css` files in `styleUrls`, even when the actual source is `.scss`.

Example:

```dart
@Component(
  selector: 'projects-page',
  templateUrl: 'projects_page.html',
  styleUrls: ['projects_page.css'],
)
class ProjectsPage {}
```

Actual file on disk:

```text
projects_page.scss
```

AngularDart consumes CSS at component compilation time. `sass_builder` generates the CSS from your SCSS. Keeping `.scss` directly in `styleUrls` is the wrong pattern for this toolchain.

Example frontend `build.yaml`:

```yaml
targets:
  $default:
    builders:
      ngdart:
        generate_for:
          exclude:
            - "web/assets/**"
            - "web/scrollbar.css"
```

## 11. Building serious UI with `limitless_ui`

`limitless_ui` becomes most valuable when you treat it as an application-level toolkit rather than a bag of isolated widgets.

Common patterns:

- `li-datatable` for index pages;
- `li-select`, `li-multi-select`, and `li-typeahead` for forms;
- `li-color-picker` for color, branding, and appearance settings;
- `li-modal` or `li-offcanvas` for edit flows;
- `li-toast` and `LiToastService` for feedback;
- `li-pagination` and `Filters` for paginated data.

When documenting or presenting this UI layer, prefer the actual component name `li-color-picker`. It may be inspired by classic color-picker interactions, but the public API and behavior belong to `limitless_ui`.

Example page component:

```dart
import 'package:essential_core/essential_core.dart';
import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:my_app_core/my_app_core.dart';
import 'package:my_app_frontend/src/modules/projects/services/project_service.dart';

@Component(
  selector: 'projects-page',
  templateUrl: 'projects_page.html',
  styleUrls: ['projects_page.css'],
  directives: [coreDirectives, LiDatatableComponent],
)
class ProjectsPage implements OnInit {
  final ProjectService _service;

  ProjectsPage(this._service);

  final Filters filters = Filters(limit: 10, offset: 0);

  late final DatatableSettings settings = DatatableSettings(
    colsDefinitions: <DatatableCol>[
      DatatableCol(key: 'name', title: 'Name', sortingBy: 'name', enableSorting: true),
      DatatableCol(key: 'status', title: 'Status', sortingBy: 'status', enableSorting: true),
    ],
  );

  DataFrame<ProjectDto> frame = DataFrame<ProjectDto>(
    data: const [],
    totalRecords: 0,
  );

  bool loading = false;
  String? errorMessage;

  @override
  Future<void> ngOnInit() async {
    await load();
  }

  Future<void> load() async {
    loading = true;
    errorMessage = null;
    try {
      frame = await _service.list(filters);
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      loading = false;
    }
  }
}
```

## 12. Frontend API client design

Do not let components call `http.get` directly. Centralize transport rules.

Your API client should usually handle:

- base URL construction;
- auth headers;
- JSON decoding;
- typed error conversion;
- multipart requests when needed.

Example base client:

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:my_app_core/my_app_core.dart';

class ApiClient {
  final String baseUrl;

  ApiClient(this.baseUrl);

  Uri uri(String path, {Map<String, dynamic>? queryParameters}) {
    return Uri.parse('$baseUrl$path').replace(
      queryParameters: queryParameters?.map(
        (k, v) => MapEntry(k, v?.toString()),
      ),
    );
  }

  Future<Map<String, String>> authHeaders() async {
    return {'Content-Type': 'application/json'};
  }

  Never _throwForError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        throw ApiProblem.fromMap(decoded);
      }
    } catch (_) {}

    throw ApiProblem(
      status: response.statusCode,
      title: 'HTTP error',
      detail: response.body,
    );
  }

  Future<dynamic> getJson(String path,
      {Map<String, dynamic>? queryParameters}) async {
    final response = await http.get(
      uri(path, queryParameters: queryParameters),
      headers: await authHeaders(),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    }
    _throwForError(response);
  }
}
```

Feature service:

```dart
import 'package:essential_core/essential_core.dart';
import 'package:my_app_core/my_app_core.dart';
import 'package:my_app_frontend/src/shared/services/api_client.dart';

class ProjectService {
  final ApiClient _api;

  ProjectService(this._api);

  Future<DataFrame<ProjectDto>> list(Filters filters) async {
    final json = await _api.getJson(
      '/api/projects',
      queryParameters: filters.getParams(),
    );
    return DataFrame<ProjectDto>.fromMapWithFactory(
      json,
      (map) => ProjectDto.fromMap(map),
    );
  }
}
```

## 13. Backend package setup

Example `backend/pubspec.yaml`:

```yaml
name: my_app_backend
publish_to: none

environment:
  sdk: ^3.6.0

dependencies:
  shelf: ^1.4.1
  shelf_router: ^1.1.4
  shelf_cors_headers: ^0.1.5
  eloquent: ^3.4.3
  get_it: ^8.0.3
  essential_core: ^1.2.0
  my_app_core:
    path: ../core

dev_dependencies:
  test: ^1.25.9
```

`shelf` does not force a heavy framework structure on you, so you need to define the right structure yourself. That is an advantage when used carefully.

## 14. Backend startup and multi-isolate bootstrap

This backend structure shows the right idea for a production-capable Dart server:

- parse command-line arguments;
- configure the app once per isolate;
- spawn multiple isolates when desired;
- use `shared: true` so all isolates can listen on the same port;
- keep shared mutable state outside process memory.

Example `bin/server.dart`:

```dart
import 'package:args/args.dart';
import 'package:my_app_backend/src/shared/bootstrap.dart';

Future<void> main(List<String> args) async {
  final parser = ArgParser()
    ..addOption('address', abbr: 'a', defaultsTo: '0.0.0.0')
    ..addOption('port', abbr: 'p', defaultsTo: '8080')
    ..addOption('isolates', abbr: 'j', defaultsTo: '1');

  final parsed = parser.parse(args);

  await configureServer(
    parsed['address'] as String,
    int.parse(parsed['port'] as String),
    int.parse(parsed['isolates'] as String),
  );
}
```

## 15. Middleware pipeline design

A professional `shelf` app should push cross-cutting behavior into middleware instead of duplicating it in controllers.

Typical middleware concerns:

- request logging;
- CORS;
- exception-to-response mapping;
- authentication;
- database connection injection.

Example exception middleware:

```dart
import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:my_app_core/my_app_core.dart';

Middleware exceptionMiddleware() {
  return (innerHandler) {
    return (request) async {
      try {
        return await innerHandler(request);
      } on ApiProblem catch (e) {
        return Response(
          e.status,
          body: jsonEncode(e.toMap()),
          headers: {'content-type': 'application/json'},
        );
      } catch (e) {
        final problem = ApiProblem(
          status: 500,
          title: 'Internal server error',
          detail: e.toString(),
        );
        return Response.internalServerError(
          body: jsonEncode(problem.toMap()),
          headers: {'content-type': 'application/json'},
        );
      }
    };
  };
}
```

## 16. Route modularization

Do not place the entire API in one route file.

Recommended layout:

```text
backend/lib/src/
  shared/
    routes.dart
  modules/
    projects/
      projects_routes.dart
      controllers/project_controller.dart
      repositories/project_repository.dart
```

Top-level route registry:

```dart
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:my_app_backend/src/modules/projects/projects_routes.dart';

void registerRoutes(Router app) {
  app.get('/', (Request request) => Response.ok('my_app'));
  app.mount('/api/projects', projectsRoutes());
}
```

## 17. Dependency injection in the backend

Using `get_it` here is a pragmatic and effective choice for a modular Dart backend.

Example:

```dart
import 'package:eloquent/eloquent.dart';
import 'package:get_it/get_it.dart';
import 'package:my_app_backend/src/db/database_service.dart';
import 'package:my_app_backend/src/modules/projects/repositories/project_repository.dart';

final ioc = GetIt.instance;

void setupDependencies() {
  if (!ioc.isRegistered<DatabaseService>()) {
    ioc.registerSingleton(DatabaseService());
  }

  if (!ioc.isRegistered<ProjectRepository>()) {
    ioc.registerFactory<ProjectRepository>(
      () => ProjectRepository(ioc<Connection>()),
    );
  }
}
```

Important multi-isolate rule: each isolate has its own registration state, connections, and services.

## 18. Database access with `eloquent`

`eloquent` is useful when you want SQL-backed business applications, a query builder instead of hand-assembled SQL, explicit repository boundaries, and connection pooling in one place.

Example repository:

```dart
import 'package:eloquent/eloquent.dart';
import 'package:my_app_core/my_app_core.dart';

class ProjectRepository {
  final Connection connection;

  ProjectRepository(this.connection);

  Future<List<ProjectDto>> findAll() async {
    final rows = await connection.table('projects').get();
    return rows
        .map((row) => ProjectDto.fromMap(Map<String, dynamic>.from(row)))
        .toList();
  }
}
```

## 19. Request flow end to end

One healthy way to reason about the system is to follow one request:

1. User opens `/projects` in the AngularDart app.
2. AngularDart router activates `ProjectsPage`.
3. `ProjectsPage` calls `ProjectService.list(filters)`.
4. `ProjectService` uses the shared API client.
5. API client sends `GET /api/projects`.
6. `shelf` pipeline receives the request.
7. Middleware runs.
8. Router dispatches to the feature route.
9. Controller invokes the repository.
10. Repository queries the database.
11. JSON response returns to the browser.
12. AngularDart binds the result to `li-datatable`.

## 20. Testing strategy

You need separate testing layers for separate risks.

### `core`

Test DTO serialization, filters, utilities, and shared errors.

### Frontend

Test AngularDart components with `ngtest`, browser behavior with `build_runner test`, and route/form interactions.

Example `frontend/dart_test.yaml`:

```yaml
platforms:
  - chrome
timeout: 2x
```

Useful frontend test commands:

```bash
dart run build_runner test -- -p chrome -j 1
```

If you are working on a component library like `limitless_ui`, keep pure Dart VM tests separate from AngularDart browser tests. A practical split is:

```bash
dart test test/currency_input_formatter_test.dart test/lite_xlsx_test.dart test/tine_pdf_test.dart test/treeview/treeview_settings_test.dart
dart run build_runner test -- -p chrome -j 1
```

On Windows, set `CHROME_EXECUTABLE` to the local Chrome path if browser-test discovery fails.

### Backend

Test middleware behavior, repository logic, route/controller integration, and request-to-response behavior with a real test handler.

## 21. Build and development workflow

A productive daily workflow:

1. Run backend in one terminal.
2. Run AngularDart build/watch or serve in another.
3. Keep shared DTOs in `core`.
4. Add backend contract first.
5. Implement frontend service second.
6. Bind UI third.
7. Add tests immediately after the first working path.

Typical backend command:

```bash
dart run bin/server.dart --address 0.0.0.0 --port 8080 --isolates 4
```

Typical frontend command:

```bash
dart run webdev serve web:8081 --auto refresh --hostname 0.0.0.0 -- --delete-conflicting-outputs
```

The trailing `-- --delete-conflicting-outputs` is forwarded to `build_runner` when generated outputs are stale.

```bash
dart run build_runner build --delete-conflicting-outputs
```

## 22. Production deployment guidance

For production:

- build the AngularDart app to static assets;
- serve those assets behind Nginx or another reverse proxy;
- run the `shelf` API as a separate process;
- terminate TLS at the proxy;
- scale the backend with multiple isolates.

Do not rely on in-memory shared mutable state in a multi-isolate environment.

## 23. Common mistakes to avoid

- Putting shared DTOs in the frontend package instead of `core`.
- Calling raw HTTP directly from AngularDart components.
- Building the backend as one flat route file.
- Mixing SQL, validation, and HTTP response formatting in one controller method.
- Treating Dart isolates as shared-memory threads.
- Referencing `.scss` directly in AngularDart `styleUrls`.
- Rebuilding UI primitives that `limitless_ui` already provides.

## 24. Minimal starter blueprint

If you want the shortest viable structure that still scales later, start here:

```text
my_app/
  core/
    lib/
      src/dto/
      src/exceptions/
      core.dart
  backend/
    bin/server.dart
    lib/src/shared/bootstrap.dart
    lib/src/shared/routes.dart
    lib/src/shared/middleware/
    lib/src/modules/projects/
  frontend/
    web/main.dart
    web/index.html
    lib/src/app/
    lib/src/routes/
    lib/src/modules/projects/
    lib/src/shared/services/
```

## 25. Final recommendation

If you are building a serious Dart full-stack system today with AngularDart, the most defensible architecture is:

- `core` for shared contracts;
- AngularDart + `limitless_ui` on the frontend;
- `shelf` + `shelf_router` + middleware on the backend;
- `eloquent` for structured relational persistence when useful;
- multiple isolates in production instead of a single giant isolate.

That architecture is substantially more maintainable than a flat all-in-one package.

## 26. Full `projects` CRUD example with real file layout

The fastest way to validate the whole stack is to implement a complete `projects` module.

Recommended file layout:

```text
my_app/
  core/
    lib/src/dto/project_dto.dart
    lib/core.dart
  backend/
    lib/src/modules/projects/
      projects_routes.dart
      controllers/project_controller.dart
      repositories/project_repository.dart
    test/projects/
      projects_routes_test.dart
  frontend/
    lib/src/modules/projects/
      pages/projects_page.dart
      pages/projects_page.html
      pages/projects_page.scss
      components/project_form_component.dart
      components/project_form_component.html
      components/project_form_component.scss
      services/project_service.dart
```

### Shared DTO

`core/lib/src/dto/project_dto.dart`

```dart
class ProjectDto {
  final int? id;
  final String name;
  final String status;
  final DateTime? createdAt;

  ProjectDto({
    this.id,
    required this.name,
    required this.status,
    this.createdAt,
  });

  factory ProjectDto.fromMap(Map<String, dynamic> map) {
    return ProjectDto(
      id: map['id'] as int?,
      name: map['name'] as String? ?? '',
      status: map['status'] as String? ?? 'draft',
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'status': status,
        'createdAt': createdAt?.toIso8601String(),
      };
}
```

### Database table

Example PostgreSQL table:

```sql
create table projects (
  id bigserial primary key,
  name varchar(180) not null,
  status varchar(40) not null default 'draft',
  created_at timestamp not null default now()
);
```

### Repository

`backend/lib/src/modules/projects/repositories/project_repository.dart`

```dart
import 'package:eloquent/eloquent.dart';
import 'package:my_app_core/my_app_core.dart';

class ProjectRepository {
  final Connection connection;

  ProjectRepository(this.connection);

  Future<List<ProjectDto>> findAll() async {
    final rows = await connection.table('projects').orderBy('id', 'desc').get();
    return rows
        .map((row) => ProjectDto.fromMap({
              'id': row['id'],
              'name': row['name'],
              'status': row['status'],
              'createdAt': row['created_at']?.toString(),
            }))
        .toList();
  }

  Future<ProjectDto?> findById(int id) async {
    final row = await connection.table('projects').where('id', id).first();
    if (row == null) return null;
    return ProjectDto.fromMap({
      'id': row['id'],
      'name': row['name'],
      'status': row['status'],
      'createdAt': row['created_at']?.toString(),
    });
  }

  Future<ProjectDto> insert(ProjectDto dto) async {
    final id = await connection.table('projects').insertGetId({
      'name': dto.name,
      'status': dto.status,
    });
    return (await findById(id as int))!;
  }

  Future<ProjectDto?> update(int id, ProjectDto dto) async {
    final affected = await connection.table('projects').where('id', id).update({
      'name': dto.name,
      'status': dto.status,
    });
    if (affected == 0) return null;
    return findById(id);
  }

  Future<bool> delete(int id) async {
    final affected = await connection.table('projects').where('id', id).delete();
    return affected > 0;
  }
}
```

### Controller

`backend/lib/src/modules/projects/controllers/project_controller.dart`

```dart
import 'dart:convert';
import 'package:get_it/get_it.dart';
import 'package:shelf/shelf.dart';
import 'package:my_app_core/my_app_core.dart';
import 'package:my_app_backend/src/modules/projects/repositories/project_repository.dart';

class ProjectController {
  final _repo = GetIt.instance<ProjectRepository>();

  Future<Response> list(Request request) async {
    final items = await _repo.findAll();
    return Response.ok(
      jsonEncode({
        'data': items.map((e) => e.toMap()).toList(),
        'totalRecords': items.length,
      }),
      headers: {'content-type': 'application/json'},
    );
  }

  Future<Response> getById(Request request, String id) async {
    final item = await _repo.findById(int.parse(id));
    if (item == null) {
      throw ApiProblem(status: 404, title: 'Not found', detail: 'Project not found');
    }
    return Response.ok(
      jsonEncode(item.toMap()),
      headers: {'content-type': 'application/json'},
    );
  }

  Future<Response> create(Request request) async {
    final body = jsonDecode(await request.readAsString()) as Map<String, dynamic>;
    final dto = ProjectDto.fromMap(body);
    if (dto.name.trim().isEmpty) {
      throw ApiProblem(status: 400, title: 'Validation error', detail: 'Name is required');
    }
    final created = await _repo.insert(dto);
    return Response(
      201,
      body: jsonEncode(created.toMap()),
      headers: {'content-type': 'application/json'},
    );
  }

  Future<Response> update(Request request, String id) async {
    final body = jsonDecode(await request.readAsString()) as Map<String, dynamic>;
    final dto = ProjectDto.fromMap(body);
    final updated = await _repo.update(int.parse(id), dto);
    if (updated == null) {
      throw ApiProblem(status: 404, title: 'Not found', detail: 'Project not found');
    }
    return Response.ok(
      jsonEncode(updated.toMap()),
      headers: {'content-type': 'application/json'},
    );
  }

  Future<Response> delete(Request request, String id) async {
    final ok = await _repo.delete(int.parse(id));
    if (!ok) {
      throw ApiProblem(status: 404, title: 'Not found', detail: 'Project not found');
    }
    return Response.ok(
      jsonEncode({'deleted': true}),
      headers: {'content-type': 'application/json'},
    );
  }
}
```

### Routes

`backend/lib/src/modules/projects/projects_routes.dart`

```dart
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:my_app_backend/src/modules/projects/controllers/project_controller.dart';

Handler projectsRoutes() {
  final router = Router();
  final controller = ProjectController();

  router.get('/', controller.list);
  router.get('/<id|[0-9]+>', controller.getById);
  router.post('/', controller.create);
  router.put('/<id|[0-9]+>', controller.update);
  router.delete('/<id|[0-9]+>', controller.delete);

  return router;
}
```

### Frontend service

`frontend/lib/src/modules/projects/services/project_service.dart`

```dart
import 'package:essential_core/essential_core.dart';
import 'package:my_app_core/my_app_core.dart';
import 'package:my_app_frontend/src/shared/services/api_client.dart';

class ProjectService {
  final ApiClient _api;

  ProjectService(this._api);

  Future<DataFrame<ProjectDto>> list(Filters filters) async {
    final json = await _api.getJson(
      '/api/projects',
      queryParameters: filters.getParams(),
    );
    return DataFrame<ProjectDto>.fromMapWithFactory(
      json,
      (map) => ProjectDto.fromMap(map),
    );
  }

  Future<ProjectDto> create(ProjectDto dto) async {
    final json = await _api.postJson('/api/projects', dto.toMap());
    return ProjectDto.fromMap(json as Map<String, dynamic>);
  }
}
```

### Frontend page

`frontend/lib/src/modules/projects/pages/projects_page.dart`

```dart
import 'package:essential_core/essential_core.dart';
import 'package:limitless_ui/limitless_ui.dart';
import 'package:ngdart/angular.dart';
import 'package:my_app_core/my_app_core.dart';
import 'package:my_app_frontend/src/modules/projects/services/project_service.dart';

@Component(
  selector: 'projects-page',
  templateUrl: 'projects_page.html',
  styleUrls: ['projects_page.css'],
  directives: [coreDirectives, LiDatatableComponent],
)
class ProjectsPage implements OnInit {
  final ProjectService _service;

  ProjectsPage(this._service);

  final filters = Filters(limit: 10, offset: 0);
  late final DatatableSettings settings = DatatableSettings(
    colsDefinitions: <DatatableCol>[
      DatatableCol(key: 'name', title: 'Name', enableSorting: true, sortingBy: 'name'),
      DatatableCol(key: 'status', title: 'Status', enableSorting: true, sortingBy: 'status'),
    ],
  );

  DataFrame<ProjectDto> frame = DataFrame<ProjectDto>(data: const [], totalRecords: 0);
  bool loading = false;

  @override
  Future<void> ngOnInit() async {
    await refresh();
  }

  Future<void> refresh() async {
    loading = true;
    try {
      frame = await _service.list(filters);
    } finally {
      loading = false;
    }
  }
}
```

### Frontend template

`frontend/lib/src/modules/projects/pages/projects_page.html`

```html
<section class="page-header mb-3">
  <h2>Projects</h2>
</section>

<li-datatable
  [data]="frame"
  [settings]="settings"
  [dataTableFilter]="filters">
</li-datatable>
```

Performance note: `li-datatable` is safe for regular paginated lists, but dense tables rendered without `virtualScroll` can freeze the browser when the page size grows past roughly 100 rows. For larger pages, enable `virtualScroll` and keep the viewport height explicit, or keep pagination capped on the backend/frontend contract.

### Backend route test

`backend/test/projects/projects_routes_test.dart`

```dart
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:test/test.dart';
import 'package:my_app_backend/src/modules/projects/projects_routes.dart';

void main() {
  test('mounts projects routes', () async {
    final app = Router()..mount('/api/projects', projectsRoutes());
    final response = await app(Request('GET', Uri.parse('http://localhost/api/projects/')));
    expect(response.statusCode, isNot(404));
  });
}
```

This example is intentionally simple, but it is already a real vertical slice: database table, repository, controller, routes, service, UI page, and test.

## 27. End-to-end JWT authentication tutorial

The cleanest JWT setup for this stack is:

- frontend stores the access token in an auth service;
- API client attaches `Authorization: Bearer <token>`;
- backend validates the JWT in middleware;
- private routes are mounted behind auth middleware;
- AngularDart route guards redirect unauthenticated users away from protected pages.

In larger systems you may adopt a broader OIDC/auth ecosystem. For this guide, the simplest reusable baseline is direct bearer-token validation in `shelf`.

### JWT flow

1. User submits login form.
2. Frontend sends credentials to `/api/auth/login`.
3. Backend validates the credentials.
4. Backend signs a JWT and returns it.
5. Frontend stores the token.
6. API client includes the token in subsequent requests.
7. Backend middleware validates token signature, expiration, issuer, and audience when applicable.
8. Middleware stores decoded claims in request context.
9. Controllers and permission middleware read the claims.

### Backend login endpoint

Example `backend/lib/src/modules/auth/controllers/auth_controller.dart`

```dart
import 'dart:convert';
import 'package:jaguar_jwt/jaguar_jwt.dart';
import 'package:shelf/shelf.dart';

class AuthController {
  final String jwtSecret;

  AuthController(this.jwtSecret);

  Future<Response> login(Request request) async {
    final body = jsonDecode(await request.readAsString()) as Map<String, dynamic>;
    final username = body['username'] as String? ?? '';
    final password = body['password'] as String? ?? '';

    if (username != 'admin' || password != '123456') {
      return Response.forbidden(
        jsonEncode({'title': 'Invalid credentials', 'detail': 'Username or password is invalid'}),
        headers: {'content-type': 'application/json'},
      );
    }

    final claimSet = JwtClaim(
      issuer: 'my_app_backend',
      subject: username,
      maxAge: const Duration(hours: 8),
      otherClaims: <String, dynamic>{
        'roles': ['admin'],
      },
    );

    final token = issueJwtHS256(claimSet, jwtSecret);

    return Response.ok(
      jsonEncode({
        'accessToken': token,
        'tokenType': 'Bearer',
        'expiresIn': 28800,
      }),
      headers: {'content-type': 'application/json'},
    );
  }
}
```

### Backend JWT middleware

`backend/lib/src/shared/middleware/auth_middleware.dart`

```dart
import 'dart:convert';
import 'package:jaguar_jwt/jaguar_jwt.dart';
import 'package:shelf/shelf.dart';

Middleware authMiddleware(String jwtSecret) {
  return (innerHandler) {
    return (request) async {
      final authHeader = request.headers['authorization'];
      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        return Response(
          401,
          body: jsonEncode({'title': 'Unauthorized', 'detail': 'Missing bearer token'}),
          headers: {'content-type': 'application/json'},
        );
      }

      final token = authHeader.substring('Bearer '.length).trim();

      try {
        final claimSet = verifyJwtHS256Signature(token, jwtSecret);
        claimSet.validate(issuer: 'my_app_backend');

        final next = request.change(context: {
          ...request.context,
          'jwt_claims': claimSet,
          'username': claimSet.subject,
        });

        return innerHandler(next);
      } catch (_) {
        return Response(
          401,
          body: jsonEncode({'title': 'Unauthorized', 'detail': 'Invalid or expired token'}),
          headers: {'content-type': 'application/json'},
        );
      }
    };
  };
}
```

### Mounting private routes

```dart
final privateApi = Pipeline()
    .addMiddleware(authMiddleware(jwtSecret))
    .addHandler(projectsRoutes());

app.mount('/api/projects', privateApi);
```

### Frontend auth service

`frontend/lib/src/shared/services/auth_service.dart`

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class AuthService {
  String? _accessToken;

  String? get accessToken => _accessToken;
  bool get isAuthenticated => _accessToken != null && _accessToken!.isNotEmpty;

  Future<void> login(String baseUrl, String username, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/login'),
      headers: {'content-type': 'application/json'},
      body: jsonEncode({
        'username': username,
        'password': password,
      }),
    );

    if (response.statusCode != 200) {
      throw Exception('Login failed');
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>;
    _accessToken = json['accessToken'] as String?;
  }

  void logout() {
    _accessToken = null;
  }
}
```

### API client with bearer token

```dart
class ApiClient {
  final String baseUrl;
  final AuthService authService;

  ApiClient(this.baseUrl, this.authService);

  Future<Map<String, String>> authHeaders() async {
    final headers = <String, String>{'content-type': 'application/json'};
    final token = authService.accessToken;
    if (token != null && token.isNotEmpty) {
      headers['authorization'] = 'Bearer $token';
    }
    return headers;
  }
}
```

### AngularDart route guard

```dart
import 'package:ngdart/angular.dart';
import 'package:ngrouter/ngrouter.dart';
import 'package:my_app_frontend/src/shared/services/auth_service.dart';

class AuthGuard extends RouterHook {
  final AuthService _authService;
  final Router _router;

  AuthGuard(this._authService, this._router);

  @override
  Future<NavigationResult> navigationPath(
    String path,
    NavigationParams? navigationParams,
  ) async {
    if (_authService.isAuthenticated) {
      return NavigationResult.allow;
    }

    _router.navigate('/login');
    return NavigationResult.block;
  }
}
```

### JWT operational notes

- Keep access tokens short-lived.
- If you need long-lived sessions, add refresh tokens.
- Never trust frontend role checks as real authorization.
- Validate permission on the backend even if the frontend hides buttons.
- If you move to OIDC later, keep the same structure: auth service, guarded routes, bearer token middleware, request-context claims.

## 28. Deployment guide with Nginx + systemd + isolates

This deployment model is based on a practical production-style layout. The exact files will vary by project, but the overall model is reusable:

- frontend built to static files;
- `shelf` backend running as a Linux service;
- reverse proxy in Nginx;
- backend scaled using multiple isolates.

### Production topology

```text
Browser
  -> Nginx :443
    -> /            static AngularDart files
    -> /api/        shelf backend on localhost:8080
```

### Backend run command

```bash
dart run bin/server.dart --address 127.0.0.1 --port 8080 --isolates 4
```

### Example systemd service

`/etc/systemd/system/my_app_backend.service`

```ini
[Unit]
Description=My App Dart Backend
After=network.target

[Service]
Type=simple
User=www-data
WorkingDirectory=/var/www/dart/my_app/backend
Environment=APP_ENV=production
Environment=DB_HOST=127.0.0.1
Environment=DB_PORT=5432
Environment=DB_NAME=my_app
Environment=DB_USER=my_app
Environment=DB_PASS=change_me
Environment=JWT_SECRET=change_me
ExecStart=/usr/bin/dart run bin/server.dart --address 127.0.0.1 --port 8080 --isolates 4
Restart=always
RestartSec=5
LimitNOFILE=65535

[Install]
WantedBy=multi-user.target
```

Commands:

```bash
sudo systemctl daemon-reload
sudo systemctl enable my_app_backend
sudo systemctl start my_app_backend
sudo systemctl status my_app_backend
```

### Example Nginx site

`/etc/nginx/sites-available/my_app.conf`

```nginx
server {
    listen 80;
    server_name myapp.example.com;
    return 301 https://$host$request_uri;
}

server {
    listen 443 ssl http2;
    server_name myapp.example.com;

    ssl_certificate /etc/letsencrypt/live/myapp.example.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/myapp.example.com/privkey.pem;

    root /var/www/dart/my_app/frontend_build;
    index index.html;

    location / {
        try_files $uri $uri/ /index.html;
    }

    location /api/ {
        proxy_pass http://127.0.0.1:8080;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

Commands:

```bash
sudo ln -s /etc/nginx/sites-available/my_app.conf /etc/nginx/sites-enabled/my_app.conf
sudo nginx -t
sudo systemctl reload nginx
```

### Building the frontend for deployment

One common approach is:

```bash
dart run build_runner build --release
```

Then copy the generated frontend artifacts to a directory such as:

```text
/var/www/dart/my_app/frontend_build
```

### Production hardening checklist

- Run backend bound to `127.0.0.1`, not public `0.0.0.0`, when Nginx is the public entrypoint.
- Keep TLS termination in Nginx.
- Store secrets in environment variables or a proper secret store.
- Enable log rotation.
- Use `Restart=always` in `systemd`.
- Set `LimitNOFILE` high enough for production traffic.
- Monitor memory per isolate.
- Size DB pool according to isolate count.

### Isolate sizing guidance

A practical baseline:

- Start with `--isolates` near the number of CPU cores.
- Benchmark before increasing.
- Remember that each isolate may create its own DB connections.
- If you run 4 isolates with a pool of 10, your database may see up to 40 open connections.

### Deploy sequence

1. Publish backend code to server.
2. Run DB migrations.
3. Build frontend assets.
4. Copy frontend build to Nginx root.
5. Update systemd service if needed.
6. Restart backend service.
7. Reload Nginx.
8. Verify `/`, `/api/health`, login, and a protected page.

### Production verification checklist

- `curl -I https://myapp.example.com/`
- `curl -I https://myapp.example.com/api/health`
- login succeeds
- protected route rejects anonymous access
- datatable page loads real data
- logs show no repeated 500s after startup
