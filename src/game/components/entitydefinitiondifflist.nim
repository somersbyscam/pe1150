import api
import game/components/componentstypes

proc construct(self: var EntityDefinitionDiffList, group: EntityDefinitionGroup) {.impl: "entitydefinitiondifflist_construct".} =
  self.group = group
  self.definitionStack = @[]
  self.changed = false
  self.changedDescription = new EntityDefinitionDescriptor
  construct(self.changedDescription[])

proc addDefinition(self: var EntityDefinitionDiffList, name: string) {.impl: "entitydefinitiondifflist_addDefinition".} =
  if self.definitionStack.len != 0:
    var p = self.group.tryGetDefinitionGroup(self.definitionStack[0][1].def.identifier.id, name)
    if p.def != nil:
      self.addDefinition(p)
    destruct(p)

proc addDefinition(self: var EntityDefinitionDiffList, def: var EntityDefinitionPtr) {.impl: "entitydefinitiondifflist_addDefinitionV2".} =
  discard self.changedDescription[].combine(def.def.descriptor)
  self.definitionStack.add (true, EntityDefinitionPtr())
  construct2(self.definitionStack[self.definitionStack.len - 1][1], def)
  self.updateStack()
  self.changed = true

proc updateStack(self: var EntityDefinitionDiffList) {.impl: "entitydefinitiondifflist_updateStack".} =
  if self.definitionStack.len == 0:
    return
  if self.definitionStack.len > 2:
    var i = self.definitionStack.len - 1
    while true:
      let cur = i
      var desc: EntityDefinitionDescriptor
      construct(desc)
      for k in cur ..< self.definitionStack.len:
        discard desc.combine(self.definitionStack[k][1].def.descriptor)
      if desc.contains(self.definitionStack[cur - 1][1].def.descriptor):
        self.definitionStack.delete(cur - 1)
        self.changed = true
      i = cur - 1
      if not (1 < cur - 1):
        break
    var j = self.definitionStack.len - 1
    if j > 1:
      while true:
        let st = j
        if not self.definitionStack[st][0]:
          var drop = not self.definitionStack[st][1].def.descriptor.overlaps(self.definitionStack[st - 1][1].def.descriptor)
          if drop:
            for k in countdown(st - 2, 1):
              if self.definitionStack[st][1].def.descriptor.overlaps(self.definitionStack[k][1].def.descriptor):
                drop = false
                break
          if drop:
            self.definitionStack.delete(st)
        j = st - 1
        if j < 2:
          break

proc removeDefinition(self: var EntityDefinitionDiffList, name: string) {.impl: "entitydefinitiondifflist_removeDefinition".} =
  if self.definitionStack.len != 0:
    var p = self.group.tryGetDefinitionGroup(self.definitionStack[0][1].def.identifier.id, name)
    if p.def != nil:
      self.removeDefinition(p)
    destruct(p)

proc removeDefinition(self: var EntityDefinitionDiffList, def: var EntityDefinitionPtr) {.impl: "entitydefinitiondifflist_removeDefinitionV2".} =
  discard self.changedDescription[].combine(def.def.descriptor)
  self.definitionStack.add (false, EntityDefinitionPtr())
  construct2(self.definitionStack[self.definitionStack.len - 1][1], def)
  self.updateStack()
  self.changed = true

proc hasDefinition(self: EntityDefinitionDiffList, name: string): bool {.impl: "entitydefinitiondifflist_hasDefinition".} =
  if self.definitionStack.len != 0:
    var p = self.group.tryGetDefinitionGroup(self.definitionStack[0][1].def.identifier.id, name)
    let found = p.def != nil
    destruct(p)
    if found:
      return true
  false

proc clearDefinitions(self: var EntityDefinitionDiffList) {.impl: "entitydefinitiondifflist_clearDefinitions".} =
  for i in 0 ..< self.definitionStack.len:
    destruct(self.definitionStack[i][1])
  self.definitionStack.setLen(0)
  var d: EntityDefinitionDescriptor
  construct(d)
  discard assign(self.changedDescription[], d)

