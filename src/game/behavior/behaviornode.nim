import api

proc destruct(self: BehaviorNode) {.impl: "behaviornode_destruct".} = destruct(self.treeDefinition)

proc construct(self: BehaviorNode) {.impl: "behaviornode_construct".} =
  construct(self.treeDefinition)
  self.definition = nil
  self.parent = nil
  self.component = nil
  self.behaviorData = nil
  self.status = BehaviorStatus(1)

proc getStatus(self: BehaviorNode): BehaviorStatus {.impl: "behaviornode_getStatus".} = self.status

proc setComponent(self: BehaviorNode, component: ptr BehaviorComponent) {.impl: "behaviornode_setComponent".} = self.component = component

proc getBehaviorData(self: BehaviorNode): ptr BehaviorData {.impl: "behaviornode_getBehaviorData".} = self.behaviorData
