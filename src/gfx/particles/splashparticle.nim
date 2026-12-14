import api
import gfxparticlestypes

proc construct(self: SplashParticle, region: BlockSource, kind: ParticleType) {.impl: "splashparticle_construct".} =
  construct(Particle(self), region, kind)

proc init(self: SplashParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "splashparticle_init".} =
  WaterDropParticle_init(self, pos, dir, data, engine)
  self.gravity = 0.04'f32
  self.uv = TextureUVCoordinateSet.fromOldSystem(int32(Particle.SharedRandom.genrand_int32() and 3) or 0x14)
  let dy = dir.y
  if feq(dy, 0'f32):
    if feq(dir.x, 0'f32) and feq(dir.z, 0'f32):
      return
    self.velocity.x = dir.x
    self.velocity.y = dy + 0.1'f32
    self.velocity.z = dir.z

proc destruct(self: SplashParticle) {.impl: "splashparticle_destruct".} =
  discard
