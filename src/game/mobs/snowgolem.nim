import api
import gamemath as stdmath

proc floorInt(v: float32): int32 {.inline, raises: [].} =
  result = ftoi(v)
  if v < float32(result):
    result = result -% 1

proc construct(self: SnowGolem, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "snowgolem_construct".} =
  construct(Mob(self), definitions, identifier)
  self.unkf4 = 0x32
  self.setPersistent()
  self.unke78 = 2.0'f32

proc getEntityTypeId(self: SnowGolem): int32 {.impl: "snowgolem_getEntityTypeId".} =
  0x315

proc useNewAi(self: SnowGolem): bool {.impl: "snowgolem_useNewAi".} =
  true

proc aiStep(self: SnowGolem) {.impl: "snowgolem_aiStep".} =
  if self.isInWaterOrRain():
    discard self.hurt(newEntityDamageSource(EntityDamageCause(0xc)), 1, true, false)
  Mob_aiStep(self)
  let x = self.pos.x
  let y = self.pos.y
  let z = self.pos.z
  let region = self.getRegion()
  let biome = region.getBiome(BlockPos(x: floorInt(x), y: floorInt(y), z: floorInt(z)))
  let temperature = biome.getTemperature()
  if temperature > 1.0'f32:
    discard self.hurt(newEntityDamageSource(EntityDamageCause(0xc)), 1, true, false)
  if not (temperature >= 0.8100000023841858'f32):
    if self.getLevel().getGameRules().getBool(GameRules.MOB_GRIEFING):
      for i in 0'i32 ..< 4:
        let bx = floorInt(float32((i mod 2) * 2 - 1) * 0.25'f32 + self.pos.x)
        let by = floorInt(self.pos.y)
        let bz = floorInt(float32(((i div 2) mod 2) * 2 - 1) * 0.25'f32 + self.pos.z)
        if region.getBlock(bx, by, bz).isType(Block.mAir):
          let snow = Block.mTopSnow
          if snow.mayPlace(region, BlockPos(x: bx, y: by, z: bz)):
            discard region.setBlock(bx, by, bz, snow.blockId, 2)

proc performRangedAttack(self: SnowGolem, target: Entity, power: float32) {.impl: "snowgolem_performRangedAttack".} =
  let spawned = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(EntityType(0x400051)), self,
                                                  self.pos, Vec2.ZERO)
  if spawned != nil:
    let snowball = self.getLevel().addEntity(self.getRegion(), spawned)
    if snowball != nil:
      let dx = target.pos.x - self.pos.x
      let ty = target.pos.y
      let head = target.getHeadHeight()
      let dz = target.pos.z - self.pos.z
      let dy = ((ty + -1.100000023841858'f32 + head) - snowball.pos.y) +
        float32(stdmath.sqrt(float64(dz * dz + dx * dx)) * 0.20000000298023224)
      Throwable(snowball).shoot(Vec3(x: dx, y: dy, z: dz), 1.6'f32, 12.0'f32, Vec3.ZERO)
      self.playSynchronizedSound(LevelSoundEvent(0x33), self.getAttachPos(EntityLocation(2)), -1, false)

proc destruct(self: SnowGolem) {.impl: "snowgolem_destruct".} =
  Mob_destruct(self)
