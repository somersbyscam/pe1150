import api
import behaviortypes

proc construct(self: FlyNode) {.impl: "flynode_construct".} =
  construct(BehaviorNode(self))
  self.unk20 = false
  self.unk21 = false
  self.unk22 = false
  self.unk23 = true

proc tick(self: FlyNode): BehaviorStatus {.impl: "flynode_tick".} =
  if not self.unk20:
    let entity = self.component[].getEntity()

    let flying = Player(entity).abilities.getBool(Abilities.FLYING)
    if flying == self.unk23:

      return BehaviorStatus(0)
    self.unk20 = true
  let entity = self.component[].getEntity()
  if not self.unk21:
    entity.pushBackActionEventToActionQueue(actionEvent(0xb, 1))
    self.unk21 = true
  else:
    entity.pushBackActionEventToActionQueue(actionEvent(0xb, 2))
    self.unk21 = false
    if self.unk22:
      return BehaviorStatus(0)
    self.unk22 = true
  BehaviorStatus(1)

proc initializeFromDefinition(self: FlyNode) {.impl: "flynode_initializeFromDefinition".} =
  let def = FlyDefinition(self.definition)
  var p = dataProxy(self.behaviorData, def.shouldBeFlyingId, 1)
  self.unk23 = if p.isNil: def.shouldBeFlying else: BehaviorDataBoolProxy(p).value
  p = dataProxy(self.behaviorData, def.shouldThrowEventIfNoStateChangeNecessaryId, 1)

  self.unk24 = if p.isNil: def.shouldBeFlying else: BehaviorDataBoolProxy(p).value

proc destruct(self: FlyNode) {.impl: "flynode_destruct".} =
  BehaviorNode_destruct(self)
