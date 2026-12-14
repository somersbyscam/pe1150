import api
import behaviortypes

proc construct(self: MoveNode) {.impl: "movenode_construct".} =
  construct(BehaviorNode(self))
  self.direction = 0x57
  self.secondDirection = 0x20
  self.numberOfTicks = 1
  self.ticksMoved = 0

proc tick(self: MoveNode): BehaviorStatus {.impl: "movenode_tick".} =
  if self.numberOfTicks < 1:

    discard
  let entity = self.component[].getEntity()
  if self.ticksMoved < self.numberOfTicks:
    entity.pushBackActionEventToActionQueue(actionEvent(int32(self.direction), 1))
    if self.secondDirection != 0x20:
      entity.pushBackActionEventToActionQueue(actionEvent(int32(self.secondDirection), 1))
    inc self.ticksMoved
    return BehaviorStatus(1)
  entity.pushBackActionEventToActionQueue(actionEvent(int32(self.direction), 2))
  if self.secondDirection != 0x20:
    entity.pushBackActionEventToActionQueue(actionEvent(int32(self.secondDirection), 2))
  BehaviorStatus(0)

proc initializeFromDefinition(self: MoveNode) {.impl: "movenode_initializeFromDefinition".} =
  let def = MoveDefinition(self.definition)
  var p = dataProxy(self.behaviorData, def.directionId, 4)
  self.direction = uint8(self.convertDirectionStringToKeyPress(
    if p.isNil: def.direction else: BehaviorDataStringProxy(p).value))
  p = dataProxy(self.behaviorData, def.secondDirectionId, 4)
  self.secondDirection = uint8(self.convertDirectionStringToKeyPress(
    if p.isNil: def.secondDirection else: BehaviorDataStringProxy(p).value))
  p = dataProxy(self.behaviorData, def.numberOfTicksId, 3)
  self.numberOfTicks = if p.isNil: def.numberOfTicks else: BehaviorDataIntProxy(p).value

proc convertDirectionStringToKeyPress(self: MoveNode, name: string): int32 {.impl: "movenode_convertDirectionStringToKeyPress".} =
  var lower = name
  for c in lower.mitems:
    if c >= 'A' and c <= 'Z':
      c = chr(ord(c) + 32)
  case lower
  of "forward", "fore": 3
  of "left": 1
  of "right": 2
  of "backward", "back", "reverse": 4
  of "ascend", "up": 5
  of "descend", "down": 6
  else: 0x20

proc destruct(self: MoveNode) {.impl: "movenode_destruct".} =
  BehaviorNode_destruct(self)
