import api

proc parseData(self: ItemControlDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "itemcontroldescription_parseData".} =
  parser.parse(doc, json, self.controlItems, "control_items", "List of items that can be used to control this entity")

proc destruct(self: ItemControlDescription) {.impl: "itemcontroldescription_destruct".} = discard
