import api

proc construct(self: Villages, id: string) {.impl: "villages_construct".} =
  self.id = id
  self.level = nil
  self.doorQueries = @[]
  self.doorInfos = @[]
  self.tickCount = 0

proc construct(self: Villages, level: Level) {.impl: "villages_constructV2".} =
  self.level = level
  self.doorQueries = @[]
  self.doorInfos = @[]
  self.tickCount = 0
  self.id = Villages.VILLAGE_FILE_ID
  self.dirty = true

proc destruct(self: Villages) {.impl: "villages_destruct".} =
  self.doorInfos = @[]
  self.villages.clear()
  self.doorInfoMap.clear()
  self.villageQueries.clear()
  self.doorQueries = @[]
  self.id = ""

proc setLevel(self: Villages, level: Level) {.impl: "villages_setLevel".} =
  self.level = level
  var n = self.villages.firstNode()
  while n != 0:
    self.villages.nodeKey(n).setLevel(self.level)
    n = self.villages.nextNode(n)

proc tick(self: Villages) {.impl: "villages_tick".} =
  self.tickCount = self.tickCount +% 1
  if not self.level.getDimension(DimensionId(0)).isNil:
    var n = self.villages.firstNode()
    while n != 0:
      self.villages.nodeKey(n).tick(self.tickCount)
      n = self.villages.nextNode(n)
  self.removeVillages()
  if self.doorQueries.len != 0:
    self.addDoorInfoWithinRadius(self.doorQueries[^1])
    self.doorQueries.setLen(self.doorQueries.len - 1)
  self.processNextVillageQuery()
  self.cluster()
  if self.tickCount == (self.tickCount div 400) * 400:
    self.dirty = true

proc removeVillages(self: Villages) {.impl: "villages_removeVillages".} =
  var n = self.villages.firstNode()
  while n != 0:
    if not self.villages.nodeKey(n).canRemove():
      n = self.villages.nextNode(n)
    else:
      n = self.villages.delNode(n)
      self.dirty = true

proc processNextDoorQuery(self: Villages) {.impl: "villages_processNextDoorQuery".} =
  if self.doorQueries.len != 0:
    self.addDoorInfoWithinRadius(self.doorQueries[^1])
    self.doorQueries.setLen(self.doorQueries.len - 1)

proc processNextVillageQuery(self: Villages) {.impl: "villages_processNextVillageQuery".} =
  var n = self.villageQueries.firstNode()
  while n != 0:
    let pos = self.villageQueries.nodeKey(n)
    if self.getDoorInfo(pos).isNil and Village.isVillageDoor(self.level, pos):
      let v = self.fetchClosestVillage(pos, 0x20)

      if not v.isNil:
        let d = self.getDoorInfo(pos)
        if d.isNil:
          self.createDoorInfo(pos)
        else:
          d.setTimeStamp(self.tickCount)
    n = self.villageQueries.nextNode(n)
  self.villageQueries.clear()

proc cluster(self: Villages) {.impl: "villages_cluster".} =
  var i = 0
  while i < self.doorInfos.len:
    discard self.assignDoorOrCreateVillage(self.doorInfos[i])
    inc i
  self.doorInfos.setLen(0)

proc submitFindDoorQuery(self: Villages, pos: BlockPos) {.impl: "villages_submitFindDoorQuery".} =
  if self.doorQueries.len < 0x41:
    for q in self.doorQueries:
      if q.x == pos.x and q.y == pos.y and q.z == pos.z:
        return
    self.doorQueries.add pos

proc hasDoorQuery(self: Villages, pos: BlockPos): bool {.impl: "villages_hasDoorQuery".} =
  for q in self.doorQueries:
    if q.x == pos.x and q.y == pos.y and q.z == pos.z:
      return true
  false

proc submitFindVillageQuery(self: Villages, pos: BlockPos) {.impl: "villages_submitFindVillageQuery".} =
  if self.villageQueries.len < 0x41:
    self.villageQueries.incl(pos)

proc fetchClosestVillage(self: Villages, pos: BlockPos, maxDist: int32): Village {.impl: "villages_fetchClosestVillage".} =
  self.fetchClosestVillage(pos, maxDist, false)

proc fetchClosestVillage(self: Villages, pos: BlockPos, maxDist: int32, flat: bool): Village {.impl: "villages_fetchClosestVillageV2".} =
  var best: Village = nil
  var bestDist = 0x7fffffff'i32
  var n = self.villages.firstNode()
  while n != 0:
    let v = self.villages.nodeKey(n)
    let c = v.getCenter()
    let dz = float32(c.z -% pos.z)
    let dx = float32(c.x -% pos.x)
    var f = dz * dz + dx * dx
    if not flat:
      let dy = float32(c.y -% pos.y)
      f = f + dy * dy
    let dist = ftoi(f)
    if dist < bestDist:
      let r = v.getRadius()
      if dist <= (r +% maxDist) *% (r +% maxDist):
        best = v
        bestDist = dist
    n = self.villages.nextNode(n)
  best

proc fetchClosestVillage2D(self: Villages, pos: BlockPos, maxDist: int32): Village {.impl: "villages_fetchClosestVillage2D".} =
  self.fetchClosestVillage(pos, maxDist, true)

