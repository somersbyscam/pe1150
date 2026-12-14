import api
import gfxparticlestypes

proc construct(self: RainSplashParticle, region: BlockSource, kind: ParticleType) {.impl: "rainsplashparticle_construct".} =
  construct(Particle(self), region, kind)

proc init(self: RainSplashParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "rainsplashparticle_init".} =
  WaterDropParticle_init(self, pos, dir, data, engine)
  self.setSize(0.004'f32)
  self.gravity = 0.05'f32
  self.lifetime = f2i(4'f32 / (nextFloat01(Particle.SharedRandom) * 0.1'f32 + 0.95'f32))

proc destruct(self: RainSplashParticle) {.impl: "rainsplashparticle_destruct".} =
  discard
