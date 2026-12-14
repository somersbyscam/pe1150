import api

proc construct(self: RepeatUntilFailureNode) {.impl: "repeatuntilfailurenode_construct".} =
  construct(BehaviorNode(self))
  self.activeChild = nil

proc tick(self: RepeatUntilFailureNode): BehaviorStatus {.impl: "repeatuntilfailurenode_tick".} =
  if int32(self.status) != 1:
    return self.status
  if self.activeChild == nil:
    let childDefinition = DecoratorDefinition(self.definition).get()
    let factory = self.component[].getEntity().getLevel().getBehaviorFactory()
    self.activeChild = childDefinition.createNode(factory, self, nil)
  let status = int32(self.activeChild.tick())
  if status == 0:
    self.activeChild = nil
  elif status != 1:
    if status != 2:
      return self.status
    self.activeChild = nil
    self.status = BehaviorStatus(0)
    return self.status
  self.status = BehaviorStatus(1)
  self.status

proc initializeFromDefinition(self: RepeatUntilFailureNode) {.impl: "repeatuntilfailurenode_initializeFromDefinition".} = discard

proc destruct(self: RepeatUntilFailureNode) {.impl: "repeatuntilfailurenode_destruct".} =
  self.activeChild = nil
  BehaviorNode_destruct(self)
