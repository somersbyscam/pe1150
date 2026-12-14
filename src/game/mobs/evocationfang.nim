import api
import game/mobs/gamemobsutil

proc construct(self: EvocationFang, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "evocationfang_construct".} =
  construct(Entity(self), definitions, identifier)
  Entity_setSize(self, 1.0'f32, 0.800000011920929'f32)
  self.unkf4 = 0x4b

proc normalTick(self: EvocationFang) {.impl: "evocationfang_normalTick".} =
  Entity_normalTick(self)
  if not self.getLevel().isClientSide():
    if self.limitedLife == 0x14:
      let region = self.getRegion()
      let box = self.aabb.grow(Vec3(x: 0.20000000298023224'f32, y: 0, z: 0.20000000298023224'f32))
      let found = region.getEntities2(EntityType(0x100), box, false)
      var i = 0
      while i < found[].len:
        self.dealDamageTo(Mob(found[][i].get))
        i = i + 1
      self.getLevel().broadcastEntityEvent(self, EntityEvent(4), 0)
      if self.getOwner() != nil:
        self.getLevel().broadcastSoundEvent(self.getRegion(), LevelSoundEvent(0x26), self.getAttachPos(EntityLocation(2)),
          -1, EntityType(self.getEntityTypeId()), false, false)
      self.getLevel().broadcastSoundEvent(self.getRegion(), LevelSoundEvent(0x67), self.getPos(), -1,
        EntityType(self.getEntityTypeId()), false, false)
  elif self.unkce4 and self.limitedLife == 0xe:
    for i in 0 ..< 0xc:
      let n1 = self.random.nextFloat()
      let x = float32(float64((n1 + -1.0'f32 + n1) * self.width) * 0.5 + float64(self.pos.x))
      let ya = float64(self.pos.y) + 0.05
      let n2 = self.random.nextFloat()
      let y = float32(float64(n2) + ya)
      let n3 = self.random.nextFloat()
      let z = float32(float64((n3 + -1.0'f32 + n3) * self.width) * 0.5 + float64(self.pos.z))
      let n4 = self.random.nextFloat()
      let vx = float32(float64(n4 + -1.0'f32 + n4) * 0.3)
      let n5 = self.random.nextFloat()
      let vy = float32(float64(n5) * 0.3 + 0.3)
      let n6 = self.random.nextFloat()
      let vz = float32(float64(n6 + -1.0'f32 + n6) * 0.3)
      discard self.getLevel().addParticle(ParticleType(2), Vec3(x: x, y: y + 1.0'f32, z: z),
        Vec3(x: vx, y: vy, z: vz), 0)

proc dealDamageTo(self: EvocationFang, target: Mob) {.impl: "evocationfang_dealDamageTo".} =
  let owner = self.getOwner()
  if target.isAlive() and not target.invulnerable:
    let id = target.getUniqueID()
    if self.getOwnerId().id != id.id:
      if owner != nil:
        if owner.isAlliedTo(target):
          return
      discard target.hurt(newEntityDamageSource(EntityDamageCause(0xe)), 6, true, false)

proc getSourceUniqueID(self: EvocationFang): EntityUniqueID {.impl: "evocationfang_getSourceUniqueID".} =
  EntityUniqueID(id: self.entityData.getInt64(5))

proc handleEntityEvent(self: EvocationFang, event: EntityEvent, data: int32) {.impl: "evocationfang_handleEntityEvent".} =
  if int32(event) == 4:
    self.unkce4 = true
    if not self.isSilent():
      if self.getOwner() != nil:
        self.playSynchronizedSound(LevelSoundEvent(0x26), self.getPos(), -1, false)
      self.playSynchronizedSound(LevelSoundEvent(0x67), self.getPos(), -1, false)
  else:
    Entity_handleEntityEvent(self, event, data)

proc getAnimationProgress(self: EvocationFang, a: float32): float32 {.impl: "evocationfang_getAnimationProgress".} =
  result = 0.0'f32
  if self.unkce4:
    let ticks = self.limitedLife -% 2
    if ticks <= 0:
      result = 1.0'f32
    else:
      var f = (float32(ticks) - a) * 0.05000000074505806'f32
      f = minss(f, 1.0'f32)
      result = 1.0'f32 - f

proc getEntityTypeId(self: EvocationFang): int32 {.impl: "evocationfang_getEntityTypeId".} =
  0x400067

proc getShadowRadius(self: EvocationFang): float32 {.impl: "evocationfang_getShadowRadius".} =
  Entity_getShadowRadius(self) * 0.699999988079071'f32

proc destruct(self: EvocationFang) {.impl: "evocationfang_destruct".} =
  Entity_destruct(self)
