import api

proc construct(self: EvocationIllager, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "evocationillager_construct".} =
  construct(HumanoidMonster(self), definitions, identifier)
  self.unkf4 = 0x4a
  self.categories = self.categories or 0x100c
  Entity_setSize(self, 0.6000000238418579'f32, 1.9500000476837158'f32)
  self.persistent = true

proc reloadHardcoded(self: EvocationIllager, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "evocationillager_reloadHardcoded".} =
  discard

proc getExperienceReward(self: EvocationIllager): int32 {.impl: "evocationillager_getExperienceReward".} =
  10

proc getArmorValue(self: EvocationIllager): int32 {.impl: "evocationillager_getArmorValue".} =
  min(Mob_getArmorValue(self) + 2, 20)

proc die(self: EvocationIllager, source: EntityDamageSource) {.impl: "evocationillager_die".} =
  Mob_die(self, source)

proc aiStep(self: EvocationIllager) {.impl: "evocationillager_aiStep".} =
  Monster_aiStep(self)

proc getEntityTypeId(self: EvocationIllager): int32 {.impl: "evocationillager_getEntityTypeId".} =
  0xb68

proc canExistInPeaceful(self: EvocationIllager): bool {.impl: "evocationillager_canExistInPeaceful".} =
  true

proc isAlliedTo(self: EvocationIllager, other: Mob): bool {.impl: "evocationillager_isAlliedTo".} =
  if other == nil:
    return false
  if Mob(self) == other:
    return true
  if Mob_isAlliedTo(self, other):
    return true
  if other.hasType(EntityType(0xb69)):
    return self.isAlliedTo(other.getOwner())
  other.hasFamily("illager")

proc destruct(self: EvocationIllager) {.impl: "evocationillager_destruct".} =
  Mob_destruct(self)

proc useNewAi(self: EvocationIllager): bool {.impl: "evocationillager_useNewAi".} =
  true
