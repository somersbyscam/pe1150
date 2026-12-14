import api

const
  signalMax = 15'i32
  oppositeFacing = [1'i8, 0, 3, 2, 5, 4, 0]

proc construct(self: ComparatorCapacitor) {.impl: "comparatorcapacitor_construct".} =
  construct(CapacitorComponent(self))
  self.rearAnalogStrength = -1
  self.sideAnalogStrengthRight = -1
  self.sideAnalogStrengthLeft = -1
  self.mode = ccmCompare
  self.oldStrength = 0
  self.sideStrengths = 0
  self.rearStrength = 0
  self.sideComponents.components = @[]

proc getPoweroutDirection(self: ComparatorCapacitor): int32 {.impl: "comparatorcapacitor_getPoweroutDirection".} =
  let d = self.getDirection()
  int32(oppositeFacing[d])

proc getOldStrength(self: ComparatorCapacitor): int32 {.impl: "comparatorcapacitor_getOldStrength".} =
  self.oldStrength

proc allowConnection(self: ComparatorCapacitor, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, directlyPowered: var bool): bool {.impl: "comparatorcapacitor_allowConnection".} =
  let d = self.getDirection()
  info.current.direction == oppositeFacing[d]

proc addSource(self: ComparatorCapacitor, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, dampening: var int32, directlyPowered: var bool): bool {.impl: "comparatorcapacitor_addSource".} =
  let d = info.current.direction
  if cast[uint32](int32(d)) > 1'u32 and int32(d) != self.getDirection():
    if info.current.direction != oppositeFacing[self.getDirection()]:
      let t = info.nearest.component.getInstanceType()
      if t != 0x43535452'u64 and t != 0x4d435252'u64 and t != 0x4d434352'u64:
        return false
    if info.nearest.typeId == 0x43535042'u64 and not info.nearest.component.hasDirectPower():
      return false
    discard self.trackPowerSourceDuplicates(info, dampening, directlyPowered)
  false

proc removeSource(self: ComparatorCapacitor, pos: BlockPos, component: BaseCircuitComponent): bool {.impl: "comparatorcapacitor_removeSource".} =
  result = BaseCircuitComponent_removeSource(self, pos, component)
  var i = 0
  while i < self.sideComponents.components.len:
    if self.sideComponents.components[i].pos == pos:
      self.sideComponents.components.delete(i)
      result = true
    else:
      inc i

proc updateDependencies(self: ComparatorCapacitor, graph: var CircuitSceneGraph, pos: BlockPos) {.impl: "comparatorcapacitor_updateDependencies".} =
  var i = 0
  while i < self.sources.components.len:
    let item = self.sources.components[i]
    if item.component.canStopPower():
      self.sources.components.delete(i)
    elif item.direction != oppositeFacing[self.getDirection()]:
      self.sideComponents.components.add CircuitComponentListItem(component: item.component,
        dampening: item.dampening, pos: item.pos, direction: 6, directlyPowered: false, data: 0)
      self.sources.components.delete(i)
    else:
      inc i

proc isSubtractMode(self: ComparatorCapacitor): bool {.impl: "comparatorcapacitor_isSubtractMode".} =
  self.mode == ccmSubtract

proc setMode(self: ComparatorCapacitor, mode: ComparatorCapacitorMode) {.impl: "comparatorcapacitor_setMode".} =
  self.mode = mode

proc clearAnalogStrength(self: ComparatorCapacitor, direction: int8) {.impl: "comparatorcapacitor_clearAnalogStrength".} =
  if int32(direction) == self.getDirection():
    self.rearAnalogStrength = -1
  elif oppositeFacing[self.getDirection()] != direction:
    if Facing.getClockWise(direction) == direction:
      self.sideAnalogStrengthLeft = -1
    else:
      self.sideAnalogStrengthRight = -1

proc setAnalogStrength(self: ComparatorCapacitor, strength: int32, direction: int8) {.impl: "comparatorcapacitor_setAnalogStrength".} =
  if int32(direction) == self.getDirection():
    self.rearAnalogStrength = max(strength, 0'i32)
  elif oppositeFacing[self.getDirection()] != direction:
    if Facing.getClockWise(direction) == direction:
      self.sideAnalogStrengthLeft = max(strength, 0'i32)
    else:
      self.sideAnalogStrengthRight = max(strength, 0'i32)

proc GetRearStrength(self: ComparatorCapacitor): int32 {.impl: "comparatorcapacitor_GetRearStrength".} =
  if self.rearAnalogStrength == -1:
    return self.rearStrength
  self.rearAnalogStrength

proc GetSideStrength(self: ComparatorCapacitor): int32 {.impl: "comparatorcapacitor_GetSideStrength".} =
  if (self.sideAnalogStrengthRight and self.sideAnalogStrengthLeft) == -1:
    return self.sideStrengths
  max(self.sideAnalogStrengthRight, self.sideAnalogStrengthLeft)

proc evaluate(self: ComparatorCapacitor, system: var CircuitSystem, pos: BlockPos): bool {.impl: "comparatorcapacitor_evaluate".} =
  let old = self.strength
  self.oldStrength = old
  let rear = self.GetRearStrength()
  let side = self.GetSideStrength()
  var value: int32
  if self.mode == ccmCompare:
    value = if rear < side: 0'i32 else: rear
  else:
    value = max(rear - side, 0'i32)
  value = min(value, signalMax)
  self.strength = value
  old != value

proc cacheValues(self: ComparatorCapacitor, system: var CircuitSystem, pos: BlockPos) {.impl: "comparatorcapacitor_cacheValues".} =
  self.rearStrength = 0
  self.sideStrengths = 0
  var i = 0
  while i < self.sources.components.len:
    let item = self.sources.components[i]
    let v = max(item.component.getStrength() - item.dampening, 0'i32)
    if self.rearStrength < v:
      self.rearStrength = v
    inc i
  i = 0
  while i < self.sideComponents.components.len:
    let item = self.sideComponents.components[i]
    let v = max(item.component.getStrength() - item.dampening, 0'i32)
    if self.sideStrengths < v:
      self.sideStrengths = v
    inc i

proc destruct(self: ComparatorCapacitor) {.impl: "comparatorcapacitor_destruct".} =
  self.sideComponents.components = @[]
  BaseCircuitComponent_destruct(self)

proc consumePowerAnyDirection(self: ComparatorCapacitor): bool {.impl: "comparatorcapacitor_consumePowerAnyDirection".} =
  true

proc canConsumerPower(self: ComparatorCapacitor): bool {.impl: "comparatorcapacitor_canConsumerPower".} =
  true

proc getInstanceType(self: ComparatorCapacitor): uint64 {.impl: "comparatorcapacitor_getInstanceType".} =
  0x4d434352'u64
