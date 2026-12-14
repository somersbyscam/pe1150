import api
import behaviortypes

proc construct(self: LookAtBlockNode) {.impl: "lookatblocknode_construct".} =
  construct(BehaviorNode(self))
  self.blockPos = BlockPos.ZERO
  self.unk2c = 20
  self.unk30 = 20

proc tick(self: LookAtBlockNode): BehaviorStatus {.impl: "lookatblocknode_tick".} =
  if int32(self.status) != 1:
    return self.status
  let left = self.unk30
  if left == self.unk2c:
    let target = self.blockPos.center()
    aimAt(self.component[].getEntity(), target, 180.0'f32, 180.0'f32)
  self.unk30 = left -% 1
  if 1 < left: BehaviorStatus(1) else: BehaviorStatus(0)

proc lookAt(self: LookAtBlockNode, entity: Entity, pos: var Vec3, yawMax: float32, pitchMax: float32) {.impl: "lookatblocknode_lookAt".} =
  aimAt(entity, pos, yawMax, pitchMax)

proc initializeFromDefinition(self: LookAtBlockNode) {.impl: "lookatblocknode_initializeFromDefinition".} =
  let def = LookAtBlockDefinition(self.definition)
  let p = dataProxy(self.behaviorData, def.blockPosId, 0)
  self.blockPos = if p.isNil: def.blockPos else: BehaviorDataBlockPosProxy(p).value

proc destruct(self: LookAtBlockNode) {.impl: "lookatblocknode_destruct".} =
  BehaviorNode_destruct(self)
