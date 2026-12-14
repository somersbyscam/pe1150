import api
import gfxparticlestypes

proc construct(self: HugeExplosionParticle, region: BlockSource, kind: ParticleType) {.impl: "hugeexplosionparticle_construct".} =
  construct(Particle(self), region, kind)
  self.baseTex = 0xa0

proc init(self: HugeExplosionParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "hugeexplosionparticle_init".} =
  self.lifetime = int32(Particle.SharedRandom.genrand_int32() and 3) + 6
  let c = nextFloat01(Particle.SharedRandom) * 0.6'f32 + 0.4'f32
  self.color.r = c
  self.color.g = c
  self.color.b = c
  self.color.a = 1'f32
  self.size = float32(data) * -5'f32 + 10'f32

proc render(self: HugeExplosionParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "hugeexplosionparticle_render".} =
  self.uv = TextureUVCoordinateSet.fromOldSystem((self.age shl 4) div self.lifetime + self.baseTex)
  Particle_render(self, tessellator, partialTicks)

proc normalTick(self: HugeExplosionParticle) {.impl: "hugeexplosionparticle_normalTick".} =
  self.oldPos = self.pos

proc destruct(self: HugeExplosionParticle) {.impl: "hugeexplosionparticle_destruct".} =
  discard
