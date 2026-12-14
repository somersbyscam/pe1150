import api

template mSinAt(idx: int32): float32 =
  Math.mSin[idx and 0xffff]

template mthSin(x: float32): float32 =
  mSinAt(ftoi(x * Math.mSinScale))

proc construct(self: Sheep, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "sheep_construct".} =
  construct(Animal(self), definitions, identifier)
  self.unkf4 = 9
  self.eatAnimationTick = 0
  self.unke78 = 1.2'f32

proc aiStep(self: Sheep) {.impl: "sheep_aiStep".} =
  if self.eatAnimationTick > 0:
    self.eatAnimationTick = self.eatAnimationTick - 1
  Mob_aiStep(self)

proc handleEntityEvent(self: Sheep, event: EntityEvent, data: int32) {.impl: "sheep_handleEntityEvent".} =
  if int32(event) == 10:
    self.eatAnimationTick = 0x28
  else:
    Mob_handleEntityEvent(self, event, data)

proc getHeadEatPositionScale(self: Sheep, a: float32): float32 {.impl: "sheep_getHeadEatPositionScale".} =
  let tick = self.eatAnimationTick
  if tick > 0:
    if cast[uint32](tick - 4) < 0x21'u32:
      return 1.0'f32
    elif tick < 4:
      return (float32(tick) - a) * 0.25'f32
    else:
      return (float32(tick - 0x28) - a) * -0.25'f32
  0.0'f32

proc getHeadEatAngleScale(self: Sheep, a: float32): float32 {.impl: "sheep_getHeadEatAngleScale".} =
  let tick = self.eatAnimationTick
  var v: float32
  if cast[uint32](tick - 5) < 0x20'u32:
    v = mthSin((float32(tick - 4) - a) * 0.8968750238418579'f32) * 0.07000000029802322'f32 + 0.20000000298023224'f32
  else:
    if tick > 0:
      return Math.PI * 0.20000000298023224'f32
    v = self.rot.x * 0.0055555556900799274'f32
  v * Math.PI

proc getEntityTypeId(self: Sheep): int32 {.impl: "sheep_getEntityTypeId".} =
  0x130d

proc jumpFromGround(self: Sheep) {.impl: "sheep_jumpFromGround".} =
  if self.eatAnimationTick < 1:
    Mob_jumpFromGround(self)

proc useNewAi(self: Sheep): bool {.impl: "sheep_useNewAi".} =
  true

proc newServerAiStep(self: Sheep) {.impl: "sheep_newServerAiStep".} =
  Mob_newServerAiStep(self)

proc ate(self: Sheep) {.impl: "sheep_ate".} =
  discard

proc onBorn(self: Sheep, father: Mob, mother: Mob) {.impl: "sheep_onBorn".} =
  discard

proc getOffspringColor(self: Sheep, father: Animal, mother: Animal): PaletteColor {.impl: "sheep_getOffspringColor".} =
  let c1 = father.getColor()
  let c2 = mother.getColor()
  if (self.getLevel().getRandom().genrand_int32() and 0x8000000'u32) == 0:
    return c2
  c1

proc getLootTable(self: Sheep): LootTable {.impl: "sheep_getLootTable".} =
  self.getDefaultLootTable()

proc getDefaultLootTable(self: Sheep): LootTable {.impl: "sheep_getDefaultLootTable".} =
  Entity_getLootTable(self)

proc destruct(self: Sheep) {.impl: "sheep_destruct".} =
  Mob_destruct(self)
