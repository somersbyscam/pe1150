import api
import gfxparticlestypes

proc construct(self: HeartParticle, region: BlockSource, kind: ParticleType) {.impl: "heartparticle_construct".} =
  construct(Particle(self), region, kind)
  self.baseSize = 0
  self.lifetime = 0x10
  self.noPhysics = false
  self.uv = TextureUVCoordinateSet.fromOldSystem(0x50)

proc init(self: HeartParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "heartparticle_init".} =
  self.velocity.x = self.velocity.x * 0.01'f32
  self.velocity.z = 0.01'f32 * self.velocity.z
  self.velocity.y = self.velocity.y * 0.01'f32 + 0.1'f32
  var m = 1.5'f32
  if data != 0:
    m = float32(data) * 0.75'f32
  let s = self.size
  self.size = m * s
  self.baseSize = m * s
  self.normalTick()

proc render(self: HeartParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "heartparticle_render".} =
  let t = ((float32(self.age) + partialTicks) / float32(self.lifetime)) * 32'f32

  let f = if 1'f32 < t: 1'f32 else: maxss(0'f32, t)
  self.size = f * self.baseSize
  Particle_render(self, tessellator, partialTicks)

proc normalTick(self: HeartParticle) {.impl: "heartparticle_normalTick".} =
  self.oldPos = self.pos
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
  self.velocity.x = vx * 0.86'f32
  self.velocity.y = 0.86'f32 * self.velocity.y
  self.velocity.z = vz * 0.86'f32
  if self.onGround:
    self.velocity.x = vx * 0.602'f32
    self.velocity.z = vz * 0.602'f32

proc destruct(self: HeartParticle) {.impl: "heartparticle_destruct".} =
  discard
