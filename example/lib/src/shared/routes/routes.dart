// ignore_for_file: uri_has_not_been_generated

import 'package:ngrouter/ngrouter.dart';

import 'package:limitless_ui_example/src/pages/accordion/accordion_page.template.dart'
    as accordion_page;
import 'package:limitless_ui_example/src/pages/alert/alert_page.template.dart'
    as alert_page;
import 'package:limitless_ui_example/src/pages/breadcrumbs/breadcrumbs_page.template.dart'
    as breadcrumbs_page;
import 'package:limitless_ui_example/src/pages/page_header/page_header_page.template.dart'
    as page_header_page;
import 'package:limitless_ui_example/src/pages/person_registration/person_registration_page.template.dart'
    as person_registration_page;
import 'package:limitless_ui_example/src/pages/pagination/pagination_page.template.dart'
    as pagination_page;
import 'package:limitless_ui_example/src/pages/pdf_viewer/pdf_viewer_page.template.dart'
    as pdf_viewer_page;
import 'package:limitless_ui_example/src/pages/quill_text_editor/quill_text_editor_page.template.dart'
    as quill_text_editor_page;
import 'package:limitless_ui_example/src/pages/selection_controls/selection_controls_page.template.dart'
    as selection_controls_page;
import 'package:limitless_ui_example/src/pages/carousel/carousel_page.template.dart'
    as carousel_page;
import 'package:limitless_ui_example/src/pages/currency/currency_page.template.dart'
    as currency_page;
import 'package:limitless_ui_example/src/pages/color_picker/color_picker_page.template.dart'
    as color_picker_page;
import 'package:limitless_ui_example/src/pages/datatable/datatable_page.template.dart'
    as datatable_page;
import 'package:limitless_ui_example/src/pages/datatable_process_lookup/datatable_process_lookup_page.template.dart'
    as datatable_process_lookup_page;
import 'package:limitless_ui_example/src/pages/lista_orgao/lista_orgao_page.template.dart'
    as lista_orgao_page;
import 'package:limitless_ui_example/src/pages/datatable_select/datatable_select_page.template.dart'
    as datatable_select_page;
import 'package:limitless_ui_example/src/pages/datatable_layout_loop/datatable_layout_loop_page.template.dart'
    as datatable_layout_loop_page;
import 'package:limitless_ui_example/src/pages/protocol_workflow/protocol_workflow_page.template.dart'
    as protocol_workflow_page;
import 'package:limitless_ui_example/src/pages/date_picker/date_picker_page.template.dart'
    as date_picker_page;
import 'package:limitless_ui_example/src/pages/date_range/date_range_page.template.dart'
    as date_range_page;
import 'package:limitless_ui_example/src/pages/time_picker/time_picker_page.template.dart'
    as time_picker_page;
import 'package:limitless_ui_example/src/pages/button/button_page.template.dart'
    as button_page;
import 'package:limitless_ui_example/src/pages/file_upload/file_upload_page.template.dart'
    as file_upload_page;
import 'package:limitless_ui_example/src/pages/helpers/helpers_page.template.dart'
    as helpers_page;
import 'package:limitless_ui_example/src/pages/inputs/inputs_page.template.dart'
    as inputs_page;
import 'package:limitless_ui_example/src/pages/modal/modal_page.template.dart'
    as modal_page;
import 'package:limitless_ui_example/src/pages/multi_select/multi_select_page.template.dart'
    as multi_select_page;
import 'package:limitless_ui_example/src/pages/nav/nav_page.template.dart'
    as nav_page;
import 'package:limitless_ui_example/src/pages/notification/notification_page.template.dart'
    as notification_page;
import 'package:limitless_ui_example/src/pages/offcanvas/offcanvas_page.template.dart'
    as offcanvas_page;
import 'package:limitless_ui_example/src/pages/overlay_layers/overlay_layers_page.template.dart'
    as overlay_layers_page;
import 'package:limitless_ui_example/src/pages/overview/overview_page.template.dart'
    as overview_page;
import 'package:limitless_ui_example/src/pages/target_alert/target_alert_page.template.dart'
    as target_alert_page;
import 'package:limitless_ui_example/src/pages/popover/popover_page.template.dart'
    as popover_page;
