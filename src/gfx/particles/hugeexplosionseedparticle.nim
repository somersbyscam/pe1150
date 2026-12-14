import api
import gfxparticlestypes

proc construct(self: HugeExplosionSeedParticle, region: BlockSource, kind: ParticleType) {.impl: "hugeexplosionseedparticle_construct".} =
  construct(Particle(self), region, kind)

proc init(self: HugeExplosionSeedParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "hugeexplosionseedparticle_init".} =
  self.noPhysics = true
  self.lifetime = 8

proc render(self: HugeExplosionSeedParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "hugeexplosionseedparticle_render".} =
  discard

proc normalTick(self: HugeExplosionSeedParticle) {.impl: "hugeexplosionseedparticle_normalTick".} =
  self.oldPos = self.pos
  self.move(self.velocity)
  let level = self.region.getLevel2()
  for i in 0 ..< 6:
    let a = nextFloat01(Particle.SharedRandom)
    let b = nextFloat01(Particle.SharedRandom)
    let c = nextFloat01(Particle.SharedRandom)
    let p = vec3(a * 8'f32 + -4'f32 + self.pos.x, b * 8'f32 + -4'f32 + self.pos.y, c * 8'f32 + -4'f32 + self.pos.z)
    discard level.addParticle(ParticleType(0xe), p, Vec3.ZERO, 0)

proc destruct(self: HugeExplosionSeedParticle) {.impl: "hugeexplosionseedparticle_destruct".} =
  discard