proc fetchVillagersVillage(self: Villages, id: EntityUniqueID): Village {.impl: "villages_fetchVillagersVillage".} =
  var n = self.villages.firstNode()
  while n != 0:
    let v = self.villages.nodeKey(n)
    if v.villagerLivesHere(id):
      return v
    n = self.villages.nextNode(n)
  nil

proc addDoorInfoWithinRadius(self: Villages, pos: var BlockPos) {.impl: "villages_addDoorInfoWithinRadius".} =
  var x = pos.x -% 0x10
  while true:
    var y = pos.y -% 4
    while true:
      var z = pos.z -% 0x11
      while true:
        z = z +% 1
        let p = BlockPos(x: x, y: y, z: z)
        if Village.isVillageDoor(self.level, p):
          if not Village.isVillageDoor(self.level, BlockPos(x: x, y: y -% 1, z: z)):
            let d = self.getDoorInfo(p)
            if d.isNil:
              self.createDoorInfo(p)
            else:
              d.setTimeStamp(self.tickCount)
        if not (z < pos.z +% 0xf): break
      let more = y < pos.y +% 3
      y = y +% 1
      if not more: break
    let more = x < pos.x +% 0xf
    x = x +% 1
    if not more: break

proc getDoorInfo(self: Villages, pos: BlockPos): DoorInfo {.impl: "villages_getDoorInfo".} =
  for d in self.doorInfos:
    if d.getPosition().x == pos.x and d.getPosition().z == pos.z:
      let dy = d.getPosition().y -% pos.y
      let a = if 0 < dy: dy else: 0 -% dy
      if a < 2:
        return d
  self.doorInfoMap.getOrDefault(pos)

proc skyCount(region: BlockSource, pos: BlockPos, dx: int32, dz: int32): int32 {.raises: [].} =
  for i in [-5'i32, -4, -3, -2, -1]:
    if region.canSeeSky(BlockPos(x: pos.x +% dx *% i, y: pos.y, z: pos.z +% dz *% i)):
      dec result
  for i in [1'i32, 2, 3, 4, 5]:
    if region.canSeeSky(BlockPos(x: pos.x +% dx *% i, y: pos.y, z: pos.z +% dz *% i)):
      inc result

proc createDoorInfo(self: Villages, pos: BlockPos) {.impl: "villages_createDoorInfo".} =
  if not Village.isVillageDoor(self.level, pos):
    return
  let region = self.level.getDimension(DimensionId(0)).getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD()
  let dir = DoorBlock(Block.mWoodenDoor).getDir(region, pos)
  if (dir or 2) == 2:
    let n = skyCount(region, pos, 1, 0)
    if n != 0:
      self.doorInfos.add newDoorInfo(pos, if 0 < n: -2'i32 else: 2'i32, 0, self.tickCount)
  else:
    let n = skyCount(region, pos, 0, 1)
    if n != 0:
      self.doorInfos.add newDoorInfo(pos, 0, if 0 < n: -2'i32 else: 2'i32, self.tickCount)

proc assignDoorOrCreateVillage(self: Villages, door: var DoorInfo): bool {.impl: "villages_assignDoorOrCreateVillage".} =
  var n = self.villages.firstNode()
  while n != 0:
    let v = self.villages.nodeKey(n)
    let c = v.getCenter()
    let p = door.getPosition()
    let r = v.getRadius()
    let dz = float32(c.z -% p.z)
    let dx = float32(c.x -% p.x)
    let dy = float32(c.y -% p.y)
    if ftoi(dz * dz + dx * dx + dy * dy) <= (r +% 0x20) *% (r +% 0x20):
      v.addDoorInfo(door)
      self.insertDoorInfo(door)
      return true
    n = self.villages.nextNode(n)
  let v = newVillage(self.level)
  v.addDoorInfo(door)
  self.insertDoorInfo(door)
  discard self.villages.incl(v)
  self.dirty = true
  false

proc insertDoorInfo(self: Villages, door: var DoorInfo) {.impl: "villages_insertDoorInfo".} =
  let key = door.getPosition()
  self.doorInfoMap[key] = door
  door = nil

proc load(self: Villages, tag: CompoundTag) {.impl: "villages_load".} =
  self.tickCount = tag.getInt("Tick")
  let list = tag.getList("Villages")
  if not list.isNil and 0 < list.size():
    var i = 0'i32
    while true:
      let c = list.get(i)
      if c.getId() == TagType(10):
        let v = newVillage(self.level)
        v.readAdditionalSaveData(CompoundTag(c))
        discard self.villages.incl(v)
      inc i
      if not (i < list.size()): break

proc save(self: Villages, tag: CompoundTag) {.impl: "villages_save".} =
  tag.putInt("Tick", self.tickCount)
  let list = newListTag()
  var n = self.villages.firstNode()
  while n != 0:
    let c = newCompoundTag()
    self.villages.nodeKey(n).addAdditionalSaveData(c)
    list.add(c)
    n = self.villages.nextNode(n)
  tag.put("Villages", list)

proc removeDoorInfo(self: Villages, door: DoorInfo) {.impl: "villages_removeDoorInfo".} =
  self.doorInfoMap.del(door.getPosition())
