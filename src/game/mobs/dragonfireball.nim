import api

proc construct(self: DragonFireball, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "dragonfireball_construct".} =
  construct(Fireball(self), definitions, identifier)
  self.unkf4 = 0x2b

proc getEntityTypeId(self: DragonFireball): int32 {.impl: "dragonfireball_getEntityTypeId".} =
  0x40004f

proc isPickable(self: DragonFireball): bool {.impl: "dragonfireball_isPickable".} =
  false

proc getTrailParticle(self: DragonFireball): int32 {.impl: "dragonfireball_getTrailParticle".} =
  0x29

proc shouldBurn(self: DragonFireball): bool {.impl: "dragonfireball_shouldBurn".} =
  false

proc hurtImpl(self: DragonFireball, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "dragonfireball_hurtImpl".} =
  false

proc destruct(self: DragonFireball) {.impl: "dragonfireball_destruct".} =
  Entity_destruct(self)
