import api

proc load(self: InverterDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "inverterdefinition_load".} =
  var tree = BehaviorDefinition(self).getTreeDefinition()
  self.child = DecoratorDefinition.decoratorLoadChildBehavior(json, factory, tree)
  destruct(tree)

proc destruct(self: InverterDefinition) {.impl: "inverterdefinition_destruct".} =
  DecoratorDefinition_destruct(self)
