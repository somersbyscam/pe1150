import api

proc load(self: SelectorDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "selectordefinition_load".} =
  var tree = BehaviorDefinition(self).getTreeDefinition()
  CompositeDefinition.compositeLoadChildrenBehaviors(json, self.children, factory, tree)
  destruct(tree)

proc destruct(self: SelectorDefinition) {.impl: "selectordefinition_destruct".} =
  CompositeDefinition_destruct(self)
