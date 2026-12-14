import api

proc construct(self: BehaviorTreeDefinition, name: string) {.impl: "behaviortreedefinition_construct".} =
  self.name = name
  self.stringInput = ""
  self.root = nil

proc getName(self: BehaviorTreeDefinition): string {.impl: "behaviortreedefinition_getName".} = self.name

proc getRoot(self: BehaviorTreeDefinition): BehaviorDefinition {.impl: "behaviortreedefinition_getRoot".} = self.root

proc getStringInput(self: BehaviorTreeDefinition): string {.impl: "behaviortreedefinition_getStringInput".} = self.stringInput
