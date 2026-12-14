import api

proc construct(self: RepeaterCapacitor) {.impl: "repeatercapacitor_construct".} =
  construct(CapacitorComponent(self))
  self.insertDelay = 0
  self.powered = false
  self.nextPower = false
  self.locked = true
  self.pulseCount = 0
  self.pulse = false
  self.nextPulse = false
  self.sideComponents.components = @[]
  for i in 0 .. 3:
    self.onStates[i] = rcsOffLocked

proc getPoweroutDirection(self: RepeaterCapacitor): int32 {.impl: "repeatercapacitor_getPoweroutDirection".} =
  let d = self.getDirection()
  int32(Facing.OPPOSITE_FACING[d])

proc allowConnection(self: RepeaterCapacitor, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, directlyPowered: var bool): bool {.impl: "repeatercapacitor_allowConnection".} =
  let d = self.getDirection()
  info.current.direction == Facing.OPPOSITE_FACING[d]

proc addSource(self: RepeaterCapacitor, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, dampening: var int32, directlyPowered: var bool): bool {.impl: "repeatercapacitor_addSource".} =
  let cur = info.current.direction
  let d = self.getDirection()
  if info.nearest.typeId == 0x43535042'u64:
    let direct = info.nearest.component.hasDirectPower()
    if int32(cur) == d:
      return false
    if not directlyPowered:
      return false
    if not direct:
      return false
  elif int32(cur) == d:
    return false
  let back = cur == Facing.OPPOSITE_FACING[d]
  let t = info.nearest.component.getInstanceType()
  if back or t == 0x4d435252'u64 or t == 0x4d434352'u64:
    discard self.trackPowerSource(info, dampening, directlyPowered, int32(back))
  false

proc setStrength(self: RepeaterCapacitor, strength: int32) {.impl: "repeatercapacitor_setStrength".} =
  self.powered = strength != 0
  var n = self.insertDelay
  if n > -2:
    self.onStates[0] = if strength != 0: rcsOnLocked else: rcsOffLocked
    n = self.insertDelay
    if n > -1:
      var i = -1'i32
      while true:
        self.onStates[i + 2] = if self.powered: rcsOnLocked else: rcsOffLocked
        n = self.insertDelay
        inc i
        if i >= n:
          break
  if n + 1 < 5:
    for k in n + 1 .. 4:
      self.onStates[k] = rcsOff

proc getStrength(self: RepeaterCapacitor): int32 {.impl: "repeatercapacitor_getStrength".} =
  if self.powered: Redstone.SIGNAL_MAX else: Redstone.SIGNAL_MIN

