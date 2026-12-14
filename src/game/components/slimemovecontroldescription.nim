import api

proc parseData(self: SlimeMoveControlDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "slimemovecontroldescription_parseData".} =
  parser.parse(doc, json, self.maxTurn, "max_turn", 3e+01'f32, "The maximum number in degrees the mob can turn per tick.")
  parser.parse(doc, json, self.jumpDelay, "jump_delay", "Delay after landing when using the slime move control.")

proc destruct(self: SlimeMoveControlDescription) {.impl: "slimemovecontroldescription_destruct".} = discard
