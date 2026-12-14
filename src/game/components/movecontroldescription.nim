import api

proc parseData(self: MoveControlDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "movecontroldescription_parseData".} =
  parser.parse(doc, json, self.maxTurn, "max_turn", 3e+01'f32, "The maximum number in degrees the mob can turn per tick.")

proc destruct(self: MoveControlDescription) {.impl: "movecontroldescription_destruct".} = discard
