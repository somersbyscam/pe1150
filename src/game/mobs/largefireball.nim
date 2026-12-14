import api

proc construct(self: LargeFireball, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "largefireball_construct".} =
  construct(Fireball(self), definitions, identifier)
  self.explosionPower = 1
  self.unkf4 = 0x29

proc getEntityTypeId(self: LargeFireball): int32 {.impl: "largefireball_getEntityTypeId".} =
  0x400055

proc setExplosionPower(self: LargeFireball, power: int32) {.impl: "largefireball_setExplosionPower".} =
  self.explosionPower = power

proc destruct(self: LargeFireball) {.impl: "largefireball_destruct".} =
  Entity_destruct(self)