proc setDelay(self: RepeaterCapacitor, delay: int32) {.impl: "repeatercapacitor_setDelay".} =
  self.insertDelay = if delay < 4: max(delay, 0'i32) else: 3'i32

proc evaluate(self: RepeaterCapacitor, system: var CircuitSystem, pos: BlockPos): bool {.impl: "repeatercapacitor_evaluate".} =
  let old = self.powered
  if self.locked:
    return false
  self.delayPulse(if self.nextPower: rcsOn else: rcsOff)
  if self.insertDelay > 0:
    if (self.pulseCount == 2 and self.pulse) or self.pulseCount <= self.insertDelay:
      self.extendPulse()
    else:
      self.alternatePulse()
  self.powered = (ord(self.onStates[0]) or 2) == 3
  old != self.powered

proc delayPulse(self: RepeaterCapacitor, state: RepeaterCapacitorStates) {.impl: "repeatercapacitor_delayPulse".} =
  var n = self.insertDelay
  if n > 0:
    var i = 0'i32
    while i < self.insertDelay:
      self.onStates[i] = self.onStates[i + 1]
      inc i
    n = self.insertDelay
    if n > 3:
      return
  for k in n .. 3:
    self.onStates[k] = state

proc alternatePulse(self: RepeaterCapacitor) {.impl: "repeatercapacitor_alternatePulse".} =
  if self.insertDelay > 0 and (ord(self.onStates[0]) or 1) == 1:
    let b = self.nextPulse
    self.nextPulse = not b
    var i = 0'i32
    while true:
      self.onStates[i] = if b: rcsOnLocked else: rcsOffLocked
      inc i
      if i > self.insertDelay:
        break

proc extendPulse(self: RepeaterCapacitor) {.impl: "repeatercapacitor_extendPulse".} =
  let n = self.insertDelay
  if n < 1:
    return
  if self.onStates[1] == rcsOn:
    if self.onStates[0] == rcsOnLocked:
      self.onStates[1] = rcsOnLocked
      return
  elif self.onStates[1] == rcsOff and self.onStates[0] == rcsOffLocked:
    self.onStates[1] = rcsOffLocked
    return
  let st = self.onStates[0]
  if (ord(st) or 1) != 1:
    return
  var count = 0'i32
  for k in 0 .. n:
    if self.onStates[k] == st:
      inc count
  var v = rcsOnLocked
  if st == rcsOff:
    v = if count <= n: rcsOnLocked else: rcsOffLocked
  var i = 0'i32
  while true:
    self.onStates[i] = v
    inc i
    if i > self.insertDelay:
      break

proc checkLock(self: RepeaterCapacitor, system: var CircuitSystem, pos: BlockPos) {.impl: "repeatercapacitor_checkLock".} =
  self.locked = false
  var i = 0
  while i < self.sideComponents.components.len:
    let item = self.sideComponents.components[i]
    if item.dampening < item.component.getStrength():
      self.locked = true
      self.onStates[1] = self.onStates[0]
      self.onStates[2] = self.onStates[0]
      self.onStates[3] = self.onStates[0]
      return
    inc i

proc cacheValues(self: RepeaterCapacitor, system: var CircuitSystem, pos: BlockPos) {.impl: "repeatercapacitor_cacheValues".} =
  self.nextPower = false
  var i = 0
  while i < self.sources.components.len:
    let item = self.sources.components[i]
    if item.dampening < item.component.getStrength():
      self.nextPower = true
      break
    inc i
  if not self.locked:
    if self.pulse == self.nextPower:
      self.pulseCount = 0
    else:
      let c = self.pulseCount
      self.pulseCount = c + 1
      let v = not self.pulse
      if c == 0:
        self.nextPulse = v
      self.pulse = v

proc removeSource(self: RepeaterCapacitor, pos: BlockPos, component: BaseCircuitComponent): bool {.impl: "repeatercapacitor_removeSource".} =
  result = BaseCircuitComponent_removeSource(self, pos, component)
  var i = 0
  while i < self.sideComponents.components.len:
    if self.sideComponents.components[i].pos == pos:
      self.sideComponents.components.delete(i)
      result = true
    else:
      inc i

proc updateDependencies(self: RepeaterCapacitor, graph: var CircuitSceneGraph, pos: BlockPos) {.impl: "repeatercapacitor_updateDependencies".} =
  var i = 0
  while i < self.sources.components.len:
    let item = self.sources.components[i]
    if item.data == 1:
      inc i
    else:
      self.sideComponents.components.add CircuitComponentListItem(component: item.component,
        dampening: item.dampening, pos: item.pos, direction: 6, directlyPowered: false, data: 0)
      self.sources.components.delete(i)

proc destruct(self: RepeaterCapacitor) {.impl: "repeatercapacitor_destruct".} =
  self.sideComponents.components = @[]
  BaseCircuitComponent_destruct(self)

proc consumePowerAnyDirection(self: RepeaterCapacitor): bool {.impl: "repeatercapacitor_consumePowerAnyDirection".} =
  true

proc canConsumerPower(self: RepeaterCapacitor): bool {.impl: "repeatercapacitor_canConsumerPower".} =
  true

proc getInstanceType(self: RepeaterCapacitor): uint64 {.impl: "repeatercapacitor_getInstanceType".} =
  0x4d435252'u64
