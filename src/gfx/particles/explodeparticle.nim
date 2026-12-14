import api
import gfxparticlestypes

proc init(self: ExplodeParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "explodeparticle_init".} =
  if 0 < data:
    self.gravity = 0.5'f32
  self.velocity.x = Math.random() * 0.1'f32 + -0.05'f32 + dir.x
  self.velocity.y = Math.random() * 0.1'f32 + (dir.y + -0.05'f32)
  self.velocity.z = 0.1'f32 * Math.random() + (-0.05'f32 + dir.z)
  let c = nextFloat01(Particle.SharedRandom) * 0.3'f32 + 0.7'f32
  self.color.b = c
  self.color.g = c
  self.color.r = c
  let a = nextFloat01(Particle.SharedRandom)
  let b = nextFloat01(Particle.SharedRandom)
  self.size = a * 6'f32 * b + 1'f32
  self.lifetime = f2i(16'f32 / (nextFloat01(Particle.SharedRandom) * 0.8'f32 + 0.2'f32)) + 2

proc destruct(self: ExplodeParticle) {.impl: "explodeparticle_destruct".} =
  discard

proc normalTick(self: ExplodeParticle) {.impl: "explodeparticle_normalTick".} =
  self.oldPos = self.pos
  self.uv = TextureUVCoordinateSet.fromOldSystem(8 - (self.age shl 3) div self.lifetime)
  if not (self.gravity <= 0'f32):
    self.velocity.y = float32(float64(self.gravity) * 0.04)
  else:
    self.velocity.y = self.velocity.y + 0.004'f32
  self.move(self.velocity)
  let vx = self.velocity.x
  self.velocity.x = vx * 0.9'f32
  self.velocity.y = self.velocity.y * 0.9'f32
  let vz = self.velocity.z
  self.velocity.z = 0.9'f32 * vz
  if self.onGround:
    self.velocity.x = vx * 0.63'f32
    self.velocity.z = vz * 0.63'f32
