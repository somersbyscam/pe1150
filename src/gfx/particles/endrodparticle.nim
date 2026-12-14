import api
import gfxparticlestypes

proc construct(self: EndRodParticle, region: BlockSource, kind: ParticleType) {.impl: "endrodparticle_construct".} =
  construct(Particle(self), region, kind)
  self.baseTex = 0xb0
  self.color = Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32)
  self.fadeColor = Color(r: 0.9490196704864502'f32, g: 0.8705883026123047'f32, b: 0.7882353663444519'f32, a: 0'f32)
  self.layer = 2

proc init(self: EndRodParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "endrodparticle_init".} =
  self.lifetime = int32(Particle.SharedRandom.genrand_int32() mod 12) + 0x3c
  self.age = 0

proc normalTick(self: EndRodParticle) {.impl: "endrodparticle_normalTick".} =
  discard

proc render(self: EndRodParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "endrodparticle_render".} =
  let lifetime = self.lifetime
  let age = self.age
  if lifetime div 2 < age:
    let a = (float32(lifetime div 2) - float32(age)) / float32(lifetime) + 1'f32
    self.color.r = (self.fadeColor.r - self.color.r) * 0.2'f32 + self.color.r
    self.color.g = (self.fadeColor.g - self.color.g) * 0.2'f32 + self.color.g
    self.color.b = (self.fadeColor.b - self.color.b) * 0.2'f32 + self.color.b
    self.color.a = (self.fadeColor.a - a) * 0.2'f32 + a
  else:
    self.color.a = 1'f32
  self.uv = TextureUVCoordinateSet.fromOldSystem((age shl 3) div lifetime + self.baseTex)
  Particle_render(self, tessellator, partialTicks)

proc destruct(self: EndRodParticle) {.impl: "endrodparticle_destruct".} =
  discard
