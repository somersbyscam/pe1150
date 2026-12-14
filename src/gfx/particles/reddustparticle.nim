import api
import gfxparticlestypes

proc init(self: RedDustParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "reddustparticle_init".} =
  var m = 1'i32
  if data != 0:
    m = data
  self.velocity.x = self.velocity.x * 0.1'f32
  self.velocity.y = self.velocity.y * 0.1'f32
  self.velocity.z = 0.1'f32 * self.velocity.z
  self.color.r = 1'f32
  self.color.b = 0
  self.color.g = 0
  let f = Math.random() * 0.4'f32 + 0.6'f32
  self.color.r = self.color.r * f * (Math.random() * 0.2'f32 + 0.8'f32)
  self.color.g = self.color.g * f * (Math.random() * 0.2'f32 + 0.8'f32)
  self.color.b = f * self.color.b * (0.2'f32 * Math.random() + 0.8'f32)
  let s = float32(m) * 0.75'f32 * self.size
  self.size = s
  self.baseSize = s
  self.lifetime = d2i(8.0 / (float64(Math.random()) * 0.8 + 0.2)) *% m

proc destruct(self: RedDustParticle) {.impl: "reddustparticle_destruct".} =
  discard

proc normalTick(self: RedDustParticle) {.impl: "reddustparticle_normalTick".} =
  self.oldPos = self.pos
  self.uv = TextureUVCoordinateSet.fromOldSystem(8 - (self.age shl 3) div self.lifetime)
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
proc render(self: RedDustParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "reddustparticle_render".} =
  self.size = sat(((float32(self.age) + partialTicks) / float32(self.lifetime)) * 32'f32) * self.baseSize
  Particle_render(self, tessellator, partialTicks)
