import api
import behaviortypes

proc construct(self: SubtreeNode) {.impl: "subtreenode_construct".} =
  construct(BehaviorNode(self))
  construct(self.subtree)
  self.root = nil
  self.data = BehaviorData()

proc tick(self: SubtreeNode): BehaviorStatus {.impl: "subtreenode_tick".} =
  if int32(self.status) != 1:
    return self.status
  if self.root.isNil:

    self.status = BehaviorStatus(3)
    return BehaviorStatus(3)
  self.status = self.root.tick()
  if int32(self.status) != 1:
    self.root = nil
  self.status

proc initializeFromDefinition(self: SubtreeNode) {.impl: "subtreenode_initializeFromDefinition".} =
  self.behaviorData = addr self.data
  let def = SubtreeDefinition(self.definition)
  let entity = self.component[].getEntity()
  let level = entity.getLevel()
  var found = level.getBehaviorTreeGroup()[].tryGetDefinition(def.subtreeId)
  discard assign(self.subtree, found)
  if self.subtree.def.isNil:
    self.status = BehaviorStatus(3)

  else:
    let root = self.subtree.def.getRoot()
    self.root = root.createNode(level.getBehaviorFactory(), self, nil)
    for item in def.dataItems:
      self.data.copyData(item[0], item[1], self.parent.getBehaviorData()[])

proc destruct(self: SubtreeNode) {.impl: "subtreenode_destruct".} =
  self.data.stack.setLen(0)
  self.data.data.clear()
  self.root = nil
  destruct(self.subtree)
  BehaviorNode_destruct(self)
