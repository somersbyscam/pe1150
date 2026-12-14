import api

const
  signalMax = 15'i32

proc searchForRelationshipAt(graph: var CircuitSceneGraph, list: var CircuitComponentList, component: BaseCircuitComponent, info: CircuitTrackingInfo, pos: BlockPos, face: int8, queue: var seq[CircuitTrackingInfo]) {.raises: [].} =
  if component.isNil:
    return
  var ni = info
  let baseType = component.getBaseType()
  ni.current.component = component
  ni.current.typeId = baseType
  ni.current.direction = face
  ni.current.pos = pos
  var dampening = info.dampening
  var directlyPowered = info.directlyPowered
  list.components.add CircuitComponentListItem(component: component, dampening: 0, pos: pos, direction: 6,
    directlyPowered: false, data: 0)
  if info.nearest.component.allowConnection(graph, ni, directlyPowered):
    if component.addSource(graph, ni, dampening, directlyPowered):
      ni.secondNearest = info.nearest
      ni.nearest.component = component
      ni.nearest.typeId = baseType
      ni.nearest.direction = face
      ni.nearest.pos = pos
      ni.dampening = dampening
      ni.directlyPowered = directlyPowered
      queue.add ni

proc checkComponent(graph: var CircuitSceneGraph, list: var CircuitComponentList, face: int8, pos: BlockPos, info: CircuitTrackingInfo, queue: var seq[CircuitTrackingInfo], typeId: uint64) {.raises: [].} =
  let p = pos.neighbor(face)
  searchForRelationshipAt(graph, list, graph.getComponent(p, typeId), info, p, face, queue)

proc construct(self: var CircuitSceneGraph) {.impl: "circuitscenegraph_construct".} =
  self.allComponents.clear()
  self.activeComponents.components = @[]
  self.activeComponentsPerChunk.clear()
  self.powerAssociationMap.clear()
  self.pendingAdds.clear()
  self.pendingUpdates.clear()
  self.pendingRemoves = @[]

proc destruct(self: var CircuitSceneGraph) {.impl: "circuitscenegraph_destruct".} =
  self.pendingRemoves = @[]
  self.pendingUpdates.clear()
  self.pendingAdds.clear()
  self.powerAssociationMap.clear()
  self.activeComponentsPerChunk.clear()
  self.activeComponents.components = @[]
  self.allComponents.clear()

proc getComponent(self: var CircuitSceneGraph, pos: BlockPos, typeId: uint64): BaseCircuitComponent {.impl: "circuitscenegraph_getComponent".} =
  if pos notin self.allComponents:
    return nil
  let c = self.allComponents.getOrDefault(pos)
  let baseType = c.getBaseType()
  let instanceType = c.getInstanceType()
  if instanceType == typeId or baseType == typeId:
    return c
  nil

proc getBaseComponent(self: var CircuitSceneGraph, pos: BlockPos): BaseCircuitComponent {.impl: "circuitscenegraph_getBaseComponent".} =
  self.allComponents.getOrDefault(pos)

proc getFromPendingAdd(self: var CircuitSceneGraph, pos: BlockPos, typeId: uint64): BaseCircuitComponent {.impl: "circuitscenegraph_getFromPendingAdd".} =
  let c = self.pendingAdds.getOrDefault(pos).component
  if c.isNil:
    return nil
  let baseType = c.getBaseType()
  let instanceType = c.getInstanceType()
  if instanceType == typeId or baseType == typeId:
    return c
  nil

proc getFromPendingAdd(self: var CircuitSceneGraph, pos: BlockPos): BaseCircuitComponent {.impl: "circuitscenegraph_getFromPendingAddV2".} =
  self.pendingAdds.getOrDefault(pos).component

