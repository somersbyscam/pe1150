import api
import gfxparticlestypes

proc construct(self: NoteParticle, region: BlockSource, kind: ParticleType) {.impl: "noteparticle_construct".} =
  construct(Particle(self), region, kind)
  self.uv = TextureUVCoordinateSet.fromOldSystem(0x40)

proc init(self: NoteParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "noteparticle_init".} =
  self.velocity.x = self.velocity.x * 0.01'f32
  self.velocity.z = 0.01'f32 * self.velocity.z
  self.velocity.y = self.velocity.y * 0.01'f32 + 0.2'f32
  let d = dir.x
  let scale = Math.mSinScale
  let pi = Math.PI
  let tau = pi + pi
  self.color.r = Math.mSin[int(f2i(tau * scale * d) and 0xffff)] * 0.65'f32 + 0.35'f32
  self.color.g = Math.mSin[int(f2i((0.3333333432674408'f32 + d) * scale * tau) and 0xffff)] * 0.65'f32 + 0.35'f32
  self.color.b = 0.65'f32 * Math.mSin[int(f2i((d + 0.6666666865348816'f32) * scale * tau) and 0xffff)] + 0.35'f32
  let s = self.size * 0.75'f32
  self.size = s
  self.baseSize = s
  self.lifetime = 6
  self.noPhysics = false

proc render(self: NoteParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "noteparticle_render".} =
  let t = ((float32(self.age) + partialTicks) / float32(self.lifetime)) * 32'f32

  let f = if 1'f32 < t: 1'f32 else: maxss(0'f32, t)
  self.size = f * self.baseSize
  Particle_render(self, tessellator, partialTicks)

proc normalTick(self: NoteParticle) {.impl: "noteparticle_normalTick".} =
  self.oldPos = self.pos
  self.oldRoll = self.roll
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
  self.velocity.x = vx * 0.66'f32
  self.velocity.y = 0.66'f32 * self.velocity.y
  self.velocity.z = vz * 0.66'f32
  if self.onGround:
    self.velocity.x = vx * 0.462'f32
    self.velocity.z = vz * 0.462'f32

proc destruct(self: NoteParticle) {.impl: "noteparticle_destruct".} =
  discard
