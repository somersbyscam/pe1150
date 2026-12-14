import api

proc construct(self: var Attribute, name: string, mode: RedefinitionMode, syncable: bool) {.impl: "attribute_construct".} =
  self.redefinitionMode = mode
  self.syncable = syncable
  self.name = name
  AttributeCollection.instance()[].addAttribute(name, addr self)

proc getName(self: Attribute): string {.impl: "attribute_getName".} =
  self.name

proc isClientSyncable(self: Attribute): bool {.impl: "attribute_isClientSyncable".} =
  self.syncable

proc getRedefinitionMode(self: Attribute): RedefinitionMode {.impl: "attribute_getRedefinitionMode".} =
  self.redefinitionMode

proc getByName(T: typedesc[Attribute], name: string): ptr Attribute {.impl: "attribute_getByName".} =
  let coll = AttributeCollection.instance()
  if name in coll[].attributes:
    return coll[].attributes.getOrDefault(name, nil)

  for a in coll[].attributes.values:
    return a
  nil

proc destruct(self: var Attribute) {.impl: "attribute_destruct".} =
  discard
