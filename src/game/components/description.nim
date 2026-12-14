import api
import game/components/componentstypes

proc destruct(self: Description) {.impl: "description_destruct".} = discard

proc parseTrigger(T: typedesc[Description], json: var JsonValue, trigger: var DefinitionTrigger, name: cstring): bool {.impl: "description_parseTrigger".} =
  let v = json[$name]
  json.removeMember($name)
  trigger.filter.kind = dfkAllOf
  if v.isNull or not v.isObject:
    return false
  trigger.event = v["event"].asString("")
  trigger.target = v["target"].asString("self")
  if v.isMember("filters"):
    discard DefinitionFilter.parseFilters(v["filters"], trigger.filter.children)
  true

proc startParsing(self: Description, dst: var JsonValue, src: var JsonValue, name: cstring): bool {.impl: "description_startParsing".} =
  result = src.isMember($name)
  if result:
    dst = src[$name]
    src.removeMember($name)

proc parseData(self: Description, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "description_parseData".} = discard

proc parseDescription(self: Description, json: var JsonValue, name: cstring, parser: ParserInterface, doc: ptr DocumentationComponent): Description {.impl: "description_parseDescription".} =
  if not json.isMember($name):
    return nil
  var v = json[$name]
  json.removeMember($name)
  parser.addExample(doc)
  if v.isBool and not v.asBool(false):
    return nil
  self.parseData(v, parser, doc)
  self
