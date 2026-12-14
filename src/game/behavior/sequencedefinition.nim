import api

proc load(self: SequenceDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "sequencedefinition_load".} =
  var tree = BehaviorDefinition(self).getTreeDefinition()
  CompositeDefinition.compositeLoadChildrenBehaviors(json, self.children, factory, tree)
  destruct(tree)

proc destruct(self: SequenceDefinition) {.impl: "sequencedefinition_destruct".} =
  CompositeDefinition_destruct(self)
