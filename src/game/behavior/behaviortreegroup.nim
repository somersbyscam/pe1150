import api
import game/components/componentstypes
import core/util/jsontext

proc construct(self: var BehaviorTreeGroup, resourcePackManager: ResourcePackManager, factory: BehaviorFactory) {.impl: "behaviortreegroup_construct".} =
  self.resourcePackManager = resourcePackManager
  self.factory = factory

proc destruct(self: var BehaviorTreeGroup) {.impl: "behaviortreegroup_destruct".} =
  for p in self.refs:
    p[].group = nil
    p[].def = nil
  self.refs.clear()
  self.definitions.clear()

proc tryGetDefinition(self: var BehaviorTreeGroup, name: string): BehaviorTreeDefinitionPtr {.impl: "behaviortreegroup_tryGetDefinition".} =
  let def = self.definitions.getOrDefault(name)
  if def.isNil:
    result = BehaviorTreeDefinitionPtr.NONE
  else:

    construct(result, self, def)

proc getDefinitionIdentifiers(self: BehaviorTreeGroup): seq[string] {.impl: "behaviortreegroup_getDefinitionIdentifiers".} =
  var n = self.definitions.firstNode()
  while n != 0:
    result.add self.definitions.nodeKey(n)
    n = self.definitions.nextNode(n)

proc addBehaviorTree(self: var BehaviorTreeGroup, def: BehaviorTreeDefinition) {.impl: "behaviortreegroup_addBehaviorTree".} =
  let name = def.getName()
  if name.len != 0:
    self.definitions[name] = def

proc addRef(self: var BehaviorTreeGroup, p: var BehaviorTreeDefinitionPtr) {.impl: "behaviortreegroup_addRef".} = self.refs.incl(addr p)

proc removeRef(self: var BehaviorTreeGroup, p: var BehaviorTreeDefinitionPtr) {.impl: "behaviortreegroup_removeRef".} = self.refs.excl(addr p)

proc loadTrees(self: var BehaviorTreeGroup) {.impl: "behaviortreegroup_loadTrees".} =
  let packs = self.resourcePackManager.fullStack.getStack()
  var found = initHashMap[string, (string, ResourcePack)](10)
  var index = packs.len
  while index != 0:
    let pack = packs[index - 1]
    let names = self.resourcePackManager.getResourcesOfGroup(pack, "behavior_trees")
    for resource in names:
      var content = ""
      discard pack.getResource(resource, content)
      if content.len != 0:
        var reader = initJsonReader()
        var root = jsonNull()
        let label = pack.getPackId().asString() & ":" & resource
        let parsed = reader.parse(content, root, true)
        JSONReadVerifier.verifyRead(label, reader, parsed)
        let nameValue = mget(mget(root, "minecraft:behavior_tree"), "minecraft:name")
        if not nameValue.isNull and nameValue.isString:
          let treeName = nameValue.asString("")
          if treeName.len != 0:
            found[treeName] = (resource, pack)
    dec index
  var node = found.firstNode()
  while node != 0:
    var content = ""
    discard found.nodeVal(node)[1].getResource(found.nodeVal(node)[0], content)
    discard self.loadTree(content)
    node = found.nextNode(node)

proc loadTree(self: var BehaviorTreeGroup, content: string): BehaviorTreeDefinition {.impl: "behaviortreegroup_loadTree".} =
  var root = jsonNull()
  discard jsonParse(content, root, true)
  if not root.isNull:
    let json = root
    let name = mget(mget(root, "minecraft:behavior_tree"), "minecraft:name").asString("")
    let tree = self.loadTree(json, name)
    if tree != nil:
      tree.stringInput = content
      result = tree

proc initializeTrees(self: var BehaviorTreeGroup) {.impl: "behaviortreegroup_initializeTrees".} = discard

proc loadTree(self: var BehaviorTreeGroup, json: JsonValue, name: string): BehaviorTreeDefinition {.impl: "behaviortreegroup_loadTreeV2".} =
  let def = newBehaviorTreeDefinition(name)
  var doc = json
  let root = mget(mget(doc, "minecraft:behavior_tree"), "minecraft:root")
  if root.isNull or not root.isObject:
    return nil
  if root.size() != 1:
    return nil
  self.addBehaviorTree(def)
  var tree: BehaviorTreeDefinitionPtr
  let stored = self.definitions.getOrDefault(name)
  if stored.isNil:
    construct(tree, BehaviorTreeDefinitionPtr.NONE)
  else:
    construct(tree, self, stored)
  let nodeName = root.getMemberNames()[0]
  let node = self.factory.loadNodeDefinition(nodeName, root, tree)
  if node != nil:
    def.root = node
    result = def
  destruct(tree)
