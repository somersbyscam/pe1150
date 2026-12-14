import api
import game/components/componentstypes
import core/util/coreutiljson

proc loadEvent(T: typedesc[DefinitionEventLoader], json: JsonValue): DefinitionEvent {.impl: "definitioneventloader_loadEvent".} =
  var json = json
  result = initDefinitionEvent()
  let randomize = json["randomize"]
  let sequence = json["sequence"]
  if not randomize.isNull:
    result = DefinitionEventLoader.loadCollection(randomize)
    if result.children.len != 0:
      result.unk70 = 2
  elif not sequence.isNull:
    result = DefinitionEventLoader.loadCollection(sequence)
    if result.children.len != 0:
      result.unk70 = 1
  elif not json.isNull:
    result.unk70 = 0
    block:
      var m = initJsonUtilScopeMarker("add")
      if not json.isNull and json.isMember("add"):
        let v = json["add"]
        if not v.isNull:
          discard JsonUtil.parseStrings(v["component_groups"], result.modifier.addGroups)
      destruct(m)
    block:
      var m = initJsonUtilScopeMarker("remove")
      if not json.isNull and json.isMember("remove"):
        let v = json["remove"]
        if not v.isNull:
          discard JsonUtil.parseStrings(v["component_groups"], result.modifier.removeGroups)
      destruct(m)
  result.probability = abs(json["weight"].asFloat(result.probability))
  result.filter.kind = dfkAllOf
  block:
    var m = initJsonUtilScopeMarker("filters")
    if not json.isNull and json.isMember("filters"):
      discard DefinitionFilter.parseFilters(json["filters"], result.filter.children)
    destruct(m)

proc loadCollection(T: typedesc[DefinitionEventLoader], json: JsonValue): DefinitionEvent {.impl: "definitioneventloader_loadCollection".} =
  result = initDefinitionEvent()
  if json.isArray:
    for v in json:
      if v.isObject:
        let ev = DefinitionEventLoader.loadEvent(v)
        if ev.unk70 != 3:
          result.children.add ev
