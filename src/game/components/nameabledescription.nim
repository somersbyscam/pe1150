import api
import game/components/componentstypes

proc construct(self: NameableDescription) {.impl: "nameabledescription_construct".} =
  self.defaultTrigger.filter.environment.every.unk4 = 1.0
  self.defaultTrigger.filter.environment.every.unk8 = 0x1000000
  self.defaultTrigger.filter.environment.any.unk4 = 1.0
  self.defaultTrigger.filter.environment.any.unk8 = 0x1000000
  self.alwaysShow = false
  self.allowNameTagRenaming = true

proc destruct(self: NameableDescription) {.impl: "nameabledescription_destruct".} = discard

proc parseComponent(self: NameableDescription, json: var JsonValue, name: cstring, docText: cstring, parser: ParserInterface): NameableDescription {.impl: "nameabledescription_parseComponent".} =
  var local = jsonNull()
  let doc = parser.addComponent(name, docText)
  if not self.startParsing(local, json, name):
    return nil
  self.nameActions.setLen(0)
  var actions = jsonNull()
  parser.parse(doc, local, actions, "name_actions", "Describes the special names for this entity and the events to call when the entity acquires those names")
  if not actions.isNull:
    if not actions.isObject:
      if actions.isArray:
        for v in actions:
          var entry = v
          self.parseNameActions(entry, parser, doc)
    else:
      self.parseNameActions(actions, parser, doc)
  parser.parse(doc, local, self.defaultTrigger, "default_trigger", "INSERT DOCUMENTATION HERE")
  parser.parse(doc, local, self.alwaysShow, "alwaysShow", false, "If true, the name will always be shown")
  parser.parse(doc, local, self.allowNameTagRenaming, "allowNameTagRenaming", true, "If true, this entity can be renamed with name tags")
  self

proc parseNameActions(self: NameableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "nameabledescription_parseNameActions".} =
  var action: NameAction
  construct(action)
  var onNamed = DefinitionTrigger(event: action.unkc, target: action.unk10, filter: action.filter)
  parser.parse(doc, json, onNamed, "on_named", "Event to be called when this entity acquires the name specified in 'name_filter'")
  parser.parse(doc, json, action.names, "name_filter", "List of special names that will cause the events defined in 'on_named' to fire")
  action.unkc = onNamed.event
  action.unk10 = onNamed.target
  action.filter = onNamed.filter
  self.nameActions.add(action)
