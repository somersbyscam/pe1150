import api
import game/components/componentstypes

proc parseData(self: EnvironmentSensorDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "environmentsensordescription_parseData".} =
  if not json.isArray:
    if json.isObject:
      self.parseEnvironment(json, parser, doc)
  else:
    for v in json:
      var entry = v
      self.parseEnvironment(entry, parser, doc)

proc parseEnvironment(self: EnvironmentSensorDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "environmentsensordescription_parseEnvironment".} =
  var t: DefinitionTrigger
  t.filter.environment.every.unk4 = 1.0
  t.filter.environment.every.unk8 = 0x1000000
  t.filter.environment.any.unk4 = 1.0
  t.filter.environment.any.unk8 = 0x1000000
  self.triggers.add t
  parser.parse(doc, json, self.triggers[self.triggers.len - 1], "on_environment", "The list of triggers that fire when the environment conditions match the given filter criteria.")

proc destruct(self: EnvironmentSensorDescription) {.impl: "environmentsensordescription_destruct".} = discard
