import api
import gfxparticlestypes

proc init(self: SmokeParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "smokeparticle_init".} =
  var m = 100'f32
  if data != 0:
    m = float32(data)
  let vx = self.velocity.x * 0.1'f32
  let vy = self.velocity.y * 0.1'f32
  let vz = 0.1'f32 * self.velocity.z
  self.velocity.x = vx + dir.x
  self.velocity.y = vy + dir.y
  self.velocity.z = vz + dir.z
  let c = Math.random() * 0.5'f32
  self.color.b = c
  self.color.g = c
  self.color.r = c
  let s = 0.0075'f32 * m * self.size
  self.size = s
  self.baseSize = s
  m = m * 0.08'f32
  self.lifetime = f2i(m / (Math.random() * 0.8'f32 + 0.2'f32))

proc destruct(self: SmokeParticle) {.impl: "smokeparticle_destruct".} =
  discard

proc normalTick(self: SmokeParticle) {.impl: "smokeparticle_normalTick".} =
  self.oldPos = self.pos
  self.velocity.y = self.velocity.y + 0.004'f32
  self.move(self.velocity)
  var vx = self.velocity.x
  var vz: float32
  if zfEq(self.pos.y, self.oldPos.y):
    vx = vx * 1.1'f32
    self.velocity.x = vx
    vz = 1.1'f32 * self.velocity.z
    self.velocity.z = vz
  else:
    vz = self.velocity.z
  self.velocity.x = vx * 0.96'f32
  self.velocity.y = 0.96'f32 * self.velocity.y
  self.velocity.z = vz * 0.96'f32
  if self.onGround:
    self.velocity.x = vx * 0.672'f32
    self.velocity.z = vz * 0.672'f32

proc render(self: SmokeParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "smokeparticle_render".} =
  let lifetime = self.lifetime
  let age = self.age
  self.uv = TextureUVCoordinateSet.fromOldSystem(8 - (age * 8) div lifetime)
  self.size = sat(((float32(age) + partialTicks) / float32(lifetime)) * 32'f32) * self.baseSize
  Particle_render(self, tessellator, partialTicks)
