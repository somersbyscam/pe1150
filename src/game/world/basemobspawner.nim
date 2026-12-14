import gamemath
import api
import game/entity/entitydatautil

proc construct(self: BaseMobSpawner, kind: EntityType) {.impl: "basemobspawner_construct".} =
  self.spawnDelay = 20
  self.spin = 0
  self.oSpin = 0
  self.nextSpawnData = nil
  self.minSpawnDelay = 200
  self.maxSpawnDelay = 800
  self.spawnCount = 4
  self.displayEntity = nil
  self.maxNearbyEntities = 6
  self.requiredPlayerRange = 16
  self.spawnRange = 4
  self.displayEntityWidth = 0.8'f32
  self.displayEntityHeight = 1.8'f32
  self.displayEntityScale = 1.0'f32
  self.entityTypeId = kind

proc setEntityId(self: BaseMobSpawner, kind: EntityType) {.impl: "basemobspawner_setEntityId".} =
  let old = self.displayEntity
  self.displayEntity = nil
  if old != nil:
    old.destruct()
  self.entityTypeId = kind

proc destruct(self: BaseMobSpawner) {.impl: "basemobspawner_destruct".} =
  if self.displayEntity != nil:
    self.displayEntity.destruct()
  self.displayEntity = nil
  self.nextSpawnData = nil
  self.spawnPotentials = @[]

proc getSpawnTypeId(self: BaseMobSpawner): EntityType {.impl: "basemobspawner_getSpawnTypeId".} =
  if self.nextSpawnData != nil:
    EntityType(self.nextSpawnData.entityType)
  else:
    self.entityTypeId

proc getNextSpawnData(self: BaseMobSpawner): SpawnData {.impl: "basemobspawner_getNextSpawnData".} =
  self.nextSpawnData

proc setNextSpawnData(self: BaseMobSpawner, data: SpawnData) {.impl: "basemobspawner_setNextSpawnData".} =
  self.nextSpawnData = data

