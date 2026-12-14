import api
import gfxmodelstypes
import gamemath

proc construct(self: var PolygonQuad) {.impl: "polygonquad_construct".} =
  self.flipped = false
  for v in self.vertices.mitems:
    v = VertexPT()

proc construct(self: var PolygonQuad, v0: ptr VertexPT, v1: ptr VertexPT, v2: ptr VertexPT, v3: ptr VertexPT) {.impl: "polygonquad_constructV2".} =
  self.flipped = false
  self.vertices[0] = v0[]
  self.vertices[1] = v1[]
  self.vertices[2] = v2[]
  self.vertices[3] = v3[]

proc construct(self: var PolygonQuad, v0: ptr VertexPT, v1: ptr VertexPT, v2: ptr VertexPT, v3: ptr VertexPT, u0: int32, t0: int32, u1: int32, t1: int32, texWidth: int32, texHeight: int32) {.impl: "polygonquad_constructV3".} =
  let du = float32(u1) - float32(u0)
  let dv = float32(t1) - float32(t0)
  let su = 1.0'f32 / float32(texWidth)
  let sv = 1.0'f32 / float32(texHeight)

  var ev = float32(int32(0.0'f32 < dv) - int32(not (dv >= 0.0'f32))) * 0.03125'f32

  let eu = float32(int32(0.0'f32 < du) - int32(not (du >= 0.0'f32))) * 0.03125'f32 * su
  let ua = float32(u1) * su - eu
  let ub = su * float32(u0) + eu
  ev = ev * sv
  let va = float32(t0) * sv + ev
  let vb = sv * float32(t1) - ev
  self.flipped = false
  self.vertices[0] = VertexPT(pos: v0.pos, u: ua, v: va)
  self.vertices[1] = VertexPT(pos: v1.pos, u: ub, v: va)
  self.vertices[2] = VertexPT(pos: v2.pos, u: ub, v: vb)
  self.vertices[3] = VertexPT(pos: v3.pos, u: ua, v: vb)

proc construct(self: var PolygonQuad, v0: ptr VertexPT, v1: ptr VertexPT, v2: ptr VertexPT, v3: ptr VertexPT, u0: float32, t0: float32, u1: float32, t1: float32) {.impl: "polygonquad_constructV4".} =
  self.flipped = false
  self.vertices[0] = VertexPT(pos: v0.pos, u: u1, v: t0)
  self.vertices[1] = VertexPT(pos: v1.pos, u: u0, v: t0)
  self.vertices[2] = VertexPT(pos: v2.pos, u: u0, v: t1)
  self.vertices[3] = VertexPT(pos: v3.pos, u: u1, v: t1)

proc mirror(self: var PolygonQuad) {.impl: "polygonquad_mirror".} =
  swap(self.vertices[0], self.vertices[3])
  swap(self.vertices[1], self.vertices[2])

proc expandAABB(self: PolygonQuad, aabb: var AABB) {.impl: "polygonquad_expandAABB".} =
  aabb.expand(self.vertices[0].pos)
  aabb.expand(self.vertices[1].pos)
  aabb.expand(self.vertices[2].pos)
  aabb.expand(self.vertices[3].pos)

proc compile(self: var PolygonQuad, tessellator: Tessellator, scale: float32) {.impl: "polygonquad_compile".} =
  let a = self.vertices[0].pos
  let b = self.vertices[1].pos
  let d = self.vertices[3].pos
  let ey = a.y - b.y
  let ez = a.z - b.z
  let fy = a.y - d.y
  let fz = a.z - d.z
  let nx = fz * ey - fy * ez
  let ex = a.x - b.x
  let fx = a.x - d.x
  let ny = ez * fx - fz * ex
  let nz = fy * ex - fx * ey
  let len = sqrt(nz * nz + ny * ny + nx * nx)
  var n: Vec3
  if 0.0001'f32 <= len:
    let inv = 1.0'f32 / len
    n = Vec3(x: nx * inv, y: ny * inv, z: nz * inv)
  else:
    n = Vec3.ZERO
  tessellator.normal(n)
  for vt in self.vertices:
    tessellator.vertexUV(vt.pos.x * scale, vt.pos.y * scale, vt.pos.z * scale, vt.u, vt.v)

proc flipNormal(self: var PolygonQuad) {.impl: "polygonquad_flipNormal".} =
  self.flipped = true