proc processPendingAdds(self: var CircuitSceneGraph) {.impl: "circuitscenegraph_processPendingAdds".} =
  var keys: seq[BlockPos]
  for k in self.pendingAdds.keys:
    keys.add k
  for key in keys:
    let entry = self.pendingAdds.getOrDefault(key)
    let comp = entry.component
    let pos = entry.pos
    block process:
      if pos in self.allComponents:
        let existing = self.allComponents.getOrDefault(pos)
        if not existing.isNil and existing.getBaseType() == 0x43535042'u64 and
            comp.getBaseType() != 0x43535042'u64:
          self.allComponents.del(pos)
        else:
          break process
      self.allComponents[pos] = comp
      let baseType = comp.getBaseType()
      if baseType != 0x43535042'u64:
        let item = CircuitComponentListItem(component: comp, dampening: 0, pos: pos, direction: 6,
          directlyPowered: false, data: 0)
        self.activeComponents.components.add item
        self.activeComponentsPerChunk.mgetOrPut(comp.chunkPos, CircuitComponentList()).components.add item
        if baseType == 0x43534341'u64:
          self.scheduleRelationshipUpdate(pos, comp)
          for dx in [-1'i32, 1'i32]:
            for dz in [-1'i32, 1'i32]:
              let p = BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + dz)
              let c = self.allComponents.getOrDefault(p)
              if not c.isNil and c.getBaseType() == 0x43534341'u64:
                self.scheduleRelationshipUpdate(p, c)
        elif baseType == 0x43535043'u64:
          self.scheduleRelationshipUpdate(pos, comp)
      for dy in -1'i32 .. 1'i32:
        for face in 0'i8 .. 5'i8:
          var p = pos.neighbor(face)
          p.y += dy
          let c = self.allComponents.getOrDefault(p)
          if not c.isNil:
            let t = c.getBaseType()
            if t == 0x43535043'u64 or t == 0x43534341'u64:
              self.scheduleRelationshipUpdate(p, c)
            else:
              var i = 0
              while i < c.sources.components.len:
                let sp = c.sources.components[i].pos
                self.scheduleRelationshipUpdate(sp, self.allComponents.getOrDefault(sp))
                inc i
    self.pendingAdds.del(key)

proc scheduleRelationshipUpdate(self: var CircuitSceneGraph, pos: BlockPos, component: BaseCircuitComponent) {.impl: "circuitscenegraph_scheduleRelationshipUpdate".} =
  if component.isNil:
    return
  let baseType = component.getBaseType()
  if baseType == 0x43535043'u64 or baseType == 0x43534341'u64:
    if pos notin self.pendingUpdates:
      self.pendingUpdates[pos] = CircuitSceneGraphPendingEntry(rawComponentPtr: component, component: nil, pos: pos)

proc setPendingAddAsNewlyLoaded(self: var CircuitSceneGraph) {.impl: "circuitscenegraph_setPendingAddAsNewlyLoaded".} =
  for entry in self.pendingAdds.values:
    entry.component.isFirstTime = true

proc isPendingAdd(self: var CircuitSceneGraph, pos: BlockPos): bool {.impl: "circuitscenegraph_isPendingAdd".} =
  pos in self.pendingAdds

proc add(self: var CircuitSceneGraph, pos: BlockPos, component: BaseCircuitComponent) {.impl: "circuitscenegraph_add".} =
  let entry = self.pendingAdds.getPtr(pos)
  if not entry.isNil:
    if entry.component.getBaseType() == 0x43535042'u64:
      if entry.component.unk29:
        return
    else:
      if component.getBaseType() != 0x43535042'u64:
        return
      if not component.unk29:
        return
    entry.component = component
    return
  self.pendingAdds[pos] = CircuitSceneGraphPendingEntry(rawComponentPtr: nil, component: component, pos: pos)

proc remove(self: var CircuitSceneGraph, pos: BlockPos, component: BaseCircuitComponent) {.impl: "circuitscenegraph_remove".} =
  self.pendingAdds.del(pos)
  if not component.isNil:
    self.pendingRemoves.add CircuitSceneGraphPendingEntry(rawComponentPtr: component, component: nil, pos: pos)

proc removeComponent(self: var CircuitSceneGraph, pos: BlockPos) {.impl: "circuitscenegraph_removeComponent".} =
  if pos notin self.allComponents:
    return
  let comp = self.allComponents.getOrDefault(pos)
  self.allComponents.del(pos)
  if comp.getBaseType() != 0x43535042'u64:
    var i = 0
    while i < self.activeComponents.components.len:
      if self.activeComponents.components[i].pos == pos:
        self.activeComponents.components.delete(i)
      else:
        inc i
    self.powerAssociationMap.del(pos)
    for chunkPos, list in self.activeComponentsPerChunk.mpairs:
      var j = 0
      while j < list.components.len:
        if list.components[j].pos == pos:
          list.components.delete(j)
        else:
          inc j
  for item in comp.sources.components:
    self.scheduleRelationshipUpdate(item.pos, item.component)
  var all: seq[(BlockPos, BaseCircuitComponent)]
  for p, c in self.allComponents.pairs:
    all.add (p, c)
  for (p, c) in all:
    discard c.removeSource(pos, comp)
    var i = 0
    while i < c.sources.components.len:
      if c.sources.components[i].pos == pos or c.sources.components[i].component == comp:
        self.scheduleRelationshipUpdate(p, c)
        c.sources.components.delete(i)
      else:
        inc i
  for face in 0'i8 .. 5'i8:
    let p = pos.neighbor(face)
    let n = self.allComponents.getOrDefault(p)
    if not n.isNil:
      self.scheduleRelationshipUpdate(p, n)
      var i = 0
      while i < n.sources.components.len:
        let sp = n.sources.components[i].pos
        self.scheduleRelationshipUpdate(sp, self.allComponents.getOrDefault(sp))
        inc i
  self.pendingUpdates.del(pos)

