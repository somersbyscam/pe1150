import api

proc parseData(self: WalkAnimationSpeedDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "walkanimationspeeddescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 1.0'f32, "The higher the number, the faster the animation for walking plays. A value of 1.0 means normal speed, while 2.0 means twice as fast")

proc destruct(self: WalkAnimationSpeedDescription) {.impl: "walkanimationspeeddescription_destruct".} = discard
