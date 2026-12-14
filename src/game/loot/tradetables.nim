import api
import game/components/componentstypes
import core/util/jsontext

proc reload(self: var TradeTables, level: Level) {.impl: "tradetables_reload".} =
  let packs = level.getServerResourcePackManager()
  if packs == nil:
    return
  self.tables.clear()
  let group = level.getEntityDefinitions()

  for wrapper in group.templates.values:
    for definition in wrapper.definitions.values:
      let path = definition.tradeTable.table
      if path.len != 0:
        var table = TradeTable(name: path)
        var root = JsonValue(kind: jvNull)
        var content = ""
        if packs.load(ResourceLocation(path: path, fileSystem: ResourceFileSystem(0), unk8: ""), content) and
            jsonParse(content, root, true):
          discard GlobalScope.parseAllTradeJson(table.tiers, root)
        if table.tiers.len != 0:
          self.tables[path] = table

proc fetchTable(self: var TradeTables, name: string): TradeTable {.impl: "tradetables_fetchTable".} =
  self.tables.getOrDefault(name)
