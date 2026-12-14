import api
import gfxmodelstypes

proc construct(self: var Cube) {.impl: "cube_construct".} =
  self.quads = @[]
  for v in self.vertices.mitems:
    v = VertexPT()

proc construct(self: var Cube, pos: Vec3, size: Vec3, inflate: float32, mirror: bool, texSize: Vec2, tex: TextureOffset) {.impl: "cube_constructV2".} =
  self.quads = @[]
  var x1 = pos.x + inflate + size.x
  var x0 = pos.x - inflate
  if mirror:
    swap(x0, x1)
  let y1 = pos.y + inflate + size.y
  let z1 = pos.z + inflate + size.z
  let y0 = pos.y - inflate
  let z0 = pos.z - inflate
  self.vertices[0] = VertexPT(pos: Vec3(x: x0, y: y0, z: z0), u: 0, v: 0)
  self.vertices[1] = VertexPT(pos: Vec3(x: x1, y: y0, z: z0), u: 0, v: 8)
  self.vertices[2] = VertexPT(pos: Vec3(x: x1, y: y1, z: z0), u: 8, v: 8)
  self.vertices[3] = VertexPT(pos: Vec3(x: x0, y: y1, z: z0), u: 8, v: 0)
  self.vertices[4] = VertexPT(pos: Vec3(x: x0, y: y0, z: z1), u: 0, v: 0)
  self.vertices[5] = VertexPT(pos: Vec3(x: x1, y: y0, z: z1), u: 0, v: 8)
  self.vertices[6] = VertexPT(pos: Vec3(x: x1, y: y1, z: z1), u: 8, v: 8)
  self.vertices[7] = VertexPT(pos: Vec3(x: x0, y: y1, z: z1), u: 8, v: 0)
  let tw = ftoi(texSize.x)
  let th = ftoi(texSize.y)
  let w = ftoi(size.x)
  let h = ftoi(size.y)
  let d = ftoi(size.z)
  template v(i: int): ptr VertexPT = addr self.vertices[i]
  if h < 1:
    self.quads.setLen(2)
    construct(self.quads[0], v(5), v(4), v(0), v(1), tex.x +% d, tex.y, tex.x +% d +% w, tex.y +% d, tw, th)
    construct(self.quads[1], v(2), v(3), v(7), v(6), d +% w +% tex.x, d +% tex.y, w +% (d +% w +% tex.x), tex.y, tw, th)
  else:
    self.quads.setLen(6)
    construct(self.quads[0], v(5), v(1), v(2), v(6), tex.x +% d +% w, tex.y +% d, tex.x +% d +% w +% d, tex.y +% d +% h, tw, th)
    construct(self.quads[1], v(0), v(4), v(7), v(3), tex.x, tex.y +% d, tex.x +% d, tex.y +% d +% h, tw, th)
    construct(self.quads[2], v(5), v(4), v(0), v(1), tex.x +% d, tex.y, tex.x +% d +% w, tex.y +% d, tw, th)
    construct(self.quads[3], v(2), v(3), v(7), v(6), d +% w +% tex.x, tex.y +% d, d +% w +% tex.x +% w, tex.y, tw, th)
    construct(self.quads[4], v(1), v(0), v(3), v(2), tex.x +% d, tex.y +% d, tex.x +% d +% w, tex.y +% d +% h, tw, th)
    construct(self.quads[5], v(4), v(5), v(6), v(7), w +% d *% 2 +% tex.x, d +% tex.y, w +% (w +% d *% 2 +% tex.x), h +% d +% tex.y, tw, th)
  if mirror:
    for quad in self.quads.mitems:
      quad.mirror()

proc compile(self: var Cube, tessellator: Tessellator, scale: float32) {.impl: "cube_compile".} =
  for quad in self.quads.mitems:
    quad.compile(tessellator, scale)

proc expandAABB(self: Cube, aabb: var AABB) {.impl: "cube_expandAABB".} =
  for quad in self.quads:
    quad.expandAABB(aabb)
