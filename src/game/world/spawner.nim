import std/[tables, hashes]
import gamemath
import api
import worldcorehelpers
import game/entity/entitytypes

staticinit 1349:

  const raw: array[96, int32] = [-2'i32, -3, 0, -1, 2, 1, 3, 2, -1, -2, -3, 2, 1, -2, -1, 0, 0, 1, -2, 3, 2, -1,
    -3, 0, 3, -2, -1, 2, 4, -1, 2, -3, 0, 3, -2, 1, -3, -2, 1, 2, 3, 0, 2, -2, -2, 2, -2, 0, 0, 2, 2, 0, 0, -2,
    4, 1, 2, 3, 0, -3, -2, -1, 4, 0, 2, 2, -2, -2, 3, 3, -1, -1, 1, 1, -1, 1, 1, -1, -1, 3, 3, -1, -3, 1, 1, -3,
    -1, -3, -3, -1, 3, 1, 1, 3, 0, 4]
  Spawner.SPAWN_RING_OFFSETS = initHashSetStd[ChunkPos](48)
  for i in 0 ..< 48:
    Spawner.SPAWN_RING_OFFSETS.incl ChunkPos(x: raw[i * 2], z: raw[i * 2 + 1])

proc hash(t: EntityType): Hash = hash(int32(t))
proc `==`(a, b: EntityType): bool {.borrow.}

const countedTypes = [0x1300'i32, 0xb00, 0x2300, 0x30f, 0x8100]

proc spawnMob(self: var Spawner, region: BlockSource, identifier: EntityDefinitionIdentifier, spawner: Entity, pos: Vec3, naturalSpawn: bool, surface: bool, fromSpawner: bool): Mob {.impl: "spawner_spawnMob".} =
  let e = EntityFactory.createSpawnedEntity(identifier, spawner, pos, Vec2.ZERO)
  if e.isNil:
    return nil
  if surface and e.hasCategory(EntityCategory(4)):
    Monster(e).setNightly()
  if e.hasCategory(EntityCategory(2)):
    e.region = region
    e.level = region.getLevel2()
    e.updateBBFromDescription()
    if naturalSpawn and (not Mob(e).checkSpawnRules(fromSpawner) or not Mob(e).checkSpawnObstruction()):
      e.region = nil
      e.level = nil
    else:
      let added = self.level.addEntity(region, e)

      if added.isNil:
        e.destruct()
      return Mob(added)
  e.destruct()
  nil

proc spawnItem(self: var Spawner, region: BlockSource, item: ItemInstance, spawner: Entity, pos: Vec3, throwTime: int32): Entity {.impl: "spawner_spawnItem".} =
  let e = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(EntityType(0x40)), spawner, pos, Vec2.ZERO)
  if e.isNil:
    return nil
  if e.hasCategory(EntityCategory(0x400)):
    discard ItemEntity(e).item.assign(item)
    ItemEntity(e).throwTime = throwTime
    if self.level.addEntity(region, e).isNil:
      e.destruct()
      return nil
    return e
  e.destruct()
  nil

proc spawnProjectile(self: var Spawner, region: BlockSource, identifier: EntityDefinitionIdentifier, spawner: Entity, pos: Vec3, direction: Vec3): Entity {.impl: "spawner_spawnProjectile".} =
  let rot = if spawner.isNil: Vec2.ZERO else: spawner.rot
  let e = EntityFactory.createSpawnedEntity(identifier, spawner, pos, rot)
  if e.isNil:
    return nil
  var added: Entity
  if spawner.isNil or not spawner.hasCategory(EntityCategory(1)):
    added = region.getLevel2().addEntity(region, e)
    if added.isNil:
      e.destruct()
      return nil
  else:
    added = region.getLevel2().addGlobalEntity(region, e)
    if added.isNil:
      e.destruct()
      return nil
    added.setGlobal(true)
  if not added.getProjectileComponent().isNil:
    let pc = added.getProjectileComponent()
    if spawner.isNil or not spawner.hasCategory(EntityCategory(2)):
      let power = pc.getThrowPower()
      let uncertainty = pc.getUncertaintyBase()
      pc.shoot(direction, power, uncertainty, Vec3.ZERO, nil)
    else:
      pc.shoot(Mob(spawner))
  added

