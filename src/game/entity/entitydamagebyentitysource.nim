import api
import entitytypes

proc construct(self: EntityDamageByEntitySource, entity: Entity, cause: EntityDamageCause) {.impl: "entitydamagebyentitysource_construct".} =
  self.cause = cause
  self.entity = entity

proc isEntitySource(self: EntityDamageByEntitySource): bool {.impl: "entitydamagebyentitysource_isEntitySource".} =
  true

proc getEntity(self: EntityDamageByEntitySource): Entity {.impl: "entitydamagebyentitysource_getEntity".} =
  self.entity

proc getDamagingEntity(self: EntityDamageByEntitySource): Entity {.impl: "entitydamagebyentitysource_getDamagingEntity".} =
  self.entity

proc getDeathMessage(self: EntityDamageByEntitySource, name: string, entity: Entity): tuple[message: string, params: seq[string]] {.impl: "entitydamagebyentitysource_getDeathMessage".} =
  let e = self.getEntity()
  let tag = e.getNameTag()
  var killer = ""
  if not e.hasCategory(EntityCategory(1)):
    if tag.len == 0:
      killer = "%entity." & GlobalScope.entityTypeToString(EntityType(e.getEntityTypeId()), EntityTypeNamespaceRules(0)) & ".name"
    else:
      killer = tag
  else:
    killer = Player(e).unkfb0
  let cause = int32(self.cause)
  if cast[uint32](cause - 2) < 2:
    if not self.getEntity().hasCategory(EntityCategory(1)):
      return (message: "death.attack.mob", params: @[name, killer])
    return (message: "death.attack.player", params: @[name, killer])
  if cause == 0xb:
    return (message: "death.attack.explosion.player", params: @[name, killer])
  if cause == 0xe:
    return (message: "death.attack.indirectMagic", params: @[name, killer])
  EntityDamageSource_getDeathMessage(self, name, entity)

proc destruct(self: EntityDamageByEntitySource) {.impl: "EntityDamageByEntitySource_destruct".} =
  discard
