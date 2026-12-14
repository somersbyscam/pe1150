import api
import gfxparticlestypes

proc construct(self: CritParticle, region: BlockSource, kind: ParticleType) {.impl: "critparticle_construct".} =
  construct(Particle(self), region, kind)
  self.visible = true
  self.baseSize = 0
  self.uv = TextureUVCoordinateSet.fromOldSystem(0x41)
  self.noPhysics = false

proc init(self: CritParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "critparticle_init".} =
  let vx = self.velocity.x * 0.1'f32
  let vy = self.velocity.y * 0.1'f32
  let vz = 0.1'f32 * self.velocity.z
  self.velocity.x = dir.x * 0.4'f32 + vx
  self.velocity.y = dir.y * 0.4'f32 + vy
  self.velocity.z = 0.4'f32 * dir.z + vz
  var m = 1'i32
  if data != 0:
    m = data
  let c = Math.random() * 0.3'f32 + 0.6'f32
  self.color.b = c
  self.color.g = c
  self.color.r = c
  let s = 0.75'f32 * float32(m) * self.size
  self.size = s
  self.baseSize = s
  self.lifetime = f2i((6'f32 / (Math.random() * 0.8'f32 + 0.6'f32)) * float32(m)) *% m
  self.normalTick()

proc destruct(self: CritParticle) {.impl: "critparticle_destruct".} =
  discard

proc normalTick(self: CritParticle) {.impl: "critparticle_normalTick".} =
  self.oldPos = self.pos
  self.move(self.velocity)
  self.color.g = self.color.g * 0.96'f32
  self.color.b = self.color.b * 0.9'f32
  let vx = self.velocity.x
  self.velocity.x = vx * 0.7'f32
  let vz = self.velocity.z
  self.velocity.z = 0.7'f32 * vz
  self.velocity.y = self.velocity.y * 0.7'f32 + -0.02'f32
  if self.onGround:
    self.velocity.x = vx * 0.4899999797344208'f32
    self.velocity.z = vz * 0.4899999797344208'f32

proc render(self: CritParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "critparticle_render".} =
  if self.visible:
    self.size = sat(((float32(self.age) + partialTicks) / float32(self.lifetime)) * 32'f32) * self.baseSize
    Particle_render(self, tessellator, partialTicks)
