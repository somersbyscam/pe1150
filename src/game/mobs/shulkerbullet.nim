import api

proc construct(self: ShulkerBullet, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "shulkerbullet_construct".} =
  construct(Entity(self), definitions, identifier)
  self.unkf4 = 0x1c

proc reloadHardcoded(self: ShulkerBullet, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "shulkerbullet_reloadHardcoded".} =
  self.setSize(0.3125'f32, 0.3125'f32)
  self.unkd4 = true
  self.enableAutoSendPosRot(true)

proc normalTick(self: ShulkerBullet) {.impl: "shulkerbullet_normalTick".} =
  Entity_normalTick(self)
  discard self.getLevel().addParticle(ParticleType(0x28), self.getPos(), Vec3(), 0)

proc isOnFire(self: ShulkerBullet): bool {.impl: "shulkerbullet_isOnFire".} =
  false

proc isPickable(self: ShulkerBullet): bool {.impl: "shulkerbullet_isPickable".} =
  true

proc addAdditionalSaveData(self: ShulkerBullet, tag: CompoundTag) {.impl: "shulkerbullet_addAdditionalSaveData".} =
  discard

proc readAdditionalSaveData(self: ShulkerBullet, tag: CompoundTag) {.impl: "shulkerbullet_readAdditionalSaveData".} =
  discard

proc getEntityTypeId(self: ShulkerBullet): int32 {.impl: "shulkerbullet_getEntityTypeId".} =
  0x40004c

proc destruct(self: ShulkerBullet) {.impl: "shulkerbullet_destruct".} =
  Entity_destruct(self)
