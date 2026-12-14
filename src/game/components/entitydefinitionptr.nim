import api

proc construct(self: var EntityDefinitionPtr) {.impl: "entitydefinitionptr_construct".} =
  self.group = nil
  self.def = nil

proc construct(self: var EntityDefinitionPtr, group: EntityDefinitionGroup, def: EntityDefinition) {.impl: "entitydefinitionptr_constructV2".} =
  self.group = group
  self.def = def
  group.addRef(self)

proc onGroupReloaded(self: var EntityDefinitionPtr) {.impl: "entitydefinitionptr_onGroupReloaded".} = discard

proc construct(self: var EntityDefinitionPtr, other: var EntityDefinitionPtr) {.impl: "entitydefinitionptr_constructV3".} =
  self.group = other.group
  self.def = other.def
  if other.group != nil:
    other.group.removeRef(other)
    other.group = nil
  other.def = nil
  if self.group != nil:
    self.group.addRef(self)

proc move(self: var EntityDefinitionPtr, other: var EntityDefinitionPtr) {.impl: "entitydefinitionptr_move".} =
  self.group = other.group
  self.def = other.def
  if other.group != nil:
    other.group.removeRef(other)
    other.group = nil
  other.def = nil
  if self.group != nil:
    self.group.addRef(self)

proc assign(self: var EntityDefinitionPtr, other: var EntityDefinitionPtr): var EntityDefinitionPtr {.impl: "entitydefinitionptr_assign".} =
  self.group = other.group
  self.def = other.def
  if other.group != nil:
    other.group.removeRef(other)
    other.group = nil
  other.def = nil
  if self.group != nil:
    self.group.addRef(self)
  self

proc construct2(self: var EntityDefinitionPtr, other: EntityDefinitionPtr) {.impl: "entitydefinitionptr_construct2".} =
  self.group = other.group
  self.def = other.def
  if self.group != nil:
    self.group.addRef(self)

proc assign2(self: var EntityDefinitionPtr, other: EntityDefinitionPtr): var EntityDefinitionPtr {.impl: "entitydefinitionptr_assign2".} =
  if self.group != nil:
    self.group.removeRef(self)
    self.group = nil
  self.def = nil
  self.group = other.group
  self.def = other.def
  if self.group != nil:
    self.group.addRef(self)
  self

proc deref(self: var EntityDefinitionPtr) {.impl: "entitydefinitionptr_deref".} =
  if self.group != nil:
    self.group.removeRef(self)
  self.group = nil
  self.def = nil

proc destruct(self: var EntityDefinitionPtr) {.impl: "entitydefinitionptr_destruct".} =
  if self.group != nil:
    self.group.removeRef(self)
  self.group = nil
  self.def = nil
