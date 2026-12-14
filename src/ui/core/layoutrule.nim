import api
import gamemath
import game/components/componentstypes
import ui/core/uicoretypes

proc destruct(self: var LayoutRule) {.impl: "layoutrule_destruct".} = discard

proc construct(self: var LayoutRule) {.impl: "layoutrule_construct".} = self.terms = @[]

proc isSatisfiable(self: LayoutRule): bool {.impl: "layoutrule_isSatisfiable".} =
  for i in 0 ..< self.terms.len:
    for k in 0 ..< 3:
      let target = self.terms[i].variables[k].getVariable()
      if target != nil and not target[].isSatisfied():
        return false
  result = true

proc compute(self: LayoutRule): float32 {.impl: "layoutrule_compute".} =
  for term in self.terms:
    result += term.compute()

proc toString(self: LayoutRule): string {.impl: "layoutrule_toString".} =
  for i in 0 ..< self.terms.len:
    if not self.terms[i].isZeroTerm():
      result.add self.terms[i].toString()
      result.add '\n'

proc addAxisOffsetTerms(self: var LayoutRule, control: UIControl, parent: UIControl, offsets: seq[UiAxisOffset]) {.impl: "layoutrule_addAxisOffsetTerms".} =
  for offset in offsets:
    let sign = if int32(offset.operation) != 1: 1.0'f32 else: -1.0'f32
    let value = sign * offset.value
    if not (value < 0.0'f32 or value > 0.0'f32):
      continue
    let axis = int32(offset.axisType)
    case axis
    of 0:
      var term: LayoutRuleTerm
      construct(term, value, LayoutRuleTermType(4))
      self.terms.add term
    of 1, 2, 3, 4:
      var reference: VariableRef
      construct(reference, if axis <= 2: control else: parent, LayoutVariableType(if axis == 1 or axis == 3: 2 else: 3))
      var term: LayoutRuleTerm
      construct(term, reference, value, LayoutRuleTermType(if axis <= 2: 0 else: 1))
      self.terms.add term
    of 5, 6:
      var i = 0
      while i < parent.getChildren().len:
        var reference: VariableRef
        construct2(reference, weak(parent.getChildren()[i]), LayoutVariableType(if axis == 5: 2 else: 3))
        var term: LayoutRuleTerm
        construct(term, reference, value, LayoutRuleTermType(2))
        self.terms.add term
        inc i
    else: discard

proc addAnchorTerm(self: var LayoutRule, control: UIControl, variableType: LayoutVariableType, anchor: UiAnchorPoint, factor: float32, termType: LayoutRuleTermType) {.impl: "layoutrule_addAnchorTerm".} =
  var scaled = factor
  let a = int(ord(anchor))
  if int32(variableType) == 0:
    if a <= 7:
      if ((0x49 shr a) and 1) != 0:
        return
      if ((0x92 shr a) and 1) != 0:
        scaled = factor * 0.5'f32
  else:
    if a >= 3 and a <= 5:
      scaled = factor * 0.5'f32
    elif a < 3:
      return
  if scaled < 0.0'f32 or scaled > 0.0'f32:
    var reference: VariableRef
    construct(reference, control, LayoutVariableType(if int32(variableType) != 0: 3 else: 2))
    var term: LayoutRuleTerm
    construct(term, reference, scaled, termType)
    self.terms.add term

const gridEpsilon = 1.1920928955078125e-07'f32

type GridCompute = proc (a0: array[3, VariableRef]): float32 {.closure, raises: [].}

proc gridSizeType(orientation: UiOrientationType): LayoutVariableType =
  LayoutVariableType(if orientation == UiOrientationType.Vertical: 3 else: 2)

proc addComputedTerm(self: var LayoutRule, variables: seq[VariableRef], compute: GridCompute, termType: int32) =
  var term: LayoutRuleTerm
  construct(term, variables, compute, LayoutRuleTermType(termType))
  self.terms.add term

