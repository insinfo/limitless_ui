import 'dart:async';

import 'package:essential_core/essential_core.dart';
import 'package:ngdart/angular.dart';

import 'tree_view_base.dart';
import 'treeview_settings.dart';

import 'dart:html' as html;

class LiTreeViewNodeContext {
  LiTreeViewNodeContext({
    required this.node,
    required this.selected,
    required this.disabled,
    required this.label,
  });

  final TreeViewNode node;
  final bool selected;
  final bool disabled;
  final String label;
}

@Directive(selector: 'template[liTreeviewNode]')
class LiTreeViewNodeDirective {
  LiTreeViewNodeDirective(this.templateRef);

  final TemplateRef templateRef;
}

@Component(
  selector: 'li-treeview',
  styleUrls: ['li_treeview.css'],
  templateUrl: 'li_treeview.html',
  directives: [
    coreDirectives,
  ],
)
class LiTreeViewComponent {
  LiTreeViewComponent(this._host);

  final html.Element _host;

  static int _nextNodeId = 0;
  static final Expando<String> _nodeIds = Expando<String>('liTreeviewNodeId');

  /// Node that holds the tab stop of the tree (roving `tabindex`); `null`
  /// means the first visible node.
  TreeViewNode? _focusedNode;

  @ViewChild('treeContainer')
  html.DivElement? treeContainer;

  @Input('searchPlaceholder')
  String searchPlaceholder = 'Digite e pressione enter para buscar';

  @Input()
  String selectAllTitle = 'Selecionar tudo';

  @Input()
  String expandCollapseAllTitle = 'Expandir ou Colapsar tudo';

  /// Accessible name of the tree (`role="tree"`).
  @Input()
  String? ariaLabel;

  dynamic _sourceData;
  TreeViewSettings _settings = const TreeViewSettings();

  @Input('data')
  set data(dynamic value) {
    _sourceData = value;
    list = _settings.normalize(value);
  }

  dynamic get data => _sourceData;

  @Input('settings')
  set settings(TreeViewSettings? value) {
    _settings = value ?? const TreeViewSettings();
    list = _settings.normalize(_sourceData);
  }

  TreeViewSettings get settings => _settings;

  List<TreeViewNode> list = <TreeViewNode>[];

  @Input('isMultiSelectable')
  bool isMultiSelectable = false;

  @Input('isDisableEnter')
  bool isDisableEnter = false;

  @Input()
  String Function(TreeViewNode node)? labelBuilder;

  @ContentChild(LiTreeViewNodeDirective)
  LiTreeViewNodeDirective? nodeTemplate;

  TreeViewNode? itemSelected;

  void searchKeydownEnter(inputsearch) {
    search(inputsearch.value);
  }

  void search(String value) {
    search2(value, list);
  }

  void search2(String searchQueryRaw, List<TreeViewNode> jsonTree,
      [TreeViewNode? parent]) {
    final searchQuery =
        EssentialCoreUtils.removerAcentos(searchQueryRaw).toLowerCase();

    for (var i = 0; i < jsonTree.length; i++) {
      final menuItem = jsonTree[i];

      menuItem.parent = parent;

      if (searchQuery.isNotEmpty) {
        menuItem.treeViewNodeFilter = false;
      } else {
        menuItem.treeViewNodeFilter = true;
      }

      if (menuItem.hasChilds()) {
        search2(searchQuery, menuItem.treeViewNodes, menuItem);
      } else {
        // volta do extremo para o topo da árvore
        var itemEndPoint = menuItem;

        while (itemEndPoint.parent != null) {
          if (!itemEndPoint.treeViewNodeFilter) {
            if (itemEndPoint.finded(searchQuery, itemEndPoint)) {
              itemEndPoint.treeViewNodeFilter = true;
              itemEndPoint.parent?.treeViewNodeFilter = true;
              itemEndPoint.parent?.treeViewNodeIsCollapse = false;
            }
          } else {
            itemEndPoint.parent?.treeViewNodeFilter = true;
            itemEndPoint.parent?.treeViewNodeIsCollapse = false;
          }

          itemEndPoint = itemEndPoint.parent!;
        }

        if (itemEndPoint.parent == null && !itemEndPoint.treeViewNodeFilter) {
          if (itemEndPoint.finded(searchQuery, itemEndPoint)) {
            itemEndPoint.treeViewNodeFilter = true;
            itemEndPoint.parent?.treeViewNodeIsCollapse = false;
          }
        }
      }
    }

    if (searchQuery.isEmpty) {
      closeAllTree(jsonTree);
    }
  }

  void closeAllTree(List<TreeViewNode> jsonTree) {
    for (final element in jsonTree) {
      element.treeViewNodeIsCollapse = true;
      closeAllTree(element.treeViewNodes);
    }
  }

  void unselectAllTreeModel(List<TreeViewNode> jsonTree) {
    for (final node in jsonTree) {
      node.treeViewNodeIsSelected = false;
      unselectAllTreeModel(node.treeViewNodes);
    }
  }

