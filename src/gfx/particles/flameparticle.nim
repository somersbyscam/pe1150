import api
import gfxparticlestypes

proc construct(self: FlameParticle, region: BlockSource, kind: ParticleType) {.impl: "flameparticle_construct".} =
  construct(Particle(self), region, kind)
  self.baseSize = 0
  self.noPhysics = true
  self.unk70 = true
  self.uv = TextureUVCoordinateSet.fromOldSystem(0x30)

proc init(self: FlameParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "flameparticle_init".} =
  self.velocity.x = self.velocity.x * 0.01'f32 + dir.x
  self.velocity.y = self.velocity.y * 0.01'f32 + dir.y
  self.velocity.z = 0.01'f32 * self.velocity.z + dir.z
  var a = nextFloat01(Particle.SharedRandom)
  var b = nextFloat01(Particle.SharedRandom)
  self.pos.x = (-b + a) * 0.05'f32 + self.pos.x
  a = nextFloat01(Particle.SharedRandom)
  b = nextFloat01(Particle.SharedRandom)
  self.pos.y = (-b + a) * 0.05'f32 + self.pos.y
  a = nextFloat01(Particle.SharedRandom)
  b = nextFloat01(Particle.SharedRandom)
  self.pos.z = (-b + a) * 0.05'f32 + self.pos.z
  self.baseSize = self.size
  self.color.b = 1'f32
  self.color.g = 1'f32
  self.color.r = 1'f32
  self.lifetime = f2i(8'f32 / (Math.random() * 0.8'f32 + 0.2'f32)) + 4

proc destruct(self: FlameParticle) {.impl: "flameparticle_destruct".} =
  discard

proc normalTick(self: FlameParticle) {.impl: "flameparticle_normalTick".} =
  self.oldPos = self.pos
  self.move(self.velocity)
  let vx = self.velocity.x
  self.velocity.x = vx * 0.96'f32
  self.velocity.y = self.velocity.y * 0.96'f32
  let vz = self.velocity.z
  self.velocity.z = 0.96'f32 * vz
  if self.onGround:
    self.velocity.x = vx * 0.672'f32
    self.velocity.z = vz * 0.672'f32

proc render(self: FlameParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "flameparticle_render".} =
  let t = (float32(self.age) + partialTicks) / float32(self.lifetime)
  self.size = (t * t * -0.5'f32 + 1'f32) * self.baseSize
  Particle_render(self, tessellator, partialTicks)

proc getParticleLightColor(self: FlameParticle, partialTicks: float32): Color {.impl: "flameparticle_getParticleLightColor".} =
  Color.WHITE
