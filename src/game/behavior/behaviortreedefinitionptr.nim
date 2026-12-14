import api

proc construct(self: var BehaviorTreeDefinitionPtr) {.impl: "behaviortreedefinitionptr_construct".} =
  self.group = nil
  self.def = nil

proc construct(self: var BehaviorTreeDefinitionPtr, group: var BehaviorTreeGroup, def: BehaviorTreeDefinition) {.impl: "behaviortreedefinitionptr_constructV2".} =
  self.group = addr group
  self.def = def
  group.addRef(self)

proc construct(self: var BehaviorTreeDefinitionPtr, other: var BehaviorTreeDefinitionPtr) {.impl: "behaviortreedefinitionptr_constructV3".} =
  self.group = other.group
  self.def = other.def
  if other.group != nil:
    other.group[].removeRef(other)
  other.group = nil
  other.def = nil
  if self.group != nil:
    self.group[].addRef(self)

proc move(self: var BehaviorTreeDefinitionPtr, other: var BehaviorTreeDefinitionPtr) {.impl: "behaviortreedefinitionptr_move".} =
  self.group = other.group
  self.def = other.def
  if other.group != nil:
    other.group[].removeRef(other)
    other.group = nil
  other.def = nil
  if self.group != nil:
    self.group[].addRef(self)

proc construct2(self: var BehaviorTreeDefinitionPtr, other: BehaviorTreeDefinitionPtr) {.impl: "behaviortreedefinitionptr_construct2".} =
  self.group = other.group
  self.def = other.def
  if self.group != nil:
    self.group[].addRef(self)

proc destruct(self: var BehaviorTreeDefinitionPtr) {.impl: "behaviortreedefinitionptr_destruct".} =
  if self.group != nil:
    self.group[].removeRef(self)
  self.group = nil
  self.def = nil

proc deref(self: var BehaviorTreeDefinitionPtr) {.impl: "behaviortreedefinitionptr_deref".} =
  if self.group != nil:
    self.group[].removeRef(self)
  self.group = nil
  self.def = nil

proc assign(self: var BehaviorTreeDefinitionPtr, other: var BehaviorTreeDefinitionPtr): var BehaviorTreeDefinitionPtr {.impl: "behaviortreedefinitionptr_assign".} =
  self.group = other.group
  self.def = other.def
  if other.group != nil:
    other.group[].removeRef(other)
    other.group = nil
  other.def = nil
  if self.group != nil:
    self.group[].addRef(self)
  self

proc assign2(self: var BehaviorTreeDefinitionPtr, other: BehaviorTreeDefinitionPtr): var BehaviorTreeDefinitionPtr {.impl: "behaviortreedefinitionptr_assign2".} =
  if self.group != nil:
    self.group[].removeRef(self)
    self.group = nil
  self.def = nil
  self.group = other.group
  self.def = other.def
  if self.group != nil:
    self.group[].addRef(self)
  self
