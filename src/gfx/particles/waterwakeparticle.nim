import api
import gfxparticlestypes

proc construct(self: WaterWakeParticle, region: BlockSource, kind: ParticleType) {.impl: "waterwakeparticle_construct".} =
  construct(Particle(self), region, kind)
  self.lifetime = 0x10
  self.noPhysics = true
  self.uv = TextureUVCoordinateSet.fromOldSystem(0x50)

proc init(self: WaterWakeParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "waterwakeparticle_init".} =
  self.velocity.x = self.velocity.x * 0.3'f32
  self.velocity.y = Math.random() * 0.2'f32 + 0.1'f32
  self.velocity.z = 0.3'f32 * self.velocity.z
  self.color.r = 1'f32
  self.color.g = 1'f32
  self.color.b = 1'f32
  self.setSize(0.01'f32)
  self.uv = TextureUVCoordinateSet.fromOldSystem(0x13)
  self.lifetime = d2i(8.0 / (float64(Math.random()) * 0.8 + 0.2))
  self.gravity = 0
  self.velocity = dir

proc normalTick(self: WaterWakeParticle) {.impl: "waterwakeparticle_normalTick".} =
  self.oldPos = self.pos
  self.velocity.y = self.velocity.y - self.gravity
  self.move(self.velocity)
  self.velocity.x = self.velocity.x * 0.98'f32
  self.velocity.y = self.velocity.y * 0.98'f32
  self.velocity.z = 0.98'f32 * self.velocity.z
  let e = 0x3c - self.lifetime
  self.setSize(float32(e) * 0.001'f32)
  self.uv = TextureUVCoordinateSet.fromOldSystem(e mod 4 + 0x13)

proc destruct(self: WaterWakeParticle) {.impl: "waterwakeparticle_destruct".} =
  discard
