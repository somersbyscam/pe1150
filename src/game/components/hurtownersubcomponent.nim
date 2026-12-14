import api
import game/components/componentstypes

proc construct(self: HurtOwnerSubcomponent) {.impl: "hurtownersubcomponent_construct".} =
  self.ownerDamage = 0
  self.knockBack = false
  self.ignite = false

proc destruct(self: HurtOwnerSubcomponent) {.impl: "hurtownersubcomponent_destruct".} = discard

proc readfromJSON(self: HurtOwnerSubcomponent, json: var JsonValue) {.impl: "hurtownersubcomponent_readfromJSON".} =
  self.ownerDamage = json["ownerDamage"].asFloat(self.ownerDamage)
  self.knockBack = json["knockBack"].asBool(self.knockBack)
  self.ignite = json["ignite"].asBool(self.ignite)

proc doOnHitEffect(self: HurtOwnerSubcomponent, projectile: ProjectileComponent) {.impl: "hurtownersubcomponent_doOnHitEffect".} =
  let entity = projectile.entity
  if entity.getLevel().isClientSide():
    return
  let owner = entity.getLevel().fetchEntity(entity.getOwnerId(), false)
  if owner == nil:
    return
  if owner.getDimensionId() == entity.getDimensionId() and owner.getEntityTypeId() == 0x13f and
      Player(owner).abilities.getBool(Abilities.INSTABUILD):
    return
  let source = newEntityDamageByEntitySource(owner, EntityDamageCause(2))
  discard owner.hurt(source, truncInt32(self.ownerDamage), self.knockBack, self.ignite)
