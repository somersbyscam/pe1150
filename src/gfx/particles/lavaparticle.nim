import api
import gfxparticlestypes

proc construct(self: LavaParticle, region: BlockSource, kind: ParticleType) {.impl: "lavaparticle_construct".} =
  construct(Particle(self), region, kind)
  self.baseSize = 0
  self.color.b = 1'f32
  self.color.g = 1'f32
  self.color.r = 1'f32
  self.noPhysics = false
  self.uv = TextureUVCoordinateSet.fromOldSystem(0x31)

proc init(self: LavaParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "lavaparticle_init".} =
  self.velocity.x = self.velocity.x * 0.8'f32
  self.velocity.y = self.velocity.y * 0.8'f32
  self.velocity.z = 0.8'f32 * self.velocity.z
  self.velocity.y = nextFloat01(Particle.SharedRandom) * 0.4'f32 + 0.05'f32
  let r = nextFloat01(Particle.SharedRandom)
  let s = (r + r + 0.2'f32) * self.size
  self.size = s
  self.baseSize = s
  self.lifetime = d2i(16.0 / (float64(Math.random()) * 0.8 + 0.2))

proc destruct(self: LavaParticle) {.impl: "lavaparticle_destruct".} =
  discard

proc normalTick(self: LavaParticle) {.impl: "lavaparticle_normalTick".} =
  self.oldPos = self.pos
  let age = self.age
  let lifetime = self.lifetime
  let r = nextFloat01(Particle.SharedRandom)
  if float32(age) / float32(lifetime) < r:
    discard self.region.getLevel2().addParticle(ParticleType(4), self.pos, self.velocity, 0)
  self.velocity.y = self.velocity.y + -0.03'f32
  self.move(self.velocity)
  let vx = self.velocity.x
  self.velocity.x = vx * 0.999'f32
  self.velocity.y = self.velocity.y * 0.999'f32
  let vz = self.velocity.z
  self.velocity.z = 0.999'f32 * vz
  if self.onGround:
    self.velocity.x = vx * 0.6993'f32
    self.velocity.z = vz * 0.6993'f32

proc render(self: LavaParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "lavaparticle_render".} =
  let t = (float32(self.age) + partialTicks) / float32(self.lifetime)
  self.size = (1'f32 - t * t) * self.baseSize
  Particle_render(self, tessellator, partialTicks)

proc getParticleLightColor(self: LavaParticle, partialTicks: float32): Color {.impl: "lavaparticle_getParticleLightColor".} =
  Color.WHITE
