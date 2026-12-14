import api

proc createNode(self: BehaviorDefinition, factory: BehaviorFactory, parent: BehaviorNode, data: ptr BehaviorData): BehaviorNode {.impl: "behaviordefinition_createNode".} =
  let node = factory.tryGetNode(self.name)
  if node != nil:
    node.definition = self
    discard assign2(node.treeDefinition, self.treeDefinition)
    node.parent = parent
    if parent != nil:
      node.component = parent.component
      node.behaviorData = parent.behaviorData
    if data != nil:
      node.behaviorData = data
    node.initializeFromDefinition()
  node

proc getName(self: BehaviorDefinition): string {.impl: "behaviordefinition_getName".} = self.name

proc getTreeDefinition(self: BehaviorDefinition): BehaviorTreeDefinitionPtr {.impl: "behaviordefinition_getTreeDefinition".} = construct2(result, self.treeDefinition)

proc destruct(self: BehaviorDefinition) {.impl: "behaviordefinition_destruct".} = destruct(self.treeDefinition)
