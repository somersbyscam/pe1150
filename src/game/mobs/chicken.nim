import api

proc construct(self: Chicken, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "chicken_construct".} =
  construct(Animal(self), definitions, identifier)
  self.unkf4 = 5
  self.oFlap = 0
  self.flap = 0
  self.oFlapSpeed = 0
  self.flapSpeed = 0
  self.flapping = 1
  self.unke78 = 1.8'f32

proc getEntityTypeId(self: Chicken): int32 {.impl: "chicken_getEntityTypeId".} =
  0x130a

proc aiStep(self: Chicken) {.impl: "chicken_aiStep".} =
  Mob_aiStep(self)
  self.oFlap = self.flap
  self.oFlapSpeed = self.flapSpeed
  let v = self.flapSpeed + (if self.onGround: -0.30000001192092896'f32 else: 1.2000000476837158'f32)
  var f = 0.0'f32
  if not (v < 0.0'f32):
    f = v
  f = minss(f, 1.0'f32)
  self.flapSpeed = f
  f = self.flapping
  if not self.onGround and not (f >= 1.0'f32):
    self.flapping = 1.0'f32
    f = 1.0'f32
  self.flapping = f * 0.8999999761581421'f32
  let pos = initBlockPos(self.getPos())
  let region = self.getRegion()
  if not self.inWater:
    if not region.getMaterial(pos).isType(MaterialType(5)) and not self.onGround and self.velocity.y < 0.0'f32:
      self.velocity.y = self.velocity.y * 0.6000000238418579'f32
  self.flap = self.flapping + self.flapping + self.flap

proc getFlap(self: Chicken): float32 {.impl: "chicken_getFlap".} =
  self.flap

proc getOFlap(self: Chicken): float32 {.impl: "chicken_getOFlap".} =
  self.oFlap

proc getFlapSpeed(self: Chicken): float32 {.impl: "chicken_getFlapSpeed".} =
  self.flapSpeed

proc getOFlapSpeed(self: Chicken): float32 {.impl: "chicken_getOFlapSpeed".} =
  self.oFlapSpeed

proc playStepSound(self: Chicken, pos: BlockPos, blockId: int32) {.impl: "chicken_playStepSound".} =
  self.playSound(LevelSoundEvent(2), self.getAttachPos(EntityLocation(0)), -1)

proc useNewAi(self: Chicken): bool {.impl: "chicken_useNewAi".} =
  true

proc getExperienceReward(self: Chicken): int32 {.impl: "chicken_getExperienceReward".} =
  if self.unkd04 > 0 and not self.isBaby():
    return int32(self.getLevelConst().getRandom().genrand_int32() and 1) + 1
  0

proc destruct(self: Chicken) {.impl: "chicken_destruct".} =
  Mob_destruct(self)