  void selectAllTreeModel(List<TreeViewNode> tree) {
    for (final node in tree) {
      node.treeViewNodeIsSelected = true;
      if (node.treeViewNodeLevel < 1) {
        node.treeViewNodeIsCollapse = false;
      }
      selectAllTreeModel(node.treeViewNodes);
    }
  }

  ///define all node of tree as treeViewNodeIsCollapse = false
  void expandAllTreeModel(List<TreeViewNode> tree) {
    for (var node in tree) {
      node.treeViewNodeIsCollapse = false;
      if (node.treeViewNodes.isNotEmpty) {
        expandAllTreeModel(node.treeViewNodes);
      }
    }
  }

  ///define all node of tree as treeViewNodeIsCollapse = true
  void collapseAllTreeModel(List<TreeViewNode> tree) {
    for (var node in tree) {
      node.treeViewNodeIsCollapse = true;
      if (node.treeViewNodes.isNotEmpty) {
        collapseAllTreeModel(node.treeViewNodes);
      }
    }
  }

  bool isSelectAll = false;
  void selectAllToogleAction() {
    if (isSelectAll) {
      isSelectAll = false;
      unselectAllAction();
    } else {
      isSelectAll = true;
      selectAllAction();
    }
  }

  void selectAllAction() {
    selectAllTreeModel(list);
  }

  void unselectAllAction() {
    unselectAllTreeModel(list);
  }

  bool isExpandAll = false;

  void expandAllToogleAction() {
    if (isExpandAll) {
      isExpandAll = false;
      collapseAllTreeModel(list);
    } else {
      isExpandAll = true;
      expandAllTreeModel(list);
    }
  }

  /// retorna a propriedade value de cada node selecionado da arvore ignorando os value null
  /// [onlyNoChild] se true retorna apenas os selecionados que não tem filhos
  List<T> getAllSelected<T>({bool onlyNoChild = true}) {
    return _getAllSelectedRecursive(list, onlyNoChild: onlyNoChild);
  }

  /// retorna os itens selcionados da arvore recursivamente
  /// [onlyNoChild] se true retorna apenas os selecionados que não tem filhos
  List<T> _getAllSelectedRecursive<T>(List<TreeViewNode> tree,
      {bool onlyNoChild = true}) {
    final result = <T>[];
    for (final node in tree) {
      if (node.treeViewNodeIsSelected) {
        if (onlyNoChild) {
          if (!node.hasChilds() && node.value != null) {
            result.add(node.value as T);
          }
        } else {
          if (node.value != null) {
            result.add(node.value as T);
          }
        }
      }
      if (node.treeViewNodes.isNotEmpty) {
        result.addAll(_getAllSelectedRecursive(node.treeViewNodes));
      }
    }
    return result;
  }

  StreamController<List<dynamic>> onSelectStreamController =
      StreamController<List<dynamic>>();

  @Output('onSelect')
  Stream get onSelect => onSelectStreamController.stream;

  bool isSelectable(TreeViewNode node) => node.enabled;

  /// Stable DOM id of the tree item of [node].
  String nodeDomId(TreeViewNode node) =>
      _nodeIds[node] ??= 'li-treeview-node-${_nextNodeId++}';

  /// `aria-level` of [node] (1 for the roots).
  String nodeAriaLevel(TreeViewNode node) =>
      (node.treeViewNodeLevel + 1).toString();

  /// `aria-expanded` of [node]; `null` for a leaf, which is neither.
  String? nodeAriaExpanded(TreeViewNode node) => node.treeViewNodes.isEmpty
      ? null
      : (!node.treeViewNodeIsCollapse).toString();

  /// `aria-selected` of [node].
  String nodeAriaSelected(TreeViewNode node) =>
      node.treeViewNodeIsSelected.toString();

  /// `aria-disabled` of [node].
  String? nodeAriaDisabled(TreeViewNode node) =>
      isSelectable(node) ? null : 'true';

  /// Roving tabindex: only one tree item is in the Tab sequence — the last
  /// focused one while it is visible, the first visible root otherwise.
  String nodeTabIndex(TreeViewNode node) {
    var stop = _focusedNode;
    if (stop == null || !_isVisible(stop)) {
      stop = null;
      for (final root in list) {
        if (root.treeViewNodeFilter) {
          stop = root;
          break;
        }
      }
    }
    return identical(stop, node) ? '0' : '-1';
  }

  /// Id of the label of the tree item of [node], which names it: the item
  /// also contains its children, and they must not be read as its name.
  String nodeLabelId(TreeViewNode node) => '${nodeDomId(node)}-label';

  bool _isVisible(TreeViewNode node) {
    if (!node.treeViewNodeFilter) {
      return false;
    }
    var parent = node.parent;
    while (parent != null) {
      if (parent.treeViewNodeIsCollapse || !parent.treeViewNodeFilter) {
        return false;
      }
      parent = parent.parent;
    }
    return true;
  }

