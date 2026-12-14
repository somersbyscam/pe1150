import api
import gfxmodelstypes
import game/components/componentstypes
import core/util/jsontext
import std/strutils

proc getParent(T: typedesc[GeometryGroup], name: string): GeometryGroupModelParent {.impl: "geometrygroup_getParent".} =
  var i = -1
  for k in countdown(name.high, 0):
    if name[k] == ':':
      i = k
      break
  if i == -1:
    result.name = name
    result.parent = ""
  else:
    result.name = name[0 ..< i]
    result.parent = name[i + 1 .. ^1]

proc construct(self: GeometryGroup, resourcePackManager: ResourcePackManager, resourceLoadManager: var ResourceLoadManager) {.impl: "geometrygroup_construct".} =
  self.mutex = 0
  self.resourcePackManager = resourcePackManager
  self.resourceLoadManager = addr resourceLoadManager
  self.unk44 = 0
  self.finishedLoading = false

proc destruct(self: GeometryGroup) {.impl: "geometrygroup_destruct".} =
  for p in self.refs:
    p.group = nil
    p.geometry = nil
  self.geometries.clear()
  self.refs.clear()

proc node(tree: var InheritanceTree_GeometryGroup_ModelParent, name: string): InheritanceTreeNodeGeometryGroupModelParent =
  result = tree.nodes.getOrDefault(name)
  if result == nil:
    result = InheritanceTreeNodeGeometryGroupModelParent(name: name)
    tree.nodes[name] = result

proc buildGeometry(self: GeometryGroup, node: InheritanceTreeNodeGeometryGroupModelParent) {.raises: [].} =
  threadMutexLock(addr self.mutex)
  let parent = self.geometries.getOrDefault(node.parent)
  threadMutexUnlock(addr self.mutex)
  var width = 64'i32
  var height = 64'i32
  if parent != nil:
    width = ftoi(parent.texWidth)
    height = ftoi(parent.texHeight)
  if not node.json["texturewidth"].isNull:
    width = node.json["texturewidth"].asInt(0)
  if not node.json["textureheight"].isNull:
    height = node.json["textureheight"].asInt(0)
  let geometry = Geometry()
  if parent != nil:
    construct(geometry, node.name, parent, width, height)
  else:
    construct(geometry, node.name, width, height)
  geometry.parse(node.json)
  const keys = ["animationArmsDown", "animationArmsOutFront", "animationStationaryLegs",
    "animationSingleLegAnimation", "animationSingleArmAnimation", "animationStatueOfLibertyArms",
    "animationDontShowArmor", "animationNoHeadBob", "animationUpsideDown", "animationInvertedCrouch"]
  var flags = 0'i32
  for bit, key in keys:
    if node.json[key].asBool(false):
      flags = flags or (1'i32 shl bit)
  geometry.skinAdjustments.unk0 = flags
  threadMutexLock(addr self.mutex)
  self.geometries[node.name] = geometry
  threadMutexUnlock(addr self.mutex)

proc visitBFS(self: GeometryGroup, tree: ref InheritanceTree_GeometryGroup_ModelParent) {.raises: [].} =
  let root = tree.nodes.getOrDefault("")
  if root == nil:
    return
  var queue = @[root]
  var head = 0
  while head < queue.len:
    let current = queue[head]
    inc head
    if current.name.len != 0:
      self.buildGeometry(current)
    for child in current.children:
      queue.add(child)

proc loadModelPackFiles(self: GeometryGroup) {.impl: "geometrygroup_loadModelPackFiles".} =
  var tree: ref InheritanceTree_GeometryGroup_ModelParent
  new(tree)
  var text = ""
  let packs = self.resourcePackManager.fullStack.getStack()
  for i in countdown(packs.len - 1, 0):
    discard packs[i].getResource("models/mobs.json", text)
    self.buildInheritanceTree(text, tree[])
  self.loadModels(tree)

proc buildInheritanceTree(self: GeometryGroup, name: string, tree: var InheritanceTree_GeometryGroup_ModelParent) {.impl: "geometrygroup_buildInheritanceTree".} =
  var root = jsonNull()
  discard jsonParse(name, root, true)
  for key, value in jsonMembers(root):
    let split = GeometryGroup.getParent(key)
    let parentNode = tree.node(split.parent)
    let child = tree.node(split.name)
    child.parent = split.parent
    assign(child.json, value)
    parentNode.children.add(unowned(child))

proc loadModels(self: GeometryGroup, tree: ref InheritanceTree_GeometryGroup_ModelParent) {.impl: "geometrygroup_loadModels".} =
  self.finishedLoading = false
  let group {.cursor.} = self
  let load = proc () {.closure, raises: [].} =
    group.visitBFS(tree)
  let done = proc () {.closure, raises: [].} =
    group.finishedLoading = true
  self.resourceLoadManager[].loadResource(ResourceLoadType(8), ResourceLoadType(8), load, done)

proc unloadGeometries(self: GeometryGroup) {.impl: "geometrygroup_unloadGeometries".} =
  threadMutexLock(addr self.mutex)
  self.geometries.clear()
  threadMutexUnlock(addr self.mutex)

proc tryGetGeometry(self: GeometryGroup, name: string): GeometryPtr {.impl: "geometrygroup_tryGetGeometry".} =
  threadMutexLock(addr self.mutex)
  if not self.geometries.contains(name):
    construct2(result, GeometryPtr.NONE)
  else:
    construct(result, self, self.geometries.getOrDefault(name))
  threadMutexUnlock(addr self.mutex)

proc getGeometry(self: GeometryGroup, name: string): GeometryPtr {.impl: "geometrygroup_getGeometry".} =
  threadMutexLock(addr self.mutex)
  let geometry = self.geometries.mgetOrPut(name, nil)
  construct(result, self, geometry)
  threadMutexUnlock(addr self.mutex)

proc hasFinishedLoading(self: GeometryGroup): bool {.impl: "geometrygroup_hasFinishedLoading".} =
  self.finishedLoading

proc addRef(self: GeometryGroup, p: var GeometryPtr) {.impl: "geometrygroup_addRef".} =
  self.refs.incl(addr p)

proc removeRef(self: GeometryGroup, p: var GeometryPtr) {.impl: "geometrygroup_removeRef".} =
  self.refs.excl(addr p)
