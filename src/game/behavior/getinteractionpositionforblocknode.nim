import api
import behaviortypes

proc construct(self: GetInteractionPositionForBlockNode) {.impl: "getinteractionpositionforblocknode_construct".} =
  construct(BehaviorNode(self))
  self.targetBlockPos = BlockPos.ZERO
  self.anchorBlockPos = BlockPos.ZERO
  self.facing = 6
  self.maxSearchDistance = 3

proc tick(self: GetInteractionPositionForBlockNode): BehaviorStatus {.impl: "getinteractionpositionforblocknode_tick".} =
  let entity = self.component[].getEntity()
  let region = entity.getRegion()
  let zero = BlockPos.ZERO
  if (self.targetBlockPos.x == zero.x and self.targetBlockPos.y == zero.y and self.targetBlockPos.z == zero.z) or
      self.facing == 6:

    MinecraftEventing.fireEventBehaviorErrored(cast[Player](entity),
      Util.format("GetInteractionPositionForBlockNode: One or more parameters were still set to the default invalid value.", []))
    return BehaviorStatus(3)
  let anchor = self.anchorBlockPos
  var valid = region.hasBlock(anchor)
  if valid:
    let dir = Facing.dIRECTION[int(cast[int8](self.facing))]
    let side = BlockPos(x: dir.x +% anchor.x, y: dir.y +% anchor.y, z: dir.z +% anchor.z)
    valid = region.getBlock(side).canBeBuiltOver(region, side) and region.hasBlock(side)
  if not valid:
    MinecraftEventing.fireEventBehaviorErrored(cast[Player](entity),
      Util.format("GetInteractionPositionForBlockNode: mAnchorBlockPos was an invalid value or a value without a possible result.", []))
    return BehaviorStatus(3)
  let dir = Facing.dIRECTION[int(cast[int8](self.facing))]
  let center = initVec3(anchor)
  let cx = center.x + 0.5'f32
  let cy = center.y + 0.5'f32
  let cz = center.z + 0.5'f32
  let toward = initVec3(dir)
  let goal = Vec3(x: toward.x * 0.44999998807907104'f32 + cx, y: toward.y * 0.44999998807907104'f32 + cy,
                  z: 0.44999998807907104'f32 * toward.z + cz)
  var x = self.targetBlockPos.x -% self.maxSearchDistance
  while x < self.maxSearchDistance +% self.targetBlockPos.x:
    var y = self.targetBlockPos.y -% self.maxSearchDistance
    while y < self.maxSearchDistance +% self.targetBlockPos.y:
      var z = self.targetBlockPos.z -% self.maxSearchDistance
      while z < self.maxSearchDistance +% self.targetBlockPos.z:
        let start = Vec3(x: float32(x) + 0.5'f32, y: float32(y) + 0.5'f32, z: float32(z) + 0.5'f32)
        let hit = region.clip(start, goal, false, false, 200, false)
        if int32(hit.kind) == 0 and hit.blockPos.x == anchor.x and hit.blockPos.y == self.anchorBlockPos.y and
            hit.blockPos.z == self.anchorBlockPos.z:
          if self.behaviorData != nil:
            self.behaviorData[].pushBlockPos("valid_block_pos", initBlockPos(start))
          if entity.hasCategory(EntityCategory(1)):
            MinecraftEventing.fireEventBlockFound(cast[Player](entity), initBlockPos(start))
          return BehaviorStatus(0)
        z = z +% 1
      y = y +% 1
    x = x +% 1
  MinecraftEventing.fireEventBehaviorFailed(cast[Player](entity),
    Util.format("GetInteractionPositionForBlockNode: Failed to find a possible location.", []))
  BehaviorStatus(2)

proc initializeFromDefinition(self: GetInteractionPositionForBlockNode) {.impl: "getinteractionpositionforblocknode_initializeFromDefinition".} =
  let def = GetInteractionPositionForBlockDefinition(self.definition)
  var p = dataProxy(self.behaviorData, def.targetBlockPosId, 0)
  self.targetBlockPos = if p.isNil: def.targetBlockPos else: BehaviorDataBlockPosProxy(p).value
  p = dataProxy(self.behaviorData, def.anchorBlockPosId, 0)
  self.anchorBlockPos = if p.isNil: def.anchorBlockPos else: BehaviorDataBlockPosProxy(p).value
  p = dataProxy(self.behaviorData, def.facingStringId, 4)
  let facing = if p.isNil: def.facingString else: BehaviorDataStringProxy(p).value
  self.facing = uint8(self.parseFacingNameFromString(facing))
  p = dataProxy(self.behaviorData, def.maxSearchDistanceId, 3)
  self.maxSearchDistance = if p.isNil: def.maxSearchDistance else: BehaviorDataIntProxy(p).value

proc parseFacingNameFromString(self: GetInteractionPositionForBlockNode, name: string): int32 {.impl: "getinteractionpositionforblocknode_parseFacingNameFromString".} =
  const names = ["Down", "Up", "North", "South", "West", "East"]
  result = 6
  for i in 0 ..< 6:
    if Util.toLower(names[i]) == name:
      result = int32(i)

proc destruct(self: GetInteractionPositionForBlockNode) {.impl: "getinteractionpositionforblocknode_destruct".} =
  BehaviorNode_destruct(self)
