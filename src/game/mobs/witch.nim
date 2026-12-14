import gamemath
import api
import game/mobs/gamemobsutil

proc construct(self: Witch, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "witch_construct".} =
  construct(HumanoidMonster(self), definitions, identifier)
  self.unkf4 = 0x36
  self.defineData(0x1a, 0'i8)

proc getEntityTypeId(self: Witch): int32 {.impl: "witch_getEntityTypeId".} =
  0xb2d

proc setUsingItem(self: Witch, usingItem: bool) {.impl: "witch_setUsingItem".} =
  self.setStatusFlag(EntityFlags(4), usingItem)

proc isUsingItem(self: Witch): bool {.impl: "witch_isUsingItem".} =
  self.getStatusFlag(EntityFlags(4))

proc aiStep(self: Witch) {.impl: "witch_aiStep".} =
  if not self.getRegion().getLevel2().isClientSide():
    if self.getNavigation() != nil:
      self.getNavigation().setAvoidWater(self.getTarget() == nil)
    if self.getStatusFlag(EntityFlags(4)):
      let left = self.usingTime
      self.usingTime = left -% 1
      if left <= 0:
        self.setStatusFlag(EntityFlags(4), false)
        let held = self.getCarriedItem()
        if held.item == Item.mPotion:
          let potion = Potion.getPotion(held[].getAuxValue())
          self.addEffect(potion[].getMobEffect()[])
          self.getRegion().getLevel2().broadcastEntityEvent(self, EntityEvent(0x1d), 0)
        self.setCarriedItem(initItemInstance())
        self.level.getPacketSender().send(MobEquipmentPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(),
          item: initItemInstance(initItemInstance())))
        self.getMutableAttribute(SharedAttributes.MOVEMENT_SPEED).removeModifier(Witch.SPEED_MODIFIER_DRINKING)
    else:
      var potion: ref Potion = nil
      if not (self.random.nextFloat() >= 0.15000000596046448'f32) and self.isUnderLiquid(MaterialType(5)) and
          not self.hasEffect(MobEffect.WATER_BREATHING):
        potion = Potion.WaterBreathing
      elif not (self.random.nextFloat() >= 0.15000000596046448'f32) and self.isOnFire() and
          not self.hasEffect(MobEffect.FIRE_RESISTANCE):
        potion = Potion.FireResistance
      elif not (self.random.nextFloat() >= 0.05000000074505806'f32) and self.getHealth() < self.getMaxHealth():
        potion = Potion.Healing
      elif not (self.random.nextFloat() >= 0.25'f32) and self.getTarget() != nil and
          not self.hasEffect(MobEffect.MOVEMENT_SPEED) and self.distanceToSqr(self.getTarget()) > 121.0'f32:
        potion = Potion.Swiftness
      if potion != nil:
        let id = potion[].getPotionId()
        if id >= 0:
          self.setCarriedItem(initItemInstance(Item.mPotion, 1, id))
          let held = self.getCarriedItem()
          if held.valid and held.item != nil and not held[].isNull():
            self.usingTime = held.item.maxUseDuration
            self.setStatusFlag(EntityFlags(4), true)
            let runtimeId = self.getRuntimeID()
            self.level.getPacketSender().send(MobEquipmentPacket(unk4: 2, unk8: 1, runtimeId: runtimeId,
              item: initItemInstance(self.getCarriedItem()[])))

          let speed = newAttributeInstance(self.getAttribute(SharedAttributes.MOVEMENT_SPEED))
          speed.removeModifier(Witch.SPEED_MODIFIER_DRINKING)
          speed.addModifier(Witch.SPEED_MODIFIER_DRINKING)
    if not (self.random.nextFloat() >= 0.000750000006519258'f32):
      self.getRegion().getLevel2().broadcastEntityEvent(self, EntityEvent(0x18), 0)
  Monster_aiStep(self)

proc handleEntityEvent(self: Witch, event: EntityEvent, data: int32) {.impl: "witch_handleEntityEvent".} =
  if int32(event) == 0x1e:
    self.playSynchronizedSound(LevelSoundEvent(0x26), self.getAttachPos(EntityLocation(2)), -1, false)
  elif int32(event) == 0x1d:
    self.playSynchronizedSound(LevelSoundEvent(0x1d), self.getAttachPos(EntityLocation(3)), -1, false)
  elif int32(event) == 0x18:
    discard self.random.genrand_int32()
    let scale = cast[float32](0x3e051eb8'u32)
    var i = 0'i32
    while true:
      let gx = self.random.nextGaussian()
      let gy = self.random.nextGaussian()
      let gz = self.random.nextGaussian()
      let p = self.getPos()
      let pos = Vec3(x: gx * scale + p.x, y: (gy * scale + 0.5'f32) + p.y, z: gz * scale + p.z)
      discard self.getRegion().getLevel2().addParticle(ParticleType(0x25), pos, Vec3.ZERO, 0)
      let count = int32(self.random.genrand_int32() mod 0x23'u32) + 9
      let more = i < count
      i = i + 1
      if not more:
        break
  else:
    Mob_handleEntityEvent(self, event, data)

proc getDamageAfterMagicAbsorb(self: Witch, source: EntityDamageSource, damage: int32): int32 {.impl: "witch_getDamageAfterMagicAbsorb".} =
  let base = Mob_getDamageAfterMagicAbsorb(self, source, damage)
  var amount = 0.0'f32
  if source.getEntity() != Entity(self):
    amount = float32(base)
  if int32(source.getCause()) == 0xe:
    amount = float32(damage) * 0.15000000596046448'f32
  result = ftoi(amount)
  if not (amount - float32(result) >= 0.0'f32):
    if not (amount - float32(result) >= float32(float64(self.random.genrand_int32()) * -2.3283064365386963e-10)):
      result = result -% 1

proc performRangedAttack(self: Witch, target: Entity, power: float32) {.impl: "witch_performRangedAttack".} =
  if self.getStatusFlag(EntityFlags(4)):
    return
  let handY = self.getAttachPos(EntityLocation(4)).y
  let dx = target.getPos().x - self.getPos().x
  let lowY = target.aabb.min.y
  let highY = target.aabb.max.y
  let dz = target.getPos().z - self.getPos().z
  let dx2 = dx * dx
  let dz2 = dz * dz
  let dist = sqrt(dz2 + dx2)
  var potionId = Potion.Harming[].getPotionId()
  if target.hasCategory(EntityCategory(2)):
    let mob = Mob(target)
    if dist >= 8.0'f32 and not mob.hasEffect(MobEffect.MOVEMENT_SLOWDOWN):
      potionId = Potion.Slowness[].getPotionId()
    elif mob.getHealth() >= 8 and not mob.hasEffect(MobEffect.POISON):
      potionId = Potion.Poison[].getPotionId()
    elif not (dist > 3.0'f32) and not mob.hasEffect(MobEffect.WEAKNESS) and
        not (self.random.nextFloat() >= 0.25'f32):
      potionId = Potion.Weakness[].getPotionId()
  let item = initItemInstance(Item.mPotion, 1, potionId)
  let spawner = self.getLevel().getSpawner()
  let region = self.getRegion()
  let thrown = spawner[].spawnProjectile(region, initEntityDefinitionIdentifier(EntityType(0x400056)), self,
    self.getPos(), Vec3.ZERO)
  if thrown != nil:
    PotionItem(item.item).applyEffect(ThrownPotion(thrown), item)
    let component = thrown.getProjectileComponent()
    if dist >= 1.0000000116860974e-07'f32 and component != nil:
      let raddeg = Math.RADDEG
      let heading = float32(arctan2(float64(dz), float64(dx))) * raddeg
      let gravity = thrown.getProjectileComponent().getGravity()
      let dy = (lowY - handY) + (highY - lowY) * 0.5'f32
      let length = sqrt((dy * dy + dx2) + dz2)
      var dir: Vec3
      if length >= 9.999999747378752e-05'f32:
        let inv = 1.0'f32 / length
        dir = Vec3(x: dx * inv, y: dy * inv, z: dz * inv)
      else:
        dir = Vec3.ZERO
      if zfNe(gravity, 0.0'f32):
        let yaw = heading + -90.0'f32
        let drop = gravity * dist
        let disc = ((dy * -1.125'f32) - dist * drop) * gravity + 0.31640625'f32
        if disc >= 0.0'f32:
          let root = sqrt(disc)
          let scale = float64(raddeg)
          let high = float32(arctan2(float64(root + 0.5625'f32), float64(drop)) * scale)
          let low = float32(scale * arctan2(float64(0.5625'f32 - root), float64(drop)))
          let pitch = if low < high: low else: high
          dir = Vec3.directionFromRotation(Vec2(x: -pitch, y: yaw))
        else:
          dir = Vec3.directionFromRotation(Vec2(x: -45.0'f32, y: yaw))
      let shooter = thrown.getProjectileComponent()
      let base = thrown.getProjectileComponent().getUncertaintyBase()
      let difficulty = int32(self.level.getDifficulty())
      let multiplier = thrown.getProjectileComponent().getUncertaintyMultiplier()
      shooter.shoot(dir, 0.75'f32, base - float32(difficulty) * multiplier, Vec3.ZERO, nil)
      self.getRegion().getLevel2().broadcastEntityEvent(self, EntityEvent(0x1e), 0)

proc getEyeHeight(self: Witch): float32 {.impl: "witch_getEyeHeight".} =
  1.62'f32

proc canAttack(self: Witch, target: Entity, a1: bool): bool {.impl: "witch_canAttack".} =
  true

proc destruct(self: Witch) {.impl: "witch_destruct".} =
  Mob_destruct(self)
