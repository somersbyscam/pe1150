import api

proc construct(self: ConsumerComponent) {.impl: "consumercomponent_construct".} =
  construct(BaseCircuitComponent(self))
  self.secondaryPowered = false
  self.propagatePower = false
  self.promotedToProducer = false
  self.acceptHalfPulse = false

proc allowConnection(self: ConsumerComponent, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, directlyPowered: var bool): bool {.impl: "consumercomponent_allowConnection".} =
  if info.current.typeId == 0x43535452'u64:
    if self.propagatePower:
      return self.promotedToProducer
  elif info.current.typeId == 0x43534341'u64:
    let d = cast[int8](CapacitorComponent(info.current.component).getPoweroutDirection() and 0xff)
    if d == 6:
      if info.current.direction != 1:
        return false
    elif info.current.direction != d:
      return false
  info.directlyPowered

proc evaluate(self: ConsumerComponent, system: var CircuitSystem, pos: BlockPos): bool {.impl: "consumercomponent_evaluate".} =
  var value = 0'i32
  self.secondaryPowered = false
  var i = 0
  while i < self.sources.components.len:
    let item = self.sources.components[i]
    var v = item.component.getStrength() - item.dampening
    if item.component.isHalfPulse() and not self.acceptHalfPulse:
      v = 15 - item.dampening
    if v < 0:
      v = 0
    if value < v:
      self.secondaryPowered = item.data == 1
      value = v
    inc i
  let old = self.strength
  self.strength = value
  if old == value:
    return self.isFirstTime
  true

proc addSource(self: ConsumerComponent, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, dampening: var int32, directlyPowered: var bool): bool {.impl: "consumercomponent_addSource".} =
  let typeId = info.nearest.typeId
  let was = directlyPowered
  let nearest = info.nearest.component
  directlyPowered = false
  self.promotedToProducer = false
  if not self.propagatePower:
    if typeId == 0x43535042'u64 and not was:
      return false
  elif cast[int64](typeId) <= 0x43535042'i64:
    if typeId == 0x43534341'u64:
      directlyPowered = info.current.direction == 1
      var d = cast[int8](nearest.getDirection() and 0xff)
      var cur: int8
      if d == 6:
        cur = info.current.direction
      else:
        let cap = CapacitorComponent(nearest)
        if cast[int8](cap.getPoweroutDirection() and 0xff) != 6:
          d = cast[int8](cap.getPoweroutDirection() and 0xff)
        cur = info.current.direction
        directlyPowered = cur == d
        self.promotedToProducer = cur == d
      if int32(cur) == nearest.getDirection():
        return false
    elif typeId == 0x43535042'u64 and not was:
      return false
  elif typeId == 0x43535452'u64:
    directlyPowered = true
  elif typeId == 0x43535043'u64:
    var v = false
    if ProducerComponent(nearest).attachedAllowed:
      v = int32(info.current.direction) == nearest.getDirection()
    directlyPowered = v
    self.promotedToProducer = v
  let tracked = self.trackPowerSource(info, dampening, directlyPowered, int32(typeId == 0x43534343'u64))
  directlyPowered and tracked

proc destruct(self: ConsumerComponent) {.impl: "consumercomponent_destruct".} =
  BaseCircuitComponent_destruct(self)

proc canConsumerPower(self: ConsumerComponent): bool {.impl: "consumercomponent_canConsumerPower".} =
  true

proc getBaseType(self: ConsumerComponent): uint64 {.impl: "consumercomponent_getBaseType".} =
  0x43534343'u64

proc getInstanceType(self: ConsumerComponent): uint64 {.impl: "consumercomponent_getInstanceType".} =
  0x43534343'u64

proc isSecondaryPowered(self: ConsumerComponent): bool {.impl: "consumercomponent_isSecondaryPowered".} =
  self.secondaryPowered
