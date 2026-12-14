import api
import behaviortypes

proc construct(self: RepeatUntilSuccessNode) {.impl: "repeatuntilsuccessnode_construct".} =
  construct(BehaviorNode(self))
  self.activeChild = nil
  self.maxNumberOfAttempts = 0
  self.attempt = 1

proc tick(self: RepeatUntilSuccessNode): BehaviorStatus {.impl: "repeatuntilsuccessnode_tick".} =
  if int32(self.status) != 1:
    return self.status
  if self.activeChild == nil:
    let childDefinition = DecoratorDefinition(self.definition).get()
    let factory = self.component[].getEntity().getLevel().getBehaviorFactory()
    self.activeChild = childDefinition.createNode(factory, self, nil)
  let status = int32(self.activeChild.tick())
  if status == 0:
    self.activeChild = nil
    self.status = BehaviorStatus(0)
    return self.status
  if status == 1:
    if self.attempt == self.maxNumberOfAttempts:
      self.status = BehaviorStatus(2)
      return self.status
    self.attempt = self.attempt +% 1
  else:
    if status != 2:
      return self.status
    if self.attempt == self.maxNumberOfAttempts:
      self.status = BehaviorStatus(2)
      return self.status
    self.attempt = self.attempt +% 1
    self.activeChild = nil
  self.status = BehaviorStatus(1)
  self.status

proc initializeFromDefinition(self: RepeatUntilSuccessNode) {.impl: "repeatuntilsuccessnode_initializeFromDefinition".} =
  let definition = RepeatUntilSuccessDefinition(self.definition)
  if self.behaviorData != nil:
    let p = dataProxy(self.behaviorData, definition.maxNumberOfAttemptsId, 3)
    if not p.isNil:
      self.maxNumberOfAttempts = BehaviorDataIntProxy(p).value
      return
  self.maxNumberOfAttempts = definition.maxNumberOfAttempts

proc destruct(self: RepeatUntilSuccessNode) {.impl: "repeatuntilsuccessnode_destruct".} =
  self.activeChild = nil
  BehaviorNode_destruct(self)