  /// Tree items the user can reach, in reading order: hidden by the search
  /// filter or inside a collapsed parent are left out.
  List<TreeViewNode> _visibleNodes() {
    final result = <TreeViewNode>[];
    void walk(List<TreeViewNode> nodes) {
      for (final node in nodes) {
        if (!node.treeViewNodeFilter) {
          continue;
        }
        result.add(node);
        if (node.treeViewNodes.isNotEmpty && !node.treeViewNodeIsCollapse) {
          walk(node.treeViewNodes);
        }
      }
    }

    walk(list);
    return result;
  }

  void onNodeFocus(TreeViewNode node) {
    _focusedNode = node;
  }

  /// Keyboard support of the WAI-ARIA tree pattern: Up/Down move between the
  /// visible items, Right opens a closed parent or enters an open one, Left
  /// closes an open parent or goes to the parent, Home/End go to the first
  /// and last item, Enter/Space toggle the selection and `*` opens every
  /// sibling of the focused item.
  void onNodeKeydown(html.KeyboardEvent event, TreeViewNode node) {
    if (!identical(event.currentTarget, event.target)) {
      // The key was pressed on a descendant item; that item handles it.
      return;
    }
    final visible = _visibleNodes();
    final index = visible.indexOf(node);
    final hasChildren = node.treeViewNodes.isNotEmpty;
    TreeViewNode? target;

    switch (event.key) {
      case 'ArrowDown':
        if (index >= 0 && index < visible.length - 1) {
          target = visible[index + 1];
        }
        break;
      case 'ArrowUp':
        if (index > 0) {
          target = visible[index - 1];
        }
        break;
      case 'ArrowRight':
        if (!hasChildren) {
          break;
        }
        if (node.treeViewNodeIsCollapse) {
          node.treeViewNodeIsCollapse = false;
        } else {
          target = node.treeViewNodes.firstWhere(
            (child) => child.treeViewNodeFilter,
            orElse: () => node.treeViewNodes.first,
          );
        }
        break;
      case 'ArrowLeft':
        if (hasChildren && !node.treeViewNodeIsCollapse) {
          node.treeViewNodeIsCollapse = true;
        } else {
          target = node.parent;
        }
        break;
      case 'Home':
        target = visible.isEmpty ? null : visible.first;
        break;
      case 'End':
        target = visible.isEmpty ? null : visible.last;
        break;
      case 'Enter':
      case ' ':
      case 'Spacebar':
        selectItem(node);
        break;
      case '*':
        final siblings = node.parent?.treeViewNodes ?? list;
        for (final sibling in siblings) {
          if (sibling.treeViewNodes.isNotEmpty) {
            sibling.treeViewNodeIsCollapse = false;
          }
        }
        break;
      default:
        return;
    }

    event.preventDefault();
    if (target != null) {
      _focusedNode = target;
      final id = nodeDomId(target);
      // The element exists only after change detection when the move opened
      // a branch, so the focus waits for the next frame.
      Timer.run(() {
        final element = _host.querySelector('#$id');
        if (element is html.HtmlElement) {
          element.focus();
        }
      });
    }
  }

  String nodeDataValue(TreeViewNode node) {
    final value = node.value ?? node.id;
    return value == null ? '' : value.toString();
  }

  String resolvedNodeLabel(TreeViewNode node) =>
      labelBuilder?.call(node) ?? node.treeViewNodeLabel;

  LiTreeViewNodeContext nodeContext(TreeViewNode node) => LiTreeViewNodeContext(
        node: node,
        selected: node.treeViewNodeIsSelected,
        disabled: !isSelectable(node),
        label: resolvedNodeLabel(node),
      );

  bool hasNodeIcon(TreeViewNode node) => (node.icon ?? '').trim().isNotEmpty;

  String nodeIconClass(TreeViewNode node) =>
      'li-treeview__title-icon ${node.icon ?? ''}'.trim();

  void selectItem(TreeViewNode node) {
    if (!isSelectable(node)) {
      return;
    }

    node.treeViewNodeIsSelected = !node.treeViewNodeIsSelected;
    if (node.treeViewNodeIsSelected) {
      itemSelected = node;
    }

    // verifica se é um pai de varios filhos ou um filho
    final isPai = node.hasChilds();
    if (isPai) {
      for (final el in node.getAllDescendants()) {
        el.treeViewNodeIsSelected = node.treeViewNodeIsSelected;
      }
    }

    // pega os pais para selecionalos quando o filho é selecionado
    final parents = node.getParents();
    for (final parent in parents) {
      //pega o primeiro filho que esta selecionado
      final childSelected = parent.getChild((n) => n.treeViewNodeIsSelected);
      if (node.treeViewNodeIsSelected) {
        if (childSelected != null) {
          parent.treeViewNodeIsSelected = true;
        }
      } else {
        if (childSelected == null) {
          parent.treeViewNodeIsSelected = false;
        }
      }
    }

    // n.treeViewNodeIsSelected = node.treeViewNodeIsSelected == true ? true : false;
    //onSelectStreamController.add(getAllSelected());
  }
}
