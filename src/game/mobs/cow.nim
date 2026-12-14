import api

proc construct(self: Cow, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "cow_construct".} =
  construct(Animal(self), definitions, identifier)
  self.unkf4 = 6
  self.unkf98 = 0
  self.hurtColor = Color(r: 1.0'f32, g: 0.0'f32, b: 0.0'f32, a: 0.10000000149011612'f32)
  self.unke78 = 1.8'f32

proc getEntityTypeId(self: Cow): int32 {.impl: "cow_getEntityTypeId".} =
  0x130b

proc normalTick(self: Cow) {.impl: "cow_normalTick".} =
  self.unkf98 = self.unkf98 +% 1
  Mob_normalTick(self)

proc playStepSound(self: Cow, pos: BlockPos, blockId: int32) {.impl: "cow_playStepSound".} =
  self.playSound(LevelSoundEvent(2), self.getAttachPos(EntityLocation(0)), -1)

proc useNewAi(self: Cow): bool {.impl: "cow_useNewAi".} =
  true

proc destruct(self: Cow) {.impl: "cow_destruct".} =
  Mob_destruct(self)
