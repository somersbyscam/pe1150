import api

const
  signalMin = 0'i32
  signalMax = 15'i32
  oppositeFacing = [1'i8, 0, 3, 2, 5, 4, 0]

proc construct(self: PulseCapacitor) {.impl: "pulsecapacitor_construct".} =
  construct(CapacitorComponent(self))
  self.powered = false
  self.newPowered = false

proc allowConnection(self: PulseCapacitor, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, directlyPowered: var bool): bool {.impl: "pulsecapacitor_allowConnection".} =
  let d = self.getDirection()
  info.current.direction == oppositeFacing[d]

proc getPoweroutDirection(self: PulseCapacitor): int32 {.impl: "pulsecapacitor_getPoweroutDirection".} =
  int32(cast[int8](self.getDirection() and 0xff))

proc evaluate(self: PulseCapacitor, system: var CircuitSystem, pos: BlockPos): bool {.impl: "pulsecapacitor_evaluate".} =
  self.powered = self.newPowered
  self.newPowered = false
  self.powered

proc setStrength(self: PulseCapacitor, strength: int32) {.impl: "pulsecapacitor_setStrength".} =
  self.newPowered = strength != 0

proc getStrength(self: PulseCapacitor): int32 {.impl: "pulsecapacitor_getStrength".} =
  if self.powered: signalMax else: signalMin

proc destruct(self: PulseCapacitor) {.impl: "pulsecapacitor_destruct".} =
  BaseCircuitComponent_destruct(self)

proc consumePowerAnyDirection(self: PulseCapacitor): bool {.impl: "pulsecapacitor_consumePowerAnyDirection".} =
  false

proc canConsumerPower(self: PulseCapacitor): bool {.impl: "pulsecapacitor_canConsumerPower".} =
  false

proc getInstanceType(self: PulseCapacitor): uint64 {.impl: "pulsecapacitor_getInstanceType".} =
  0x4d435043'u64
