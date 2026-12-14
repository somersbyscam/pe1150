import api
import ui/core/uicoretypes
import core/util/coreutiltext

const layoutMinimum = -32768.0'f32

const layoutMaximum = 32767.0'f32

proc finiteOrZero(v: float32): float32 =
  if v != v or zfEq(abs(v), Inf.float32): 0.0'f32 else: v

proc differs(a, b: float32): bool = a < b or a > b

proc getControlVariableValue(control: UIControl, variableType: LayoutVariableType): float32 =
  var value = 0.0'f32
  case int32(variableType)
  of 0: value = control.getParentRelativePosition().x
  of 1: value = control.getParentRelativePosition().y
  of 2:
    if control.getVisible(): value = control.getSize().x
  of 3:
    if control.getVisible(): value = control.getSize().y
  of 4, 5:
    let layout = control.getComponent(LayoutComponent)
    if layout != nil:
      let delta = layout.getOffsetDelta()
      value = if int32(variableType) == 4: delta.x else: delta.y
  of 6, 7:
    let position = control.getComponent(GridItemComponent).getGridPosition()
    value = float32(if int32(variableType) == 6: position.x else: position.y)
  of 8, 9:
    let dimensions = control.getComponent(GridComponent).getGridDimensions()
    value = float32(if int32(variableType) == 8: dimensions.x else: dimensions.y)
  else: return 0.0'f32
  finiteOrZero(value)

proc setControlVariableValue(control: UIControl, variableType: LayoutVariableType, value, minimum, maximum: float32): uint32 =
  let v = finiteOrZero(value)
  let low = finiteOrZero(minimum)
  let high = finiteOrZero(maximum)
  let kind = int32(variableType)
  case kind
  of 0, 1:
    var position = control.getParentRelativePosition()
    if differs(if kind == 0: position.x else: position.y, v):
      if kind == 0: position.x = v else: position.y = v
      control.setParentRelativePosition(position)
  of 2, 3:
    var size = control.getSize()
    if differs(if kind == 2: size.x else: size.y, v):
      if kind == 2: size.x = v else: size.y = v
      control.setSize(size)
    var minSize = control.getMinSize()
    if differs(if kind == 2: minSize.x else: minSize.y, low):
      if kind == 2: minSize.x = low else: minSize.y = low
      control.setMinSize(minSize)
    var maxSize = control.getMaxSize()
    if differs(if kind == 2: maxSize.x else: maxSize.y, high):
      if kind == 2: maxSize.x = high else: maxSize.y = high
      control.setMaxSize(maxSize)
  of 4, 5:
    let layout = control.getComponent(LayoutComponent)
    if layout != nil:
      var delta = layout.getOffsetDelta()
      if differs(if kind == 4: delta.x else: delta.y, v):
        if kind == 4: delta.x = v else: delta.y = v
        layout.setOffsetDelta(delta, nil)
  of 6, 7:
    let item = control.getComponent(GridItemComponent)
    if item != nil:
      var position = item.getGridPosition()
      if differs(float32(if kind == 6: position.x else: position.y), v):
        if kind == 6: position.x = ftoi(v) else: position.y = ftoi(v)
        item.setGridPosition(position)
  of 8, 9:
    let grid = control.getComponent(GridComponent)
    if grid != nil:
      var dimensions = grid.getGridDimensions()
      if differs(float32(if kind == 8: dimensions.x else: dimensions.y), v):
        if kind == 8: dimensions.x = ftoi(v) else: dimensions.y = ftoi(v)
        grid.setGridDimensions(dimensions)
        if grid.getGridFillDirection() != UiOrientationType.None:
          grid.refreshGridItems()
          return 4
  else: discard
  result = 0

proc construct(self: var LayoutVariable, control: UIControl, variableType: LayoutVariableType) {.impl: "layoutvariable_construct".} =
  self.variableType = variableType
  self.control = control
  self.dependsOnMe = @[]
  self.value = 0
  self.satisfied = false
  self.overridden = false
  construct(self.rule)
  construct(self.minRule)
  construct(self.maxRule)

