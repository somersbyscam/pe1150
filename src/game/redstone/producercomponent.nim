import api

proc canStopPower(self: ProducerComponent): bool {.impl: "producercomponent_canStopPower".} =
  self.stopPower

proc setStopPower(self: ProducerComponent, stopPower: bool) {.impl: "producercomponent_setStopPower".} =
  self.stopPower = stopPower

proc construct(self: ProducerComponent) {.impl: "producercomponent_construct".} =
  construct(BaseCircuitComponent(self))
  self.nextStrength = 0
  self.stopPower = false
  self.attachedAllowed = false

proc allowAttachments(self: ProducerComponent, attached: bool) {.impl: "producercomponent_allowAttachments".} =
  self.attachedAllowed = attached

proc allowConnection(self: ProducerComponent, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, directlyPowered: var bool): bool {.impl: "producercomponent_allowConnection".} =
  if self.attachedAllowed:
    return true
  info.current.component.getBaseType() != 0x43535042'u64

proc evaluate(self: ProducerComponent, system: var CircuitSystem, pos: BlockPos): bool {.impl: "producercomponent_evaluate".} =
  self.strength = self.nextStrength
  false

proc setStrength(self: ProducerComponent, strength: int32) {.impl: "producercomponent_setStrength".} =
  self.nextStrength = strength
  if self.isFirstTime:
    self.strength = strength

proc destruct(self: ProducerComponent) {.impl: "producercomponent_destruct".} =
  BaseCircuitComponent_destruct(self)

proc getBaseType(self: ProducerComponent): uint64 {.impl: "producercomponent_getBaseType".} =
  0x43535043'u64

proc getInstanceType(self: ProducerComponent): uint64 {.impl: "producercomponent_getInstanceType".} =
  0x43535043'u64
