import api
import ui/core/uicoretypes

const offsetVariables = [0'i32, 1]

const sizeVariables = [2'i32, 3]

proc layoutTypes(values: array[2, int32]): seq[LayoutVariableType] =
  for v in values:
    result.add LayoutVariableType(v)

proc offsetLess(a, b: UiAxisOffset): bool =
  if int32(a.operation) != int32(b.operation):
    int32(a.operation) < int32(b.operation)
  else:
    int32(a.axisType) < int32(b.axisType)

proc symmetricDifference(a, b: seq[UiAxisOffset]): seq[UiAxisOffset] =
  var i, j = 0
  while i < a.len and j < b.len:
    if offsetLess(a[i], b[j]):
      result.add a[i]
      inc i
    elif offsetLess(b[j], a[i]):
      result.add b[j]
      inc j
    else:
      inc i
      inc j
  while i < a.len:
    result.add a[i]
    inc i
  while j < b.len:
    result.add b[j]
    inc j

proc addMissing(target: var seq[UiAxisOffset], source: seq[UiAxisOffset]) =
  for entry in source:
    var found = false
    for other in target:
      if int32(other.operation) == int32(entry.operation) and int32(other.axisType) == int32(entry.axisType):
        found = true
        break
    if not found:
      target.add UiAxisOffset(axisType: entry.axisType, value: 0.0'f32, operation: entry.operation)

proc sortAxes(self: UIAnimLayout) =
  stdSort(self.fromOffset.x, offsetLess)
  stdSort(self.fromOffset.y, offsetLess)
  stdSort(self.toOffset.x, offsetLess)
  stdSort(self.toOffset.y, offsetLess)

proc construct(self: UIAnimLayout, component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry, applyTo: UIAnimLayoutApplyTo) {.impl: "uianimlayout_construct".} =
  let animationType = if int32(applyTo) != 0: 5 else: 4
  construct(UIAnim(self), UiAnimationType(animationType), component, def, nameRegistry)
  self.applyTo = applyTo
  construct(self.current)
  construct(self.fromOffset)
  construct(self.toOffset)
  self.fromOffset = def.getAsLayoutSize("from", initUiLayoutOffset())
  self.toOffset = def.getAsLayoutSize("to", initUiLayoutOffset())
  self.sortAxes()
  let missingX = symmetricDifference(self.fromOffset.x, self.toOffset.x)
  let missingY = symmetricDifference(self.fromOffset.y, self.toOffset.y)
  addMissing(self.fromOffset.x, missingX)
  addMissing(self.fromOffset.y, missingY)
  addMissing(self.toOffset.x, missingX)
  addMissing(self.toOffset.y, missingY)
  self.sortAxes()
  self.current = self.fromOffset

proc clone(self: UIAnimLayout): UIAnim {.impl: "uianimlayout_clone".} =
  let copy = UIAnimLayout()
  construct(copy, self)
  result = copy

proc tick(self: UIAnimLayout, control: UIControl, dt: float32): bool {.impl: "uianimlayout_tick".} =
  let progress = UIAnim(self).animAdvance(dt)
  for i in 0 ..< self.current.x.len:
    self.current.x[i].value = self.easing(self.fromOffset.x[i].value, self.toOffset.x[i].value, progress)
  for i in 0 ..< self.current.y.len:
    self.current.y[i].value = self.easing(self.fromOffset.y[i].value, self.toOffset.y[i].value, progress)
  let layout = control.getComponent(LayoutComponent)
  if int32(self.applyTo) == 0:
    layout.setOffset(self.current)
    layout.reinitialize(layoutTypes(offsetVariables))
    layout.layout(layoutTypes(offsetVariables), false)
  elif int32(self.applyTo) == 1:
    layout.setSize(self.current)
    layout.reinitialize(layoutTypes(sizeVariables))
    layout.layout(layoutTypes(sizeVariables), false)
  result = not (progress >= 1.0'f32)

proc reset(self: UIAnimLayout, control: UIControl) {.impl: "uianimlayout_reset".} =
  self.state = int32(self.playEventId != -1)
  self.time = 0
  self.current = self.fromOffset
  let layout = control.getComponent(LayoutComponent)
  if layout != nil:
    if int32(self.applyTo) == 1:
      layout.setSize(self.current)
      layout.reinitialize(layoutTypes(sizeVariables))
      layout.layout(layoutTypes(sizeVariables), false)
    elif int32(self.applyTo) == 0:
      layout.setOffset(self.current)
      layout.reinitialize(layoutTypes(offsetVariables))
      layout.layout(layoutTypes(offsetVariables), false)

proc destruct(self: UIAnimLayout) {.impl: "uianimlayout_destruct".} = discard

proc construct(self: UIAnimLayout, other: UIAnimLayout) {.impl: "uianimlayout_constructV2".} =
  construct(UIAnim(self), UIAnim(other))
  self.applyTo = other.applyTo
  self.current = other.current
  self.fromOffset = other.fromOffset
  self.toOffset = other.toOffset
