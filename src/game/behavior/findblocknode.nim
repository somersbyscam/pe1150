import api
import behaviortypes

proc construct(self: FindBlockNode) {.impl: "findblocknode_construct".} =
  construct(BehaviorNode(self))
  self.blockId = BlockID.AIR.value

proc tick(self: FindBlockNode): BehaviorStatus {.impl: "findblocknode_tick".} =
  if int32(self.status) != 1:
    return self.status
  let entity = self.component[].getEntity()
  let origin = initBlockPos(entity.getPos())
  let region = entity.getRegion()
  if not entity.hasType(EntityType(0x100)):
    return BehaviorStatus(3)
  var best = BlockPos(x: 0, y: 0, z: 0)
  var bestDist = Inf.float32
  var x = origin.x -% 0x20
  while true:
    var y = origin.y -% 3
    while true:
      var z = origin.z -% 0x20
      while true:
        if region.getBlockID(BlockPos(x: x, y: y, z: z)).value == self.blockId:
          let at = Vec3(x: float32(x), y: float32(y), z: float32(z))
          let start = initVec3(origin)
          let dx = at.x - start.x
          let dy = at.y - start.y
          let dz = at.z - start.z
          let dist = dz * dz + dx * dx + dy * dy
          if not (dist >= bestDist):

            let path = cast[Mob](entity).getNavigation().createPath(at)
            if path != nil:
              best = BlockPos(x: x, y: y, z: z)
              bestDist = dist
        let wasZ = z
        z = z +% 1
        if not (wasZ < origin.z +% 0x1f):
          break
      let wasY = y
      y = y +% 1
      if not (wasY < origin.y +% 2):
        break
    let wasX = x
    x = x +% 1
    if not (wasX < origin.x +% 0x1f):
      break
  if bestDist >= Inf.float32:
    return BehaviorStatus(2)
  if self.behaviorData != nil:
    self.behaviorData[].pushBlockPos("target_block_pos", best)
  if entity.hasCategory(EntityCategory(1)):
    MinecraftEventing.fireEventBlockFound(cast[Player](entity), best)
  BehaviorStatus(0)

proc initializeFromDefinition(self: FindBlockNode) {.impl: "findblocknode_initializeFromDefinition".} =
  let def = FindBlockDefinition(self.definition)
  let p = dataProxy(self.behaviorData, def.blockNameId, 4)
  let name = if p.isNil: def.blockName else: BehaviorDataStringProxy(p).value
  let blk = Block.mBlockLookupMap.getOrDefault(name)
  if not blk.isNil:
    self.blockId = blk.blockId.value

proc destruct(self: FindBlockNode) {.impl: "findblocknode_destruct".} =
  BehaviorNode_destruct(self)
