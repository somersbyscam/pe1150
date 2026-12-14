import api

proc parseData(self: EquipmentTableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "equipmenttabledescription_parseData".} =
  parser.parse(doc, json, self.table, "table", "", "The path to the equipment table, relative to the Behavior Pack's root")

proc destruct(self: EquipmentTableDescription) {.impl: "equipmenttabledescription_destruct".} = discard
