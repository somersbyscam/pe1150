import api

proc construct(self: SelectorBehaviorNode) {.impl: "selectorbehaviornode_construct".} =
  construct(BehaviorNode(self))
  self.activeChild = nil

proc tick(self: SelectorBehaviorNode): BehaviorStatus {.impl: "selectorbehaviornode_tick".} =
  if int32(self.status) != 1:
    return self.status
  let definition = CompositeDefinition(self.definition)
  if self.index < uint32(definition.getCount()):
    if self.activeChild == nil:
      let childDefinition = definition.get(self.index)
      let factory = self.component[].getEntity().getLevel().getBehaviorFactory()
      self.activeChild = childDefinition.createNode(factory, self, nil)
    let status = self.activeChild.tick()
    if int32(status) == 1:
      return status
    if int32(status) == 2:
      self.index = self.index + 1
      self.activeChild = nil
      return self.tick()
    self.activeChild = nil
    if int32(status) == 0:
      self.status = BehaviorStatus(0)
      return self.status
  self.status = BehaviorStatus(2)
  self.status

proc initializeFromDefinition(self: SelectorBehaviorNode) {.impl: "selectorbehaviornode_initializeFromDefinition".} = discard

proc destruct(self: SelectorBehaviorNode) {.impl: "selectorbehaviornode_destruct".} =
  self.activeChild = nil
  BehaviorNode_destruct(self)
