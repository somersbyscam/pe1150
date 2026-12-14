import api

proc parseData(self: TradeableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "tradeabledescription_parseData".} =
  parser.parse(doc, json, self.displayName, "display_name", "", "Name to be displayed while trading with this entity")
  parser.parse(doc, json, self.table, "table", "", "File path relative to the resource pack root for this entity's trades")

proc destruct(self: TradeableDescription) {.impl: "tradeabledescription_destruct".} = discard
