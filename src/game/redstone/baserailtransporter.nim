import api

proc allowConnection(self: BaseRailTransporter, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, directlyPowered: var bool): bool {.impl: "baserailtransporter_allowConnection".} =
  const opp = [1'i8, 0, 3, 2, 5, 4, 0]
  let c = info.current.component
  if c.getInstanceType() != 0x4d435052'u64:
    return false
  if self.railType != BaseRailTransporter(c).railType:
    return false
  let d = c.getDirection()
  if d != int32(self.direction):
    return false
  if info.current.direction == self.direction:
    return true
  opp[d] == info.current.direction

proc addSource(self: BaseRailTransporter, graph: var CircuitSceneGraph, info: CircuitTrackingInfo, dampening: var int32, directlyPowered: var bool): bool {.impl: "baserailtransporter_addSource".} =
  if not directlyPowered:
    return false
  let nearest = info.nearest.component
  let t = nearest.getInstanceType()
  directlyPowered = true
  if t == 0x4d435052'u64:
    let oldLen = self.sources.components.len
    let n = nearest.sources.components.len
    var i = 0
    while i < n:
      let src = nearest.sources.components[i]
      inc i
      if src.data > 1:
        var found = false
        for own in self.sources.components:
          if own.pos == src.pos:
            found = true
            break
        if found:
          continue
        self.sources.components.add CircuitComponentListItem(component: info.power.component,
          dampening: max(src.dampening, 0'i32), pos: src.pos, direction: info.current.direction,
          directlyPowered: true, data: max(src.data - 1, 0'i32))
    return self.sources.components.len != oldLen
  for own in self.sources.components:
    if own.pos == info.power.pos:
      return false
  self.sources.components.add CircuitComponentListItem(component: info.power.component,
    dampening: max(dampening - 1, 0'i32), pos: info.power.pos, direction: info.current.direction,
    directlyPowered: true, data: 9)
  true

proc evaluate(self: BaseRailTransporter, system: var CircuitSystem, pos: BlockPos): bool {.impl: "baserailtransporter_evaluate".} =
  let old = self.strength
  self.strength = 0
  var cur = 0'i32
  var i = 0
  while i < self.sources.components.len:
    let item = self.sources.components[i]
    if cur < item.data and not item.component.isNil:
      if item.dampening < item.component.getStrength():
        self.strength = item.data
    cur = self.strength
    inc i
  cur != old

proc destruct(self: BaseRailTransporter) {.impl: "baserailtransporter_destruct".} =
  BaseCircuitComponent_destruct(self)

proc getBaseType(self: BaseRailTransporter): uint64 {.impl: "baserailtransporter_getBaseType".} =
  0x4d435052'u64

proc getInstanceType(self: BaseRailTransporter): uint64 {.impl: "baserailtransporter_getInstanceType".} =
  0x4d435052'u64
