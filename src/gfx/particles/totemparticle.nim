import api
import gfxparticlestypes

proc init(self: TotemParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "totemparticle_init".} =
  self.velocity = dir
  self.size = self.size * 0.75'f32
  self.lifetime = int32(Particle.SharedRandom.genrand_int32() mod 12) + 0x3c
  let f = Math.random() * 4'f32
  let t = f2i(f)
  let a = nextFloat01(Particle.SharedRandom) * 0.2'f32
  let b = nextFloat01(Particle.SharedRandom) * 0.3'f32
  var r0, g0: float32
  if t == int32(ord(f < float32(t))):
    r0 = 0.6'f32
    g0 = 0.6'f32
  else:
    r0 = 0.1'f32
    g0 = 0.4'f32
  let c = nextFloat01(Particle.SharedRandom) * 0.2'f32
  self.color.r = a + r0
  self.color.g = b + g0
  self.color.b = c
  self.color.a = 1'f32

proc destruct(self: TotemParticle) {.impl: "totemparticle_destruct".} =
  discard

proc normalTick(self: TotemParticle) {.impl: "totemparticle_normalTick".} =
  self.oldPos = self.pos
  self.velocity.y = self.velocity.y + self.gravity
  self.move(self.velocity)
  self.velocity.x = self.velocity.x * 0.6'f32
  self.velocity.y = self.velocity.y * 0.6'f32
  self.velocity.z = 0.6'f32 * self.velocity.z

proc render(self: TotemParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "totemparticle_render".} =
  self.uv = TextureUVCoordinateSet.fromOldSystem((self.age shl 3) div self.lifetime + self.baseTex)
  Particle_render(self, tessellator, partialTicks)