proc construct(self: var Spawner, level: Level, definitions: EntityDefinitionGroup) {.impl: "spawner_construct".} =
  self.level = level
  self.spawnEnemies = false
  self.spawnOffsets = @[]
  var y = 0'i32
  while true:
    for x in [-0x10'i32, 0, 0x10]:
      for z in [-0x10'i32, 0, 0x10]:
        self.spawnOffsets.add BlockPos(x: x, y: y, z: z)
    self.spawnOffsets.add BlockPos(x: 8, y: y, z: 8)
    self.spawnOffsets.add BlockPos(x: 8, y: y, z: -8)
    self.spawnOffsets.add BlockPos(x: -8, y: y, z: 8)
    self.spawnOffsets.add BlockPos(x: -8, y: y, z: -8)
    y = y - 0x10
    if not (-0x21 < y):
      break
  if EntityType(0x110b30) notin self.typeCounts:
    self.typeCounts[EntityType(0x110b30)] = 0

proc setSpawnEnemies(self: var Spawner, spawnEnemies: bool) {.impl: "spawner_setSpawnEnemies".} =
  self.spawnEnemies = spawnEnemies

proc getSpawnEnemies(self: var Spawner): bool {.impl: "spawner_getSpawnEnemies".} =
  self.spawnEnemies

proc popCapAllows(self: Spawner, player: Player, data: MobSpawnerData, surface: bool, a3: bool): bool {.impl: "spawner_popCapAllows".} =
  if a3:
    return true
  if not EntityClassTree.isTypeInstanceOf(data.entityType, EntityType(0x100)):
    return true
  let category = MobSpawnInfo.categoryID(EntityClassTree.getMobCategory(data.entityType))
  let cap = player.getRegion().getDimension2().getPopCap(category, surface)
  let limit = ftoi(cap * 0.006666667'f32 * float32(float64(uint32(Spawner.SPAWN_RING_OFFSETS.len))))
  if limit < 1:
    return false
  let current = self.baseTypeCount[category + int32(ord(surface)) * 5]
  if current < limit:
    let r = self.level.getRandom().genrand_int32()
    current < cast[int32](r mod cast[uint32](limit))
  else:
    false

proc getRingPosition(self: Spawner, player: Player, a1: float32, a2: float32, minRadius: int32, maxRadius: int32): BlockPos {.impl: "spawner_getRingPosition".} =
  let random = addr player.getRegion().getLevel2().getRandom()
  let r1 = float32(float64(random[].genrand_int32()) * 2.3283064365386963e-10)
  let r2 = float32(float64(random[].genrand_int32()) * 2.3283064365386963e-10)
  let dist = (a2 - a1) * 0.5'f32 * (r2 + r1) + a1

  let angle = float32(float64(random[].genrand_int32()) * 2.3283064365386963e-10) * 360.0'f32
  let c = cos(angle)
  let s = sin(angle)
  let x = player.pos.x
  let y = float32(int32(player.getDimension().height))
  result = initBlockPos(Vec3(x: x + c * dist, y: y, z: player.pos.z - dist * s))
  discard player.getRegion().findNextTopSolidBlockUnder(result)

proc selectIdentifier(data: ptr MobSpawnerData, random: var Random): EntityDefinitionIdentifier =
  var id = initEntityDefinitionIdentifier()
  if int32(data.entityType) == 1:
    discard id.assign(data.identifier)
  else:
    id.namespace = "minecraft"
    id.identifier = GlobalScope.entityTypeIdWithoutCategories(data.entityType, EntityTypeNamespaceRules(0))
  result = initEntityDefinitionIdentifier(id)
  if not data.onSelectEntity.isNil:
    discard result.assign(data.onSelectEntity(random))

proc spawnMobCluster(self: var Spawner, player: Player, pos: BlockPos, surface: bool) {.impl: "spawner_spawnMobCluster".} =
  let random = addr self.level.getRandom()
  let region = player.getRegion()
  for off in self.spawnOffsets:
    var p = BlockPos(x: off.x + pos.x, y: pos.y, z: off.z + pos.z)
    let blk = region.getBlock(p)
    var capped = false
    let caps = self.typeCounts
    let data = blk.getMobToSpawn(region, p, caps, capped)
    if data.isNil or not data.unk1c:
      continue
    if not player.getRegion().findNextTopSolidBlockUnder(p):
      continue
    if not self.popCapAllows(player, data[], surface, capped):
      continue
    let above = BlockPos(x: p.x, y: p.y + 1, z: p.z)
    if not self.isSpawnPositionOk(data.entityType, region, above):
      continue
    let id = selectIdentifier(data, player.random)
    discard self.spawnMob(region, id, nil, v3(above), true, true, false)
    return
  let rz = random[].genrand_int32() and 3
  let rx = random[].genrand_int32() and 3
  let p = BlockPos(x: cast[int32](rx) + pos.x - 2, y: pos.y, z: cast[int32](rz) + pos.z - 2)
  let blk = region.getBlock(p)
  if blk.isType(Block.mAir):
    return
  let data = blk.getMobToSpawn(region, p)
  if data.isNil:
    return
  let above = BlockPos(x: p.x, y: p.y + 1, z: p.z)
  if not self.isSpawnPositionOk(data.entityType, region, above):
    return
  let lo = data.minCount
  let span = cast[uint32](data.maxCount + 1 - lo)
  let extra = if span == 0: 0'u32 else: random[].genrand_int32() mod span
  var count = cast[int32](extra) + lo
  while count > 0:
    if self.popCapAllows(player, data[], surface, false):
      let id = selectIdentifier(data, player.random)
      discard self.spawnMob(region, id, nil, v3(above), true, surface, false)
    dec count

proc isSpawnPositionOk(self: var Spawner, entityType: EntityType, region: BlockSource, pos: BlockPos): bool {.impl: "spawner_isSpawnPositionOk".} =
  if not region.getDimension2().getNearestPlayer(float32(pos.x), float32(pos.y), float32(pos.z), 24.0'f32).isNil:
    return false
  let water = EntityClassTree.isTypeInstanceOf(entityType, EntityType(0x2300))
  let above = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
  if int32(entityType) == 0xb31 or water:
    if not region.getMaterial(pos).isLiquid():
      return false
  else:
    let blk = region.getBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
    if blk.isType(Block.mBedrock):
      return false
    if blk.isType(Block.mInvisibleBedrock):
      return false
    if region.isSolidBlockingBlock(pos):
      return false
    if region.getMaterial(pos).isLiquid():
      return false
  not region.isSolidBlockingBlock(above)

proc updateBaseTypeCount(self: var Spawner, player: Player) {.impl: "spawner_updateBaseTypeCount".} =
  for i in 0 ..< 10:
    self.baseTypeCount[i] = 0
  for v in self.typeCounts.mvalues:
    v = 0
  for off in Spawner.SPAWN_RING_OFFSETS:
    let cp = initChunkPos(initBlockPos(player.pos.x, player.pos.y, player.pos.z))
    let chunk = player.getRegion().getChunk(ChunkPos(x: cp.x + off.x, z: cp.z + off.z))
    if chunk.isNil:
      continue
    for e in chunk.getEntities():
      for t in countedTypes:
        if EntityClassTree.isInstanceOf(e, EntityType(t)):
          let category = MobSpawnInfo.categoryID(EntityType(t))
          let slot = category + int32(ord(e.isSurfaceMob())) * 5
          self.baseTypeCount[slot] = self.baseTypeCount[slot] + 1
          for k, v in self.typeCounts.mpairs:
            if int32(k) == e.getEntityTypeId():
              v = v + 1

proc tick(self: var Spawner, player: Player) {.impl: "spawner_tick".} =
  if not self.level.getGameRules().getBool(GameRules.DO_MOB_SPAWNING):
    return
  let region = player.getRegion()
  self.updateBaseTypeCount(player)
  var pos = self.getRingPosition(player, 0.0'f32, 54.0'f32, 0, 0)
  if not region.hasBlock(pos):
    return
  var surface = true
  while true:
    self.spawnMobCluster(player, pos, surface)
    if not region.findNextSpawnBlockUnder(pos):
      break
    self.updateBaseTypeCount(player)
    surface = false
  let farthest = float32(float64(cast[uint32](player.getChunkRadius()))) * 16.0'f32
  pos = self.getRingPosition(player, 54.0'f32, farthest, 0, 0)
  let chunk = region.getChunkAt(pos)
  if chunk.isNil or chunk.entities.len == 0:
    return
  if not region.getDimension2().isDay():
    let random = addr player.getLevel().getRandom()
    let n = uint32(chunk.entities.len)
    let i = if n == 0: 0'u32 else: random[].genrand_int32() mod n
    let e = chunk.entities[i]
    e.setRegion(region)
    if e.hasCategory(EntityCategory(2)) and Mob(e).shouldDespawn():
      self.level.forceRemoveEntity(e)
  else:
    var gone: seq[Entity]
    var i = 0
    while i < chunk.entities.len:
      let e = chunk.entities[i]
      e.setRegion(region)
      if e.hasCategory(EntityCategory(2)) and Mob(e).shouldDespawn():
        gone.add e
      inc i
    for e in gone:
      self.level.forceRemoveEntity(e)

proc postProcessSpawnMobs(self: var Spawner, region: BlockSource, x: int32, z: int32, random: var Random) {.impl: "spawner_postProcessSpawnMobs".} =
  if not self.level.getGameRules().getBool(GameRules.DO_MOB_SPAWNING):
    return
  let biome = region.getBiome(BlockPos(x: x, y: 0, z: z))
  let kind = if int32(biome.getBiomeType()) == 10: EntityType(0x2300) else: EntityType(0x1300)
  var mobs = biome.getMobs(kind)[]
  if mobs.len == 0:
    return
  while true:
    let roll = float32(float64(random.genrand_int32()) * 2.3283064365386963e-10)
    if biome.getCreatureProbability() <= roll:
      break
    var total = 0'u32
    for m in mobs:
      total = total + cast[uint32](m.weight)
    var pick = if total == 0: 0'i32 else: cast[int32](random.genrand_int32() mod total)
    var idx = 0
    while true:
      pick = pick -% mobs[idx].weight
      if not (-1 < pick):
        break
      inc idx
    let data = addr mobs[idx]
    let lo = data.minCount
    let span = cast[uint32](data.maxCount + 1 - lo)
    let extra = if span == 0: 0'u32 else: random.genrand_int32() mod span
    let z0 = cast[int32](random.genrand_int32() and 0xf) + z
    let x0 = cast[int32](random.genrand_int32() and 0xf) + x
    let count = cast[int32](extra) + lo
    var p = BlockPos(x: x0, y: 0, z: z0)
    var herd: seq[Mob]
    var n = 0'i32
    while n < count:
      var tries = 0
      var spawned = false
      while true:
        p.y = int32(region.maxHeight) - 1
        p.y = int32(region.getAboveTopSolidBlock(p, false, false))
        if self.isSpawnPositionOk(kind, region, p):
          let at = Vec3(x: float32(p.x) + 0.5'f32, y: float32(p.y), z: float32(p.z) + 0.5'f32)
          if int32(data.entityType) == 1:
            herd.add self.spawnMob(region, data.identifier, nil, at, true, true, false)
          else:
            let id = initEntityDefinitionIdentifier("minecraft",
              GlobalScope.entityTypeIdWithoutCategories(data.entityType, EntityTypeNamespaceRules(0)), "")
            herd.add self.spawnMob(region, id, nil, at, true, true, false)
          spawned = true
        if not data.onSpawnHerd.isNil:
          data.onSpawnHerd(herd, random)
        p.x = p.x + (cast[int32](random.genrand_int32() mod 5) - cast[int32](random.genrand_int32() mod 5))
        p.z = (cast[int32](random.genrand_int32() mod 5) - cast[int32](random.genrand_int32() mod 5)) + p.z
        while p.x < x or x + 0x10 <= p.x or p.z < z or z + 0x10 <= p.z:
          p.x = (cast[int32](random.genrand_int32() mod 5) + x0) - cast[int32](random.genrand_int32() mod 5)
          p.z = (cast[int32](random.genrand_int32() mod 5) + z0) - cast[int32](random.genrand_int32() mod 5)
        inc tries
        if not (tries < 4 and not spawned):
          break
      inc n
