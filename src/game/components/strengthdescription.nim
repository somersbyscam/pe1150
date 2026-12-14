import api
import game/components/componentstypes

proc parseData(self: StrengthDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "strengthdescription_parseData".} =
  self.value = json["value"].asInt(1)
  self.max = json["max"].asInt(5)

proc destruct(self: StrengthDescription) {.impl: "strengthdescription_destruct".} = discard
