import api
import aitypes
import gamemath
import game/entity/entitytypes

proc construct(self: Village, level: Level) {.impl: "village_construct".} =
  self.level = level
  self.doorInfos = @[]
  self.accDoorPos = default(BlockPos)
  self.center = default(BlockPos)
  self.radius = 0
  self.stableSince = 0
  self.tickCount = 0
  self.noBreedTimer = 0
  self.unk8c = 0

proc destruct(self: Village) {.impl: "village_destruct".} =
  for d in self.doorInfos:
    d.setVillage(nil)
  self.aggressors.clear()
  self.standings.clear()
  self.villagers.clear()
  self.doorInfos = @[]

proc setLevel(self: Village, level: Level) {.impl: "village_setLevel".} =
  self.level = level

proc tick(self: Village, tick: int32) {.impl: "village_tick".} =
  self.tickCount = tick
  self.updateDoors()
  self.updateAggressors()
  var golems: int32
  if tick == (tick div 0x1e) * 0x1e:
    let region = self.level.getDimension(DimensionId(0)).getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD()
    let r = float32(self.radius)
    let box = initAABB(float32(self.center.x) - r, -4.0'f32 + float32(self.center.y), float32(self.center.z) - r,
      r + float32(self.center.x), float32(self.center.y) + 4.0'f32, float32(self.center.z) + r)
    golems = int32(region.getEntities(EntityType(0x314), box, nil)[].len)
    self.unk8c = golems
  else:
    golems = self.unk8c
  if golems < int32(self.villagers.len) div 10 and 0x14 < self.doorInfos.len:
    if self.level.getRandom().genrand_int32() mod 7000'u32 == 0:
      var pos = Vec3(x: float32(self.center.x), y: float32(self.center.y), z: float32(self.center.z))
      if self.findRandomSpawnPos(pos, self.center, BlockPos(x: 2, y: 4, z: 2)):
        let dim = self.level.getDimension(DimensionId(0))
        let ident = initEntityDefinitionIdentifier("minecraft",
          GlobalScope.entityTypeToString(EntityType(0x314), EntityTypeNamespaceRules(0)), "minecraft:from_village")
        let golem = EntityFactory.createSpawnedEntity(ident, nil, pos, Vec2.ZERO)
        if not golem.isNil:
          discard self.level.addEntity(dim.getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD(), golem)
        self.unk8c = self.unk8c +% 1
  if Village.DEBUG_DRAWING:
    self.debugDraw()

proc updateDoors(self: Village) {.impl: "village_updateDoors".} =
  if self.level.getDimension(DimensionId(0)).isNil:
    return
  let r = self.level.getRandom().genrand_int32()
  if self.doorInfos.len == 0:
    return
  var removed = false
  var i = 0
  while i < self.doorInfos.len:
    let door = self.doorInfos[i]
    if r mod 0x32'u32 == 0:
      door.resetBookingCount()
    let pos = door.getPosition()
    let dim = self.level.getDimension(DimensionId(0))
    var keep = false
    if not dim.isNil:
      let blk = dim.getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD().getBlock(pos)
      if blk.hasProperty(BlockProperty(0x400)) and blk.getMaterial().isType(MaterialType(2)):
        let d = self.tickCount -% door.getTimeStamp()
        let a = if 0 < d: d else: 0 -% d
        keep = a <= 0x4b0
    if keep:
      inc i
    else:
      self.accDoorPos.x = self.accDoorPos.x -% door.getPosition().x
      self.accDoorPos.y = self.accDoorPos.y -% door.getPosition().y
      self.accDoorPos.z = self.accDoorPos.z -% door.getPosition().z
      self.doorInfos.delete(i)
      self.level.getVillages().removeDoorInfo(door)
      removed = true
  if not removed:
    return
  self.calcInfo()

proc updateAggressors(self: Village) {.impl: "village_updateAggressors".} =
  var n = self.aggressors.firstNode()
  while n != 0:
    let id = self.aggressors.nodeKey(n)
    let ts = self.aggressors.nodeVal(n)
    let e = self.level.fetchEntity(id, false)
    var drop = e.isNil or not e.isAlive()
    if not drop:
      let d = self.tickCount -% ts
      let a = if 0 < d: d else: 0 -% d
      drop = 300 < a
    if drop:
      n = self.aggressors.delNode(n)
    else:
      n = self.aggressors.nextNode(n)

proc countGolem(self: Village) {.impl: "village_countGolem".} =
  let region = self.level.getDimension(DimensionId(0)).getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD()
  let r = float32(self.radius)
  let box = initAABB(float32(self.center.x) - r, -4.0'f32 + float32(self.center.y), float32(self.center.z) - r,
    r + float32(self.center.x), float32(self.center.y) + 4.0'f32, float32(self.center.z) + r)
  self.unk8c = int32(region.getEntities(EntityType(0x314), box, nil)[].len)

proc getPopulationSize(self: Village): int32 {.impl: "village_getPopulationSize".} =
  self.villagers.len.int32

proc findRandomSpawnPos(self: Village, outPos: var Vec3, pos: BlockPos, size: BlockPos): bool {.impl: "village_findRandomSpawnPos".} =
  for attempt in 0 ..< 10:
    let rz = self.level.getRandom().genrand_int32()
    let ry = self.level.getRandom().genrand_int32()
    let rx = self.level.getRandom().genrand_int32()
    let x = (int32((rx and 0xf'u32)) - 8) +% pos.x
    let y = (pos.y -% 3) +% int32(ry mod 6'u32)
    let z = (int32((rz and 0xf'u32)) - 8) +% pos.z
    let fx = float32(x)
    let fy = float32(y)
    let fz = float32(z)
    let dx = (0.5'f32 - fx) + float32(self.center.x)
    let dy = (0.5'f32 - fy) + float32(self.center.y)
    let dz = (0.5'f32 - fz) + float32(self.center.z)
    if not (dz * dz + dx * dx + dy * dy >= float32(self.radius *% self.radius)) and
        self.canSpawnAt(x, y, z, size.x, size.y, size.z):
      outPos = Vec3(x: fx, y: fy, z: fz)
      return true
  false

proc debugDraw(self: Village) {.impl: "village_debugDraw".} =
  let doors = int32(self.doorInfos.len)
  let population = int32(self.villagers.len)
  let whole = ftoi(float32(doors))
  let ideal = if whole > 2: whole else: 3'i32
  var canBreed = false
  if self.noBreedTimer == 0 or self.tickCount -% self.noBreedTimer >= 0xe10:
    canBreed = population < ideal
  var text = Util.format("Village: mRadius[%d] population[%d] ideal[%d] doors[%d] canBreed[%s]",
    [fmtArg(self.radius), fmtArg(population), fmtArg(ideal), fmtArg(doors), fmtArg(if canBreed: "yes" else: "no")])
  if self.aggressors.len != 0:
    var list = ""
    list.add Util.format("\n Aggressors[%d]:", [fmtArg(int32(self.aggressors.len))])
    for id, since in self.aggressors.pairs:
      let entity = self.level.fetchEntity(id, false)
      if entity != nil:
        list.add " "
        list.add GlobalScope.entityTypeToString(EntityType(entity.getEntityTypeId()), EntityTypeNamespaceRules(0))
        if entity.hasCategory(EntityCategory(1)):
          list.add "["
          list.add entity.getNameTag()
          list.add "]"
    text.add list
  for door in self.doorInfos:
    discard door.getPosition()
    discard door.getPosition()
    discard door.getPosition()

proc findRandomSpawnPos(self: Village, outPos: var Vec3, x: int32, y: int32, z: int32, sx: int32, sy: int32, sz: int32): bool {.impl: "village_findRandomSpawnPosV2".} =
  self.findRandomSpawnPos(outPos, BlockPos(x: x, y: y, z: z), BlockPos(x: sx, y: sy, z: sz))

proc isInside(self: Village, pos: BlockPos): bool {.impl: "village_isInside".} =
  let dx = (0.5'f32 - float32(pos.x)) + float32(self.center.x)
  let dy = (0.5'f32 - float32(pos.y)) + float32(self.center.y)
  let dz = (0.5'f32 - float32(pos.z)) + float32(self.center.z)
  not (dz * dz + dx * dx + dy * dy >= float32(self.radius *% self.radius))

proc canSpawnAt(self: Village, pos: BlockPos, size: BlockPos): bool {.impl: "village_canSpawnAt".} =
  self.canSpawnAt(pos.x, pos.y, pos.z, size.x, size.y, size.z)

proc canSpawnAt(self: Village, x: int32, y: int32, z: int32, sx: int32, sy: int32, sz: int32): bool {.impl: "village_canSpawnAtV2".} =
  let region = self.level.getDimension(DimensionId(0)).getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD()
  if not Block.mSolid[region.getBlockID(x, y -% 1, z).value]:
    return false
  if 0 < sx and 0 < sy:
    var xx = x -% sx div 2
    let z0 = z -% sz div 2
    while true:
      var yy = y
      while true:
        if 0 < sz:
          var zz = z0
          while true:
            if Block.mSolid[region.getBlockID(xx, yy, zz).value]:
              return false
            inc zz
            if not (zz < z0 +% sz): break
        inc yy
        if not (yy < sy +% y): break
      inc xx
      if not (xx < (x -% sx div 2) +% sx): break
  true

proc getCenter(self: Village): BlockPos {.impl: "village_getCenter".} =
  self.center

proc getRadius(self: Village): int32 {.impl: "village_getRadius".} =
  self.radius

proc getDoorCount(self: Village): int32 {.impl: "village_getDoorCount".} =
  self.doorInfos.len.int32

proc getStableAge(self: Village): int32 {.impl: "village_getStableAge".} =
  self.tickCount -% self.stableSince

proc getIdealPopulationSize(self: Village): int32 {.impl: "village_getIdealPopulationSize".} =
  let ideal = ftoi(float32(self.doorInfos.len.int32))
  if 2 < ideal: ideal else: 3'i32

proc checkNeedMoreVillagers(self: Village): bool {.impl: "village_checkNeedMoreVillagers".} =
  if self.noBreedTimer != 0 and self.tickCount -% self.noBreedTimer < 3600:
    return false

  let ideal = ftoi(float32(self.doorInfos.len.int32))
  self.villagers.len.int32 < (if 2 < ideal: ideal else: 3'i32)

proc isBreedTimerOk(self: Village): bool {.impl: "village_isBreedTimerOk".} =
  self.noBreedTimer == 0 or self.tickCount -% self.noBreedTimer >= 3600

proc isInside(self: Village, x: int32, y: int32, z: int32): bool {.impl: "village_isInsideV2".} =
  let dx = (0.5'f32 - float32(x)) + float32(self.center.x)
  let dy = (0.5'f32 - float32(y)) + float32(self.center.y)
  let dz = (0.5'f32 - float32(z)) + float32(self.center.z)
  not (dz * dz + dx * dx + dy * dy >= float32(self.radius *% self.radius))

proc getDoorInfos(self: Village): var seq[Unowned[DoorInfo]] {.impl: "village_getDoorInfos".} =
  self.doorInfos

proc getClosestDoorInfo(self: Village, x: int32, y: int32, z: int32): DoorInfo {.impl: "village_getClosestDoorInfo".} =
  self.getClosestDoorInfo(BlockPos(x: x, y: y, z: z))

proc getClosestDoorInfo(self: Village, pos: BlockPos): DoorInfo {.impl: "village_getClosestDoorInfoV2".} =
  var best: DoorInfo = nil
  var bestDist = 0xffff'i32
  for d in self.doorInfos:
    let dist = d.distanceToSqr(pos)
    if dist < bestDist:
      best = d
    if dist <= bestDist:
      bestDist = dist
  best

proc getClosestDoorInfo(self: Village, pos: Vec3): DoorInfo {.impl: "village_getClosestDoorInfoV3".} =
  self.getClosestDoorInfo(BlockPos(x: ifloor(pos.x), y: ifloor(pos.y), z: ifloor(pos.z)))

proc getBestDoorInfo(self: Village, x: int32, y: int32, z: int32): DoorInfo {.impl: "village_getBestDoorInfo".} =
  self.getBestDoorInfo(BlockPos(x: x, y: y, z: z))

proc getBestDoorInfo(self: Village, pos: BlockPos): DoorInfo {.impl: "village_getBestDoorInfoV2".} =
  var best: DoorInfo = nil
  var bestScore = 0xffff'i32
  for d in self.doorInfos:
    var score = d.distanceToSqr(pos)
    if score < 0x101:
      score = d.getBookingsCount()
    else:
      score = score *% 1000
    if score < bestScore:
      best = d
    if score <= bestScore:
      bestScore = score
  best

proc getBestDoorInfo(self: Village, pos: Vec3): DoorInfo {.impl: "village_getBestDoorInfoV3".} =
  self.getBestDoorInfo(BlockPos(x: ifloor(pos.x), y: ifloor(pos.y), z: ifloor(pos.z)))

proc addDoorInfo(self: Village, door: DoorInfo) {.impl: "village_addDoorInfo".} =
  door.setVillage(self)
  self.accDoorPos.x = self.accDoorPos.x +% door.getPosition().x
  self.accDoorPos.y = self.accDoorPos.y +% door.getPosition().y
  self.accDoorPos.z = self.accDoorPos.z +% door.getPosition().z
  self.stableSince = door.getTimeStamp()
  self.doorInfos.add unowned(door)
  self.calcInfo()
  self.stableSince = door.getTimeStamp()

proc calcInfo(self: Village) {.impl: "village_calcInfo".} =
  let n = int32(self.doorInfos.len)
  if n == 0:
    self.center.y = 0
    self.center.x = 0
    self.radius = 0
    self.center.z = 0
  else:
    self.center = BlockPos(x: self.accDoorPos.x div n, y: self.accDoorPos.y div n, z: self.accDoorPos.z div n)
    var best = 0'i32
    var first = true
    for d in self.doorInfos:
      let dist = d.distanceToSqr(self.center)
      if first:
        best = if -1 < dist: dist else: 0
        first = false
      elif best < dist:
        best = dist
    var r = ftoi(sqrt(float32(best))) + 1
    if r <= Villages.MAX_DOOR_DIST:
      r = Villages.MAX_DOOR_DIST
    self.radius = r

proc addVillager(self: Village, id: EntityUniqueID) {.impl: "village_addVillager".} =
  self.villagers.incl(id)

proc removeVillager(self: Village, id: EntityUniqueID) {.impl: "village_removeVillager".} =
  self.villagers.excl(id)

proc villagerLivesHere(self: Village, id: EntityUniqueID): bool {.impl: "village_villagerLivesHere".} =
  id in self.villagers

proc canRemove(self: Village): bool {.impl: "village_canRemove".} =
  self.doorInfos.len == 0

proc addAggressor(self: Village, mob: Mob) {.impl: "village_addAggressor".} =
  self.aggressors[mob.getUniqueID()] = self.tickCount

proc getClosestAggressor(self: Village, entity: Entity): Entity {.impl: "village_getClosestAggressor".} =
  var best: Entity = nil
  var minDist = 3.4028235e38'f32
  var n = self.aggressors.firstNode()
  while n != 0:
    let e = self.level.fetchEntity(self.aggressors.nodeKey(n), false)
    if not e.isNil:
      let d = e.distanceToSqr(entity)

      if not (d > minDist):
        best = e
      minDist = if minDist < d: minDist else: d
    n = self.aggressors.nextNode(n)
  best

proc getClosestBadStandingPlayer(self: Village, entity: Entity): Entity {.impl: "village_getClosestBadStandingPlayer".} =
  var best: Entity = nil
  var minDist = 3.4028235e38'f32
  var n = self.standings.firstNode()
  while n != 0:
    if self.standings.nodeVal(n) < -0xe:
      let p = self.level.getPlayer(self.standings.nodeKey(n))
      if not p.isNil:
        let d = p.distanceToSqr(entity)

        if not (d > minDist):
          best = p
        minDist = if minDist < d: minDist else: d
    n = self.standings.nextNode(n)
  best

proc isVeryBadStanding(self: Village, id: EntityUniqueID): bool {.impl: "village_isVeryBadStanding".} =
  let n = self.standings.findNode(id)
  if n == 0:
    return false
  self.standings.nodeVal(n) < -0xe

proc isVillageDoor(T: typedesc[Village], level: Level, pos: BlockPos): bool {.impl: "village_isVillageDoor".} =
  let dim = level.getDimension(DimensionId(0))
  if dim.isNil:
    return false
  let blk = dim.getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD().getBlock(pos)
  blk.hasProperty(BlockProperty(0x400)) and blk.getMaterial().isType(MaterialType(2))

proc hasDoorInfo(self: Village, door: DoorInfo): bool {.impl: "village_hasDoorInfo".} =
  for d in self.doorInfos:
    if d == door:
      return true
  false

proc getStanding(self: Village, id: EntityUniqueID): int32 {.impl: "village_getStanding".} =
  self.standings.getOrDefault(id)

proc modifyStanding(self: Village, id: EntityUniqueID, delta: int32): int32 {.impl: "village_modifyStanding".} =
  let v = self.standings.getOrDefault(id) +% delta
  var r = if -0x1f < v: v else: -0x1e'i32
  if not (v < 0xb):
    r = 10
  self.standings[id] = r
  r

proc isGoodStanding(self: Village, id: EntityUniqueID): bool {.impl: "village_isGoodStanding".} =
  let n = self.standings.findNode(id)
  if n == 0:
    return true
  -1 < self.standings.nodeVal(n)

proc isBadStanding(self: Village, id: EntityUniqueID): bool {.impl: "village_isBadStanding".} =
  let n = self.standings.findNode(id)
  if n == 0:
    return false
  self.standings.nodeVal(n) < -4

proc rewardAllPlayers(self: Village, amount: int32) {.impl: "village_rewardAllPlayers".} =
  var n = self.standings.firstNode()
  while n != 0:
    let v = self.standings.nodeVal(n) +% amount
    var r = if -0x1f < v: v else: -0x1e'i32
    if 10 < v:
      r = 10
    self.standings.nodeVal(n) = r
    n = self.standings.nextNode(n)

proc readAdditionalSaveData(self: Village, tag: CompoundTag) {.impl: "village_readAdditionalSaveData".} =
  self.radius = tag.getInt("Radius")
  self.unk8c = tag.getInt("Golems")
  self.stableSince = tag.getInt("Stable")
  self.tickCount = tag.getInt("Tick")
  self.noBreedTimer = tag.getInt("MTick")
  self.center.x = tag.getInt("CX")
  self.center.y = tag.getInt("CY")
  self.center.z = tag.getInt("CZ")
  self.accDoorPos.x = tag.getInt("ACX")
  self.accDoorPos.y = tag.getInt("ACY")
  self.accDoorPos.z = tag.getInt("ACZ")
  let doors = tag.getList("Doors")
  if not doors.isNil and 0 < doors.size():
    var i = 0'i32
    while true:
      let t = doors.get(i)
      if t.getId() == TagType(10):
        let c = CompoundTag(t)
        let x = c.getInt("X")
        let y = c.getInt("Y")
        let z = c.getInt("Z")
        let dx = c.getInt("IDX")
        let dz = c.getInt("IDZ")
        let ts = c.getInt("TS")
        var door = newDoorInfo(BlockPos(x: x, y: y, z: z), dx, dz, ts)

        self.doorInfos.add unowned(door)
        self.level.getVillages().insertDoorInfo(door)
      inc i
      if not (i < doors.size()): break
  let players = tag.getList("Players")
  if not players.isNil and 0 < players.size():
    var i = 0'i32
    while true:
      let t = players.get(i)
      if t.getId() == TagType(10):
        let c = CompoundTag(t)
        let s = c.getInt("S")
        let id = c.getInt64("ID")
        self.standings[EntityUniqueID(id: id)] = s
      inc i
      if not (i < players.size()): break
  let villagers = tag.getList("Villagers")
  if not villagers.isNil and 0 < villagers.size():
    var i = 0'i32
    while true:
      let t = villagers.get(i)
      if t.getId() == TagType(10):
        discard self.villagers.incl(EntityUniqueID(id: CompoundTag(t).getInt64("ID")))
      inc i
      if not (i < villagers.size()): break

proc addAdditionalSaveData(self: Village, tag: CompoundTag) {.impl: "village_addAdditionalSaveData".} =
  tag.putInt("Radius", self.radius)
  tag.putInt("Golems", self.unk8c)
  tag.putInt("Stable", self.stableSince)
  tag.putInt("Tick", self.tickCount)
  tag.putInt("MTick", self.noBreedTimer)
  tag.putInt("CX", self.center.x)
  tag.putInt("CY", self.center.y)
  tag.putInt("CZ", self.center.z)
  tag.putInt("ACX", self.accDoorPos.x)
  tag.putInt("ACY", self.accDoorPos.y)
  tag.putInt("ACZ", self.accDoorPos.z)
  let doors = newListTag()
  for d in self.doorInfos:
    let c = newCompoundTag()
    c.putInt("X", d.getPosition().x)
    c.putInt("Y", d.getPosition().y)
    c.putInt("Z", d.getPosition().z)
    c.putInt("IDX", d.getInsideDx())
    c.putInt("IDZ", d.getInsideDz())
    c.putInt("TS", d.getTimeStamp())
    doors.add(c)
  tag.put("Doors", doors)
  let players = newListTag("Players")
  var n = self.standings.firstNode()
  while n != 0:
    let c = newCompoundTag()
    c.putInt64("ID", self.standings.nodeKey(n).id)
    c.putInt("S", self.standings.nodeVal(n))
    players.add(c)
    n = self.standings.nextNode(n)
  tag.put("Players", players)
  let villagers = newListTag("Villagers")
  var m = self.villagers.firstNode()
  while m != 0:
    let c = newCompoundTag()
    c.putInt64("ID", self.villagers.nodeKey(m).id)
    villagers.add(c)
    m = self.villagers.nextNode(m)
  tag.put("Villagers", villagers)

proc resetNoBreedTimer(self: Village) {.impl: "village_resetNoBreedTimer".} =
  self.noBreedTimer = self.tickCount

proc isVillageDoor(T: typedesc[Village], level: Level, x: int32, y: int32, z: int32): bool {.impl: "village_isVillageDoorV2".} =
  let dim = level.getDimension(DimensionId(0))
  if dim.isNil:
    return false
  let blk = dim.getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD().getBlock(BlockPos(x: x, y: y, z: z))
  blk.hasProperty(BlockProperty(0x400)) and blk.getMaterial().isType(MaterialType(2))

proc isVillageDoor(T: typedesc[Village], blk: Block): bool {.impl: "village_isVillageDoorV3".} =
  blk.hasProperty(BlockProperty(0x400)) and blk.getMaterial().isType(MaterialType(2))
