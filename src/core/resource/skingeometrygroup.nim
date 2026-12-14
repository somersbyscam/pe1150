import api
import game/components/componentstypes
import core/util/jsontext

proc construct(self: SkinGeometryGroup, resourcePackManager: ResourcePackManager, loadManager: var ResourceLoadManager) {.impl: "skingeometrygroup_construct".} =
  construct(GeometryGroup(self), resourcePackManager, loadManager)

proc destruct(self: SkinGeometryGroup) {.impl: "skingeometrygroup_destruct".} =
  GeometryGroup_destruct(self)

proc treeNode(tree: var InheritanceTree_GeometryGroup_ModelParent, name: string): InheritanceTreeNodeGeometryGroupModelParent {.raises: [].} =
  result = tree.nodes.getOrDefault(name)
  if result == nil:
    result = InheritanceTreeNodeGeometryGroupModelParent(name: name)
    tree.nodes[name] = result

proc loadModelPackFiles(self: SkinGeometryGroup, locations: seq[ResourceLocation]) {.impl: "skingeometrygroup_loadModelPackFiles".} =
  var tree: ref InheritanceTree_GeometryGroup_ModelParent
  new(tree)
  var text = ""
  self.addLoadedGeometry(tree[])
  for location in locations:
    if Resource.load(location, text):
      self.loadPackFromString(text, tree[])
  self.loadModels(tree)

proc addLoadedGeometry(self: SkinGeometryGroup, tree: var InheritanceTree_GeometryGroup_ModelParent) {.impl: "skingeometrygroup_addLoadedGeometry".} =
  threadMutexLock(addr self.mutex)
  for name in self.geometries.keys:
    let root = tree.treeNode("")
    let node = tree.treeNode(name)
    node.parent = ""
    node.json = jsonNull()
    root.children.add unowned(node)
  threadMutexUnlock(addr self.mutex)

proc loadPackFromString(self: SkinGeometryGroup, json: string, tree: var InheritanceTree_GeometryGroup_ModelParent) {.impl: "skingeometrygroup_loadPackFromString".} =
  var unused = jsonNull()
  discard jsonParse(json, unused, true)
  self.buildInheritanceTree(json, tree)

proc loadModelPackFromString(self: SkinGeometryGroup, json: string) {.impl: "skingeometrygroup_loadModelPackFromString".} =
  var tree: ref InheritanceTree_GeometryGroup_ModelParent
  new(tree)
  self.addLoadedGeometry(tree[])
  self.loadPackFromString(json, tree[])
  self.loadModels(tree)