proc initialize(self: var LayoutVariable) {.impl: "layoutvariable_initialize".} = self.initialize(false)

proc initialize(self: var LayoutVariable, reinitialize: bool) {.impl: "layoutvariable_initializeV2".} =
  if not self.overridden:
    self.satisfied = false
  var fromControl = (int32(self.variableType) and 0xfffe) == 4
  var parent: UIControl = nil
  if not fromControl:
    parent = self.control.getParent()
    fromControl = parent == nil
  if fromControl:
    let value = getControlVariableValue(self.control, self.variableType)
    self.value = value
    self.satisfied = true
    discard setControlVariableValue(self.control, self.variableType, value, value, value)
    return
  if parent.getComponent(GridComponent) != nil:
    self.setGridItemLayoutRule(self.control, parent, self.variableType)
  elif parent.getComponent(StackPanelComponent) != nil:
    self.setStackPanelItemLayoutRule(self.control, parent, self.variableType)
  else:
    self.setRelativeLayoutRule(self.control, parent, self.variableType)
  if self.control.getComponent(GridComponent) != nil:
    self.overrideGridLayoutRule(self.control, parent, self.variableType)
  elif self.control.getComponent(StackPanelComponent) != nil:
    self.overrideStackPanelLayoutRule(self.control, parent, self.variableType)
  elif self.control.hasRenderableComponent():
    self.overrideRenderableLayoutRule(self.control, self.variableType)
  self.addDependsOnMeEntriesForInvalidation(reinitialize)

proc clearSatisfied(self: var LayoutVariable) {.impl: "layoutvariable_clearSatisfied".} =
  if not self.overridden:
    self.satisfied = false

proc setValue(self: var LayoutVariable, a0: float32, a1: float32, a2: float32) {.impl: "layoutvariable_setValue".} =
  self.value = a0
  self.satisfied = true
  discard setControlVariableValue(self.control, self.variableType, a0, a1, a2)

proc setGridItemLayoutRule(self: var LayoutVariable, control: UIControl, parent: UIControl, variableType: LayoutVariableType) {.impl: "layoutvariable_setGridItemLayoutRule".} =
  let grid = parent.getComponent(GridComponent)
  let layout = control.getComponent(LayoutComponent)
  self.rule.clearTerms()
  let rescaling = grid.getGridRescalingType()
  let kind = int32(variableType)
  if cast[uint32](kind) < 8'u32:
    if kind == 0 or kind == 1:
      self.rule.addGridItemPositionTerms(parent, control, variableType, rescaling)
      return
    if kind != 2 and kind != 3:
      if kind == 6 or kind == 7:
        let item = control.getComponent(GridItemComponent)
        if grid.isDynamic():
          self.rule.addDynamicGridItemGridPositionTerm(parent, control, variableType, rescaling, item.getCollectionIndex())
          return
        let position = item.getGridPosition()
        let cell = float32(if kind == 6: position.x else: position.y)
        self.setOverrideValue(cell)
        return
    else:
      let size = layout.getSize()
      let offsets = if kind == 2: size.x else: size.y
      if offsets.len == 0:
        self.rule.addGridItemSizeTerms(parent, variableType)
        return
  self.setRelativeLayoutRule(control, parent, variableType)

proc setStackPanelItemLayoutRule(self: var LayoutVariable, control: UIControl, parent: UIControl, variableType: LayoutVariableType) {.impl: "layoutvariable_setStackPanelItemLayoutRule".} =
  let stack = parent.getComponent(StackPanelComponent)
  self.rule.clearTerms()
  let orientation = stack.getOrientation()
  let kind = int32(variableType)
  if kind == 2 or kind == 3:
    let layout = control.getComponent(LayoutComponent)
    if layout.hasSizeAxisType(variableType, UiLayoutAxisOffsetContainerType(2)) and
        ((kind == 2 and orientation == UiOrientationType.Horizontal) or (kind == 3 and orientation == UiOrientationType.Vertical)):
      self.rule.addStackPanelItemRemainderSizeTerms(parent, control, variableType)
      return
  elif cast[uint32](kind) < 2'u32:
    var i = 0
    while i < parent.getChildren().len:
      if parent.getChildren()[i] == control:
        if i != 0 and (kind != 1 or orientation != UiOrientationType.Horizontal) and (kind != 0 or orientation != UiOrientationType.Vertical):
          let previous = parent.getChildren()[i - 1]
          self.rule.addStackPanelItemPositionTerms(previous, control, variableType, orientation)
          return
        break
      inc i
    control.setParentRelativePosition(GlmVec2())
    return
  self.setRelativeLayoutRule(control, parent, variableType)

