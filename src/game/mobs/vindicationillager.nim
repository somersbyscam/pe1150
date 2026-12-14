import api

proc construct(self: VindicationIllager, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "vindicationillager_construct".} =
  construct(HumanoidMonster(self), definitions, identifier)
  self.unkf4 = 0x4d

proc getEntityTypeId(self: VindicationIllager): int32 {.impl: "vindicationillager_getEntityTypeId".} =
  0xb39

proc canExistInPeaceful(self: VindicationIllager): bool {.impl: "vindicationillager_canExistInPeaceful".} =
  true

proc destruct(self: VindicationIllager) {.impl: "vindicationillager_destruct".} =
  Mob_destruct(self)

proc useNewAi(self: VindicationIllager): bool {.impl: "vindicationillager_useNewAi".} =
  true
