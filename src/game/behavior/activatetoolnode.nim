import api
import behaviortypes

proc construct(self: ActivateToolNode) {.impl: "activatetoolnode_construct".} =
  construct(BehaviorNode(self))
  self.blockPos = BlockPos.ZERO
  self.blockId = BlockID.AIR.value
  self.unk2d = false
  self.unk34 = 0
  self.unk30 = 20

proc tick(self: ActivateToolNode): BehaviorStatus {.impl: "activatetoolnode_tick".} =
  if int32(self.status) != 1:
    return self.status
  let entity = self.component[].getEntity()
  if self.blockPos == BlockPos.ZERO:

    return BehaviorStatus(3)
  let region = entity.getRegion()
  if self.blockId == BlockID.AIR.value:
    self.blockId = region.getBlockID(self.blockPos).value
  let started = self.blockId
  let left = self.unk34
  if left < 1:
    if not self.unk2d:
      entity.pushBackActionEventToActionQueue(actionEvent(0x17, 1))
      self.unk2d = true
    else:
      entity.pushBackActionEventToActionQueue(actionEvent(0x17, 2))
      self.unk34 = self.unk30
      self.unk2d = false
    return BehaviorStatus(1)
  self.unk34 = left - 1
  if left < 2:
    discard region.getBlockID(self.blockPos)
    if region.getBlockID(self.blockPos).value == started:

      return BehaviorStatus(2)
    return BehaviorStatus(0)
  BehaviorStatus(1)

proc initializeFromDefinition(self: ActivateToolNode) {.impl: "activatetoolnode_initializeFromDefinition".} =
  let def = ActivateToolDefinition(self.definition)
  let p = dataProxy(self.behaviorData, def.blockPosId, 0)
  self.blockPos = if p.isNil: def.blockPos else: BehaviorDataBlockPosProxy(p).value

proc destruct(self: ActivateToolNode) {.impl: "activatetoolnode_destruct".} =
  BehaviorNode_destruct(self)
