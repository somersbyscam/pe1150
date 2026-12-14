import api
import gfxparticlestypes

proc construct(self: BlockForceFieldParticle, region: BlockSource, kind: ParticleType) {.impl: "blockforcefieldparticle_construct".} =
  construct(Particle(self), region, kind)
  var uv: TextureUVCoordinateSet
  construct(uv, 0'f32, 0'f32, 1'f32, 1'f32, 0x10'u16, 0x10'u16, ResourceLocation(path: ""), 1'f32)
  self.uv = uv

proc init(self: BlockForceFieldParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "blockforcefieldparticle_init".} =
  self.layer = 2
  let grey = Color.GREY
  self.color.r = grey.r
  self.color.g = grey.g
  self.color.b = grey.b
  self.oldPos = self.pos
  let d = cast[uint32](data)
  self.color.a = float32(int32(d and 0xff)) * 0.003921568859368563'f32
  self.lifetime = int32((d shr 9) and 0xff)
  self.fadeout = ((d shr 8) and 1) != 0

proc getMaskedAlpha(T: typedesc[BlockForceFieldParticle], data: int32): uint32 {.impl: "blockforcefieldparticle_getMaskedAlpha".} =
  uint32(data) and 0xff

proc getMaskedLifetime(T: typedesc[BlockForceFieldParticle], data: int32): uint32 {.impl: "blockforcefieldparticle_getMaskedLifetime".} =
  (cast[uint32](data) shr 9) and 0xff

proc getMaskedFadeout(T: typedesc[BlockForceFieldParticle], data: int32): bool {.impl: "blockforcefieldparticle_getMaskedFadeout".} =
  ((cast[uint32](data) shr 8) and 1) != 0

proc getParticleLightColor(self: BlockForceFieldParticle, partialTicks: float32): Color {.impl: "blockforcefieldparticle_getParticleLightColor".} =
  Color.WHITE

proc calculateColor(self: BlockForceFieldParticle, tessellator: Tessellator) {.impl: "blockforcefieldparticle_calculateColor".} =
  var a = self.color.a
  if self.fadeout:
    let t = 1.1'f32 - float32(self.age) / float32(self.lifetime)

    let f = if 1'f32 < t: 1'f32 else: maxss(0'f32, t)
    a = a * f
  tessellator.color(Color(
    r: self.color.r * self.lightColor.r,
    g: self.color.g * self.lightColor.g,
    b: self.color.b * self.lightColor.b,
    a: a * self.lightColor.a))

proc render(self: BlockForceFieldParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "blockforcefieldparticle_render".} =
  self.calculateColor(tessellator)
  let off = Particle.Off
  let x = ((self.pos.x - self.oldPos.x) * partialTicks + self.oldPos.x) - off.x
  let y = ((self.pos.y - self.oldPos.y) * partialTicks + self.oldPos.y) - off.y
  let z = ((self.pos.z - self.oldPos.z) * partialTicks + self.oldPos.z) - off.z
  let x0 = x + 0.5009999871253967'f32
  let y0 = y + 0.5009999871253967'f32
  let z0 = z + -0.5009999871253967'f32
  let u0 = self.uv.u0
  let v0 = self.uv.v0
  let u1 = self.uv.u1
  let v1 = self.uv.v1
  tessellator.vertexUV(x0, y0, z0, u1, v1)
  let y1 = y + -0.5009999871253967'f32
  tessellator.vertexUV(x0, y1, z0, u1, v0)
  let x1 = x + -0.5009999871253967'f32
  tessellator.vertexUV(x1, y1, z0, u0, v0)
  tessellator.vertexUV(x1, y0, z0, u0, v1)
  tessellator.vertexUV(x1, y0, z0, u1, v0)
  tessellator.vertexUV(x1, y1, z0, u0, v0)
  let z1 = z + 0.5009999871253967'f32
  tessellator.vertexUV(x1, y1, z1, u0, v1)
  tessellator.vertexUV(x1, y0, z1, u1, v1)
  tessellator.vertexUV(x1, y0, z1, u1, v1)
  tessellator.vertexUV(x0, y0, z1, u1, v0)
  tessellator.vertexUV(x0, y0, z0, u0, v0)
  tessellator.vertexUV(x1, y0, z0, u0, v1)
  tessellator.vertexUV(x0, y0, z1, u1, v1)
  tessellator.vertexUV(x0, y1, z1, u0, v1)
  tessellator.vertexUV(x0, y1, z0, u0, v0)
  tessellator.vertexUV(x0, y0, z0, u1, v0)
  tessellator.vertexUV(x0, y0, z1, u1, v0)
  tessellator.vertexUV(x1, y0, z1, u1, v1)
  tessellator.vertexUV(x1, y1, z1, u0, v1)
  tessellator.vertexUV(x0, y1, z1, u0, v0)
  tessellator.vertexUV(x1, y1, z1, u1, v1)
  tessellator.vertexUV(x1, y1, z0, u0, v1)
  tessellator.vertexUV(x0, y1, z0, u0, v0)
  tessellator.vertexUV(x0, y1, z1, u1, v0)

proc normalTick(self: BlockForceFieldParticle) {.impl: "blockforcefieldparticle_normalTick".} =
  discard

proc getParticleTexture(self: BlockForceFieldParticle): MceTexturePtr {.impl: "blockforcefieldparticle_getParticleTexture".} =
  Particle.FORCEFIELD_ATLAS

proc generateParticleData(T: typedesc[BlockForceFieldParticle], alpha: float32, fadeout: bool, lifetime: int32): uint32 {.impl: "blockforcefieldparticle_generateParticleData".} =
  cast[uint32](lifetime shl 9) or cast[uint32](f2i(alpha * 255'f32)) or (uint32(ord(fadeout)) shl 8)

proc destruct(self: BlockForceFieldParticle) {.impl: "blockforcefieldparticle_destruct".} =
  discard
