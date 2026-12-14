import api
import game/mobs/gamemobsutil

proc construct(self: ThrownPotion, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "thrownpotion_construct".} =
  construct(Throwable(self), definitions, identifier)
  self.defineData(0x25, 0'i16)
  self.unkf4 = 1

proc initializeComponents(self: ThrownPotion, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "thrownpotion_initializeComponents".} =
  Throwable_initializeComponents(self, initMethod, params)
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().setSplashRange(4.0'f32)

proc setAuxValue(self: ThrownPotion, aux: int32) {.impl: "thrownpotion_setAuxValue".} =
  self.setData(0x25, cast[int16](aux))

proc isLinger(self: ThrownPotion): bool {.impl: "thrownpotion_isLinger".} =
  self.getStatusFlag(EntityFlags(0x2d))

proc setLinger(self: ThrownPotion, linger: bool) {.impl: "thrownpotion_setLinger".} =
  self.setStatusFlag(EntityFlags(0x2d), linger)

proc getPotionId(self: ThrownPotion): int32 {.impl: "thrownpotion_getPotionId".} =
  int32(self.entityData.getShort(0x25))

proc getEntityTypeId(self: ThrownPotion): int32 {.impl: "thrownpotion_getEntityTypeId".} =
  if self.isLinger(): 0x400065 else: 0x400056

proc addAdditionalSaveData(self: ThrownPotion, tag: CompoundTag) {.impl: "thrownpotion_addAdditionalSaveData".} =
  Throwable_addAdditionalSaveData(self, tag)
  tag.putShort("PotionId", self.entityData.getShort(0x25))

proc readAdditionalSaveData(self: ThrownPotion, tag: CompoundTag) {.impl: "thrownpotion_readAdditionalSaveData".} =
  Throwable_readAdditionalSaveData(self, tag)
  self.setData(0x25, tag.getShort("PotionId"))

proc init(self: ThrownPotion, potionId: int16) {.impl: "thrownpotion_init".} =
  self.unkf4 = 0x22
  self.defineData(0x25, potionId)
  if self.getProjectileComponent() != nil:
    self.getProjectileComponent().setSplashRange(4.0'f32)

proc queryEntityRenderer(self: ThrownPotion): int32 {.impl: "thrownpotion_queryEntityRenderer".} =
  if self.isLinger(): 0x23 else: 0x22

proc destruct(self: ThrownPotion) {.impl: "thrownpotion_destruct".} =
  Entity_destruct(self)