proc isNearPlayer(self: BaseMobSpawner, region: BlockSource): bool {.impl: "basemobspawner_isNearPlayer".} =
  let pos = self.getPos()
  region.getDimension2().getNearestPlayer(float32(pos.x) + 0.5'f32, float32(pos.y) + 0.5'f32,
    float32(pos.z) + 0.5'f32, float32(self.requiredPlayerRange)) != nil

proc delay(self: BaseMobSpawner, region: BlockSource) {.impl: "basemobspawner_delay".} =
  let random = addr region.getLevel2().getRandom()
  let low = self.minSpawnDelay
  if low < self.maxSpawnDelay:
    let spread = cast[uint32](self.maxSpawnDelay -% low)
    var roll = 0'u32
    if spread != 0:
      roll = random[].genrand_int32() mod spread
    self.spawnDelay = cast[int32](roll + cast[uint32](low))
  else:
    self.spawnDelay = low
  if self.spawnPotentials.len != 0:
    var total = 0'u32
    for data in self.spawnPotentials:
      total = total + cast[uint32](data.weight)
    var pick = 0'u32
    if total != 0:
      pick = random[].genrand_int32() mod total
    var chosen: SpawnData = nil
    for data in self.spawnPotentials:
      pick = pick - cast[uint32](data.weight)
      if cast[int32](pick) < 0:
        chosen = data
        break

    self.nextSpawnData = newSpawnData(chosen)
  region.blockEvent(self.getPos(), 1, 0)

proc unitFloat(random: var Random): float32 =
  float32(float64(random.genrand_int32()) * 2.3283064365386963e-10)

proc negUnitFloat(random: var Random): float32 =
  float32(-float64(random.genrand_int32()) * 2.3283064365386963e-10)

proc tick(self: BaseMobSpawner, region: BlockSource) {.impl: "basemobspawner_tick".} =
  let near = self.getPos()
  let player = region.getDimension2().getNearestPlayer(float32(near.x) + 0.5'f32, float32(near.y) + 0.5'f32,
    float32(near.z) + 0.5'f32, float32(self.requiredPlayerRange))
  if player.isNil or int32(self.entityTypeId) == 1:
    self.oSpin = self.spin
    return
  let level = region.getLevel2()
  self.oSpin = self.spin
  let turned = ftoi(1000.0'f32 / (float32(self.spawnDelay) + 200.0'f32) + self.spin)
  self.spin = float32(turned mod 360)
  let pos = self.getPos()
  let random = addr level.getRandom()
  let rx = unitFloat(random[])
  let ry = unitFloat(random[])
  let rz = unitFloat(random[])
  let origin = initVec3(self.getPos())
  let at = Vec3(x: rx + origin.x, y: ry + origin.y, z: rz + origin.z)
  discard level.addParticle(ParticleType(4), at, Vec3(x: 0'f32, y: 0'f32, z: 0'f32), 0)
  discard level.addParticle(ParticleType(7), at, Vec3(x: 0'f32, y: 0'f32, z: 0'f32), 0)
  if self.spawnDelay > 0:
    self.spawnDelay = self.spawnDelay - 1
    return
  if level.isClientSide():
    return
  if self.spawnDelay == -1:
    self.delay(region)
    return
  if self.spawnCount <= 0:
    return
  var spawned = false
  var i = 0'i32
  while true:
    var target: Vec3
    block:
      let base = float32(pos.x)
      let r = addr level.getRandom()
      let a = unitFloat(r[])
      let b = negUnitFloat(r[])
      target.x = (float32(self.spawnRange) * (b + a) + 0.5'f32) + base
    block:
      let base = float32(pos.y)
      let r = level.getRandom().genrand_int32() mod 3
      target.y = (base + -1.0'f32) + float32(cast[int32](r))
    block:
      let base = float32(pos.z)
      let r = addr level.getRandom()
      let a = unitFloat(r[])
      let b = negUnitFloat(r[])
      target.z = (float32(self.spawnRange) * (b + a) + 0.5'f32) + base
    if not region.getBlock(initBlockPos(target)).isSolidBlockingBlock():
      var kind = if self.nextSpawnData.isNil: self.entityTypeId else: EntityType(self.nextSpawnData.entityType)
      let corner = initVec3(pos)

      let far = Vec3(x: Vec3.ZERO.x + corner.x, y: Vec3.ZERO.y + corner.y, z: Vec3.ZERO.z + corner.z)
      var box: AABB
      construct(box, corner, far)
      let reach = float32(self.spawnRange) + float32(self.spawnRange)
      let area = box.grow(Vec3(x: reach, y: 4.0'f32, z: reach))
      let found = region.getEntities(kind, area, nil)
      if int32(found[].len) >= self.maxNearbyEntities:
        self.delay(region)
        return
      if EntityClassTree.isOfType(kind, EntityType(0x30b20)):
        let roll = level.getRandom().genrand_int32()
        kind = if roll mod 20 == 0: EntityType(0x30b2c) else: EntityType(0x30b20)
      let spawner = level.getSpawner()
      let id = initEntityDefinitionIdentifier("minecraft",
        GlobalScope.entityTypeIdWithoutCategories(kind, EntityTypeNamespaceRules(0)), "")
      let mob = spawner[].spawnMob(region, id, nil, target, true, true, true)
      if not mob.isNil:
        let mobRegion = mob.getRegion()
        let eventPos = initVec3(pos)
        let w = ftoi(ceil(mob.width))
        let h = ftoi(ceil(mob.height))
        level.broadcastDimensionEvent(mobRegion, LevelEvent(0x7d4), eventPos, (h shl 8) +% w, nil)
        mob.setPersistent()
        mob.spawnAnim()
        spawned = true
    inc i
    if not (i < self.spawnCount):
      break
  if spawned:
    self.delay(region)

proc load(self: BaseMobSpawner, tag: CompoundTag) {.impl: "basemobspawner_load".} =
  let id = tag.getInt("EntityId")
  let old = self.displayEntity
  self.displayEntity = nil
  if old != nil:
    old.destruct()
  self.entityTypeId = EntityType(id and 0xff)
  self.spawnDelay = int32(tag.getShort("Delay"))
  self.spawnPotentials.setLen(0)
  if tag.contains("SpawnPotentials", tagList):
    let list = tag.getList("SpawnPotentials")
    for i in 0'i32 ..< list.size():
      self.spawnPotentials.add(newSpawnData(CompoundTag(list.get(i))))
  if tag.contains("SpawnData", tagCompound):
    self.nextSpawnData = newSpawnData(tag.getCompound("SpawnData"))
  else:
    self.nextSpawnData = nil
  if tag.contains("MinSpawnDelay", tagShort):
    self.minSpawnDelay = int32(tag.getShort("MinSpawnDelay"))
    self.maxSpawnDelay = int32(tag.getShort("MaxSpawnDelay"))
    self.spawnCount = int32(tag.getShort("SpawnCount"))
  if tag.contains("MaxNearbyEntities", tagShort):
    self.maxNearbyEntities = int32(tag.getShort("MaxNearbyEntities"))
    self.requiredPlayerRange = int32(tag.getShort("RequiredPlayerRange"))
  if tag.contains("SpawnRange", tagShort):
    self.spawnRange = int32(tag.getShort("SpawnRange"))
  if tag.contains("DisplayEntityWidth"):
    self.displayEntityWidth = tag.getFloat("DisplayEntityWidth")
  if tag.contains("DisplayEntityHeight"):
    self.displayEntityHeight = tag.getFloat("DisplayEntityHeight")
  if tag.contains("DisplayEntityScale"):
    self.displayEntityScale = tag.getFloat("DisplayEntityScale")

proc save(self: BaseMobSpawner, tag: CompoundTag) {.impl: "basemobspawner_save".} =
  tag.putInt("EntityId", int32(self.getSpawnTypeId()))
  tag.putShort("Delay", cast[int16](self.spawnDelay))
  tag.putShort("MinSpawnDelay", cast[int16](self.minSpawnDelay))
  tag.putShort("MaxSpawnDelay", cast[int16](self.maxSpawnDelay))
  tag.putShort("SpawnCount", cast[int16](self.spawnCount))
  tag.putShort("MaxNearbyEntities", cast[int16](self.maxNearbyEntities))
  tag.putShort("RequiredPlayerRange", cast[int16](self.requiredPlayerRange))
  tag.putShort("SpawnRange", cast[int16](self.spawnRange))
  tag.putFloat("DisplayEntityWidth", self.displayEntityWidth)
  tag.putFloat("DisplayEntityHeight", self.displayEntityHeight)
  tag.putFloat("DisplayEntityScale", self.displayEntityScale)
  if self.nextSpawnData != nil:
    if self.nextSpawnData.tag != nil:
      tag.put("SpawnData", self.nextSpawnData.tag.copy())
  elif self.spawnPotentials.len == 0:
    return
  let list = newListTag()
  if self.spawnPotentials.len == 0:
    list.add(self.nextSpawnData.save())
  else:
    for data in self.spawnPotentials:
      list.add(data.save())
  tag.put("SpawnPotentials", list)

proc getDisplayEntity(self: BaseMobSpawner, region: BlockSource): Entity {.impl: "basemobspawner_getDisplayEntity".} =
  if int32(self.entityTypeId) == 1:
    return nil
  let kind = if self.nextSpawnData.isNil: self.entityTypeId else: EntityType(self.nextSpawnData.entityType)
  if int32(kind) != 0 and self.displayEntity.isNil:
    let id = initEntityDefinitionIdentifier(kind)
    self.displayEntity = EntityFactory.createSpawnedEntity(id, nil, initVec3(self.getPos()), Vec2.ZERO)
  if not self.displayEntity.isNil:
    self.displayEntity.setRegion(region)
    self.displayEntity.level = region.getLevel2()
    if not region.getLevel2().isClientSide():
      self.displayEntity.reload()
      self.displayEntityWidth = self.displayEntity.width
      self.displayEntityHeight = self.displayEntity.height
      self.displayEntityScale = self.displayEntity.entityData.getFloat(0x27)
    else:
      self.displayEntity.width = self.displayEntityWidth
      self.displayEntity.height = self.displayEntityHeight
      self.displayEntity.entityData.setFloat(0x27, self.displayEntityScale)
  self.displayEntity

proc getSpin(self: BaseMobSpawner): float32 {.impl: "basemobspawner_getSpin".} =
  self.spin

proc getOSpin(self: BaseMobSpawner): float32 {.impl: "basemobspawner_getOSpin".} =
  self.oSpin
