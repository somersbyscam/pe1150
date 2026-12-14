import api

proc parseData(self: AmbientSoundIntervalDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "ambientsoundintervaldescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 8.0'f32, "Time in seconds before the entity plays its ambient sound again")

proc destruct(self: AmbientSoundIntervalDescription) {.impl: "ambientsoundintervaldescription_destruct".} = discard
