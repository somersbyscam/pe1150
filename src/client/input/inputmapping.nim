import api

proc construct(self: var InputMapping, other: InputMapping) {.impl: "inputmapping_construct".} =
  self = other

proc construct(self: var InputMapping) {.impl: "inputmapping_constructV2".} =
  self = default(InputMapping)
  construct(self.touchMapping)

proc construct(self: var InputMapping, keyboardMapping: var KeyboardInputMapping, mouseMapping: var MouseInputMapping, touchMapping: var TouchInputMapping, gamePadMapping: var GameControllerInputMapping, motionControllerMapping: var GameControllerInputMapping, ggvMapping: var GGVInputMapping, testAutoMapping: var TestAutoInputMapping, chordMappings: var seq[ChordButtonMapping], deviceButtonMappings: var seq[DeviceButtonMapping]) {.impl: "inputmapping_constructV3".} =
  self.keyboardMapping = keyboardMapping
  self.mouseMapping = mouseMapping
  self.touchMapping = touchMapping
  self.gamePadMapping = gamePadMapping
  self.motionControllerMapping = motionControllerMapping
  self.ggvMapping = ggvMapping
  self.testAutoMapping = testAutoMapping
  self.chordMappings = chordMappings
  self.deviceButtonMappings = deviceButtonMappings

proc destruct(self: var InputMapping) {.impl: "inputmapping_destruct".} =
  self = default(InputMapping)

proc registerNames(self: InputMapping, registry: var NameRegistry) {.impl: "inputmapping_registerNames".} =
  for name in self.getButtonDifference(nil):
    registry.registerName(name)

template eachButtonName(m: InputMapping, op: untyped) =
  for b in m.keyboardMapping.keyBindings: op(b.name)
  for b in m.mouseMapping.buttonBindings: op(b.name)
  for b in m.touchMapping.glyphButtonBindings: op(b.unk0)
  for b in m.touchMapping.textButtonBindings: op(b.unk0)
  if m.touchMapping.turnInteractBinding.unk8.len != 0: op(m.touchMapping.turnInteractBinding.unk8)
  if m.touchMapping.turnInteractBinding.unk4.len != 0: op(m.touchMapping.turnInteractBinding.unk4)
  if m.touchMapping.turnInteractBinding.unk0.len != 0: op(m.touchMapping.turnInteractBinding.unk0)
  for b in m.gamePadMapping.buttonBindings: op(b.name)
  for b in m.gamePadMapping.triggerBindings: op(b.name)
  for b in m.motionControllerMapping.buttonBindings: op(b.name)
  for b in m.motionControllerMapping.triggerBindings: op(b.name)
  for b in m.ggvMapping.eventBindings: op(b.name)
  for b in m.ggvMapping.vectorBindings: op(b.name)
  for b in m.ggvMapping.unkc: op(b.name)
  for b in m.ggvMapping.deviceButtonMappings: op(b.name)
  for b in m.chordMappings: op(b.name)
  for b in m.testAutoMapping.bindings: op(b.name)
  for b in m.deviceButtonMappings: op(b.name)

proc getButtonDifference(self: InputMapping, other: ptr InputMapping): seq[string] {.impl: "inputmapping_getButtonDifference".} =
  var names: HashSetStd[string]
  template add(n: string) = names.incl(n)
  template remove(n: string) = names.excl(n)
  eachButtonName(self, add)
  if other != nil:
    eachButtonName(other[], remove)
  for n in names:
    result.add n

proc getStickDifference(self: InputMapping, other: ptr InputMapping): seq[DirectionId] {.impl: "inputmapping_getStickDifference".} =
  var ids: HashSetStd[int32]
  for b in self.gamePadMapping.stickBindings: ids.incl(int32(b.directionId))
  for b in self.motionControllerMapping.stickBindings: ids.incl(int32(b.directionId))
  for b in other.gamePadMapping.stickBindings: ids.excl(int32(b.directionId))
  for b in other.motionControllerMapping.stickBindings: ids.excl(int32(b.directionId))
  for id in ids:
    result.add DirectionId(id)