proc processPendingRemoves(self: var CircuitSceneGraph) {.impl: "circuitscenegraph_processPendingRemoves".} =
  var i = 0
  while i < self.pendingRemoves.len:
    let pos = self.pendingRemoves[i].pos
    self.removeComponent(pos)
    inc i
  self.pendingRemoves.setLen(0)

proc update(self: var CircuitSceneGraph, region: BlockSource) {.impl: "circuitscenegraph_update".} =
  self.processPendingRemoves()
  self.processPendingAdds()
  self.processPendingUpdates(region)

proc processPendingUpdates(self: var CircuitSceneGraph, region: BlockSource) {.impl: "circuitscenegraph_processPendingUpdates".} =
  if self.pendingUpdates.len != 0:
    self.removeStaleRelationships()
    while self.pendingUpdates.len != 0:
      var entry: CircuitSceneGraphPendingEntry
      for e in self.pendingUpdates.values:
        entry = e
        break
      if not entry.rawComponentPtr.isNil:
        self.findRelationships(entry.pos, entry.rawComponentPtr, region)
      self.pendingUpdates.del(entry.pos)
    var all: seq[(BlockPos, BaseCircuitComponent)]
    for p, c in self.allComponents.pairs:
      all.add (p, c)
    for (p, c) in all:
      c.updateDependencies(self, p)

proc removeStaleRelationships(self: var CircuitSceneGraph) {.impl: "circuitscenegraph_removeStaleRelationships".} =
  var updates: seq[CircuitSceneGraphPendingEntry]
  for e in self.pendingUpdates.values:
    updates.add e
  for u in updates:
    let list = self.powerAssociationMap.getPtr(u.pos)
    if list.isNil:
      continue
    var i = 0
    while i < list.components.len:
      let p = list.components[i].pos
      if p notin self.allComponents:
        inc i
        continue
      discard self.allComponents.getOrDefault(p).removeSource(u.pos, u.rawComponentPtr)
      list.components.delete(i)