import 'package:limitless_ui_example/src/pages/progress/progress_page.template.dart'
    as progress_page;
import 'package:limitless_ui_example/src/pages/scrollspy/scrollspy_page.template.dart'
    as scrollspy_page;
import 'package:limitless_ui_example/src/pages/select/select_page.template.dart'
    as select_page;
import 'package:limitless_ui_example/src/pages/rating/rating_page.template.dart'
    as rating_page;
import 'package:limitless_ui_example/src/pages/slider/slider_page.template.dart'
    as slider_page;
import 'package:limitless_ui_example/src/pages/timeline/timeline_page.template.dart'
    as timeline_page;
import 'package:limitless_ui_example/src/pages/highlight/highlight_page.template.dart'
    as highlight_page;
import 'package:limitless_ui_example/src/pages/fab/fab_page.template.dart'
    as fab_page;
import 'package:limitless_ui_example/src/pages/sweet_alert/sweet_alert_page.template.dart'
    as sweet_alert_page;
import 'package:limitless_ui_example/src/pages/typeahead/typeahead_page.template.dart'
    as typeahead_page;
import 'package:limitless_ui_example/src/pages/wizard/wizard_page.template.dart'
    as wizard_page;
import 'package:limitless_ui_example/src/pages/dropdown/dropdown_page.template.dart'
    as dropdown_page;
import 'package:limitless_ui_example/src/pages/workspace_shell/workspace_shell_page.template.dart'
    as workspace_shell_page;
import 'package:limitless_ui_example/src/pages/tabs/tabs_page.template.dart'
    as tabs_page;
import 'package:limitless_ui_example/src/pages/toast/toast_page.template.dart'
    as toast_page;
import 'package:limitless_ui_example/src/pages/tooltip/tooltip_page.template.dart'
    as tooltip_page;
import 'package:limitless_ui_example/src/pages/treeview/treeview_page.template.dart'
    as treeview_page;
import 'package:limitless_ui_example/src/pages/work_queue/work_queue_page.template.dart'
    as work_queue_page;
import 'package:limitless_ui_example/src/pages/accessibility/accessibility_page.template.dart'
    as accessibility_page;
import 'route_paths.dart';

class DemoRoutes {
  static final overview = RouteDefinition(
    routePath: DemoRoutePaths.overview,
    component: overview_page.OverviewPageComponentNgFactory,
    useAsDefault: true,
  );

  static final accessibility = RouteDefinition(
    routePath: DemoRoutePaths.accessibility,
    component: accessibility_page.AccessibilityPageComponentNgFactory,
  );

  static final alerts = RouteDefinition(
    routePath: DemoRoutePaths.alerts,
    component: alert_page.AlertPageComponentNgFactory,
  );

  static final progress = RouteDefinition(
    routePath: DemoRoutePaths.progress,
    component: progress_page.ProgressPageComponentNgFactory,
  );

  static final accordion = RouteDefinition(
    routePath: DemoRoutePaths.accordion,
    component: accordion_page.AccordionPageComponentNgFactory,
  );

  static final tabs = RouteDefinition(
    routePath: DemoRoutePaths.tabs,
    component: tabs_page.TabsPageComponentNgFactory,
  );

  static final modal = RouteDefinition(
    routePath: DemoRoutePaths.modal,
    component: modal_page.ModalPageComponentNgFactory,
  );

  static final offcanvas = RouteDefinition(
    routePath: DemoRoutePaths.offcanvas,
    component: offcanvas_page.OffcanvasPageComponentNgFactory,
  );

  static final overlayLayers = RouteDefinition(
    routePath: DemoRoutePaths.overlayLayers,
    component: overlay_layers_page.OverlayLayersPageComponentNgFactory,
  );

  static final targetAlert = RouteDefinition(
    routePath: DemoRoutePaths.targetAlert,
    component: target_alert_page.TargetAlertPageComponentNgFactory,
  );

  static final breadcrumbs = RouteDefinition(
    routePath: DemoRoutePaths.breadcrumbs,
    component: breadcrumbs_page.BreadcrumbsPageComponentNgFactory,
  );

