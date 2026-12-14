import api
import behaviortypes

proc construct(self: PlaceBlockNode) {.impl: "placeblocknode_construct".} =
  construct(BehaviorNode(self))
  self.blockPos = BlockPos.ZERO
  self.unk2c = false

proc tick(self: PlaceBlockNode): BehaviorStatus {.impl: "placeblocknode_tick".} =
  if int32(self.status) != 1:
    return self.status
  let entity = self.component[].getEntity()
  if not self.unk2c:
    entity.pushBackActionEventToActionQueue(actionEvent(0x17, 1))
    self.unk2c = true
    return BehaviorStatus(1)
  let region = self.component[].getEntity().getRegion()
  entity.pushBackActionEventToActionQueue(actionEvent(0x17, 2))
  self.unk2c = false
  if region.getBlockID(self.blockPos).value == BlockID.AIR.value:

    return BehaviorStatus(2)
  BehaviorStatus(0)

proc initializeFromDefinition(self: PlaceBlockNode) {.impl: "placeblocknode_initializeFromDefinition".} =
  let def = PlaceBlockDefinition(self.definition)
  let p = dataProxy(self.behaviorData, def.blockPosId, 0)
  self.blockPos = if p.isNil: def.blockPos else: BehaviorDataBlockPosProxy(p).value

proc destruct(self: PlaceBlockNode) {.impl: "placeblocknode_destruct".} =
  BehaviorNode_destruct(self)