proc findRelationships(self: var CircuitSceneGraph, pos: BlockPos, component: BaseCircuitComponent, region: BlockSource) {.impl: "circuitscenegraph_findRelationships".} =
  var queue: seq[CircuitTrackingInfo]
  var head = 0
  let baseType = component.getBaseType()
  let dir = cast[int8](component.getDirection() and 0xff)
  discard self.powerAssociationMap.mgetOrPut(pos, CircuitComponentList())
  let list = self.powerAssociationMap.getPtr(pos)
  let start = CircuitTrackingInfoEntry(component: component, pos: pos, direction: dir, typeId: baseType)
  queue.add CircuitTrackingInfo(current: start, power: start, nearest: start, secondNearest: start,
    dampening: 0, directlyPowered: true, data: 0)
  while head < queue.len:
    let info = queue[head]
    inc head
    let c = info.nearest.component
    let npos = info.nearest.pos
    if c.isNil:
      continue
    discard c.getDirection()
    if info.dampening > signalMax:
      continue
    if c.getBaseType() != 0x43535042'u64:
      if not region.isNil:
        for face in 0'i8 .. 5'i8:
          let p = npos.neighbor(face)
          if self.allComponents.getOrDefault(p).isNil:
            discard self.addIfPoweredBlockAt(region, p)
    for face in 0'i8 .. 5'i8:
      let p = npos.neighbor(face)
      let n = self.allComponents.getOrDefault(p)
      if p != npos and p != info.secondNearest.pos:
        searchForRelationshipAt(self, list[], n, info, p, face, queue)
    let t = c.getBaseType()
    block kinds:
      if t == 0x43535043'u64 and c.getDirection() == 0:
        let a = PoweredBlockComponent(self.getComponent(npos.neighbor(1), 0x43535042'u64))
        let down = npos.neighbor(0)
        let b = PoweredBlockComponent(self.getComponent(down, 0x43535042'u64))
        if (not a.isNil or not b.isNil) and
            (b.isNil or (b.allowAsPowerSource and not b.unk29)) and
            (a.isNil or (a.unk29 or a.promotedToProducer)):
          for face in 2'i8 .. 5'i8:
            checkComponent(self, list[], face, down, info, queue, 0x43535452'u64)
      elif t == 0x43535452'u64:
        let up = npos.neighbor(1)
        let u = self.getComponent(up, 0x43535042'u64)
        if not (not u.isNil and not u.unk29):
          for face in 2'i8 .. 5'i8:
            checkComponent(self, list[], face, up, info, queue, 0x43535452'u64)
        let down = npos.neighbor(0)
        let d = self.getComponent(down, 0x43535042'u64)
        if not d.isNil and d.unk29:
          break kinds
        for face in 2'i8 .. 5'i8:
          checkComponent(self, list[], face, down, info, queue, 0x43535452'u64)
      elif c.getInstanceType() == 0x4d435052'u64:
        let up = npos.neighbor(1)
        for face in 2'i8 .. 5'i8:
          checkComponent(self, list[], face, up, info, queue, 0x4d435052'u64)
        let down = npos.neighbor(0)
        for face in 2'i8 .. 5'i8:
          checkComponent(self, list[], face, down, info, queue, 0x4d435052'u64)

proc addIfPoweredBlockAt(self: var CircuitSceneGraph, region: BlockSource, pos: BlockPos): PoweredBlockComponent {.impl: "circuitscenegraph_addIfPoweredBlockAt".} =
  let id = region.getBlockID(pos)
  if id.value == Block.mAir.blockId.value:
    return nil
  let blk = Block.mBlocks[id.value]
  let prop = uint32(blk.getRedstoneProperty(region, pos))
  let solid = blk.isSolid()
  if (prop and 0x800000'u32) == 0 and not solid:
    return nil
  result = newPoweredBlockComponent(0xff'u8)
  if pos notin self.allComponents:
    self.allComponents[pos] = result

  if (prop and 0x800000'u32) != 0:
    result.unk29 = true
  if (prop and 0x400000'u32) != 0:
    result.allowAsPowerSource = false

proc invalidatePos(self: var CircuitSceneGraph, pos: BlockPos) {.impl: "circuitscenegraph_invalidatePos".} =
  let c = self.allComponents.getOrDefault(pos)
  if not c.isNil:
    var i = 0
    while i < c.sources.components.len:
      let p = c.sources.components[i].pos
      self.scheduleRelationshipUpdate(p, self.allComponents.getOrDefault(p))
      inc i
    return
  for face in 0'i8 .. 5'i8:
    let p = pos.neighbor(face)
    let n = self.allComponents.getOrDefault(p)
    if not n.isNil:
      self.scheduleRelationshipUpdate(p, n)
      var i = 0
      while i < n.sources.components.len:
        let sp = n.sources.components[i].pos
        self.scheduleRelationshipUpdate(sp, self.allComponents.getOrDefault(sp))
        inc i

proc construct(self: var CircuitSceneGraphPendingEntry, other: var CircuitSceneGraphPendingEntry) {.impl: "circuitscenegraph_constructV2".} =
  self.component = other.component
  other.component = nil
  self.rawComponentPtr = other.rawComponentPtr
  self.pos = other.pos

proc construct(self: var CircuitSceneGraphPendingEntry, pos: BlockPos, component: BaseCircuitComponent) {.impl: "circuitscenegraph_constructV3".} =
  self.component = component
  self.rawComponentPtr = nil
  self.pos = pos

proc construct2(self: var CircuitSceneGraphPendingEntry, pos: BlockPos, component: BaseCircuitComponent) {.impl: "circuitscenegraph_construct2".} =
  self.rawComponentPtr = component
  self.component = nil
  self.pos = pos

proc destruct(self: var CircuitSceneGraphPendingEntry) {.impl: "circuitscenegraph_destructV2".} =
  self.component = nil

proc assign(self: var CircuitSceneGraphPendingEntry, other: var CircuitSceneGraphPendingEntry) {.impl: "circuitscenegraph_assign".} =
  self.component = other.component
  other.component = nil
  self.rawComponentPtr = other.rawComponentPtr
  self.pos = other.pos
