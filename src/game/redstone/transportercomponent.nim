import api

proc isBlockedSide(graph: var CircuitSceneGraph, pos: BlockPos, face: int8): bool {.raises: [].} =
  let side = pos.neighbor(face)
  let sideUp = side.neighbor(1)
  let sideDown = side.neighbor(0)
  var below = false
  var c = graph.getBaseComponent(sideDown)
  if not c.isNil:
    let bt = c.getBaseType()
    let it = c.getInstanceType()
    if it == 0x4d435252'u64:
      discard CapacitorComponent(c).getPoweroutDirection()
    elif bt == 0x43535452'u64:
      let x = graph.getBaseComponent(sideDown.neighbor(1))
      below = x.isNil or x.unk29
  var above = false
  c = graph.getBaseComponent(sideUp)
  if not c.isNil:
    let bt = c.getBaseType()
    let it = c.getInstanceType()
    if it == 0x4d435252'u64:
      discard CapacitorComponent(c).getPoweroutDirection()
    elif bt == 0x43535452'u64:
      let x = graph.getBaseComponent(pos.neighbor(1))
      above = x.isNil or x.unk29
  var open = true
  c = graph.getBaseComponent(side)
  if not c.isNil:
    let bt = c.getBaseType()
    let it = c.getInstanceType()
    if it == 0x4d435252'u64:
      open = cast[int8](CapacitorComponent(c).getPoweroutDirection() and 0xff) != face
    elif bt == 0x43535452'u64 or bt == 0x43534341'u64 or bt == 0x4d435049'u64 or bt == 0x43535043'u64:
      open = false
  below or not open or above

proc secondNearestAllows(info: CircuitTrackingInfo): bool {.raises: [].} =
  let t = info.secondNearest.typeId
  let c = info.secondNearest.component
  if t == 0x43534343'u64:
    return ConsumerComponent(c).promotedToProducer
  if t == 0x43535043'u64:
    return true
  if t == 0x43535042'u64:
    return PoweredBlockComponent(c).promotedToProducer
  c.getInstanceType() == 0x4d435443'u64

proc construct(self: TransporterComponent) {.impl: "transportercomponent_construct".} =
  construct(BaseCircuitComponent(self))
  self.nextStrength = 0

proc allowConnection(self: TransporterComponent, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, directlyPowered: var bool): bool {.impl: "transportercomponent_allowConnection".} =
  let cur = info.current
  if cur.direction == 1:
    return false
  if cur.direction == 0:
    return true
  if cur.component.consumePowerAnyDirection():
    return true
  let npos = info.nearest.pos
  if cur.typeId == 0x43535452'u64:
    let dy = cur.pos.y - npos.y
    if dy < 0:
      let c = graph.getBaseComponent(cur.pos.neighbor(1))
      if c.isNil:
        return true
      return c.unk29
    if dy < 1:
      return true
    let c = graph.getBaseComponent(npos.neighbor(1))
    if c.isNil:
      return true
    return c.unk29
  let second = info.secondNearest.pos
  let dz = second.z - cur.pos.z
  if dz == 2 or dz == -2:
    if isBlockedSide(graph, npos, 5):
      return false
    return not isBlockedSide(graph, npos, 4)
  let dx = second.x - cur.pos.x
  if dx == 2 or dx == -2:
    if isBlockedSide(graph, npos, 2):
      return false
    return not isBlockedSide(graph, npos, 3)
  let dy = second.y - cur.pos.y
  if (dy == 1 or dy == -1) and (second.x != cur.pos.x or second.z != cur.pos.z):
    if not secondNearestAllows(info):
      return false
    let offX = int32(npos.x != cur.pos.x)
    let offZ = int32(npos.z != cur.pos.z)
    let h2 = isBlockedSide(graph, npos, 2)
    let h3 = isBlockedSide(graph, npos, 3)
    var count = int32(h2) + int32(h3)
    let h5 = isBlockedSide(graph, npos, 5)
    count += int32(h5)
    var sideX = if h5: offX else: 0'i32
    let h4 = isBlockedSide(graph, npos, 4)
    var res: bool
    if h4:
      sideX += offX
      inc count
    if not h4 and count == 0:
      res = true
    elif count == 1:
      let sideZ = (if h2: offZ else: 0'i32) + (if h3: offZ else: 0'i32)
      res = sideX == 1 or sideZ == 1
    else:
      res = false
    directlyPowered = res
    return res
  if not secondNearestAllows(info):
    return false
  if isBlockedSide(graph, npos, 2):
    return false
  if isBlockedSide(graph, npos, 3):
    return false
  if isBlockedSide(graph, npos, 5):
    return false
  if isBlockedSide(graph, npos, 4):
    return false
  directlyPowered = true
  true

proc addSource(self: TransporterComponent, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, dampening: var int32, directlyPowered: var bool): bool {.impl: "transportercomponent_addSource".} =
  let t = info.nearest.typeId
  if t == 0x43535042'u64 and not directlyPowered:
    return false
  var b = true
  let keep = t == 0x43534341'u64 or t == 0x43535043'u64 or t == 0x43535452'u64 or
    (t == 0x43535042'u64 and PoweredBlockComponent(info.nearest.component).promotedToProducer)
  if not keep:
    let cur = info.current.direction
    if cur != 0:
      b = cur == info.nearest.direction or cur == Facing.OPPOSITE_FACING[info.nearest.direction]
  directlyPowered = b
  dampening = dampening +% 1
  self.trackPowerSource(info, dampening, b, 0)

proc cacheValues(self: TransporterComponent, system: var CircuitSystem, pos: BlockPos) {.impl: "transportercomponent_cacheValues".} =
  var value = Redstone.SIGNAL_MIN
  var i = 0
  while i < self.sources.components.len:
    let item = self.sources.components[i]
    let v = max(item.component.getStrength() - item.dampening, 0'i32)
    if v > value:
      value = v
    inc i
  self.nextStrength = value

proc evaluate(self: TransporterComponent, system: var CircuitSystem, pos: BlockPos): bool {.impl: "transportercomponent_evaluate".} =
  let old = self.strength
  self.strength = self.nextStrength
  old != self.nextStrength

proc destruct(self: TransporterComponent) {.impl: "transportercomponent_destruct".} =
  BaseCircuitComponent_destruct(self)

proc canConsumerPower(self: TransporterComponent): bool {.impl: "transportercomponent_canConsumerPower".} =
  true

proc getBaseType(self: TransporterComponent): uint64 {.impl: "transportercomponent_getBaseType".} =
  0x43535452'u64

proc getInstanceType(self: TransporterComponent): uint64 {.impl: "transportercomponent_getInstanceType".} =
  0x43535452'u64
