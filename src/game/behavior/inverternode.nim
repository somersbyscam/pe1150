import api

proc construct(self: InverterNode) {.impl: "inverternode_construct".} =
  construct(BehaviorNode(self))
  self.activeChild = nil

proc tick(self: InverterNode): BehaviorStatus {.impl: "inverternode_tick".} =
  if int32(self.status) != 1:
    return self.status
  if self.activeChild == nil:
    let childDefinition = DecoratorDefinition(self.definition).get()
    let factory = self.component[].getEntity().getLevel().getBehaviorFactory()
    self.activeChild = childDefinition.createNode(factory, self, nil)
  let status = int32(self.activeChild.tick())
  if status == 0:
    self.activeChild = nil
    self.status = BehaviorStatus(2)
  elif status == 1:
    self.status = BehaviorStatus(1)
  elif status == 2:
    self.activeChild = nil
    self.status = BehaviorStatus(0)
  self.status

proc initializeFromDefinition(self: InverterNode) {.impl: "inverternode_initializeFromDefinition".} = discard

proc destruct(self: InverterNode) {.impl: "inverternode_destruct".} =
  self.activeChild = nil
  BehaviorNode_destruct(self)
