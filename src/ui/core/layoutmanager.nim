import api
import ui/core/uicoretypes

const delayedLayoutBudget = 0.003000000026077032

proc construct(self: var LayoutManager) {.impl: "layoutmanager_construct".} =
  self.layoutVariables = newLayoutVariables()
  self.size = GlmVec2()
  self.delayedLayouts = @[]

proc update(self: var LayoutManager, tree: VisualTree): uint32 {.impl: "layoutmanager_update".} =
  discard getTimeS()
  self.delayedLayouts.setLen(0)
  let root = tree.getRootControl()
  if root != nil:
    let layout = root.getComponent(LayoutComponent)
    if layout != nil:
      layout.getVariable(LayoutVariableType(2))[].setOverrideValue(self.size.x)
      layout.getVariable(LayoutVariableType(3))[].setOverrideValue(self.size.y)
    root.setSize(self.size)
  self.layoutVariables.clear()
  var delayed: seq[WeakRef[UIControl]]
  tree.visitTree(nil, proc (control: UIControl, depth: int32, visible: bool): bool {.closure, raises: [].} =
    let layout = control.getComponent(LayoutComponent)
    if layout == nil:
      return true
    layout.removeDependencies()
    if not control.getVisible() and layout.isActive():
      layout.setInactive()
      return true
    let item = control.getComponent(GridItemComponent)
    if item != nil and item.getCollectionIndex() >= 41:
      layout.setInactive()
      delayed.add weak(control.weakRef())
      control.setVisible(false, false, false)
    true)
  for entry in delayed:
    self.delayedLayouts.add entry
  if self.delayedLayouts.len > 0:
    stdSort(self.delayedLayouts, proc (a, b: WeakRef[UIControl]): bool =
      a.lock().getComponent(GridItemComponent).getCollectionIndex() < b.lock().getComponent(GridItemComponent).getCollectionIndex())
  let rootLayout = root.getComponent(LayoutComponent)
  if rootLayout != nil:
    discard rootLayout.recursiveInitialize(self.layoutVariables, false)
  result = self.layoutVariables.solve()
  discard getTimeS()

proc clearDelayedLayout(self: var LayoutManager) {.impl: "layoutmanager_clearDelayedLayout".} = self.delayedLayouts.setLen(0)

proc setSize(self: var LayoutManager, size: GlmVec2) {.impl: "layoutmanager_setSize".} = self.size = size

proc hasDelayedLayout(self: var LayoutManager): bool {.impl: "layoutmanager_hasDelayedLayout".} = self.delayedLayouts.len != 0

proc processDelayedLayout(self: var LayoutManager) {.impl: "layoutmanager_processDelayedLayout".} =
  let start = getTimeS()
  var now = getTimeS()
  var i = 0
  while not (delayedLayoutBudget <= now - start) and i < self.delayedLayouts.len:
    let control = self.delayedLayouts[i].lock()
    if control != nil:
      control.setVisible(true, false, false)
      discard control.getComponent(LayoutComponent).recursiveInitialize(self.layoutVariables, false)
    inc i
    now = getTimeS()
  discard self.layoutVariables.solve()
  discard getTimeS()
  self.delayedLayouts = self.delayedLayouts[i .. ^1]
