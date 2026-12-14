import api
import game/components/componentstypes

proc getCount(self: CompositeDefinition): int32 {.impl: "compositedefinition_getCount".} = int32(self.children.len)

proc get(self: CompositeDefinition, index: uint32): BehaviorDefinition {.impl: "compositedefinition_get".} = self.children[int(index)]

proc compositeLoadChildrenBehaviors(T: typedesc[CompositeDefinition], json: JsonValue, children: var seq[BehaviorDefinition], factory: BehaviorFactory, tree: BehaviorTreeDefinitionPtr) {.impl: "compositedefinition_compositeLoadChildrenBehaviors".} =
  let list = json["children"]
  if not list.isNull and list.isArray:
    for v in list:
      if v.isObject and v.size == 1:
        let names = v.getMemberNames()

        var owner = tree
        let child = factory.loadNodeDefinition(names[0], v, owner)
        if child != nil:
          children.add child

proc destruct(self: CompositeDefinition) {.impl: "compositedefinition_destruct".} =
  self.children.setLen(0)
  destruct(self.treeDefinition)
