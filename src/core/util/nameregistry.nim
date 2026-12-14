import api

proc construct(self: var NameRegistry, a0: bool) {.impl: "nameregistry_construct".} =
  self.names = initHashMap[string, int16](10)
  self.nextId = 0
  self.flag = a0
  self.names.emplace("no_binding", -1'i16)

proc registerName(self: var NameRegistry, name: string) {.impl: "nameregistry_registerName".} =
  if name notin self.names:
    let id = self.nextId
    self.nextId = id + 1
    self.names.emplace(name, id)

proc hasEntry(self: NameRegistry, name: string): bool {.impl: "nameregistry_hasEntry".} =
  name in self.names

proc getNameId(self: var NameRegistry, name: string): int16 {.impl: "nameregistry_getNameId".} =
  if name notin self.names:
    let id = self.nextId
    self.nextId = id + 1
    self.names.emplace(name, id)
  self.names.getOrDefault(name, -1'i16)

proc findKeyForNameId(self: NameRegistry, id: int16): seq[string] {.impl: "nameregistry_findKeyForNameId".} =
  var node = self.names.firstNode()
  while node != 0:
    if self.names.nodeVal(node) == id:
      result.add self.names.nodeKey(node)
    node = self.names.nextNode(node)
