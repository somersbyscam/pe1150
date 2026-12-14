import api

proc construct(self: Spider, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "spider_construct".} =
  construct(Monster(self), definitions, identifier)
  self.unkf4 = 0x16
  self.categories = self.categories or 0x2000

proc aiStep(self: Spider) {.impl: "spider_aiStep".} =
  Monster_aiStep(self)

proc normalTick(self: Spider) {.impl: "spider_normalTick".} =
  Monster_normalTick(self)

proc makeStuckInWeb(self: Spider) {.impl: "spider_makeStuckInWeb".} =
  discard

proc getModelScale(self: Spider): float32 {.impl: "spider_getModelScale".} =
  1

proc getShadowRadius(self: Spider): float32 {.impl: "spider_getShadowRadius".} =
  Entity_getShadowRadius(self) * 0.699999988079071'f32

proc getEntityTypeId(self: Spider): int32 {.impl: "spider_getEntityTypeId".} =
  0x40b23

proc useNewAi(self: Spider): bool {.impl: "spider_useNewAi".} =
  true

proc findAttackTarget(self: Spider): Entity {.impl: "spider_findAttackTarget".} =
  if not (self.getBrightness(1.0'f32) >= 0.5'f32):
    return self.getDimension().getNearestPlayer(self, 16.0'f32)
  nil

proc playStepSound(self: Spider, pos: BlockPos, blockId: int32) {.impl: "spider_playStepSound".} =
  self.playSound(LevelSoundEvent(2), self.getAttachPos(EntityLocation(0)), -1)

proc canBeAffected(self: Spider, effect: MobEffectInstance): bool {.impl: "spider_canBeAffected".} =
  if effect.getId() == MobEffect.POISON.getId():
    return false
  Mob_canBeAffected(self, effect)

proc destruct(self: Spider) {.impl: "spider_destruct".} =
  Mob_destruct(self)

proc getSpiderType(self: Spider): int32 {.impl: "spider_getSpiderType".} =
  0
