import api
import core/util/coreutiltext

proc construct(self: FloatOption, id: OptionID, captionId: string, saveTag: string, value: float32, min: float32, max: float32) {.impl: "floatoption_construct".} =
  construct(Option(self), id, captionId, saveTag, OptionType.tFloat)
  self.min = min
  self.max = max
  self.value = value
  self.epsilon = 0.001'f32

proc save(self: FloatOption, props: var seq[PropertyFileProperty]) {.impl: "floatoption_save".} =
  props.add PropertyFileProperty(key: self.saveTag, value: streamFloat(self.value))

proc load(self: FloatOption, text: string) {.impl: "floatoption_load".} =
  if Option.read(text, self.value):
    var v = maxss(self.value, self.min)
    if self.max < self.value:
      v = self.max
    self.value = v
    notifyOptionValueChanged(Option(self))

proc set(self: FloatOption, value: float32) {.impl: "floatoption_set".} =
  if abs(self.value - value) > self.epsilon:
    var v = maxss(value, self.min)
    if self.max < value:
      v = self.max
    self.value = v
    notifyOptionValueChanged(Option(self))

proc getValue(self: FloatOption): float32 {.impl: "floatoption_getValue".} =
  self.value

proc destruct(self: FloatOption) {.impl: "floatoption_destruct".} =
  Option_destruct(self)
