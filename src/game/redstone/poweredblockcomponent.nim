import api

proc construct(self: PoweredBlockComponent, connections: uint8) {.impl: "poweredblockcomponent_construct".} =
  construct(BaseCircuitComponent(self))
  self.promotedToProducer = false
  self.allowAsPowerSource = true

proc evaluate(self: PoweredBlockComponent, system: var CircuitSystem, pos: BlockPos): bool {.impl: "poweredblockcomponent_evaluate".} =
  false

proc allowConnection(self: PoweredBlockComponent, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, directlyPowered: var bool): bool {.impl: "poweredblockcomponent_allowConnection".} =
  if info.current.typeId == 0x43535452'u64:
    return self.promotedToProducer
  info.current.typeId != 0x43535042'u64

proc addSource(self: PoweredBlockComponent, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, dampening: var int32, directlyPowered: var bool): bool {.impl: "poweredblockcomponent_addSource".} =
  if not self.allowAsPowerSource:
    return false
  if self.unk29:
    return false
  let typeId = info.nearest.typeId
  let was = directlyPowered
  let nearest = info.nearest.component
  self.promotedToProducer = false
  if typeId == 0x43534341'u64:
    let v = info.current.direction == cast[int8](CapacitorComponent(nearest).getPoweroutDirection() and 0xff)
    directlyPowered = v
    self.promotedToProducer = v
  elif typeId == 0x43535452'u64:
    var b = true
    if not was and (info.nearest.direction != info.current.direction or
        info.nearest.pos.y != info.current.pos.y):
      b = info.current.direction == 0
    directlyPowered = b
  elif typeId == 0x43535043'u64:
    var v = false
    if ProducerComponent(nearest).attachedAllowed:
      v = int32(info.current.direction) == nearest.getDirection()
    directlyPowered = v
    self.promotedToProducer = v
  elif typeId == 0x43534343'u64 or typeId == 0x43535042'u64:
    directlyPowered = false
    return false
  self.trackPowerSource(info, dampening, directlyPowered, 0)

proc destruct(self: PoweredBlockComponent) {.impl: "poweredblockcomponent_destruct".} =
  BaseCircuitComponent_destruct(self)

proc canConsumerPower(self: PoweredBlockComponent): bool {.impl: "poweredblockcomponent_canConsumerPower".} =
  true

proc getBaseType(self: PoweredBlockComponent): uint64 {.impl: "poweredblockcomponent_getBaseType".} =
  0x43535042'u64

proc getInstanceType(self: PoweredBlockComponent): uint64 {.impl: "poweredblockcomponent_getInstanceType".} =
  0x43535042'u64

proc hasChildrenSource(self: PoweredBlockComponent): bool {.impl: "poweredblockcomponent_hasChildrenSource".} =
  true
