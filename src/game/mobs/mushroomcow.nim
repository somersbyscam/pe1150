import api

proc construct(self: MushroomCow, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "mushroomcow_construct".} =
  construct(Animal(self), definitions, identifier)
  self.unkf98 = 0
  self.hurtColor = Color(r: 1.0'f32, g: 0.0'f32, b: 0.0'f32, a: 0.10000000149011612'f32)
  self.unke78 = 1.8'f32
  self.unkf4 = 7

proc getEntityTypeId(self: MushroomCow): int32 {.impl: "mushroomcow_getEntityTypeId".} =
  0x1310

proc destruct(self: MushroomCow) {.impl: "mushroomcow_destruct".} =
  Mob_destruct(self)