proc clearChangedDescription(self: var EntityDefinitionDiffList) {.impl: "entitydefinitiondifflist_clearChangedDescription".} =
  var d: EntityDefinitionDescriptor
  construct(d)
  discard assign(self.changedDescription[], d)

proc getDefinitionStack(self: EntityDefinitionDiffList): lent seq[(bool, EntityDefinitionPtr)] {.impl: "entitydefinitiondifflist_getDefinitionStack".} = self.definitionStack

proc setDefinitionStack(self: var EntityDefinitionDiffList, stack: var seq[(bool, EntityDefinitionPtr)]) {.impl: "entitydefinitiondifflist_setDefinitionStack".} =
  self.definitionStack = stack
  self.changed = true
  var d: EntityDefinitionDescriptor
  construct(d)
  for i in 0 ..< self.definitionStack.len:
    discard d.combine(self.definitionStack[i][1].def.descriptor)
  discard assign(self.changedDescription[], d)

proc buildAdditiveDescriptionFrom(self: EntityDefinitionDiffList, first: uint32, last: uint32): EntityDefinitionDescriptor {.impl: "entitydefinitiondifflist_buildAdditiveDescriptionFrom".} =
  construct(result)
  var i = first
  while i < last:
    if uint32(self.definitionStack.len) <= i:
      return
    discard result.combine(self.definitionStack[int(i)][1].def.descriptor)
    inc i

proc getDescription(self: var EntityDefinitionDiffList, changed: bool): ref EntityDefinitionDescriptor {.impl: "entitydefinitiondifflist_getDescription".} =
  self.changed = changed
  let count = uint32(self.definitionStack.len)
  result = self.getDescriptionFrom(0, count)
  if self.definitionStack.len != 0:
    result[].identifier.id = self.definitionStack[0][1].def.identifier.id

proc getDescriptionFrom(self: EntityDefinitionDiffList, first: uint32, last: uint32): ref EntityDefinitionDescriptor {.impl: "entitydefinitiondifflist_getDescriptionFrom".} =
  var d: EntityDefinitionDescriptor
  construct(d)
  var i = first
  while i < last:
    if uint32(self.definitionStack.len) <= i:
      break
    if not self.definitionStack[int(i)][0]:
      discard d.subtract(self.definitionStack[int(i)][1].def.descriptor)
    else:
      discard d.combine(self.definitionStack[int(i)][1].def.descriptor)
    inc i
  new(result)
  result[] = d

proc getChangedDescription(self: var EntityDefinitionDiffList): ref EntityDefinitionDescriptor {.impl: "entitydefinitiondifflist_getChangedDescription".} = self.changedDescription

proc hasChanged(self: EntityDefinitionDiffList): bool {.impl: "entitydefinitiondifflist_hasChanged".} = self.changed

proc size(self: EntityDefinitionDiffList): int32 {.impl: "entitydefinitiondifflist_size".} = int32(self.definitionStack.len)

proc definitionListToString(self: EntityDefinitionDiffList): string {.impl: "entitydefinitiondifflist_definitionListToString".} =
  for i in 0 ..< self.definitionStack.len:
    let e = self.definitionStack[i]
    result.add (if e[0]: "<+" else: "<-")
    result.add e[1].def.identifier.id
    result.add ">"

proc buildDescriptionFrom(self: EntityDefinitionDiffList, first: uint32, last: uint32): EntityDefinitionDescriptor {.impl: "entitydefinitiondifflist_buildDescriptionFrom".} =
  construct(result)
  var i = first
  while i < last:
    if uint32(self.definitionStack.len) <= i:
      return
    if not self.definitionStack[int(i)][0]:
      discard result.subtract(self.definitionStack[int(i)][1].def.descriptor)
    else:
      discard result.combine(self.definitionStack[int(i)][1].def.descriptor)
    inc i
