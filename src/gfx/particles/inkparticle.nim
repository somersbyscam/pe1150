import api
import gfxparticlestypes

proc init(self: InkParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "inkparticle_init".} =
  var m = 100'f32
  if data != 0:
    m = float32(data)
  let vx = self.velocity.x * 0.1'f32
  let vy = self.velocity.y * 0.1'f32
  let vz = 0.1'f32 * self.velocity.z
  self.velocity.x = vx + dir.x
  self.velocity.y = vy + dir.y
  self.velocity.z = vz + dir.z
  let c = Math.random() * 0.05'f32
  self.color.b = c
  self.color.g = c
  self.color.r = c
  let s = self.size
  let e = 0.0075'f32 * (s * m)
  self.size = e
  self.startSize = s * m * 0.00375'f32
  self.endSize = e
  m = m * 0.12'f32
  self.lifetime = f2i(m / (Math.random() * 0.8'f32 + 0.2'f32))

proc destruct(self: InkParticle) {.impl: "inkparticle_destruct".} =
  discard

proc normalTick(self: InkParticle) {.impl: "inkparticle_normalTick".} =
  self.oldPos = self.pos
  self.move(self.velocity)
  if self.region.getMaterial(initBlockPos(self.pos)).isType(MaterialType(0)):
    self.velocity.y = self.velocity.y + -0.008'f32
  var vx = self.velocity.x
  var vz: float32
  if zfEq(self.pos.y, self.oldPos.y):
    vx = vx * 1.1'f32
    self.velocity.x = vx
    vz = 1.1'f32 * self.velocity.z
    self.velocity.z = vz
  else:
    vz = self.velocity.z
  self.velocity.x = vx * 0.92'f32
  self.velocity.y = 0.92'f32 * self.velocity.y
  self.velocity.z = vz * 0.92'f32
  if self.onGround:
    self.velocity.x = vx * 0.644'f32
    self.velocity.z = vz * 0.644'f32
proc render(self: InkParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "inkparticle_render".} =
  let lifetime = self.lifetime
  let age = self.age
  self.uv = TextureUVCoordinateSet.fromOldSystem(8 - (age * 8) div lifetime)
  let f = sat(((float32(age) + partialTicks) / float32(lifetime)) * 16'f32)
  self.size = (self.endSize - self.startSize) * f + self.startSize
  Particle_render(self, tessellator, partialTicks)
