import gamemath
import api
import entitydatautil

proc nextFloatInline(r: var Random): float32 {.inline.} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc nextGaussianInline(r: var Random): float32 =
  if r.haveNextNextGaussian:
    r.haveNextNextGaussian = false
    return r.nextNextGaussian
  var v1, v2, s: float32
  while true:
    let a = r.nextFloatInline()
    v1 = a + -1.0'f32 + a
    let b = r.nextFloatInline()
    v2 = b + -1.0'f32 + b
    s = v2 * v2 + v1 * v1
    if not (s >= 1.0'f32) and zfNe(s, 0.0'f32):
      break
  let mul = sqrt((ln(s) * -2.0'f32) / s)
  r.nextNextGaussian = v2 * mul
  r.haveNextNextGaussian = true
  v1 * mul

proc stopUponGroundCollision(self: Throwable): int32 {.impl: "throwable_stopUponGroundCollision".} =
  0

proc onHit(self: Throwable, hit: HitResult) {.impl: "throwable_onHit".} =
  discard

proc initFields(self: Throwable) =
  self.unkce4 = false
  self.ownerId = EntityUniqueID(id: 0)
  self.unkcf4 = 0
  self.unkcf0 = 0
  self.unkcf8 = [-1'i32, -1'i32, -1'i32]
  self.unkd04 = 0
  construct(self.interpolator)

proc construct(self: Throwable, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "throwable_construct".} =
  construct(Entity(self), definitions, identifier)
  self.initFields()
  self.heightOffset = 0
  self.setSize(0.25'f32, 0.25'f32)
  self.unkcc = 0
  self.enableAutoSendPosRot(true)

proc initializeComponents(self: Throwable, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "throwable_initializeComponents".} =
  Entity_initializeComponents(self, a0, a1)
  var other: Entity = nil
  if a1.hasParameter("other"):
    other = a1.getEntityParameter("other")
  if other != nil:
    self.ownerId = other.getUniqueID()
    if self.getProjectileComponent() != nil:
      self.getProjectileComponent().setOwnerId(self.ownerId)
    self.moveTo(other.getAttachPos(EntityLocation(4)), other.getRotation())

proc construct(self: Throwable, region: BlockSource, name: string) {.impl: "throwable_constructV2".} =
  construct(Entity(self), region, name)
  self.initFields()
  self.setSize(0.25'f32, 0.25'f32)
  self.unkcc = 0

proc construct(self: Throwable, shooter: Mob, name: string) {.impl: "throwable_constructV3".} =
  construct(Entity(self), shooter.getRegion(), name)
  self.initFields()
  self.setSize(0.25'f32, 0.25'f32)
  self.unkcc = 0
  self.ownerId = shooter.getUniqueID()
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().setOwnerId(shooter.getUniqueID())
  self.setOwner(self.ownerId)
  self.moveTo(shooter.getAttachPos(EntityLocation(4)), shooter.getRotation())

proc construct(self: Throwable, region: BlockSource, name: string, pos: Vec3) {.impl: "throwable_constructV4".} =
  construct(Entity(self), region, name)
  self.initFields()
  self.setSize(0.25'f32, 0.25'f32)
  self.unkcc = 0
  self.setPos(pos)
  self.heightOffset = 0

proc getThrowPower(self: Throwable): float32 {.impl: "throwable_getThrowPower".} =
  1.5

proc getThrowUpAngleOffset(self: Throwable): float32 {.impl: "throwable_getThrowUpAngleOffset".} =
  0

proc getGravity(self: Throwable): float32 {.impl: "throwable_getGravity".} =
  0.03

proc getParticleType(self: Throwable): int32 {.impl: "throwable_getParticleType".} =
  12

proc shoot(self: Throwable, shooter: Mob) {.impl: "throwable_shoot".} =
  if self.getProjectileComponent() == nil:
    let yawIndex = (self.rot.y * Math.DEGRAD) * Math.mSinScale
    let cosYaw = Math.mSin[int(ftoi(yawIndex + 16384.0'f32)) and 0xffff]
    let sinYaw = Math.mSin[int(ftoi(yawIndex)) and 0xffff]
    let pitch = self.rot.x
    let dirX = -(sinYaw * Math.mSin[int(ftoi(pitch * Math.mSinScale * Math.DEGRAD + 16384.0'f32)) and 0xffff])
    let offset = self.getThrowUpAngleOffset()
    let scale = Math.DEGRAD * Math.mSinScale
    let dirY = -Math.mSin[int(ftoi((pitch + offset) * scale)) and 0xffff]
    let dirZ = cosYaw * Math.mSin[int(ftoi(scale * self.rot.x + 16384.0'f32)) and 0xffff]
    self.shoot(Vec3(x: dirX, y: dirY, z: dirZ), self.getThrowPower(), 0.0'f32, shooter.velocity)
  else:
    self.getProjectileComponent().shoot(shooter)

proc shoot(self: Throwable, direction: Vec3, power: float32, uncertainty: float32, baseMotion: Vec3) {.impl: "throwable_shootV2".} =
  if self.getProjectileComponent() == nil:
    let len = sqrt(direction.z * direction.z + direction.x * direction.x + direction.y * direction.y)
    if 0.0010000000474974513'f32 <= len:
      let inv = 1.0'f32 / len
      self.velocity = Vec3(x: direction.x * inv, y: direction.y * inv, z: direction.z * inv)
    else:
      self.velocity = Vec3.ZERO
    let spread = uncertainty * 0.007499999832361937'f32
    self.velocity.x = self.getLevel().getRandom().nextGaussianInline() * spread + self.velocity.x
    self.velocity.y = self.getLevel().getRandom().nextGaussianInline() * spread + self.velocity.y
    self.velocity.z = spread * self.getLevel().getRandom().nextGaussianInline() + self.velocity.z
    let vx = self.velocity.x * power + baseMotion.x
    let vy = power * self.velocity.y + baseMotion.y
    let vz = self.velocity.z * power + baseMotion.z
    self.velocity = Vec3(x: vx, y: vy, z: vz)
    self.pos.x = self.pos.x + baseMotion.x
    self.pos.y = self.pos.y + baseMotion.y
    self.pos.z = self.pos.z + baseMotion.z
    let flat = sqrt(vz * vz + vx * vx)
    let inv = 1.0'f32 / Math.PI
    let yaw = float32(arctan2(float64(vx), float64(vz))) * 180.0'f32 * inv
    self.rot.y = yaw
    self.rotPrev.y = yaw
    let pitch = 180.0'f32 * float32(arctan2(float64(vy), float64(flat))) * inv
    self.rot.x = pitch
    self.rotPrev.x = pitch
    self.unkcf4 = 0
  else:
    self.getProjectileComponent().shoot(direction, power, uncertainty, baseMotion, nil)

proc lerpMotion(self: Throwable, a0: Vec3) {.impl: "throwable_lerpMotion".} =
  if self.getProjectileComponent() == nil:
    self.velocity = a0
    if zfEq(self.rotPrev.x, 0.0'f32) and zfEq(self.rotPrev.y, 0.0'f32):
      let flat = sqrt(a0.z * a0.z + a0.x * a0.x)
      let inv = 1.0'f32 / Math.PI
      let yaw = float32(arctan2(float64(a0.x), float64(a0.z))) * 180.0'f32 * inv
      self.rot.y = yaw
      self.rotPrev.y = yaw
      let pitch = 180.0'f32 * float32(arctan2(float64(a0.y), float64(flat))) * inv
      self.rot.x = pitch
      self.rotPrev.x = pitch
  else:
    self.getProjectileComponent().lerpMotion(a0)

proc lerpTo(self: Throwable, a0: Vec3, a1: Vec2, a2: int32) {.impl: "throwable_lerpTo".} =
  self.interpolator.lerpTo(a0, a1, a2)

proc normalTick(self: Throwable) {.impl: "throwable_normalTick".} =
  Entity_normalTick(self)
  if self.getProjectileComponent() == nil:
    self.interpolator.tick(self)

proc getShadowHeightOffs(self: Throwable): float32 {.impl: "throwable_getShadowHeightOffs".} =
  0

proc addAdditionalSaveData(self: Throwable, a0: CompoundTag) {.impl: "throwable_addAdditionalSaveData".} =
  a0.putShort("xTile", lo16(self.unkcf8[0]))
  a0.putShort("yTile", lo16(self.unkcf8[1]))
  a0.putShort("zTile", lo16(self.unkcf8[2]))
  a0.putByte("inTile", uint8(self.unkd04 and 0xff))
  a0.putByte("shake", uint8(self.unkcf0 and 0xff))
  a0.putByte("inGround", uint8(self.unkce4))
  a0.putInt64("OwnerID", self.ownerId.id)

proc readAdditionalSaveData(self: Throwable, a0: CompoundTag) {.impl: "throwable_readAdditionalSaveData".} =
  self.unkcf8[0] = int32(a0.getShort("xTile"))
  self.unkcf8[1] = int32(a0.getShort("yTile"))
  self.unkcf8[2] = int32(a0.getShort("zTile"))
  self.unkd04 = int32(a0.getByte("inTile"))
  self.unkcf0 = int32(a0.getByte("shake"))
  self.unkce4 = a0.getByte("inGround") == 1
  self.ownerId = EntityUniqueID(id: a0.getInt64("OwnerID"))

proc getSourceUniqueID(self: Throwable): EntityUniqueID {.impl: "throwable_getSourceUniqueID".} =
  self.ownerId

proc destruct(self: Throwable) {.impl: "throwable_destruct".} =
  Entity_destruct(self)