  static final pageHeader = RouteDefinition(
    routePath: DemoRoutePaths.pageHeader,
    component: page_header_page.PageHeaderPageComponentNgFactory,
  );

  static final pagination = RouteDefinition(
    routePath: DemoRoutePaths.pagination,
    component: pagination_page.PaginationPageComponentNgFactory,
  );

  static final selectionControls = RouteDefinition(
    routePath: DemoRoutePaths.selectionControls,
    component: selection_controls_page.SelectionControlsPageComponentNgFactory,
  );

  static final select = RouteDefinition(
    routePath: DemoRoutePaths.select,
    component: select_page.SelectPageComponentNgFactory,
  );

  static final rating = RouteDefinition(
    routePath: DemoRoutePaths.rating,
    component: rating_page.RatingPageComponentNgFactory,
  );

  static final slider = RouteDefinition(
    routePath: DemoRoutePaths.slider,
    component: slider_page.SliderPageComponentNgFactory,
  );

  static final timeline = RouteDefinition(
    routePath: DemoRoutePaths.timeline,
    component: timeline_page.TimelinePageComponentNgFactory,
  );

  static final typeahead = RouteDefinition(
    routePath: DemoRoutePaths.typeahead,
    component: typeahead_page.TypeaheadPageComponentNgFactory,
  );

  static final wizard = RouteDefinition(
    routePath: DemoRoutePaths.wizard,
    component: wizard_page.WizardPageComponentNgFactory,
  );

  static final multiSelect = RouteDefinition(
    routePath: DemoRoutePaths.multiSelect,
    component: multi_select_page.MultiSelectPageComponentNgFactory,
  );

  static final currency = RouteDefinition(
    routePath: DemoRoutePaths.currency,
    component: currency_page.CurrencyPageComponentNgFactory,
  );

  static final colorPicker = RouteDefinition(
    routePath: DemoRoutePaths.colorPicker,
    component: color_picker_page.ColorPickerPageComponentNgFactory,
  );

  static final datePicker = RouteDefinition(
    routePath: DemoRoutePaths.datePicker,
    component: date_picker_page.DatePickerPageComponentNgFactory,
  );

  static final timePicker = RouteDefinition(
    routePath: DemoRoutePaths.timePicker,
    component: time_picker_page.TimePickerPageComponentNgFactory,
  );

  static final dateRange = RouteDefinition(
    routePath: DemoRoutePaths.dateRange,
    component: date_range_page.DateRangePageComponentNgFactory,
  );

  static final carousel = RouteDefinition(
    routePath: DemoRoutePaths.carousel,
    component: carousel_page.CarouselPageComponentNgFactory,
  );

  static final scrollSpy = RouteDefinition(
    routePath: DemoRoutePaths.scrollSpy,
    component: scrollspy_page.ScrollspyPageComponentNgFactory,
  );

  static final tooltip = RouteDefinition(
    routePath: DemoRoutePaths.tooltip,
    component: tooltip_page.TooltipPageComponentNgFactory,
  );

  static final popover = RouteDefinition(
    routePath: DemoRoutePaths.popover,
    component: popover_page.PopoverPageComponentNgFactory,
  );

  static final nav = RouteDefinition(
    routePath: DemoRoutePaths.nav,
    component: nav_page.NavPageComponentNgFactory,
  );

  static final dropdown = RouteDefinition(
    routePath: DemoRoutePaths.dropdown,
    component: dropdown_page.DropdownPageComponentNgFactory,
  );

  static final workspaceShell = RouteDefinition(
    routePath: DemoRoutePaths.workspaceShell,
    component: workspace_shell_page.WorkspaceShellPageComponentNgFactory,
  );

  static final datatable = RouteDefinition(
    routePath: DemoRoutePaths.datatable,
    component: datatable_page.DatatablePageComponentNgFactory,
  );

  static final datatableProcessLookup = RouteDefinition(
    routePath: DemoRoutePaths.datatableProcessLookup,
    component: datatable_process_lookup_page
        .DatatableProcessLookupPageComponentNgFactory,
  );

  static final listaOrgao = RouteDefinition(
    routePath: DemoRoutePaths.listaOrgao,
    component: lista_orgao_page.ListaOrgaoPageComponentNgFactory,
  );

