import api
import behaviortypes

proc construct(self: BreakBlockNode) {.impl: "breakblocknode_construct".} =
  construct(BehaviorNode(self))
  self.blockPos = BlockPos.ZERO
  self.blockId = BlockID.AIR.value

proc tick(self: BreakBlockNode): BehaviorStatus {.impl: "breakblocknode_tick".} =
  if int32(self.status) != 1:
    return self.status
  let entity = self.component[].getEntity()
  if self.blockPos == BlockPos.ZERO:

    return BehaviorStatus(2)
  let region = entity.getRegion()
  if self.blockId == BlockID.AIR.value:
    self.blockId = region.getBlockID(self.blockPos).value
  let now = region.getBlockID(self.blockPos).value
  entity.pushBackActionEventToActionQueue(actionEvent(0x18, 1))
  if now != self.blockId:
    entity.pushBackActionEventToActionQueue(actionEvent(0x18, 2))
    return BehaviorStatus(0)
  BehaviorStatus(1)

proc initializeFromDefinition(self: BreakBlockNode) {.impl: "breakblocknode_initializeFromDefinition".} =
  let def = BreakBlockDefinition(self.definition)
  let p = dataProxy(self.behaviorData, def.blockPosId, 0)
  self.blockPos = if p.isNil: def.blockPos else: BehaviorDataBlockPosProxy(p).value

proc destruct(self: BreakBlockNode) {.impl: "breakblocknode_destruct".} =
  BehaviorNode_destruct(self)
