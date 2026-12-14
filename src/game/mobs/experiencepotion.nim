import api

proc construct(self: ExperiencePotion, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "experiencepotion_construct".} =
  construct(Throwable(self), definitions, identifier)
  self.unkf4 = 0x34

proc getEntityTypeId(self: ExperiencePotion): int32 {.impl: "experiencepotion_getEntityTypeId".} =
  0x400044

proc getGravity(self: ExperiencePotion): float32 {.impl: "experiencepotion_getGravity".} =
  0.05'f32

proc getThrowPower(self: ExperiencePotion): float32 {.impl: "experiencepotion_getThrowPower".} =
  0.5'f32

proc getThrowUpAngleOffset(self: ExperiencePotion): float32 {.impl: "experiencepotion_getThrowUpAngleOffset".} =
  -20'f32

proc destruct(self: ExperiencePotion) {.impl: "experiencepotion_destruct".} =
  Entity_destruct(self)
