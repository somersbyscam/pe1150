import api

proc parseData(self: SoundVolumeDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "soundvolumedescription_parseData".} =
  parser.parse(doc, json, self.value, "value", 1.0'f32, "The value of the volume the entity uses for sound effects")

proc destruct(self: SoundVolumeDescription) {.impl: "soundvolumedescription_destruct".} = discard
