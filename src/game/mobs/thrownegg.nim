import api

proc construct(self: ThrownEgg, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "thrownegg_construct".} =
  construct(Throwable(self), definitions, identifier)
  self.unkf4 = 0x1f

proc reloadHardcoded(self: ThrownEgg, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "thrownegg_reloadHardcoded".} =
  if int32(initMethod) != 2 or self.initialized:
    return
  var other: Entity = nil
  if params.hasParameter("other"):
    other = params.getEntityParameter("other")
  if other != nil and other.hasCategory(EntityCategory(2)):
    self.shoot(cast[Mob](other))

proc getEntityTypeId(self: ThrownEgg): int32 {.impl: "thrownegg_getEntityTypeId".} =
  0x400052

proc destruct(self: ThrownEgg) {.impl: "thrownegg_destruct".} =
  Entity_destruct(self)
