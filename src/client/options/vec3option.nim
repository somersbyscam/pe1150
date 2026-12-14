import api
import core/util/coreutiltext

proc construct(self: Vec3Option, id: OptionID, captionId: string, saveTag: string, value: Vec3) {.impl: "vec3option_construct".} =
  construct(Option(self), id, captionId, saveTag, OptionType.tVec3)
  self.value = value

proc save(self: Vec3Option, props: var seq[PropertyFileProperty]) {.impl: "vec3option_save".} =
  props.add PropertyFileProperty(key: self.saveTag, value: streamFloat(self.value.x) & " " & streamFloat(self.value.y) & " " & streamFloat(self.value.z))

proc load(self: Vec3Option, text: string) {.impl: "vec3option_load".} =
  discard Option.read(text, self.value)
  notifyOptionValueChanged(Option(self))

proc set(self: Vec3Option, value: Vec3) {.impl: "vec3option_set".} =
  if zfEq(self.value.x, value.x) and zfEq(self.value.y, value.y) and zfEq(self.value.z, value.z):
    return
  self.value = value
  notifyOptionValueChanged(Option(self))

proc getValue(self: Vec3Option): Vec3 {.impl: "vec3option_getValue".} =
  self.value

proc destruct(self: Vec3Option) {.impl: "vec3option_destruct".} =
  Option_destruct(self)
