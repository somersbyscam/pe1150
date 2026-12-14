import api

const
  signalMin = 0'i32
  typeBase = 0x43535343'u64

proc construct(self: BaseCircuitComponent) {.impl: "basecircuitcomponent_construct".} =
  self.sources.components = @[]
  self.chunkPos = default(BlockPos)
  self.unk29 = false
  self.strength = signalMin
  self.direction = 6
  self.isFirstTime = true
  self.needsUpdate = false
  self.shouldEvaluate = true

proc getDirection(self: BaseCircuitComponent): int32 {.impl: "basecircuitcomponent_getDirection".} =
  int32(self.direction)

proc getStrength(self: BaseCircuitComponent): int32 {.impl: "basecircuitcomponent_getStrength".} =
  self.strength

proc setStrength(self: BaseCircuitComponent, strength: int32) {.impl: "basecircuitcomponent_setStrength".} =
  self.strength = strength

proc setDirection(self: BaseCircuitComponent, direction: int8) {.impl: "basecircuitcomponent_setDirection".} =
  self.direction = direction

proc removeSource(self: BaseCircuitComponent, pos: BlockPos, component: BaseCircuitComponent): bool {.impl: "basecircuitcomponent_removeSource".} =
  var i = 0
  while i < self.sources.components.len:
    if self.sources.components[i].pos == pos:
      self.sources.components.delete(i)
      result = true
    else:
      inc i

proc hasDirectPower(self: BaseCircuitComponent): bool {.impl: "basecircuitcomponent_hasDirectPower".} =
  for item in self.sources.components:
    if item.directlyPowered:
      return true
  false

proc addSource(self: BaseCircuitComponent, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, dampening: var int32, directlyPowered: var bool): bool {.impl: "basecircuitcomponent_addSource".} =
  false

proc trackPowerSource(self: BaseCircuitComponent, info: CircuitTrackingInfo, dampening: int32, directlyPowered: bool, data: int32): bool {.impl: "basecircuitcomponent_trackPowerSource".} =
  let pos = info.power.pos
  var i = 0
  while i < self.sources.components.len:
    if self.sources.components[i].pos == pos:
      if not self.sources.components[i].directlyPowered and directlyPowered:
        self.sources.components[i].directlyPowered = true
        self.sources.components[i].dampening = max(info.dampening - 1, 0'i32)
        return true
      if self.sources.components[i].dampening <= info.dampening:
        return false
      self.sources.components[i].dampening = max(info.dampening - 1, 0'i32)
      return true
    inc i
  self.sources.components.add CircuitComponentListItem(component: info.power.component,
    dampening: max(dampening - 1, 0'i32), pos: pos, direction: info.current.direction,
    directlyPowered: directlyPowered, data: data)
  true

proc trackPowerSourceDuplicates(self: BaseCircuitComponent, info: CircuitTrackingInfo, dampening: int32, directlyPowered: bool): bool {.impl: "basecircuitcomponent_trackPowerSourceDuplicates".} =
  let pos = info.power.pos
  let dir = info.current.direction
  var i = 0
  while i < self.sources.components.len:
    if self.sources.components[i].pos == pos and self.sources.components[i].direction == dir:
      if not self.sources.components[i].directlyPowered and directlyPowered:
        self.sources.components[i].directlyPowered = true
        self.sources.components[i].dampening = max(info.dampening - 1, 0'i32)
        return true
      if self.sources.components[i].dampening <= info.dampening:
        return false
      self.sources.components[i].dampening = max(info.dampening - 1, 0'i32)
      return true
    inc i
  self.sources.components.add CircuitComponentListItem(component: info.power.component,
    dampening: max(dampening - 1, 0'i32), pos: pos, direction: dir,
    directlyPowered: directlyPowered, data: 0)
  true

proc calculateValue(self: BaseCircuitComponent, system: var CircuitSystem): bool {.impl: "basecircuitcomponent_calculateValue".} =
  var value = signalMin
  var i = 0
  while i < self.sources.components.len:
    let item = self.sources.components[i]
    let strength = item.component.getStrength()
    var v = strength - item.dampening
    if item.component.isHalfPulse():
      v = 15 - item.dampening
    if v < 0:
      v = 0
    if v > value:
      value = v
    inc i
  let old = self.strength
  self.strength = value
  if old == value:
    return self.isFirstTime and value == 0
  true

proc hasSource(self: BaseCircuitComponent, source: BaseCircuitComponent): bool {.impl: "basecircuitcomponent_hasSource".} =
  var i = 0
  while i < self.sources.components.len:
    let c = self.sources.components[i].component
    if not c.isNil:
      if c == source:
        return true
      if c.hasChildrenSource() and c.hasSource(source):
        return true
    inc i
  false

proc destruct(self: BaseCircuitComponent) {.impl: "basecircuitcomponent_destruct".} =
  self.sources.components = @[]

proc consumePowerAnyDirection(self: BaseCircuitComponent): bool {.impl: "basecircuitcomponent_consumePowerAnyDirection".} =
  false

proc canConsumerPower(self: BaseCircuitComponent): bool {.impl: "basecircuitcomponent_canConsumerPower".} =
  false

proc canStopPower(self: BaseCircuitComponent): bool {.impl: "basecircuitcomponent_canStopPower".} =
  false

proc setStopPower(self: BaseCircuitComponent, stopPower: bool) {.impl: "basecircuitcomponent_setStopPower".} =
  discard

proc getBaseType(self: BaseCircuitComponent): uint64 {.impl: "basecircuitcomponent_getBaseType".} =
  typeBase

proc getInstanceType(self: BaseCircuitComponent): uint64 {.impl: "basecircuitcomponent_getInstanceType".} =
  typeBase

proc allowConnection(self: BaseCircuitComponent, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, directlyPowered: var bool): bool {.impl: "basecircuitcomponent_allowConnection".} =
  true

proc checkLock(self: BaseCircuitComponent, system: var CircuitSystem, pos: BlockPos) {.impl: "basecircuitcomponent_checkLock".} =
  discard

proc evaluate(self: BaseCircuitComponent, system: var CircuitSystem, pos: BlockPos): bool {.impl: "basecircuitcomponent_evaluate".} =
  false

proc cacheValues(self: BaseCircuitComponent, system: var CircuitSystem, pos: BlockPos) {.impl: "basecircuitcomponent_cacheValues".} =
  discard

proc updateDependencies(self: BaseCircuitComponent, graph: var CircuitSceneGraph, pos: BlockPos) {.impl: "basecircuitcomponent_updateDependencies".} =
  discard

proc allowIndirect(self: BaseCircuitComponent): bool {.impl: "basecircuitcomponent_allowIndirect".} =
  false

proc isHalfPulse(self: BaseCircuitComponent): bool {.impl: "basecircuitcomponent_isHalfPulse".} =
  false

proc hasChildrenSource(self: BaseCircuitComponent): bool {.impl: "basecircuitcomponent_hasChildrenSource".} =
  false

proc isSecondaryPowered(self: BaseCircuitComponent): bool {.impl: "basecircuitcomponent_isSecondaryPowered".} =
  false
