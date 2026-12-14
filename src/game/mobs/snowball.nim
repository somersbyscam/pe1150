import api

proc construct(self: Snowball, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "snowball_construct".} =
  construct(Throwable(self), definitions, identifier)
  self.unkf4 = 0x20

proc reloadHardcoded(self: Snowball, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "snowball_reloadHardcoded".} =
  if int32(initMethod) != 2 or self.initialized:
    return
  var other: Entity = nil
  if params.hasParameter("other"):
    other = params.getEntityParameter("other")
  if other != nil and other.hasCategory(EntityCategory(2)):
    self.shoot(cast[Mob](other))

proc getEntityTypeId(self: Snowball): int32 {.impl: "snowball_getEntityTypeId".} =
  0x400051

proc destruct(self: Snowball) {.impl: "snowball_destruct".} =
  Entity_destruct(self)
