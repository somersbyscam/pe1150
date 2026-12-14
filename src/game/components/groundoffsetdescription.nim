import api

proc parseData(self: GroundOffsetDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "groundoffsetdescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 0.0'f32, "The value of the entity's offset from the terrain, in blocks")

proc destruct(self: GroundOffsetDescription) {.impl: "groundoffsetdescription_destruct".} = discard
