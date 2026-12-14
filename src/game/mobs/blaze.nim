import api
import game/mobs/gamemobsutil

proc construct(self: Blaze, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "blaze_construct".} =
  construct(Monster(self), definitions, identifier)
  self.allowedHeightOffset = 0.5'f32
  self.nextHeightOffsetChangeTick = 0
  self.unkf4 = 0x14

proc getEntityTypeId(self: Blaze): int32 {.impl: "blaze_getEntityTypeId".} =
  0xb2b

proc getBrightness(self: Blaze, alpha: float32): float32 {.impl: "blaze_getBrightness".} =
  1.0'f32

proc aiStep(self: Blaze) {.impl: "blaze_aiStep".} =
  if not self.getLevel().isClientSide():
    Monster_aiStep(self)

proc isOnFire(self: Blaze): bool {.impl: "blaze_isOnFire".} =
  self.isCharged()

proc useNewAi(self: Blaze): bool {.impl: "blaze_useNewAi".} =
  true

proc getExperienceReward(self: Blaze): int32 {.impl: "blaze_getExperienceReward".} =
  if self.unkd04 > 0: 10'i32 else: 0'i32

proc isDarkEnoughToSpawn(self: Blaze): bool {.impl: "blaze_isDarkEnoughToSpawn".} =
  true

proc travel(self: Blaze, strafe: float32, forward: float32) {.impl: "blaze_travel".} =
  if not self.getLevel().isClientSide():
    let ticks = self.nextHeightOffsetChangeTick
    self.nextHeightOffsetChangeTick = ticks - 1
    if ticks < 2:
      self.nextHeightOffsetChangeTick = 100
      self.allowedHeightOffset = self.random.nextGaussian() * 3.0'f32 + 0.5'f32
    let target = self.getTarget()
    if target == nil:
      if not self.onGround and self.velocity.y < 0.0'f32:
        self.velocity.y = self.velocity.y * 0.6000000238418579'f32
    else:
      let targetY = target.pos.y
      let targetHead = target.getHeadHeight()
      var y = self.pos.y
      let head = self.getHeadHeight()
      y = y + head + self.allowedHeightOffset
      if not (abs((targetY + targetHead) - y) > 0.05000000074505806'f32):
        self.velocity.y = 0
      elif not (targetY + targetHead > y):
        self.velocity.y = -0.10000000149011612'f32
      else:
        self.velocity.y = 0.10000000149011612'f32
  Mob_travel(self, strafe, forward)

proc normalTick(self: Blaze) {.impl: "blaze_normalTick".} =
  Monster_normalTick(self)
  if self.random.genrand_int32() mod 24 == 0:
    let at = Vec3(x: self.pos.x + 0.5'f32, y: self.pos.y + 0.5'f32, z: 0.5'f32 + self.pos.z)
    self.getLevel().playSound(LevelSoundEvent(0x2e), at, -1, EntityType(1), false, false)
  block:
    let x = self.pos.x
    let fx = self.random.nextFloat() + -0.5'f32
    let y = self.pos.y
    let w = self.width
    let fy = self.random.nextFloat()
    let z = self.pos.z
    let h = self.height
    let fz = self.random.nextFloat()
    let w2 = self.width
    let at = Vec3(x: fx * w + x, y: fy * h + y, z: (fz + -0.5'f32) * w2 + z)
    discard self.getLevel().addParticle(ParticleType(9), at, Vec3.ZERO, 0xfa)
  block:
    let x = self.pos.x
    let fx = self.random.nextFloat()
    let y = self.pos.y
    let w = self.width
    let fy = self.random.nextFloat()
    let z = self.pos.z
    let h = self.height
    let fz = self.random.nextFloat()
    let w2 = self.width
    let at = Vec3(x: (fx + -0.5'f32) * w + x, y: fy * h + y, z: (fz + -0.5'f32) * w2 + z)
    discard self.getLevel().addParticle(ParticleType(9), at, Vec3.ZERO, 0xfa)
  if self.isCharged():
    let at = self.getRandomPointInAABB(self.getLevel().getRandom())
    let level = self.getLevel()
    let drift = Vec3(x: self.velocity.x * 0.5'f32, y: 0.0'f32, z: 0.5'f32 * self.velocity.z)
    let particle = level.addParticle(ParticleType(0x10), at, drift, 0)
    if particle != nil:
      particle.setEmittingEntity(self)

proc destruct(self: Blaze) {.impl: "blaze_destruct".} =
  Mob_destruct(self)
