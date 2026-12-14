import api
import gfxparticlestypes

proc init(self: RisingRedDustParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "risingreddustparticle_init".} =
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
  let s = 0.75'f32 * float32(m) * self.size
  self.size = s
  self.baseSize = s
  self.unke0 = dir.y
  let k = float32(m) * 1100'f32
  let r = Math.random()

  let sel = if 0.8'f32 < r: 0.8'f32 else: maxss(0.4'f32, r)
  self.rise = (1'f32 / (sel * k)) * self.unke0
  self.lifetime = f2i(8'f32 / Math.random() + 10'f32) *% m

proc destruct(self: RisingRedDustParticle) {.impl: "risingreddustparticle_destruct".} =
  discard

proc normalTick(self: RisingRedDustParticle) {.impl: "risingreddustparticle_normalTick".} =
  self.oldPos = self.pos
  let t = (float32(self.age) / float32(self.lifetime)) * 8'f32
  let u0 = maxss(0.5'f32 - float32(f2i(t)) * 0.0625'f32, 0'f32)
  let u1 = maxss(0.5'f32 - float32(f2i(t + 1'f32)) * 0.0625'f32, 0'f32)
  var uv: TextureUVCoordinateSet
  construct(uv, u0, 0.5625'f32, u1, 0.625'f32, 0x80'u16, 0x80'u16, ResourceLocation(path: ""), 1'f32)
  self.uv = uv
  self.velocity.y = self.velocity.y + self.rise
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
proc render(self: RisingRedDustParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "risingreddustparticle_render".} =
  self.size = sat(((float32(self.age) + partialTicks) / float32(self.lifetime)) * 32'f32) * self.baseSize
  Particle_render(self, tessellator, partialTicks)
