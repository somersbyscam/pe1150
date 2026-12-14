import gamemath
import api
import "entitydatautil"
from "entityutil" import paramGetEntity
import "entitytypes"

proc initFields(self: Arrow, playerOwned: bool) =
  self.unkce4 = [-1'i32, -1'i32, -1'i32]
  self.unkcf0 = false
  self.unkcf4 = 0
  self.playerOwned = playerOwned
  self.enchantInfinity = 0
  self.enchantFlame = 0
  self.mobEffects = @[]
  construct(self.interpolator)

proc nextGaussian(r: var Random): float32 =
  if r.haveNextNextGaussian:
    r.haveNextNextGaussian = false
    return r.nextNextGaussian
  var a, b, s: float32
  while true:
    let fa = unitFloat(r.genrand_int32())
    a = (fa + -1.0'f32) + fa
    let fb = unitFloat(r.genrand_int32())
    b = (fb + -1.0'f32) + fb
    s = b * b + a * a
    if not (1.0'f32 <= s) and zfNe(s, 0.0'f32):
      break
  let m = sqrt((ln(s) * -2.0'f32) / s)
  r.nextNextGaussian = b * m
  r.haveNextNextGaussian = true
  a * m

proc construct(self: Arrow, shooter: Mob, power: float32, item: ptr ItemInstance) {.impl: "arrow_construct".} =
  construct(Entity(self), shooter.getRegion(), GlobalScope.entityTypeToString(EntityType(0x400050), EntityTypeNamespaceRules(1)))
  self.initFields(shooter.hasCategory(EntityCategory(1)))
  self.defineEntityData()
  self.unkf4 = 0x1b
  let x = shooter.pos.x
  let y = shooter.pos.y
  let head = shooter.getHeadHeight()
  let start = Vec3(x: x, y: (y + -0.1'f32) + head, z: shooter.pos.z)
  self.moveTo(start, shooter.getRotation())
  let degRad = Math.DEGRAD
  let scale = Math.mSinScale
  let yaw = self.rot.y * degRad * scale
  let cosYaw = Math.mSin[truncToInt(yaw + 16384.0'f32) and 0xffff]
  let sinYaw = Math.mSin[truncToInt(yaw) and 0xffff]
  self.pos.x = self.pos.x - cosYaw * 0.1599999964237213'f32
  self.pos.y = self.pos.y + -0.1'f32
  self.pos.z = self.pos.z - 0.1599999964237213'f32 * sinYaw
  self.setPos(self.pos)
  self.heightOffset = 0
  let pitch = degRad * self.rot.x * scale
  let cosPitch = Math.mSin[truncToInt(pitch + 16384.0'f32) and 0xffff]
  let sinPitch = Math.mSin[truncToInt(pitch) and 0xffff]
  let dir = Vec3(x: -(sinYaw * cosPitch), y: -sinPitch, z: cosYaw * cosPitch)
  self.shoot(dir, power * 1.5'f32, 1.0'f32, shooter.velocity)
  self.enableAutoSendPosRot(true)

proc defineEntityData(self: Arrow) {.impl: "arrow_defineEntityData".} =
  self.entityData.defineInt64(0x11, 0)
  self.entityData.defineByte(0x12, 0)

proc shoot(self: Arrow, direction: Vec3, power: float32, uncertainty: float32, baseMotion: Vec3) {.impl: "arrow_shoot".} =
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().shoot(direction, power, uncertainty, baseMotion, nil)
    return
  let inv = 1.0'f32 / sqrt(direction.z * direction.z + direction.x * direction.x + direction.y * direction.y)
  self.velocity.x = direction.x * inv
  self.velocity.y = direction.y * inv
  self.velocity.z = inv * direction.z
  let rnd = addr self.getLevel().getRandom()
  let spread = uncertainty * 0.007499999832361937'f32
  var sign = if (rnd[].genrand_int32() and 0x8000000'u32) != 0: -1.0'f32 else: 1.0'f32
  var gauss = nextGaussian(rnd[])
  self.velocity.x = sign * spread * gauss + self.velocity.x
  sign = if (rnd[].genrand_int32() and 0x8000000'u32) != 0: -1.0'f32 else: 1.0'f32
  gauss = nextGaussian(rnd[])
  self.velocity.y = sign * spread * gauss + self.velocity.y
  sign = if (rnd[].genrand_int32() and 0x8000000'u32) != 0: -1.0'f32 else: 1.0'f32
  gauss = nextGaussian(rnd[])
  let vz = spread * sign * gauss + self.velocity.z
  self.velocity.z = vz
  let mx = self.velocity.x * power + baseMotion.x
  let my = power * self.velocity.y + baseMotion.y
  let mz = vz * power + baseMotion.z
  self.velocity = Vec3(x: mx, y: my, z: mz)
  self.pos.x = self.pos.x + baseMotion.x
  self.pos.y = self.pos.y + baseMotion.y
  self.pos.z = self.pos.z + baseMotion.z
  let flat = sqrt(mz * mz + mx * mx)
  let radDeg = Math.RADDEG
  let yaw = arctan2(mx, mz) * radDeg
  self.rot.y = yaw
  self.rotPrev.y = yaw
  let pitch = radDeg * arctan2(my, flat)
  self.rot.x = pitch
  self.rotPrev.x = pitch
  self.unkcf4 = 0

proc construct(self: Arrow, shooter: Mob, target: Mob, power: float32, uncertainty: float32, item: ptr ItemInstance) {.impl: "arrow_constructV2".} =
  construct(Entity(self), shooter.getRegion(), GlobalScope.entityTypeToString(EntityType(0x400050), EntityTypeNamespaceRules(1)))

  self.initFields(shooter.hasCategory(EntityCategory(1)))
  let y = (shooter.pos.y + -0.1'f32) + shooter.getEyeHeight()
  self.pos.y = y
  let sx = shooter.pos.x
  let sz = shooter.pos.z
  let dx = target.pos.x - sx
  let dz = target.pos.z - sz
  let dist = sqrt(dz * dz + dx * dx)
  if dist >= 1.0000000116860974e-07'f32:
    let dy = (target.aabb.min.y - y) + (target.aabb.max.y - target.aabb.min.y) * 0.3333333432674408'f32
    let radDeg = Math.RADDEG
    let yaw = float32(arctan2(float64(dz), float64(dx))) * radDeg + -90.0'f32
    let pitch = float32(arctan2(float64(dy), float64(dist)))
    let inv = 1.0'f32 / dist
    let start = Vec3(x: dx * inv + sx, y: y, z: inv * dz + sz)
    self.moveTo(start, Vec2(x: yaw, y: -(radDeg * pitch)))
    let dir = Vec3(x: dx, y: dist * 0.20000000298023224'f32 + dy, z: dz)
    self.shoot(dir, power, uncertainty, Vec3.ZERO)
    self.enableAutoSendPosRot(true)

proc construct(self: Arrow, shooter: Mob, name: string, item: ptr ItemInstance) {.impl: "arrow_constructV3".} =
  construct(Entity(self), shooter.getRegion(), name)
  self.initFields(shooter.hasCategory(EntityCategory(1)))
  self.defineEntityData()
  self.enableAutoSendPosRot(true)

proc construct(self: Arrow, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "arrow_constructV4".} =
  construct(Entity(self), definitions, identifier)
  self.initFields(false)
  self.unkf4 = 0x1b
  self.defineEntityData()
  self.enableAutoSendPosRot(true)

proc reloadHardcoded(self: Arrow, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "arrow_reloadHardcoded".} =
  if int32(a0) != 2 or self.initialized:
    return
  var other: Entity = nil
  if a1.hasParameter("other"):
    other = a1.paramGetEntity("other")
  var owned = true
  if other != nil:
    if other.hasCategory(EntityCategory(2)):
      self.entityData.setInt64(5, other.getUniqueID().id)
    owned = other.hasCategory(EntityCategory(1))
  self.playerOwned = owned
  self.setBaseDamage(self.getBaseDamage())
  self.setEnchantPower(self.getEnchantPower())
  self.setEnchantPunch(self.getEnchantPunch())
  if 0 < self.enchantFlame:
    self.setOnFire(100)
  if self.enchantFlame != 0:
    self.setOnFire(100)
  if self.getStatusFlag(EntityFlags(0)):
    self.setOnFire(100)

proc setBaseDamage(self: Arrow, damage: float32) {.impl: "arrow_setBaseDamage".} =
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().unkb4 = damage

proc getBaseDamage(self: Arrow): float32 {.impl: "arrow_getBaseDamage".} =
  if self.getProjectileComponent() != nil:
    return self.getProjectileComponent().unkb4
  0

proc setEnchantPower(self: Arrow, level: int32) {.impl: "arrow_setEnchantPower".} =
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().unk64 = level

proc getEnchantPower(self: Arrow): int32 {.impl: "arrow_getEnchantPower".} =
  if self.getProjectileComponent() != nil:
    return self.getProjectileComponent().unk64
  0

proc setEnchantPunch(self: Arrow, level: int32) {.impl: "arrow_setEnchantPunch".} =
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().setKnockbackForce(float32(level))

proc getEnchantPunch(self: Arrow): int32 {.impl: "arrow_getEnchantPunch".} =
  if self.getProjectileComponent() != nil:
    return ftoi(self.getProjectileComponent().getKnockbackForce())
  0

proc setEnchantFlame(self: Arrow, level: int32) {.impl: "arrow_setEnchantFlame".} =
  self.enchantFlame = level
  if 0 < level:
    self.setOnFire(100)

proc getEnchantFlame(self: Arrow): int32 {.impl: "arrow_getEnchantFlame".} =
  self.enchantFlame

proc lerpMotion(self: Arrow, a0: Vec3) {.impl: "arrow_lerpMotion".} =
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().lerpMotion(a0)
    return
  self.velocity = a0

  if not (self.rotPrev.x < 0.0'f32 or self.rotPrev.x > 0.0'f32) and
      not (self.rotPrev.y < 0.0'f32 or self.rotPrev.y > 0.0'f32):
    let x = a0.x
    let z = a0.z
    let flat = sqrt(z * z + x * x)
    let invPi = 1.0'f32 / Math.PI
    let yaw = float32(arctan2(float64(x), float64(z))) * 180.0'f32 * invPi
    self.rot.y = yaw
    self.rotPrev.y = yaw
    let pitch = 180.0'f32 * float32(arctan2(float64(a0.y), float64(flat))) * invPi
    self.rot.x = pitch
    self.rotPrev.x = pitch

proc lerpTo(self: Arrow, a0: Vec3, a1: Vec2, a2: int32) {.impl: "arrow_lerpTo".} =
  self.interpolator.lerpTo(a0, a1, a2)

proc trailDir(self: Arrow): Vec3 =
  Vec3(x: -self.velocity.x, y: 0.20000000298023224'f32 - self.velocity.y, z: -self.velocity.z)

proc trailPos(self: Arrow, t: float32): Vec3 =
  Vec3(x: self.velocity.x * t + self.pos.x, y: self.velocity.y * t + self.pos.y, z: t * self.velocity.z + self.pos.z)

proc normalTick(self: Arrow) {.impl: "arrow_normalTick".} =
  Entity_normalTick(self)
  if self.getProjectileComponent() == nil:
    self.interpolator.tick(self)
  if self.getStatusFlag(EntityFlags(0xd)):
    discard self.getLevel().addParticle(ParticleType(2), self.pos, self.trailDir(), 0)
    discard self.getLevel().addParticle(ParticleType(2), self.trailPos(0.25'f32), self.trailDir(), 0)
    discard self.getLevel().addParticle(ParticleType(2), self.trailPos(0.5'f32), self.trailDir(), 0)
    discard self.getLevel().addParticle(ParticleType(2), self.trailPos(0.75'f32), self.trailDir(), 0)
  if not self.onGround:
    if self.mobEffects.len == 0 and self.entityData.getInt8(0x12) < 1:
      return
    let first = self.getLevel().addParticle(ParticleType(0x1a), self.pos, self.trailDir(), 0)
    self.applyParticleColor(first)
    let second = self.getLevel().addParticle(ParticleType(0x1a), self.trailPos(0.25'f32), self.trailDir(), 0)
    self.applyParticleColor(second)
  else:
    let rnd = addr self.getLevel().getRandom()
    if self.mobEffects.len == 0 and self.entityData.getInt8(0x12) < 1:
      return
    if self.unkcf4 mod 6 != 0:
      return
    let at = Vec3(x: self.velocity.x + self.pos.x, y: self.velocity.y + self.pos.y, z: self.velocity.z + self.pos.z)
    let fx = unitFloat(rnd[].genrand_int32())
    let ax = fx + -1.0'f32
    let fy = unitFloat(rnd[].genrand_int32())
    let fz = unitFloat(rnd[].genrand_int32())
    let dir = Vec3(x: ax + fx, y: (fy + -1.0'f32) + fy, z: (-1.0'f32 + fz) + fz)
    let particle = self.getLevel().addParticle(ParticleType(0x1a), at, dir, 0)
    self.applyParticleColor(particle)

proc getAuxValue(self: Arrow): int32 {.impl: "arrow_getAuxValue".} =
  int32(self.entityData.getInt8(0x12))

proc addAdditionalSaveData(self: Arrow, a0: CompoundTag) {.impl: "arrow_addAdditionalSaveData".} =
  a0.putShort("xTile", lo16(self.unkce4[0]))
  a0.putShort("yTile", lo16(self.unkce4[1]))
  a0.putShort("zTile", lo16(self.unkce4[2]))
  a0.putByte("inGround", uint8(self.unkcf0))
  a0.putBoolean("player", self.playerOwned)
  var power = 0'i32
  if self.getProjectileComponent() != nil:
    power = self.getProjectileComponent().unk64
  a0.putByte("enchantPower", cast[uint8](lo8(power)))
  var punch = 0'i32
  if self.getProjectileComponent() != nil:
    punch = truncToInt(self.getProjectileComponent().getKnockbackForce())
  a0.putByte("enchantPunch", cast[uint8](lo8(punch)))
  a0.putByte("enchantFlame", cast[uint8](lo8(self.enchantFlame)))
  a0.putByte("enchantInfinity", cast[uint8](lo8(self.enchantInfinity)))

  a0.putInt64("OwnerID", self.entityData.getInt64(5))
  let list = newListTag()
  for effect in self.mobEffects:
    list.add(effect.save())
  a0.put("mobEffects", list)
  a0.putByte("auxValue", cast[uint8](self.entityData.getInt8(0x12)))

proc getEnchantInfinity(self: Arrow): int32 {.impl: "arrow_getEnchantInfinity".} =
  self.enchantInfinity

proc readAdditionalSaveData(self: Arrow, a0: CompoundTag) {.impl: "arrow_readAdditionalSaveData".} =
  self.unkce4[0] = int32(a0.getShort("xTile"))
  self.unkce4[1] = int32(a0.getShort("yTile"))
  self.unkce4[2] = int32(a0.getShort("zTile"))
  self.unkcf0 = a0.getByte("inGround") == 1
  self.playerOwned = a0.getBoolean("player")
  let power = a0.getByte("enchantPower")
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().unk64 = int32(power)
  let punch = a0.getByte("enchantPunch")
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().setKnockbackForce(float32(punch))
  let flame = a0.getByte("enchantFlame")
  self.enchantFlame = int32(flame)
  if flame != 0:
    self.setOnFire(100)
  self.enchantInfinity = int32(a0.getByte("enchantInfinity"))
  self.entityData.setInt64(0x11, a0.getInt64("OwnerID"))
  if a0.contains("mobEffects", TagType(9)):
    let list = a0.getList("mobEffects")
    var i = 0'i32
    while i < list.size():
      self.mobEffects.add(MobEffectInstance.load(CompoundTag(list.get(i))))
      inc i
  self.setAuxValue(int32(a0.getByte("auxValue")))

proc setEnchantInfinity(self: Arrow, level: int32) {.impl: "arrow_setEnchantInfinity".} =
  self.enchantInfinity = level

proc addMobEffect(self: Arrow, effect: MobEffectInstance) {.impl: "arrow_addMobEffect".} =
  self.mobEffects.add effect

proc applyParticleColor(self: Arrow, particle: Particle) {.impl: "arrow_applyParticleColor".} =
  if particle == nil:
    return
  let aux = self.entityData.getInt8(0x12)
  if aux == 0:
    return
  var effects: seq[MobEffectInstance]
  if self.mobEffects.len == 0:
    let potion = Potion.getPotion(int32(aux) - 1)
    var effect = potion[].getMobEffect()[]
    let shortened = effect.getDuration() div 8
    effect.setDuration(if 0 < shortened: shortened else: 1)
    effects.add(effect)
  else:
    effects = self.mobEffects
  particle.color = MobEffectInstance.getColorValue(effects)

proc playerTouch(self: Arrow, a0: Player) {.impl: "arrow_playerTouch".} =
  if not self.getLevel().isClientSide():
    if (self.unkcf0 or (self.projectileComponent != nil and self.projectileComponent.inGround)) and self.playerOwned:
      if self.projectileComponent != nil and 0 < self.projectileComponent.getShakeTime():
        return
      let pickup = self.getPickupItem()
      if self.enchantInfinity == 0:
        if a0.getSupplies().canAdd(pickup):
          a0.take(self, 1)
          self.remove()
      else:
        let u1 = self.getLevel().getRandom().genrand_int32()
        let u2 = self.getLevel().getRandom().genrand_int32()
        self.getLevel().broadcastDimensionEvent(self.getRegion(), LevelEvent(0x406), self.getPos(), ftoi((negUnitFloat(u2) + unitFloat(u1)) * 1400.0'f32 + 2000.0'f32), nil)
        self.remove()

proc getShakeTime(self: Arrow): int32 {.impl: "arrow_getShakeTime".} =
  if self.projectileComponent == nil:
    return 0
  self.projectileComponent.getShakeTime()

proc getPickupItem(self: Arrow): ItemInstance {.impl: "arrow_getPickupItem".} =
  initItemInstance(Item.mArrow, 1, int32(self.entityData.getInt8(0x12)))

proc getShadowHeightOffs(self: Arrow): float32 {.impl: "arrow_getShadowHeightOffs".} =
  0

proc getEntityTypeId(self: Arrow): int32 {.impl: "arrow_getEntityTypeId".} =
  0x400050

proc getSourceUniqueID(self: Arrow): EntityUniqueID {.impl: "arrow_getSourceUniqueID".} =
  EntityUniqueID(id: self.entityData.getInt64(5))

proc setCritical(self: Arrow, critical: bool) {.impl: "arrow_setCritical".} =
  self.setStatusFlag(EntityFlags(0xd), critical)

proc isCritical(self: Arrow): bool {.impl: "arrow_isCritical".} =
  if self.getProjectileComponent() == nil:
    return false
  self.getProjectileComponent().isCritical()

proc readItemEnchants(self: Arrow, item: ItemInstance) {.impl: "arrow_readItemEnchants".} =
  let power = EnchantUtils.getEnchantLevel(0x13, item)
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().unk64 = power
  let punch = EnchantUtils.getEnchantLevel(0x14, item)
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().setKnockbackForce(float32(punch))
  let flame = EnchantUtils.getEnchantLevel(0x15, item)
  self.enchantFlame = flame
  if 0 < flame:
    self.setOnFire(100)
  self.enchantInfinity = EnchantUtils.getEnchantLevel(0x16, item)

proc getShadowRadius(self: Arrow): float32 {.impl: "arrow_getShadowRadius".} =
  if not self.unkcf0: 0.1 else: 0

proc getEffects(self: Arrow): seq[MobEffectInstance] {.impl: "arrow_getEffects".} =
  self.mobEffects

proc getEffectCount(self: Arrow): int32 {.impl: "arrow_getEffectCount".} =
  int32(self.mobEffects.len)

proc setAuxValue(self: Arrow, a0: int32) {.impl: "arrow_setAuxValue".} =
  self.entityData.setByte(0x12, lo8(a0))

proc destruct(self: Arrow) {.impl: "arrow_destruct".} =
  Entity_destruct(self)
