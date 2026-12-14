import api
import game/components/componentstypes

proc construct(self: StickInGroundSubcomponent) {.impl: "stickingroundsubcomponent_construct".} = discard

proc destruct(self: StickInGroundSubcomponent) {.impl: "stickingroundsubcomponent_destruct".} = discard

proc readfromJSON(self: StickInGroundSubcomponent, json: var JsonValue) {.impl: "stickingroundsubcomponent_readfromJSON".} = discard

proc doOnHitEffect(self: StickInGroundSubcomponent, projectile: ProjectileComponent) {.impl: "stickingroundsubcomponent_doOnHitEffect".} =
  let entity = projectile.entity
  let hit = entity.getProjectileComponent().hitResult
  let pc = entity.getProjectileComponent()
  if pc == nil:
    return
  if pc.inGround or cast[uint32](ord(hit.kind)) - 1 < 3:
    return
  let blk = projectile.entity.region.getBlock(hit.blockPos)
  if blk.isType(Block.mAir):
    return
  pc.blockStuckTo = hit.blockPos
  pc.stuckPos = hit.pos
  entity.velocity = Vec3(x: hit.pos.x - entity.pos.x, y: hit.pos.y - entity.pos.y, z: hit.pos.z - entity.pos.z)
  pc.setInGround(true)
  pc.shakeTime = 7
  entity.setStatusFlag(EntityFlags(0xd), false)
  pc.unkac = cast[uint8](hit.face)
