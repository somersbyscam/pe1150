import api
import game/components/componentstypes

proc construct(self: CatchFireSubcomponent) {.impl: "catchfiresubcomponent_construct".} =
  self.onFireTime = -0.0
  self.fireAffectedByGriefing = false

proc destruct(self: CatchFireSubcomponent) {.impl: "catchfiresubcomponent_destruct".} = discard

proc readfromJSON(self: CatchFireSubcomponent, json: var JsonValue) {.impl: "catchfiresubcomponent_readfromJSON".} =
  self.onFireTime = json["onFireTime"].asFloat(self.onFireTime)
  self.fireAffectedByGriefing = json["fireAffectedByGriefing"].asBool(self.fireAffectedByGriefing)

proc doOnHitEffect(self: CatchFireSubcomponent, projectile: ProjectileComponent) {.impl: "catchfiresubcomponent_doOnHitEffect".} =
  let entity = projectile.entity
  let hit = entity.getProjectileComponent().hitResult
  let level = entity.getLevel()
  if level.isClientSide():
    return
  if hit.entity == nil:
    let owner = level.fetchEntity(entity.getSourceUniqueID(), false)
    if owner != nil and EntityClassTree.isMob(EntityType(owner.getEntityTypeId())) and self.fireAffectedByGriefing:
      if not level.getGameRules().getBool(GameRules.MOB_GRIEFING):
        return
    var pos = hit.blockPos
    case int32(hit.face)
    of 0: pos.y = pos.y - 1
    of 1: pos.y = pos.y + 1
    of 2: pos.z = pos.z - 1
    of 3: pos.z = pos.z + 1
    of 4: pos.x = pos.x - 1
    of 5: pos.x = pos.x + 1
    else: discard
    let region = entity.region
    if region.isEmptyBlock(pos):
      discard region.setBlock(pos.x, pos.y, pos.z, Block.mFire.blockId, 3)
    return
  if hit.entity.fireImmune:
    return
  let owner = level.fetchEntity(entity.getSourceUniqueID(), false)
  let tc = entity.getProjectileComponent()
  if owner == nil:
    let source = newEntityDamageByEntitySource(entity, EntityDamageCause(3))
    if hit.entity.hurt(source, truncInt32(tc.unkb4), true, false):
      hit.entity.setOnFire(truncInt32(entity.getProjectileComponent().onFireTime))
  else:
    let source = newEntityDamageByChildEntitySource(entity, owner, EntityDamageCause(3))
    if hit.entity.hurt(source, truncInt32(tc.unkb4), true, false):
      hit.entity.setOnFire(truncInt32(entity.getProjectileComponent().onFireTime))
