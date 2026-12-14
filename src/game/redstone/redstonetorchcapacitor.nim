import api

proc pushCircularReference(map: var HashMap[BlockPos, RedstoneTorchCapacitor], pos: BlockPos, queue: var seq[RedstoneTorchCapacitor]) {.raises: [].} =
  if pos in map:
    queue.add map.getOrDefault(pos)

proc construct(self: RedstoneTorchCapacitor) {.impl: "redstonetorchcapacitor_construct".} =
  construct(CapacitorComponent(self))
  self.nextOn = false
  self.nextHalfFrame = false
  self.selfPowerCount = 0
  self.nextOrder = nil
  self.on = false
  self.halfFrame = false
  self.unk29 = true

proc removeSource(self: RedstoneTorchCapacitor, pos: BlockPos, component: BaseCircuitComponent): bool {.impl: "redstonetorchcapacitor_removeSource".} =
  result = BaseCircuitComponent_removeSource(self, pos, component)
  let next = self.nextOrder
  if not next.isNil and BaseCircuitComponent(next) == component:
    self.nextOrder = next.nextOrder
    result = true

proc destruct(self: RedstoneTorchCapacitor) {.impl: "redstonetorchcapacitor_destruct".} =
  BaseCircuitComponent_destruct(self)

proc allowConnection(self: RedstoneTorchCapacitor, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, directlyPowered: var bool): bool {.impl: "redstonetorchcapacitor_allowConnection".} =
  let d = self.getDirection()
  var cur = info.current.direction
  if ((info.current.typeId and not 1'u64) == 0x43535042'u64 and cur == info.nearest.direction) or
      (d == int32(cur) and info.current.typeId == 0x43534343'u64):
    var copy = info
    copy.power.component = info.current.component
    copy.power.pos = info.current.pos
    discard self.trackPowerSource(copy, info.dampening, info.directlyPowered, 0)
    if info.current.typeId == 0x43535042'u64:
      return false
    cur = info.current.direction
  (self.direction == 0 and cur != 0) or self.direction != 0

proc addSource(self: RedstoneTorchCapacitor, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, dampening: var int32, directlyPowered: var bool): bool {.impl: "redstonetorchcapacitor_addSource".} =
  let t = info.nearest.typeId
  if t != 0x43534343'u64 and t != 0x43535042'u64 and t != 0x43535452'u64:
    if info.current.direction == Facing.OPPOSITE_FACING[info.current.component.getDirection()]:
      discard self.trackPowerSource(info, dampening, directlyPowered, 0)
  false

proc isHalfPulse(self: RedstoneTorchCapacitor): bool {.impl: "redstonetorchcapacitor_isHalfPulse".} =
  self.halfFrame

proc cacheValues(self: RedstoneTorchCapacitor, system: var CircuitSystem, pos: BlockPos) {.impl: "redstonetorchcapacitor_cacheValues".} =
  if self.nextOrder.isNil:
    var powered = false
    var s = self.FindStrongestStrength(pos, system, powered)
    var nOn, nHalf: bool
    if not powered:
      self.selfPowerCount = 0
      nOn = s < 1
      s = 0
      nHalf = false
    else:
      s = self.selfPowerCount + 1
      self.selfPowerCount = s
      if s < 0x10:
        nOn = not self.on
        nHalf = true
      else:
        nHalf = s == 0x10
        nOn = false
    self.nextHalfFrame = nHalf
    self.nextOn = nOn
    self.nextChanged = nOn != self.on
    if s > 0x140:
      self.selfPowerCount = 0
    return
  for item in self.sources.components:
    let c = item.component
    if c.isNil:
      continue
    let bt = c.getBaseType()
    if bt == 0x43535042'u64 or bt == 0x43534343'u64:
      for sub in c.sources.components:
        if sub.directlyPowered and not sub.component.isNil and
            sub.component.getInstanceType() != 0x4d435443'u64 and
            sub.dampening < sub.component.getStrength():
          self.nextOn = true
          self.nextHalfFrame = false
          self.nextChanged = not self.on
          self.selfPowerCount = -1
          return
  self.nextHalfFrame = false
  if self.selfPowerCount == 0:
    self.nextOn = true
    self.nextChanged = not self.on
    let n = self.nextOrder
    if not n.isNil:
      n.selfPowerCount = -1
      var p = n.nextOrder
      if p != self and not p.isNil:
        var i = 1
        while true:
          p.selfPowerCount = 1
          p = p.nextOrder
          if p == self:
            return
          if i > 3:
            return
          inc i
          if p.isNil:
            break
  else:
    self.nextOn = false
    self.nextChanged = self.on

proc FindStrongestStrength(self: RedstoneTorchCapacitor, pos: BlockPos, system: var CircuitSystem, powered: var bool): int32 {.impl: "redstonetorchcapacitor_FindStrongestStrength".} =
  powered = false
  var best = 0'i32
  var bestItem: pointer = nil
  var otherItem: pointer = nil
  var selfItem: pointer = nil
  var i = 0
  while i < self.sources.components.len:
    let outer = addr self.sources.components[i]
    inc i
    let c = outer.component
    if c.isNil:
      continue
    let bt = c.getBaseType()
    if (bt == 0x43534341'u64 and c.sources.components.len == 0) or bt == 0x43535043'u64:
      let s = c.getStrength()
      if s != 0 and best <= s:
        bestItem = outer
        best = s
      continue
    var selfStrength = 0'i32
    var v = 0'i32
    var j = 0
    while j < c.sources.components.len:
      let sub = addr c.sources.components[j]
      inc j
      if sub.directlyPowered and not sub.component.isNil:
        v = max(sub.component.getStrength() - sub.dampening, 0'i32)
        if best <= v and v != 0:
          if pos != sub.pos:
            otherItem = sub
          bestItem = sub
          best = v
        if pos == sub.pos:
          selfItem = sub
          selfStrength = v
    if not otherItem.isNil and v == selfStrength:
      selfItem = nil
      bestItem = otherItem
    if best == 0:
      if not selfItem.isNil:
        bestItem = selfItem
    powered = bestItem == selfItem and not selfItem.isNil
  best

proc evaluate(self: RedstoneTorchCapacitor, system: var CircuitSystem, pos: BlockPos): bool {.impl: "redstonetorchcapacitor_evaluate".} =
  self.changed = self.nextChanged
  self.on = self.nextOn
  self.halfFrame = self.nextHalfFrame
  if not self.nextOrder.isNil:
    inc self.selfPowerCount
  self.changed

proc setOn(self: RedstoneTorchCapacitor, on: bool, halfFrame: bool) {.impl: "redstonetorchcapacitor_setOn".} =
  let full = not halfFrame
  var state = on
  if full:
    self.nextOrder = nil
    state = true
    self.selfPowerCount = 0
  else:
    self.selfPowerCount = 0x10
  self.on = state
  self.changed = full
  self.halfFrame = full

proc getStrength(self: RedstoneTorchCapacitor): int32 {.impl: "redstonetorchcapacitor_getStrength".} =
  if self.on: Redstone.SIGNAL_MAX else: Redstone.SIGNAL_NONE

proc updateDependencies(self: RedstoneTorchCapacitor, graph: var CircuitSceneGraph, pos: BlockPos) {.impl: "redstonetorchcapacitor_updateDependencies".} =
  var map: HashMap[BlockPos, RedstoneTorchCapacitor]
  var found = false
  var i = 0
  while i < self.sources.components.len:
    let item = self.sources.components[i]
    inc i
    if item.component.isNil:
      continue
    if graph.getComponent(item.pos.neighbor(1), 0x43535452'u64).isNil:
      continue
    let bt = item.component.getBaseType()
    if bt != 0x43535042'u64 and bt != 0x43534343'u64:
      continue
    for sub in item.component.sources.components:
      if not sub.directlyPowered or sub.component.isNil:
        continue
      let d = sub.component.getDirection()
      if sub.pos.neighbor(cast[int8](d and 0xff)) == item.pos and
          sub.component.getInstanceType() == 0x4d435443'u64:
        let above = sub.pos.neighbor(1)
        let torch = RedstoneTorchCapacitor(sub.component)
        let a = graph.getComponent(above, 0x43535042'u64)
        let b = graph.getComponent(above, 0x43534343'u64)
        if (not a.isNil or not b.isNil) and torch.getDirection() != 0:
          if sub.pos notin map:
            map[sub.pos] = torch
    if map.len > 1:
      var queue: seq[RedstoneTorchCapacitor]
      pushCircularReference(map, item.pos.neighbor(2), queue)
      pushCircularReference(map, item.pos.neighbor(4), queue)
      pushCircularReference(map, item.pos.neighbor(3), queue)
      pushCircularReference(map, item.pos.neighbor(5), queue)
      if queue.len != 0:
        let front = queue[0]
        front.selfPowerCount = 0
        let back = queue[^1]
        back.nextOrder = front
        back.selfPowerCount = 0
        var head = 0
        while queue.len - head > 1:
          let cur = queue[head]
          inc head
          cur.nextOrder = queue[head]
          back.selfPowerCount = 0x10
      found = true
  if not found:
    self.nextOrder = nil

proc getInstanceType(self: RedstoneTorchCapacitor): uint64 {.impl: "redstonetorchcapacitor_getInstanceType".} =
  0x4d435443'u64

proc getPoweroutDirection(self: RedstoneTorchCapacitor): int32 {.impl: "redstonetorchcapacitor_getPoweroutDirection".} =
  1
