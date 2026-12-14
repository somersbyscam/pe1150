import api
import entitytypes

proc construct(self: RemovedEntityDamageByType, cause: EntityDamageCause, entityType: EntityType) {.impl: "removedentitydamagebytype_construct".} =
  self.cause = cause
  self.entityType = entityType

proc getDeathMessage(self: RemovedEntityDamageByType, name: string, entity: Entity): tuple[message: string, params: seq[string]] {.impl: "removedentitydamagebytype_getDeathMessage".} =
  let killer = "%entity." & GlobalScope.entityTypeToString(self.entityType, EntityTypeNamespaceRules(0)) & ".name"
  if int32(self.cause) == 2:
    return (message: "death.attack.mob", params: @[name, killer])
  if int32(self.cause) == 0xb:
    return (message: "death.attack.explosion.player", params: @[name, killer])
  EntityDamageSource_getDeathMessage(self, name, entity)

proc destruct(self: RemovedEntityDamageByType) {.impl: "removedentitydamagebytype_destruct".} =
  discard
