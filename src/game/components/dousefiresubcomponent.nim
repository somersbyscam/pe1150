import api
import game/components/componentstypes

proc construct(self: DouseFireSubcomponent) {.impl: "dousefiresubcomponent_construct".} = discard

proc destruct(self: DouseFireSubcomponent) {.impl: "dousefiresubcomponent_destruct".} = discard

proc readfromJSON(self: DouseFireSubcomponent, json: var JsonValue) {.impl: "dousefiresubcomponent_readfromJSON".} = discard

proc doOnHitEffect(self: DouseFireSubcomponent, projectile: ProjectileComponent) {.impl: "dousefiresubcomponent_doOnHitEffect".} =
  let hit = projectile.entity.getProjectileComponent().hitResult
  if hit.kind != hrtTile:
    return
  let pos = hit.blockPos.neighbor(hit.face)
  let region = projectile.entity.region
  if region.getBlockID(pos) == Block.mFire.blockId:
    discard region.setBlock(pos.x, pos.y, pos.z, BlockID.AIR, 2)
  for i in 0 ..< 4:
    let n = pos.neighbor(Direction.DIRECTION_FACING[i])
    if projectile.entity.region.getBlockID(n) == Block.mFire.blockId:
      discard projectile.entity.region.setBlock(n.x, n.y, n.z, BlockID.AIR, 2)

proc douseFire(self: DouseFireSubcomponent, region: BlockSource, pos: BlockPos) {.impl: "dousefiresubcomponent_douseFire".} =
  if region.getBlockID(pos) == Block.mFire.blockId:
    discard region.setBlock(pos.x, pos.y, pos.z, BlockID.AIR, 2)
