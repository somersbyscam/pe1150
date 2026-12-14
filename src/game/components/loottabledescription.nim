import api

proc parseData(self: LootTableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "loottabledescription_parseData".} =
  parser.parse(doc, json, self.table, "table", "", "The path to the loot table, relative to the Behavior Pack's root")

proc destruct(self: LootTableDescription) {.impl: "loottabledescription_destruct".} = discard
