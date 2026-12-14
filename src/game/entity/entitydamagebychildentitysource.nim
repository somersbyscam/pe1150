import api
import entitytypes

proc construct(self: EntityDamageByChildEntitySource, damagingEntity: Entity, entity: Entity, cause: EntityDamageCause) {.impl: "entitydamagebychildentitysource_construct".} =
  self.cause = cause
  self.entity = entity
  self.damagingEntity = damagingEntity

proc isChildEntitySource(self: EntityDamageByChildEntitySource): bool {.impl: "entitydamagebychildentitysource_isChildEntitySource".} =
  true

proc getDamagingEntity(self: EntityDamageByChildEntitySource): Entity {.impl: "entitydamagebychildentitysource_getDamagingEntity".} =
  self.damagingEntity

proc getDeathMessage(self: EntityDamageByChildEntitySource, name: string, entity: Entity): tuple[message: string, params: seq[string]] {.impl: "entitydamagebychildentitysource_getDeathMessage".} =
  if int32(self.cause) == 3:
    if EntityClassTree.isInstanceOf(self.getDamagingEntity(), EntityType(0x400050)):
      let e = self.getEntity()
      var killer = ""
      var named = false
      if not e.hasCategory(EntityCategory(1)):
        if e.hasComponent("minecraft:nameable") and e.getNameTag() != "":
          killer = e.getNameTag()
          named = true
        if not named:
          killer = "%entity." & GlobalScope.entityTypeToString(EntityType(e.getEntityTypeId()), EntityTypeNamespaceRules(0)) & ".name"
      else:
        killer = Player(e).unkfb0
      return (message: "death.attack.arrow", params: @[name, killer])
  EntityDamageByEntitySource_getDeathMessage(self, name, entity)

proc destruct(self: EntityDamageByChildEntitySource) {.impl: "EntityDamageByChildEntitySource_destruct".} =
  discard
