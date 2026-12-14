import api
import game/components/componentstypes

proc get(self: DecoratorDefinition): BehaviorDefinition {.impl: "decoratordefinition_get".} = self.child

proc decoratorLoadChildBehavior(T: typedesc[DecoratorDefinition], json: JsonValue, factory: BehaviorFactory, tree: BehaviorTreeDefinitionPtr): BehaviorDefinition {.impl: "decoratordefinition_decoratorLoadChildBehavior".} =
  let child = json["child"]
  if not child.isNull and child.isObject and child.size == 1:
    let names = child.getMemberNames()

    var owner = tree
    result = factory.loadNodeDefinition(names[0], child, owner)

proc destruct(self: DecoratorDefinition) {.impl: "decoratordefinition_destruct".} =
  self.child = nil
  destruct(self.treeDefinition)
