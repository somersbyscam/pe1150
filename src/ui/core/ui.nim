import api
import game/components/componentstypes
import ui/core/uicoretypes
import std/parseutils

proc construct(self: var UiLayoutOffset, other: UiLayoutOffset) {.impl: "ui_construct".} = self = other

proc construct(self: var UiSliceSize) {.impl: "ui_constructV2".} = self = UiSliceSize()

proc construct(self: var UiSliceSize, size: float32) {.impl: "ui_constructV3".} = self = UiSliceSize(unk0: size, unk4: size, unk8: size, unkc: size)

proc construct(self: var UiSliceSize, a0: float32, a1: float32, a2: float32, a3: float32) {.impl: "ui_constructV4".} = self = UiSliceSize(unk0: a0, unk4: a1, unk8: a2, unkc: a3)

proc construct(self: var UiAxisOffset) {.impl: "ui_constructV5".} = self = UiAxisOffset()

proc construct(self: var UiAxisOffset, axisType: UiLayoutAxisType, value: float32, operation: UiLayoutAxisOperation) {.impl: "ui_constructV6".} = self = UiAxisOffset(axisType: axisType, value: value, operation: operation)

proc construct(self: var UiAxisOffsetContainer) {.impl: "ui_constructV7".} = self = UiAxisOffsetContainer(containerType: UiLayoutAxisOffsetContainerType(3))

const axisTokens = ["%", "px", "x", "y", "c", "+", "-"]

proc streamFloat(s: string): float32 =
  var i = 0
  while i < s.len and s[i] in {' ', '\t', '\n', '\r', '\v', '\f'}:
    inc i
  var f: float
  if parseFloat(s, f, i) > 0:
    result = float32(f)

proc parseLayoutAxis(T: typedesc[Ui], text: string, axisType: UiLayoutAxisType): UiAxisOffsetContainer {.impl: "ui_parseLayoutAxis".} =
  result.containerType = UiLayoutAxisOffsetContainerType(3)
  if text == "fill":
    result.containerType = UiLayoutAxisOffsetContainerType(2)
    return
  if text == "default":
    result.containerType = UiLayoutAxisOffsetContainerType(0)
    return
  let tokens = Util.split(Util.toLower(text), @axisTokens, true)
  let childrenType = UiLayoutAxisType(if int32(axisType) != 1: 6 else: 5)
  var value = 0.0'f32
  var operation = UiLayoutAxisOperation(0)
  for i in 0 ..< tokens.len:
    let tok = tokens[i]
    if tok notin axisTokens:
      value = streamFloat(tok)
    elif tok == "%":
      var kind = axisType
      if i < tokens.len - 1 and tokens[i + 1].len == 1:
        case tokens[i + 1][0]
        of 'y': kind = UiLayoutAxisType(4)
        of 'x': kind = UiLayoutAxisType(3)
        of 'c': kind = childrenType
        else: discard
      result.offsets.add UiAxisOffset(axisType: kind, value: value * 0.01'f32, operation: operation)
      result.containerType = UiLayoutAxisOffsetContainerType(1)
    elif tok == "x" or tok == "y" or tok == "c":
      discard
    elif tok == "px":
      result.offsets.add UiAxisOffset(axisType: UiLayoutAxisType(0), value: value, operation: operation)
      result.containerType = UiLayoutAxisOffsetContainerType(1)
    elif tok == "+":
      operation = UiLayoutAxisOperation(0)
    elif tok == "-":
      operation = UiLayoutAxisOperation(1)

proc parseLayoutAxis(T: typedesc[Ui], json: JsonValue, index: int32, axisType: UiLayoutAxisType): UiAxisOffsetContainer {.impl: "ui_parseLayoutAxisV2".} =
  let item = if int(index) < int(size(json)): jsonAt(json, int(index)) else: jsonNullPtr()
  if isString(item[]):
    return Ui.parseLayoutAxis(asString(item[], ""), axisType)
  if isNumeric(item[]):
    result.offsets.add UiAxisOffset(axisType: UiLayoutAxisType(0), value: asFloat(item[], 0.0'f32), operation: UiLayoutAxisOperation(0))
    result.containerType = UiLayoutAxisOffsetContainerType(1)
  else:
    result.containerType = UiLayoutAxisOffsetContainerType(0)

proc construct(self: var UiLayoutOffset) {.impl: "ui_constructV8".} = self = UiLayoutOffset()

proc construct(self: var UiLayoutOffset, json: JsonValue) {.impl: "ui_constructV9".} =
  let x = Ui.parseLayoutAxis(json, 0, UiLayoutAxisType(1))
  let y = Ui.parseLayoutAxis(json, 1, UiLayoutAxisType(2))
  self = UiLayoutOffset(x: x.offsets, y: y.offsets, xType: x.containerType, yType: y.containerType)

proc construct(self: var UiLayoutOffset, x: string, y: string) {.impl: "ui_constructV10".} =
  let xAxis = Ui.parseLayoutAxis(x, UiLayoutAxisType(1))
  let yAxis = Ui.parseLayoutAxis(y, UiLayoutAxisType(2))
  self = UiLayoutOffset(x: xAxis.offsets, y: yAxis.offsets, xType: xAxis.containerType, yType: yAxis.containerType)

proc construct(self: var UiLayoutOffset, size: GlmVec2) {.impl: "ui_constructV11".} =
  self = UiLayoutOffset(xType: UiLayoutAxisOffsetContainerType(1), yType: UiLayoutAxisOffsetContainerType(1))
  self.x.add UiAxisOffset(axisType: UiLayoutAxisType(0), value: size.x, operation: UiLayoutAxisOperation(0))
  self.y.add UiAxisOffset(axisType: UiLayoutAxisType(0), value: size.y, operation: UiLayoutAxisOperation(0))

proc construct(self: var UiLayoutOffset, xAxisType: UiLayoutAxisType, x: float32, yAxisType: UiLayoutAxisType, y: float32) {.impl: "ui_constructV12".} =
  self = UiLayoutOffset(xType: UiLayoutAxisOffsetContainerType(1), yType: UiLayoutAxisOffsetContainerType(1))
  self.x.add UiAxisOffset(axisType: xAxisType, value: x, operation: UiLayoutAxisOperation(0))
  self.y.add UiAxisOffset(axisType: yAxisType, value: y, operation: UiLayoutAxisOperation(0))
