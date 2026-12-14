import api
import gfxparticlestypes

proc construct(self: SuspendedTownParticle, region: BlockSource, kind: ParticleType) {.impl: "suspendedtownparticle_construct".} =
  construct(Particle(self), region, kind)
  self.color.r = 0.4'f32
  self.color.g = 0.4'f32
  self.color.b = 0.7'f32
  self.setSize(0.02'f32)
  self.uv = TextureUVCoordinateSet.fromOldSystem(0)

proc init(self: SuspendedTownParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "suspendedtownparticle_init".} =
  let size = self.size
  self.size = (nextFloat01(Particle.SharedRandom) * 0.6'f32 + 0.2'f32) * size
  self.velocity.x = Math.random() * 0.04'f32 + -0.02'f32 + dir.x * 0.2'f32
  self.velocity.y = Math.random() * 0.04'f32 + -0.02'f32 + dir.y * 0.2'f32
  self.velocity.z = 0.04'f32 * Math.random() + -0.02'f32 + dir.z * 0.2'f32
  self.size = (nextFloat01(Particle.SharedRandom) * 0.6'f32 + 0.5'f32) * self.size
  self.velocity.x = self.velocity.x * 0.02'f32
  self.velocity.y = self.velocity.y * 0.02'f32
  self.velocity.z = 0.02'f32 * self.velocity.z
  self.lifetime = f2i(20'f32 / (nextFloat01(Particle.SharedRandom) * 0.8'f32 + 0.2'f32))
  self.color.r = 0.4'f32
  self.color.g = 0.4'f32
  self.color.b = 0.7'f32

proc destruct(self: SuspendedTownParticle) {.impl: "suspendedtownparticle_destruct".} =
  discard
