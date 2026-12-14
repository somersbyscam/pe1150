import api
import game/components/componentstypes

template pair(D, N, makeNode: untyped) =
  self.registerNodePair(D, proc (): BehaviorDefinition {.closure, raises: [].} = N(),
    proc (): BehaviorNode {.closure, raises: [].} = makeNode)

proc construct(self: BehaviorFactory) {.impl: "behaviorfactory_construct".} = self.initNodes()

proc initNodes(self: BehaviorFactory) {.impl: "behaviorfactory_initNodes".} =
  pair("minecraft:sequence", SequenceDefinition, newSequenceBehaviorNode())
  pair("minecraft:selector", SelectorDefinition, newSelectorBehaviorNode())
  pair("minecraft:subtree", SubtreeDefinition, newSubtreeNode())
  pair("minecraft:repeat_until_success", RepeatUntilSuccessDefinition, newRepeatUntilSuccessNode())
  pair("minecraft:repeat_until_failure", RepeatUntilFailureDefinition, newRepeatUntilFailureNode())
  pair("minecraft:inverter", InverterDefinition, newInverterNode())
  pair("minecraft:activate_tool", ActivateToolDefinition, newActivateToolNode())
  pair("minecraft:break_block", BreakBlockDefinition, newBreakBlockNode())
  pair("minecraft:find_block", FindBlockDefinition, newFindBlockNode())
  pair("minecraft:fly", FlyDefinition, newFlyNode())
  pair("minecraft:get_interaction_position_for_block", GetInteractionPositionForBlockDefinition, newGetInteractionPositionForBlockNode())
  pair("minecraft:look_at", LookAtBlockDefinition, newLookAtBlockNode())
  pair("minecraft:move", MoveDefinition, newMoveNode())
  pair("minecraft:move_to", MoveToDefinition, newMoveToNode())
  pair("minecraft:place_block", PlaceBlockDefinition, newPlaceBlockNode())

proc registerNodePair(self: BehaviorFactory, name: string, makeDefinition: proc (): BehaviorDefinition {.closure, raises: [].}, makeNode: proc (): BehaviorNode {.closure, raises: [].}) {.impl: "behaviorfactory_registerNodePair".} =
  self.nodes[name] = (makeDefinition, makeNode)

proc tryGetDefinition(self: BehaviorFactory, name: string): BehaviorDefinition {.impl: "behaviorfactory_tryGetDefinition".} =
  let e = self.nodes.getPtr(name)
  if e != nil:
    result = e[][0]()
    result.name = name

proc tryGetNode(self: BehaviorFactory, name: string): BehaviorNode {.impl: "behaviorfactory_tryGetNode".} =
  let e = self.nodes.getPtr(name)
  if e != nil:
    result = e[][1]()

proc loadNodeDefinition(self: BehaviorFactory, name: string, json: JsonValue, tree: var BehaviorTreeDefinitionPtr): BehaviorDefinition {.impl: "behaviorfactory_loadNodeDefinition".} =
  let e = self.nodes.getPtr(name)
  if e != nil:
    let def = e[][0]()
    def.name = name
    if def != nil:
      discard assign2(def.treeDefinition, tree)
      def.load(json[name], self)
    return def
  nil
