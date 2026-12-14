import api
import game/entity/entitytypes

proc construct(self: ThrownEnderpearl, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "thrownenderpearl_construct".} =
  construct(Throwable(self), definitions, identifier)
  self.unkf4 = 0x21

proc construct(self: ThrownEnderpearl, region: BlockSource) {.impl: "thrownenderpearl_constructV2".} =
  construct(Throwable(self), region, GlobalScope.entityTypeToString(EntityType(0x400057), EntityTypeNamespaceRules(1)))
  self.unkf4 = 0x21

proc construct(self: ThrownEnderpearl, thrower: Mob) {.impl: "thrownenderpearl_constructV3".} =
  construct(Throwable(self), thrower, GlobalScope.entityTypeToString(EntityType(0x400057), EntityTypeNamespaceRules(1)))
  self.unkf4 = 0x21

proc construct(self: ThrownEnderpearl, region: BlockSource, pos: Vec3) {.impl: "thrownenderpearl_constructV4".} =
  construct(Throwable(self), region, GlobalScope.entityTypeToString(EntityType(0x400057), EntityTypeNamespaceRules(1)), pos)
  self.unkf4 = 0x21

proc getEntityTypeId(self: ThrownEnderpearl): int32 {.impl: "thrownenderpearl_getEntityTypeId".} =
  0x400057

proc reloadHardcoded(self: ThrownEnderpearl, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "thrownenderpearl_reloadHardcoded".} =
  if int32(initMethod) != 2 or self.initialized:
    return
  var other: Entity = nil
  if params.hasParameter("sender"):
    other = params.getEntityParameter("sender")
  if other != nil and other.hasCategory(EntityCategory(2)):
    self.shoot(cast[Mob](other))

proc destruct(self: ThrownEnderpearl) {.impl: "thrownenderpearl_destruct".} =
  Entity_destruct(self)