proc setRelativeLayoutRule(self: var LayoutVariable, control: UIControl, parent: UIControl, variableType: LayoutVariableType) {.impl: "layoutvariable_setRelativeLayoutRule".} =
  let layout = control.getComponent(LayoutComponent)
  self.rule.clearTerms()
  self.minRule.clearTerms()
  self.maxRule.clearTerms()
  self.satisfied = false
  let kind = int32(variableType)
  case kind
  of 0, 1:
    let axis = LayoutVariableType(kind)
    self.rule.addAnchorTerm(parent, axis, layout.getAnchorFrom(), 1.0'f32, LayoutRuleTermType(6))
    self.rule.addAnchorTerm(control, axis, layout.getAnchorTo(), -1.0'f32, LayoutRuleTermType(5))
    if layout.hasOffsetAxisType(axis, UiLayoutAxisOffsetContainerType(1)):
      let offset = layout.getOffset()
      self.rule.addAxisOffsetTerms(parent, control, if kind == 0: offset.x else: offset.y)
    self.rule.addOffsetDeltaTerm(control, LayoutVariableType(kind + 4))
  of 2, 3:
    if not layout.hasSizeAxisType(LayoutVariableType(kind), UiLayoutAxisOffsetContainerType(0)):
      let size = layout.getSize()
      self.rule.addAxisOffsetTerms(parent, control, if kind == 2: size.x else: size.y)
    else:
      let fallback = @[UiAxisOffset(axisType: UiLayoutAxisType(kind - 1), value: 1.0'f32, operation: UiLayoutAxisOperation(0))]
      self.rule.addAxisOffsetTerms(parent, control, fallback)
    let minimum = layout.getMinSize()
    if int32(if kind == 2: minimum.xType else: minimum.yType) == 1:
      self.minRule.addAxisOffsetTerms(parent, control, if kind == 2: minimum.x else: minimum.y)
    let maximum = layout.getMaxSize()
    if int32(if kind == 2: maximum.xType else: maximum.yType) == 1:
      self.maxRule.addAxisOffsetTerms(parent, control, if kind == 2: maximum.x else: maximum.y)
    if not control.getVisible():
      self.overridden = true
      self.value = 0
      self.satisfied = true
      discard setControlVariableValue(self.control, self.variableType, 0.0'f32, 0.0'f32, 0.0'f32)
  else: discard

proc overrideGridLayoutRule(self: var LayoutVariable, control: UIControl, parent: UIControl, variableType: LayoutVariableType) {.impl: "layoutvariable_overrideGridLayoutRule".} =
  let grid = control.getComponent(GridComponent)
  let layout = control.getComponent(LayoutComponent)
  let rescaling = grid.getGridRescalingType()
  let kind = int32(variableType)
  case kind
  of 2, 3:
    if not layout.hasSizeAxisType(variableType, UiLayoutAxisOffsetContainerType(0)):
      return
    if not grid.isDynamic():
      return
    self.rule.clearTerms()
    self.rule.addGridSizeTerms(control, grid.getGridItemTemplate(), variableType)
  of 8, 9:
    if grid.getNeedsRescaling():
      self.rule.addRescalingGridDimensionTerm(control, grid.getGridItemTemplate(), variableType, rescaling)
    elif grid.getGridFillDirection() == UiOrientationType.None:
      let dimensions = grid.getGridDimensions()
      self.setOverrideValue(float32(if kind == 8: dimensions.x else: dimensions.y))
    else:
      self.rule.addFillGridDimensionTerm(control, grid.getGridItemTemplate(), variableType, grid.getGridFillDirection())
  else: discard

proc overrideStackPanelLayoutRule(self: var LayoutVariable, control: UIControl, parent: UIControl, variableType: LayoutVariableType) {.impl: "layoutvariable_overrideStackPanelLayoutRule".} =
  let stack = control.getComponent(StackPanelComponent)
  let layout = control.getComponent(LayoutComponent)
  let orientation = stack.getOrientation()
  let kind = int32(variableType)
  var axis = 0'i32
  if kind == 3:
    let relative = layout.hasSizeAxisType(variableType, UiLayoutAxisOffsetContainerType(0))
    if orientation != UiOrientationType.Vertical or not relative:
      return
    axis = 6
  elif kind == 2:
    let relative = layout.hasSizeAxisType(variableType, UiLayoutAxisOffsetContainerType(0))
    if orientation != UiOrientationType.Horizontal or not relative:
      return
    axis = 5
  else:
    return
  let offsets = @[UiAxisOffset(axisType: UiLayoutAxisType(axis), value: 1.0'f32, operation: UiLayoutAxisOperation(0))]
  self.rule.clearTerms()
  self.rule.addAxisOffsetTerms(parent, control, offsets)

proc overrideRenderableLayoutRule(self: var LayoutVariable, control: UIControl, variableType: LayoutVariableType) {.impl: "layoutvariable_overrideRenderableLayoutRule".} =
  var value = 0.0'f32
  var found = false
  control.foreachRenderableComponents(proc (component: RenderableComponent) {.closure, raises: [].} =
    if component.overridesLayoutAxisOffset(variableType):
      value = maxss(value, component.getLayoutAxisOffsetOverride(variableType))
      found = true)
  if found:
    let offsets = @[UiAxisOffset(axisType: UiLayoutAxisType(0), value: value, operation: UiLayoutAxisOperation(0))]
    self.rule.clearTerms()
    self.rule.addAxisOffsetTerms(control, control, offsets)

proc addDependsOnMeEntriesForInvalidation(self: var LayoutVariable, a0: bool) {.impl: "layoutvariable_addDependsOnMeEntriesForInvalidation".} =
  var reference: VariableRef
  construct(reference, self.control, self.variableType)
  self.rule.addDependsOnMeEntriesForInvalidation(reference, a0)
  self.minRule.addDependsOnMeEntriesForInvalidation(reference, a0)
  self.maxRule.addDependsOnMeEntriesForInvalidation(reference, a0)

proc getType(self: LayoutVariable): LayoutVariableType {.impl: "layoutvariable_getType".} = self.variableType

proc getValue(self: LayoutVariable): float32 {.impl: "layoutvariable_getValue".} = self.value

proc setOverrideValue(self: var LayoutVariable, value: float32) {.impl: "layoutvariable_setOverrideValue".} =
  self.overridden = true
  let stored = if fne(abs(value), Inf.float32): value else: 0.0'f32
  self.value = stored
  self.satisfied = true
  discard setControlVariableValue(self.control, self.variableType, stored, stored, stored)

proc clearOverrideValue(self: var LayoutVariable) {.impl: "layoutvariable_clearOverrideValue".} =
  self.satisfied = false
  self.overridden = false

proc isSatisfied(self: LayoutVariable): bool {.impl: "layoutvariable_isSatisfied".} = self.satisfied

proc isSatisfiable(self: LayoutVariable): bool {.impl: "layoutvariable_isSatisfiable".} =
  if self.satisfied:
    return true
  result = self.minRule.isSatisfiable() and self.maxRule.isSatisfiable() and self.rule.isSatisfiable()

proc satisfy(self: var LayoutVariable): uint32 {.impl: "layoutvariable_satisfy".} =
  let computed = self.rule.compute()
  let minimumActive = self.minRule.isActive()
  let maximumActive = self.maxRule.isActive()
  let minimum = if minimumActive: self.minRule.compute() else: layoutMinimum
  let maximum = if maximumActive: self.maxRule.compute() else: layoutMaximum
  let clamped = if maximum < computed: maximum else: maxss(computed, minimum)
  self.value = clamped
  self.satisfied = true
  result = setControlVariableValue(self.control, self.variableType, clamped, minimum, maximum)

proc stringizeLayoutVariableType(variableType: LayoutVariableType): string =
  case int32(variableType) and 0xffff
  of 0: "X"
  of 1: "Y"
  of 2: "Width"
  of 3: "Height"
  of 4: "XOffsetDelta"
  of 5: "YOffsetDelta"
  of 6: "XGridPosition"
  of 7: "YGridPosition"
  of 8: "XGridDimension"
  of 9: "YGridDimension"
  else: "Undefined"

proc toString(self: LayoutVariable, stringType: LayoutVariableStringType): string {.impl: "layoutvariable_toString".} =
  var pending = @[initVariableRef(self.control, self.variableType)]
  var visited: seq[pointer]
  while pending.len != 0:
    var current = pending.pop()
    let variable = current.getVariable()
    if cast[pointer](variable) notin visited:
      visited.add cast[pointer](variable)
      let control = current.getControl()
      result.add "["
      result.add control.getPathedName()
      result.add "."
      result.add stringizeLayoutVariableType(current.getType())
      result.add " = "
      if not variable.satisfied:
        result.add "?"
      else:
        result.add streamFloat(variable.value)
      result.add "]"
      if int32(stringType) != 0:
        if not variable.overridden:
          let rule = variable.rule.toString()
          if rule.len != 0:
            result.add " ("
            result.add '\n'
            result.add rule
            result.add ")"
        result.add '\n'
        if int32(stringType) == 2:
          for dependency in variable.rule.getDependantVariables():
            pending.add dependency

proc addDependsOnMeVariable(self: var LayoutVariable, variable: VariableRef, a1: bool) {.impl: "layoutvariable_addDependsOnMeVariable".} =
  if a1:
    for i in 0 ..< self.dependsOnMe.len:
      if self.dependsOnMe[i] == variable:
        return
  self.dependsOnMe.add variable

proc invalidate(self: var LayoutVariable, callback: proc (a0: VariableRef) {.closure, raises: [].}, force: bool) {.impl: "layoutvariable_invalidate".} =
  if not self.overridden and (self.satisfied or force):
    self.satisfied = false
    var reference: VariableRef
    construct(reference, self.control, self.variableType)
    callback(reference)
  var i = 0
  while i < self.dependsOnMe.len:
    let target = self.dependsOnMe[i].getVariable()
    if target != nil:
      if not force:
        if target.satisfied:
          target[].invalidate(callback, false)
      else:
        target[].invalidate(callback, true)
    inc i

proc reinitialize(self: var LayoutVariable) {.impl: "layoutvariable_reinitialize".} = self.initialize(true)

proc removeDependsOnMeEntries(self: var LayoutVariable) {.impl: "layoutvariable_removeDependsOnMeEntries".} =
  self.rule.removeDependsOnMeEntries()
  self.minRule.removeDependsOnMeEntries()
  self.maxRule.removeDependsOnMeEntries()

proc removeDeadDependencies(self: var LayoutVariable) {.impl: "layoutvariable_removeDeadDependencies".} =
  var kept = 0
  for i in 0 ..< self.dependsOnMe.len:
    if self.dependsOnMe[i].isValid():
      if kept != i:
        self.dependsOnMe[kept] = self.dependsOnMe[i]
      inc kept
  self.dependsOnMe.setLen(kept)

proc removeDependencies(self: var LayoutVariable) {.impl: "layoutvariable_removeDependencies".} =
  self.dependsOnMe.setLen(0)
  self.rule.clearTerms()
  self.maxRule.clearTerms()
  self.minRule.clearTerms()
