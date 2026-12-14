import api

proc construct(self: SmallFireball, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "smallfireball_construct".} =
  construct(Fireball(self), definitions, identifier)
  self.unkf4 = 0x2a
  Entity_setSize(self, 0.3125'f32, 0.3125'f32)

proc getEntityTypeId(self: SmallFireball): int32 {.impl: "smallfireball_getEntityTypeId".} =
  0x40005e

proc isPickable(self: SmallFireball): bool {.impl: "smallfireball_isPickable".} =
  false

proc hurtImpl(self: SmallFireball, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "smallfireball_hurtImpl".} =
  false

proc destruct(self: SmallFireball) {.impl: "smallfireball_destruct".} =
  Entity_destruct(self)
