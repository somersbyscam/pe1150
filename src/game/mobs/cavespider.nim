import api

proc construct(self: CaveSpider, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "cavespider_construct".} =
  construct(Monster(self), definitions, identifier)
  self.unkf4 = 0x16
  self.categories = self.categories or 0x2000

proc getEntityTypeId(self: CaveSpider): int32 {.impl: "cavespider_getEntityTypeId".} =
  0x40b28

proc getModelScale(self: CaveSpider): float32 {.impl: "cavespider_getModelScale".} =
  0.7'f32

proc getDebugText(self: CaveSpider, lines: var seq[string]) {.impl: "cavespider_getDebugText".} =
  Entity_getDebugText(self, lines)
  var poisonTime = 0'i32
  if self.description.attack != nil:
    poisonTime = ftoi(self.description.attack.effectDuration)
  lines.add("PoisonTime: " & $poisonTime)

proc destruct(self: CaveSpider) {.impl: "cavespider_destruct".} =
  Mob_destruct(self)

proc getSpiderType(self: CaveSpider): int32 {.impl: "cavespider_getSpiderType".} =
  1
