import api

proc parseData(self: ColorDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "colordescription_parseData".} =
  var v = 0'i32
  parser.parse(doc, json, v, "value", 0, "The Palette Color value of the entity")
  self.value = uint8(v and 0xff)

proc destruct(self: ColorDescription) {.impl: "colordescription_destruct".} = discard
