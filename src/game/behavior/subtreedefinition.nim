import api
import game/components/componentstypes

proc addDataItem(self: SubtreeDefinition, value: JsonValue) =
  if not value.isString:
    if value.isObject and value.isMember("to") and value.isMember("from"):
      let source = value["from"].asString("")
      let target = value["to"].asString("")
      self.dataItems.add (source, target)
  else:
    let name = value.asString("")
    self.dataItems.add (name, name)

proc load(self: SubtreeDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "subtreedefinition_load".} =
  self.subtreeId = json["subtree_id"].asString("")
  let items = json["data_items"]
  if not items.isNull:
    if not items.isObject and not items.isString:
      if items.isArray:
        for v in items:
          self.addDataItem(v)
    else:
      self.addDataItem(items)

proc destruct(self: SubtreeDefinition) {.impl: "subtreedefinition_destruct".} =
  BehaviorDefinition_destruct(self)
