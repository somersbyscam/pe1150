import api

proc parseData(self: FlyingSpeedDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "flyingspeeddescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 0.02'f32, "Flying speed in blocks per tick")

proc destruct(self: FlyingSpeedDescription) {.impl: "flyingspeeddescription_destruct".} = discard
