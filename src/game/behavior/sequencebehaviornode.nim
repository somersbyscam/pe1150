import api

proc construct(self: SequenceBehaviorNode) {.impl: "sequencebehaviornode_construct".} =
  construct(BehaviorNode(self))
  self.activeChild = nil
  self.index = 0

proc tick(self: SequenceBehaviorNode): BehaviorStatus {.impl: "sequencebehaviornode_tick".} =
  if int32(self.status) != 1:
    return self.status
  let definition = CompositeDefinition(self.definition)
  if self.index < uint32(definition.getCount()):
    if self.activeChild == nil:
      let childDefinition = definition.get(self.index)
      let factory = self.component[].getEntity().getLevel().getBehaviorFactory()
      self.activeChild = childDefinition.createNode(factory, self, nil)
    let status = self.activeChild.tick()
    if int32(status) != 1:
      if int32(status) == 0:
        self.index = self.index + 1
        self.activeChild = nil
        return self.tick()
      self.activeChild = nil
      self.status = BehaviorStatus(2)
      return self.status
    status
  else:
    self.status = BehaviorStatus(0)
    self.status

proc getCount(self: SequenceBehaviorNode): int32 {.impl: "sequencebehaviornode_getCount".} =
  CompositeDefinition(self.definition).getCount()

proc initializeFromDefinition(self: SequenceBehaviorNode) {.impl: "sequencebehaviornode_initializeFromDefinition".} = discard

proc destruct(self: SequenceBehaviorNode) {.impl: "sequencebehaviornode_destruct".} =
  self.activeChild = nil
  BehaviorNode_destruct(self)
