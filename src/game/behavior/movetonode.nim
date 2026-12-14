import api
import behaviortypes

proc construct(self: MoveToNode) {.impl: "movetonode_construct".} =
  construct(BehaviorNode(self))
  self.pos = Vec3.ZERO

proc tick(self: MoveToNode): BehaviorStatus {.impl: "movetonode_tick".} =
  let entity = self.component[].getEntity()
  let p = entity.getPos()
  let cell = initVec3(initBlockPos(p.x, self.pos.y, p.z))
  let distSq = (cell.z - self.pos.z) * (cell.z - self.pos.z) + (cell.x - self.pos.x) * (cell.x - self.pos.x) +
    (cell.y - self.pos.y) * (cell.y - self.pos.y)
  aimAt(entity, self.pos, 180.0'f32, 180.0'f32)
  if distSq <= 2.1'f32:
    entity.pushBackActionEventToActionQueue(actionEvent(3, 2))
    return BehaviorStatus(0)
  entity.pushBackActionEventToActionQueue(actionEvent(3, 1))
  BehaviorStatus(1)

proc lookAt(self: MoveToNode, entity: Entity, pos: Vec3, yawMax: float32, pitchMax: float32) {.impl: "movetonode_lookAt".} =
  aimAt(entity, pos, yawMax, pitchMax)

proc initializeFromDefinition(self: MoveToNode) {.impl: "movetonode_initializeFromDefinition".} =
  let def = MoveToDefinition(self.definition)
  let p = dataProxy(self.behaviorData, def.blockPosId, 5)
  self.pos = if p.isNil: def.blockPos else: BehaviorDataVec3Proxy(p).value

proc destruct(self: MoveToNode) {.impl: "movetonode_destruct".} =
  BehaviorNode_destruct(self)
