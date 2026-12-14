import api

proc construct(self: PolarBear, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "polarbear_construct".} =
  construct(Animal(self), definitions, identifier)
  self.standAnimO = 0
  self.standAnim = 0
  self.unkf4 = 0xd

proc normalTick(self: PolarBear) {.impl: "polarbear_normalTick".} =
  Mob_normalTick(self)
  self.standAnimO = self.standAnim
  let delta = if self.getStatusFlag(EntityFlags(0x25)): 1.0'f32 else: -1.0'f32
  let v = self.standAnim + delta
  var clamped = 0.0'f32
  clamped = maxss(0.0'f32, v)
  self.standAnim = if 6.0'f32 < v: 6.0'f32 else: clamped

proc getWaterSlowDown(self: PolarBear): float32 {.impl: "polarbear_getWaterSlowDown".} =
  0.98'f32

proc getStandingAnimationScale(self: PolarBear, a: float32): float32 {.impl: "polarbear_getStandingAnimationScale".} =
  ((self.standAnim - self.standAnimO) * a + self.standAnimO) * 0.16666667'f32

proc getEntityTypeId(self: PolarBear): int32 {.impl: "polarbear_getEntityTypeId".} =
  0x131c

proc destruct(self: PolarBear) {.impl: "polarbear_destruct".} =
  Mob_destruct(self)
