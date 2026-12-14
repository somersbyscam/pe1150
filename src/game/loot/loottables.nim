import api
import game/components/componentstypes
import core/util/jsontext

proc lookupByName(self: var LootTables, name: string, packs: ResourcePackManager): LootTable {.impl: "loottables_lookupByName".} =
  let key = Util.toLower(name)
  threadMutexLock(addr self.mutex)
  defer: threadMutexUnlock(addr self.mutex)
  if self.tables.contains(key):
    return self.tables.getOrDefault(key)
  var root = jsonNull()
  var content = ""
  if packs.load(ResourceLocation(path: name, fileSystem: ResourceFileSystem(5), unk8: ""), content):
    discard jsonParse(content, root, true)
    result = newLootTable(key)
    result.deserialize(root)
    self.tables[key] = result
