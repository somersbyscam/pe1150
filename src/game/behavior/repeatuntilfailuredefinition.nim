import api

proc load(self: RepeatUntilFailureDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "repeatuntilfailuredefinition_load".} =
  var tree = BehaviorDefinition(self).getTreeDefinition()
  self.child = DecoratorDefinition.decoratorLoadChildBehavior(json, factory, tree)
  destruct(tree)

proc destruct(self: RepeatUntilFailureDefinition) {.impl: "repeatuntilfailuredefinition_destruct".} =
  DecoratorDefinition_destruct(self)
