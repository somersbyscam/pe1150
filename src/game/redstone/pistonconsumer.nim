import api

proc construct(self: PistonConsumer) {.impl: "pistonconsumer_construct".} =
  construct(ConsumerComponent(self))
  self.blockedFace = 6

proc destruct(self: PistonConsumer) {.impl: "pistonconsumer_destruct".} =
  BaseCircuitComponent_destruct(self)

proc setBlockPowerFace(self: PistonConsumer, face: int8) {.impl: "pistonconsumer_setBlockPowerFace".} =
  if face == 1:
    self.blockedFace = 0
  elif face == 0:
    self.blockedFace = 1
  else:
    self.blockedFace = face

proc allowConnection(self: PistonConsumer, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, directlyPowered: var bool): bool {.impl: "pistonconsumer_allowConnection".} =
  true

proc addSource(self: PistonConsumer, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, dampening: var int32, directlyPowered: var bool): bool {.impl: "pistonconsumer_addSource".} =
  const opp = [1'i8, 0, 3, 2, 5, 4, 0]
  var d = info.current.direction
  if self.blockedFace != d:
    if info.nearest.typeId == 0x43535042'u64:
      if not directlyPowered:
        return false
    elif info.nearest.typeId == 0x43534341'u64:
      if int32(d) == info.nearest.component.getDirection():
        return false
      d = info.current.direction
    discard self.trackPowerSource(info, dampening, directlyPowered, int32(d == opp[self.getDirection()]))
  false

proc consumePowerAnyDirection(self: PistonConsumer): bool {.impl: "pistonconsumer_consumePowerAnyDirection".} =
  true

proc getInstanceType(self: PistonConsumer): uint64 {.impl: "pistonconsumer_getInstanceType".} =
  0x4d435049'u64
