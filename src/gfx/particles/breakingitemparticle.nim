import api
import gfxparticlestypes

proc init(self: BreakingItemParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "breakingitemparticle_init".} =
  var item = self.item
  let id = ashr(data, 16)
  if item == nil or (0 < id and int32(item.id) != id):
    item = Item.mItems[id]
    self.item = item
  self.uv = item.getIcon(int32(cast[int16](data and 0xffff)), 0, false)[]
  self.color.b = 1'f32
  self.color.g = 1'f32
  self.color.r = 1'f32
  self.size = self.size * 0.5'f32
  self.gravity = Block.mSnow.getGravity()
  if ord(self.kind) == 0x2c:
    self.setPower(0.5'f32)

proc destruct(self: BreakingItemParticle) {.impl: "breakingitemparticle_destruct".} =
  discard

proc render(self: BreakingItemParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "breakingitemparticle_render".} =
  let u0 = self.uv.offsetWidth(self.uOffset * 0.25'f32, 0'f32)
  let u1 = self.uv.offsetWidth((self.uOffset + 1'f32) * 0.25'f32, 0'f32)
  let v0 = self.uv.offsetHeight(self.vOffset * 0.25'f32, 0'f32)
  let v1 = self.uv.offsetHeight((1'f32 + self.vOffset) * 0.25'f32, 0'f32)
  let off = Particle.Off
  let x = ((self.pos.x - self.oldPos.x) * partialTicks + self.oldPos.x) - off.x
  let y = ((self.pos.y - self.oldPos.y) * partialTicks + self.oldPos.y) - off.y
  let z = ((self.pos.z - self.oldPos.z) * partialTicks + self.oldPos.z) - off.z
  let distSq = z * z + x * x + y * y
  if not (distSq >= Particle.MinDistSq):
    return
  let s = self.size * 0.1'f32
  let light = self.getParticleLightColor(partialTicks)
  tessellator.color(Color(
    r: self.color.r * light.r,
    g: self.color.g * light.g,
    b: self.color.b * light.b,
    a: self.color.a * light.a))
  self.updateVertexData(distSq)
  let d = self.vertexData
  tessellator.vertexUV(x - (d[2] + d[0]) * s, y - d[4] * s, z - (d[3] + d[1]) * s, u0, v1)
  tessellator.vertexUV((d[2] - d[0]) * s + x, d[4] * s + y, (d[3] - d[1]) * s + z, u0, v0)
  tessellator.vertexUV((d[2] + d[0]) * s + x, d[4] * s + y, (d[3] + d[1]) * s + z, u1, v0)
  tessellator.vertexUV((d[0] - d[2]) * s + x, y - d[4] * s, (d[1] - d[3]) * s + z, u1, v1)

proc getParticleTexture(self: BreakingItemParticle): MceTexturePtr {.impl: "breakingitemparticle_getParticleTexture".} =
  Particle.ITEMS_ATLAS