proc addDynamicGridItemGridPositionTerm(self: var LayoutRule, control: UIControl, parent: UIControl, variableType: LayoutVariableType, orientation: UiOrientationType, a4: int32) {.impl: "layoutrule_addDynamicGridItemGridPositionTerm".} =
  let grid = weak(control.weakRef())
  let kind = int32(variableType)
  var first, second: VariableRef
  construct(first, control, gridSizeType(orientation))
  construct(second, parent, gridSizeType(orientation))
  self.addComputedTerm(@[first, second], proc (variables: array[3, VariableRef]): float32 {.closure, raises: [].} =
    let a = variables[0].getVariable()
    let b = variables[1].getVariable()
    var perLine = 0'i32
    if orientation == UiOrientationType.Vertical:
      var lines = floor(a[].getValue() / b[].getValue())
      if not (lines >= 1.0'f32):
        lines = 1.0'f32
      let owner = grid.lock()
      if owner != nil:
        perLine = truncInt32(ceil(float32(uint32(owner.getChildren().len)) / lines))
    else:
      let count = truncInt32(a[].getValue() / b[].getValue())
      perLine = if count > 0: count else: 1
    if kind == 6:
      float32(a4 mod perLine)
    else:
      float32(a4 div perLine), 0xe)

proc addGridItemPositionTerms(self: var LayoutRule, control: UIControl, parent: UIControl, variableType: LayoutVariableType, orientation: UiOrientationType) {.impl: "layoutrule_addGridItemPositionTerms".} =
  let kind = int32(variableType)
  let axis = int32(kind != 0)
  let sizeType = LayoutVariableType(axis + 2)
  let positionType = LayoutVariableType(axis + 6)
  if (kind == 0 and orientation == UiOrientationType.Horizontal) or (kind == 1 and orientation == UiOrientationType.Vertical):
    var itemSize, itemCell: VariableRef
    construct(itemSize, parent, sizeType)
    construct(itemCell, parent, positionType)
    var term: LayoutRuleTerm
    construct(term, @[itemSize, itemCell], 1.0'f32, LayoutRuleTermType(8))
    self.terms.add term
    var gridSize, cellSize: VariableRef
    construct(gridSize, control, sizeType)
    construct(cellSize, parent, sizeType)
    self.addComputedTerm(@[gridSize, cellSize], proc (variables: array[3, VariableRef]): float32 {.closure, raises: [].} =
      let a = variables[0].getVariable()
      let b = variables[1].getVariable()
      let divisor = b[].getValue()
      if not (abs(divisor) >= gridEpsilon):
        return 0.0'f32
      (a[].getValue() mod divisor) * 0.5'f32, 0xd)
  else:
    var dimension, gridSize, itemCell: VariableRef
    construct(dimension, control, LayoutVariableType(axis or 8))
    construct(gridSize, control, sizeType)
    construct(itemCell, parent, positionType)
    self.addComputedTerm(@[dimension, gridSize, itemCell], proc (variables: array[3, VariableRef]): float32 {.closure, raises: [].} =
      let a = variables[0].getVariable()
      let b = variables[1].getVariable()
      let c = variables[2].getVariable()
      let count = a[].getValue()
      if not (abs(count) >= gridEpsilon):
        return 0.0'f32
      let cell = b[].getValue() / count
      cell * c[].getValue(), 7)

proc addGridItemSizeTerms(self: var LayoutRule, control: UIControl, variableType: LayoutVariableType) {.impl: "layoutrule_addGridItemSizeTerms".} =
  var dimension, size: VariableRef
  construct(dimension, control, LayoutVariableType(int32(int32(variableType) != 2) or 8))
  construct(size, control, variableType)
  self.addComputedTerm(@[dimension, size], proc (variables: array[3, VariableRef]): float32 {.closure, raises: [].} =
    let a = variables[0].getVariable()
    let b = variables[1].getVariable()
    let count = a[].getValue()
    if not (abs(count) >= gridEpsilon):
      return 0.0'f32
    b[].getValue() / count, 9)

proc addGridSizeTerms(self: var LayoutRule, control: UIControl, parent: UIControl, variableType: LayoutVariableType) {.impl: "layoutrule_addGridSizeTerms".} =
  var dimension, size: VariableRef
  construct(dimension, control, LayoutVariableType(int32(int32(variableType) != 2) or 8))
  construct(size, parent, variableType)
  var term: LayoutRuleTerm
  construct(term, @[dimension, size], 1.0'f32, LayoutRuleTermType(3))
  self.terms.add term

proc addRescalingGridDimensionTerm(self: var LayoutRule, control: UIControl, parent: UIControl, variableType: LayoutVariableType, orientation: UiOrientationType) {.impl: "layoutrule_addRescalingGridDimensionTerm".} =
  let grid = weak(control.weakRef())
  let kind = int32(variableType)
  var first, second: VariableRef
  construct(first, control, gridSizeType(orientation))
  construct(second, parent, gridSizeType(orientation))
  self.addComputedTerm(@[first, second], proc (variables: array[3, VariableRef]): float32 {.closure, raises: [].} =
    let a = variables[0].getVariable()
    let b = variables[1].getVariable()
    var children = 0.0'f32
    let owner = grid.lock()
    if owner != nil:
      children = float32(int32(owner.getChildren().len))
    if orientation == UiOrientationType.Vertical:
      let lines = maxss(1.0'f32, floor(a[].getValue() / b[].getValue()))
      if kind == 9:
        return ceil(lines)
      return float32(truncInt32(ceil(children / lines)))
    let count = truncInt32(a[].getValue() / b[].getValue())
    let perLine = if count > 0: count else: 1
    if kind == 9:
      return ceil(maxss(children / float32(perLine), 1.0'f32))
    float32(perLine), 0xf)

proc addFillGridDimensionTerm(self: var LayoutRule, control: UIControl, parent: UIControl, variableType: LayoutVariableType, orientation: UiOrientationType) {.impl: "layoutrule_addFillGridDimensionTerm".} =
  let kind = int32(variableType)
  var first, second: VariableRef
  construct(first, control, gridSizeType(orientation))
  construct(second, parent, gridSizeType(orientation))
  self.addComputedTerm(@[first, second], proc (variables: array[3, VariableRef]): float32 {.closure, raises: [].} =
    let a = variables[0].getVariable()
    let b = variables[1].getVariable()
    if (orientation == UiOrientationType.Horizontal and kind == 8) or (orientation == UiOrientationType.Vertical and kind == 9):
      return ceil(maxss(1.0'f32, floor(a[].getValue() / b[].getValue())))
    1.0'f32, 0x10)

proc addStackPanelItemPositionTerms(self: var LayoutRule, control: UIControl, parent: UIControl, variableType: LayoutVariableType, orientation: UiOrientationType) {.impl: "layoutrule_addStackPanelItemPositionTerms".} =
  var reference: VariableRef
  construct(reference, control, variableType)
  var term: LayoutRuleTerm
  construct(term, reference, 1.0'f32, LayoutRuleTermType(10))
  self.terms.add term
  var size: VariableRef
  construct(size, control, LayoutVariableType(if int32(variableType) != 0: 3 else: 2))
  var sizeTerm: LayoutRuleTerm
  construct(sizeTerm, size, 1.0'f32, LayoutRuleTermType(10))
  self.terms.add sizeTerm

proc addStackPanelItemRemainderSizeTerms(self: var LayoutRule, control: UIControl, parent: UIControl, variableType: LayoutVariableType) {.impl: "layoutrule_addStackPanelItemRemainderSizeTerms".} =
  var reference: VariableRef
  construct(reference, control, variableType)
  var term: LayoutRuleTerm
  construct(term, reference, 1.0'f32, LayoutRuleTermType(0xb))
  self.terms.add term
  var i = 0
  while i < control.getChildren().len:
    let child = control.getChildren()[i]
    if child != parent:
      var sibling: VariableRef
      construct2(sibling, weak(child), variableType)
      var siblingTerm: LayoutRuleTerm
      construct(siblingTerm, sibling, -1.0'f32, LayoutRuleTermType(0xc))
      self.terms.add siblingTerm
    inc i

proc addOffsetDeltaTerm(self: var LayoutRule, control: UIControl, variableType: LayoutVariableType) {.impl: "layoutrule_addOffsetDeltaTerm".} =
  var reference: VariableRef
  construct(reference, control, variableType)
  var term: LayoutRuleTerm
  construct(term, reference, 1.0'f32, LayoutRuleTermType(0x11))
  self.terms.add term

proc getDependantVariables(self: LayoutRule): seq[VariableRef] {.impl: "layoutrule_getDependantVariables".} =
  for term in self.terms:
    term.gatherDependentVariables(result)

proc clearTerms(self: var LayoutRule) {.impl: "layoutrule_clearTerms".} = self.terms.setLen(0)

proc isActive(self: var LayoutRule): bool {.impl: "layoutrule_isActive".} = self.terms.len != 0

proc addDependsOnMeEntriesForInvalidation(self: var LayoutRule, variable: VariableRef, a1: bool) {.impl: "layoutrule_addDependsOnMeEntriesForInvalidation".} =
  for term in self.terms.mitems:
    term.addDependsOnMeEntriesForInvalidation(variable, a1)

proc removeDependsOnMeEntries(self: var LayoutRule) {.impl: "layoutrule_removeDependsOnMeEntries".} =
  for term in self.terms.mitems:
    term.removeDependsOnMeEntries()