  static final protocolWorkflow = RouteDefinition(
    routePath: DemoRoutePaths.protocolWorkflow,
    component: protocol_workflow_page.ProtocolWorkflowPageComponentNgFactory,
  );

  static final datatableSelect = RouteDefinition(
    routePath: DemoRoutePaths.datatableSelect,
    component: datatable_select_page.DatatableSelectPageComponentNgFactory,
  );

  static final datatableLayoutLoop = RouteDefinition(
    routePath: DemoRoutePaths.datatableLayoutLoop,
    component:
        datatable_layout_loop_page.DatatableLayoutLoopPageComponentNgFactory,
  );

  static final workQueue = RouteDefinition(
    routePath: DemoRoutePaths.workQueue,
    component: work_queue_page.WorkQueuePageComponentNgFactory,
  );

  static final notification = RouteDefinition(
    routePath: DemoRoutePaths.notification,
    component: notification_page.NotificationPageComponentNgFactory,
  );

  static final fileUpload = RouteDefinition(
    routePath: DemoRoutePaths.fileUpload,
    component: file_upload_page.FileUploadPageComponentNgFactory,
  );

  static final personRegistration = RouteDefinition(
    routePath: DemoRoutePaths.personRegistration,
    component:
        person_registration_page.PersonRegistrationPageComponentNgFactory,
  );

  static final toast = RouteDefinition(
    routePath: DemoRoutePaths.toast,
    component: toast_page.ToastPageComponentNgFactory,
  );

  static final treeview = RouteDefinition(
    routePath: DemoRoutePaths.treeview,
    component: treeview_page.TreeviewPageComponentNgFactory,
  );

  static final helpers = RouteDefinition(
    routePath: DemoRoutePaths.helpers,
    component: helpers_page.HelpersPageComponentNgFactory,
  );

  static final pdfViewer = RouteDefinition(
    routePath: DemoRoutePaths.pdfViewer,
    component: pdf_viewer_page.PdfViewerPageComponentNgFactory,
  );

  static final quillTextEditor = RouteDefinition(
    routePath: DemoRoutePaths.quillTextEditor,
    component: quill_text_editor_page.QuillTextEditorPageComponentNgFactory,
  );

  static final sweetAlert = RouteDefinition(
    routePath: DemoRoutePaths.sweetAlert,
    component: sweet_alert_page.SweetAlertPageComponentNgFactory,
  );

  static final highlight = RouteDefinition(
    routePath: DemoRoutePaths.highlight,
    component: highlight_page.HighlightPageComponentNgFactory,
  );

  static final button = RouteDefinition(
    routePath: DemoRoutePaths.button,
    component: button_page.ButtonPageComponentNgFactory,
  );

  static final inputs = RouteDefinition(
    routePath: DemoRoutePaths.inputs,
    component: inputs_page.InputsPageComponentNgFactory,
  );

  static final fab = RouteDefinition(
    routePath: DemoRoutePaths.fab,
    component: fab_page.FabPageComponentNgFactory,
  );

  static final all = <RouteDefinition>[
    overview,
    accessibility,
    alerts,
    progress,
    accordion,
    tabs,
    modal,
    offcanvas,
    overlayLayers,
    targetAlert,
    breadcrumbs,
    pageHeader,
    pagination,
    selectionControls,
    select,
    rating,
    slider,
    timeline,
    typeahead,
    wizard,
    multiSelect,
    currency,
    colorPicker,
    datePicker,
    timePicker,
    dateRange,
    carousel,
    scrollSpy,
    tooltip,
    popover,
    nav,
    dropdown,
    workspaceShell,
    datatable,
    datatableProcessLookup,
    listaOrgao,
    protocolWorkflow,
    datatableSelect,
    datatableLayoutLoop,
    workQueue,
    toast,
    notification,
    fileUpload,
    personRegistration,
    treeview,
    helpers,
    pdfViewer,
    quillTextEditor,
    sweetAlert,
    highlight,
    button,
    inputs,
    fab,
    RouteDefinition.redirect(
      path: '.+',
      redirectTo: DemoRoutePaths.overview.path,
    ),
  ];
}
