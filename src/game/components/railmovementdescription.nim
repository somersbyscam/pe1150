import api

proc parseData(self: RailMovementDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "railmovementdescription_parseData".} =
  parser.parse(doc, json, self.maxSpeed, "max_speed", 0.4'f32, "Maximum speed that this entity will move at when on the rail")

proc destruct(self: RailMovementDescription) {.impl: "railmovementdescription_destruct".} = discard
