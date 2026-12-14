import api

proc construct(self: MinecartRideable, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "minecartrideable_construct".} =
  construct(Minecart(self), definitions, identifier)
  self.categories = self.categories or 0x100

proc getType(self: MinecartRideable): int32 {.impl: "minecartrideable_getType".} =
  0

proc destruct(self: MinecartRideable) {.impl: "minecartrideable_destruct".} =
  Minecart_destruct(self)
