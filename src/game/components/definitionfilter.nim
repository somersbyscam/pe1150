import api
import game/components/componentstypes
import core/util/coreutiljson

proc destruct(self: var DefinitionFilter) {.impl: "definitionfilter_destruct".} = discard

proc construct(self: var DefinitionFilter, other: DefinitionFilter) {.impl: "definitionfilter_construct".} = self = other

proc assign(self: var DefinitionFilter, other: var DefinitionFilter) {.impl: "definitionfilter_assign".} =
  self = move(other)

proc construct2(self: var DefinitionFilter, other: var DefinitionFilter) {.impl: "definitionfilter_construct2".} =
  self = move(other)

proc evaluate(self: DefinitionFilter, entity: Entity, params: VariantParameterList): bool {.impl: "definitionfilter_evaluate".} =
  case self.kind
  of dfkAnyOf:
    for c in self.children:
      if c.evaluate(entity, params):
        return true
    false
  of dfkAllOf:
    for c in self.children:
      if not c.evaluate(entity, params):
        return false
    true
  of dfkLeaf:
    if self.predicate == nil:
      return true
    var other = entity
    if self.target.len != 0:
      if not params.hasParameter(self.target):
        return false
      other = params.getEntityParameter(self.target)
    cast[DefinitionFilterPredicate](self.predicate)(self, entity, other, params)

proc findConditionPredicate(self: var DefinitionFilter, name: string) {.impl: "definitionfilter_findConditionPredicate".} =
  let e = definitionFilterPredicates.getPtr(name)
  if e != nil:
    self.target = e[][0]
    self.predicate = e[][1]

proc construct(self: var DefinitionFilter, name: string, value: string) {.impl: "definitionfilter_constructV2".} =
  self = DefinitionFilter()
  self.environment.every.unk4 = 1.0
  self.environment.every.unk8 = 0x1000000
  self.environment.any.unk4 = 1.0
  self.environment.any.unk8 = 0x1000000
  self.findConditionPredicate(name)
  self.kind = dfkLeaf
  self.values.add value

proc construct(self: var DefinitionFilter, name: string, value: bool) {.impl: "definitionfilter_constructV3".} =
  self = DefinitionFilter()
  self.environment.every.unk4 = 1.0
  self.environment.every.unk8 = 0x1000000
  self.environment.any.unk4 = 1.0
  self.environment.any.unk8 = 0x1000000
  self.findConditionPredicate(name)
  self.kind = dfkLeaf
  self.boolValue = value

proc parseFilters(T: typedesc[DefinitionFilter], json: JsonValue, filters: var seq[DefinitionFilter]): bool {.impl: "definitionfilter_parseFilters".} =
  var count = 0
  for name in json.getMemberNames():
    var outer = initJsonUtilScopeMarker(name)
    var found = false
    var entry: (string, pointer)
    let e = definitionFilterPredicates.getPtr(name)
    if e != nil:
      found = true
      entry = e[]
    if not found:
      JsonUtil.warningMessage("Filter does not exist and will not be evaluated.")
    else:
      var f = DefinitionFilter()
      f.environment.every.unk4 = 1.0
      f.environment.every.unk8 = 0x1000000
      f.environment.any.unk4 = 1.0
      f.environment.any.unk8 = 0x1000000
      f.target = entry[0]
      f.predicate = entry[1]
      f.kind = dfkLeaf
      var inner = initJsonUtilScopeMarker(name)
      if not json.isNull and json.isMember(name):
        let value = json[name]
        inc count
        let parser = ParserInterface.parser
        let doc = cast[ptr DocumentationComponent](parser.getFilters())
        if name == "any_of":
          f.kind = dfkAnyOf
          discard DefinitionFilter.parseFilters(value, f.children)
        elif name == "all_of":
          f.kind = dfkAllOf
          discard DefinitionFilter.parseFilters(value, f.children)
        elif name == "with_environment_any":
          parser.parse(doc, json, f.environment, EnvironmentFilterOperation(1), "with_environment_any", "",
            "Return true if any of the environmental conditions listed exist in the owning entity's surroundings.")
        elif name == "with_environment_every":
          parser.parse(doc, json, f.environment, EnvironmentFilterOperation(0), "with_environment_every", "",
            "Return true if all of the environmental conditions listed exist in the owning entity's surroundings.")
        elif name == "without_environment_any":
          parser.parse(doc, json, f.environment, EnvironmentFilterOperation(1), "without_environment_any", "",
            "Return true if any of the environmental conditions listed do not exist in the owning entity's surroundings.")
        elif name == "without_environment_every":
          parser.parse(doc, json, f.environment, EnvironmentFilterOperation(0), "without_environment_every", "",
            "Return true if all of the environmental conditions listed do not exist in the owning entity's surroundings.")
        elif value.isBool:
          f.boolValue = value.asBool(false)
        elif value.isInt:
          f.intValue = value.asInt(0)
        else:
          discard JsonUtil.parseStrings(value, f.values)
      destruct(inner)
      filters.add f
    destruct(outer)
  count != 0
