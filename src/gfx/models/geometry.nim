import api
import game/components/componentstypes
import gfxmodelstypes

proc construct(self: Geometry, name: string, texWidth: int32, texHeight: int32) {.impl: "geometry_construct".} =
  construct(self.skinAdjustments)
  self.texWidth = float32(texWidth)
  self.texHeight = float32(texHeight)
  self.name = name

proc construct(self: Geometry, name: string, parent: Geometry, texWidth: int32, texHeight: int32) {.impl: "geometry_constructV2".} =
  construct(self.skinAdjustments)
  self.texWidth = float32(texWidth)
  self.texHeight = float32(texHeight)
  self.name = name
  for k, node in parent.nodes.pairs:
    self.nodes[k] = node

proc parse(self: Geometry, json: JsonValue) {.impl: "geometry_parse".} =
  let bones = json["bones"]
  self.parseNodes(bones)

proc parseNodes(self: Geometry, bones: JsonValue) {.impl: "geometry_parseNodes".} =
  let count = uint32(bones.size)
  var i = 0'u32
  while i < count:
    let bone = bones[int(i)]
    let name = asString(bone["name"], "")
    if name.len != 0:
      if not self.nodes.contains(name):
        let fresh = addr self.nodes.mgetOrPut(name, GeometryNode())
        fresh.mirror = false
        fresh.neverRender = false
        fresh.pivot = Vec3.ZERO
        fresh.rotation = Vec3.ZERO
        fresh.boxes = @[]
      let node = addr self.nodes.mgetOrPut(name, GeometryNode())
      if asBool(bone["reset"], false):
        node.boxes.setLen(0)
      node.mirror = asBool(bone["mirror"], false)
      node.neverRender = asBool(bone["neverRender"], false)
      let inflate = asFloat(bone["inflate"], node.inflate)
      node.inflate = inflate
      if fne(inflate, 0.0):
        for box in node.boxes.mitems:
          box.inflate = inflate
      let pivot = bone["pivot"]
      if pivot.isArray and uint32(pivot.size) > 2:
        let x = asFloat(pivot[0], 0.0)
        let y = asFloat(pivot[1], 0.0)
        let z = asFloat(pivot[2], 0.0)
        node.pivot = Vec3(x: x, y: y, z: z)
      let rotation = bone["rotation"]
      if rotation.isArray and uint32(rotation.size) > 2:
        let x = asFloat(rotation[0], 0.0)
        let y = asFloat(rotation[1], 0.0)
        let z = asFloat(rotation[2], 0.0)
        node.rotation = Vec3(x: x, y: y, z: z)
      let cubes = bone["cubes"]
      for cube in cubes:
        var box: GeometryBox
        let mirror = cube["mirror"]
        if not mirror.isBool:
          box.mirror = node.mirror
        else:
          box.mirror = asBool(mirror, false)
        let origin = cube["origin"]
        if origin.isArray and uint32(origin.size) > 2:
          box.origin.x = asFloat(origin[0], 0.0)
          box.origin.y = asFloat(origin[1], 0.0)
          box.origin.z = asFloat(origin[2], 0.0)
        let size = cube["size"]
        if size.isArray and uint32(size.size) > 2:
          box.size.x = asFloat(size[0], 0.0)
          box.size.y = asFloat(size[1], 0.0)
          box.size.z = asFloat(size[2], 0.0)
        let uv = cube["uv"]
        if uv.isArray and uint32(uv.size) > 1:
          box.uv.x = asInt(uv[0], 0)
          box.uv.y = asInt(uv[1], 0)
        box.inflate = asFloat(cube["inflate"], node.inflate)
        node.boxes.add(box)
    inc i

proc getNode(self: Geometry, name: string): ptr GeometryNode {.impl: "geometry_getNode".} =
  self.nodes.getPtr(name)
