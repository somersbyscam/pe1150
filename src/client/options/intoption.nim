import api

proc construct(self: IntOption, id: OptionID, captionId: string, saveTag: string, value: int32, values: seq[int32], a5: bool) {.impl: "intoption_construct".} =
  construct(Option(self), id, captionId, saveTag, OptionType.tInt)
  var hi, lo: int32
  if values.len > 0:
    hi = values[0]
    lo = values[0]
  for v in values:
    if v > hi:
      hi = v
    if v < lo:
      lo = v
  self.max = hi
  self.min = lo
  self.value = value
  self.unk34 = a5
  self.values = values
  self.saveCallback = nil

proc construct(self: IntOption, id: OptionID, captionId: string, saveTag: string, value: int32, a4: bool, min: int32, max: int32) {.impl: "intoption_constructV2".} =
  construct(Option(self), id, captionId, saveTag, OptionType.tInt)
  self.max = max
  self.min = min
  self.value = value
  self.unk34 = a4
  self.values = @[]
  self.saveCallback = nil

proc save(self: IntOption, props: var seq[PropertyFileProperty]) {.impl: "intoption_save".} =
  var v = self.value
  if self.saveCallback != nil:
    v = self.saveCallback(v)
  props.add PropertyFileProperty(key: self.saveTag, value: $v)

proc load(self: IntOption, text: string) {.impl: "intoption_load".} =
  if Option.read(text, self.value):
    self.value = self.validate(self.value)
    notifyOptionValueChanged(Option(self))

proc validate(self: IntOption, value: int32): int32 {.impl: "intoption_validate".} =
  if not self.unk34:
    return value
  if self.values.len == 0:
    var v = self.min
    if self.min < value:
      v = value
    if self.max < value:
      return self.max
    return v
  if value in self.values:
    return value
  result = self.values[0]
  var best = absw(value -% result)
  for i in 1 ..< self.values.len:
    let d = absw(value -% self.values[i])
    if d < best:
      result = self.values[i]
    if d <= best:
      best = d

proc set(self: IntOption, value: int32) {.impl: "intoption_set".} =
  if self.value != value:
    self.value = self.validate(value)
    notifyOptionValueChanged(Option(self))

proc getValue(self: IntOption): int32 {.impl: "intoption_getValue".} =
  self.value

proc getValues(self: IntOption): seq[int32] {.impl: "intoption_getValues".} =
  self.values

proc setSaveCallBack(self: IntOption, callback: IntOptionSaveCallback) {.impl: "intoption_setSaveCallBack".} =
  self.saveCallback = callback

proc destruct(self: IntOption) {.impl: "intoption_destruct".} =
  self.saveCallback = nil
  self.values = @[]
  Option_destruct(self)
