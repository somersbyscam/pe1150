import api
import game/components/componentstypes

proc construct(self: GrantXPSubcomponent) {.impl: "grantxpsubcomponent_construct".} =
  self.minXP = 0
  self.maxXP = 0

proc destruct(self: GrantXPSubcomponent) {.impl: "grantxpsubcomponent_destruct".} = discard

proc readfromJSON(self: GrantXPSubcomponent, json: var JsonValue) {.impl: "grantxpsubcomponent_readfromJSON".} =
  let xp = json["xp"]
  if not xp.isNull and xp.isInt:
    self.minXP = xp.asInt(self.minXP)
    self.maxXP = self.minXP
    return
  self.minXP = json["minXP"].asInt(self.minXP)
  self.maxXP = json["maxXP"].asInt(self.maxXP)

proc doOnHitEffect(self: GrantXPSubcomponent, projectile: ProjectileComponent) {.impl: "grantxpsubcomponent_doOnHitEffect".} =
  let entity = projectile.entity
  let hit = entity.getProjectileComponent().hitResult
  entity.getLevel().potionSplash(hit.pos, MobEffect.DEFAULT_COLOR, false)
  if not entity.getLevel().isClientSide():
    ExperienceOrb.spawnOrbs(entity.region, hit.pos, self.minXP, self.maxXP, ExperienceOrbDropType(0), nil)
