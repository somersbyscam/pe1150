import api
import game/components/componentstypes

proc construct(self: SpawnChanceSubcomponent) {.impl: "spawnchancesubcomponent_construct".} =
  self.spawnDefinition = ""
  self.firstSpawnChance = 0
  self.secondSpawnChance = 0
  self.firstSpawnCount = 0
  self.secondSpawnCount = 0
  self.spawnBaby = false

proc destruct(self: SpawnChanceSubcomponent) {.impl: "spawnchancesubcomponent_destruct".} = discard

proc readfromJSON(self: SpawnChanceSubcomponent, json: var JsonValue) {.impl: "spawnchancesubcomponent_readfromJSON".} =
  self.firstSpawnChance = json["firstSpawnPercentChance"].asFloat(-1'f32) * 0.01'f32
  if not (self.firstSpawnChance >= 0'f32):
    self.firstSpawnChance = 1'f32 / float32(json["firstSpawnChance"].asInt(100))
  self.secondSpawnChance = json["secondSpawnPercentChance"].asFloat(-1'f32) * 0.01'f32
  if not (self.secondSpawnChance >= 0'f32):
    self.secondSpawnChance = 1'f32 / float32(json["secondSpawnChance"].asInt(100))
  self.firstSpawnCount = json["firstSpawnCount"].asInt(self.firstSpawnCount)
  self.secondSpawnCount = json["secondSpawnCount"].asInt(self.firstSpawnCount)
  self.spawnDefinition = json["spawnDefinition"].asString(self.spawnDefinition)
  self.spawnBaby = json["spawnBaby"].asBool(self.spawnBaby)

proc doOnHitEffect(self: SpawnChanceSubcomponent, projectile: ProjectileComponent) {.impl: "spawnchancesubcomponent_doOnHitEffect".} =
  let entity = projectile.entity
  if entity.getLevel().isClientSide():
    return
  var roll = float32(float64(entity.getLevel().getRandom().genrand_int32()) * 2.3283064365386963e-10)
  if roll > self.firstSpawnChance:
    return
  var count = self.firstSpawnCount
  roll = float32(float64(entity.getLevel().getRandom().genrand_int32()) * 2.3283064365386963e-10)
  if not (roll > self.secondSpawnChance):
    count = self.secondSpawnCount
  var pos = entity.pos
  let blk = entity.getRegion().getBlock(initBlockPos(entity.pos))
  var buffer: AABB
  let shape = blk.getAABB(entity.getRegion(), initBlockPos(entity.pos), buffer, 0, false, 0)
  if not shape.isEmpty():
    pos.y = shape.max.y
  var i = 0'i32
  while i < count:
    var spawned: Entity = nil
    if self.spawnBaby:
      let born = EntityFactory.createBornEntity(initEntityDefinitionIdentifier(self.spawnDefinition), entity)
      if born != nil:
        born.moveTo(pos, Vec2(x: 0, y: entity.rot.y))
        spawned = born
    else:
      spawned = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(self.spawnDefinition), entity,
        pos, Vec2(x: 0, y: entity.rot.y))
    spawned.setPersistent()
    if spawned.isGlobal():
      discard entity.getLevel().addGlobalEntity(entity.region, spawned)
    else:
      discard entity.getLevel().addEntity(entity.region, spawned)
    i = i + 1
