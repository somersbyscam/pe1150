import gamemath
import api
import gfxparticlestypes

proc construct(self: SpellParticle, region: BlockSource, kind: ParticleType) {.impl: "spellparticle_construct".} =
  construct(Particle(self), region, kind)
  self.baseTex = 0x80
  if ord(kind) == 0x25:
    self.baseTex = 0x90
    let c = nextFloat01(region.getLevel2().getRandom()) * 0.5'f32 + 0.35'f32
    self.color.r = c
    self.color.g = 0
    self.color.b = c
    self.color.a = 1'f32
  elif ord(kind) == 0x1c:
    self.baseTex = 0x90
  else:
    self.baseTex = 0x80
  self.noPhysics = false
  self.layer = 2

proc init(self: SpellParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "spellparticle_init".} =
  var a = Math.random()
  var b = Math.random()
  self.velocity.x = a + -0.9'f32 + b * 0.8'f32
  self.velocity.y = Math.random() * 0.8'f32 + 0.6'f32
  a = Math.random()
  b = Math.random()
  self.velocity.z = -0.9'f32 + a + 0.8'f32 * b
  a = Math.random()
  b = Math.random()
  let vx = self.velocity.x
  let vy = self.velocity.y
  let vz = self.velocity.z
  var s = a + 1'f32 + b
  let inv = 1'f32 / sqrt(vz * vz + vx * vx + vy * vy)
  let k = 0.15'f32 * s
  s = s * 0.060000002'f32 * inv
  self.velocity.x = vx * s
  self.velocity.z = s * vz
  self.velocity.y = inv * k * vy * 0.08000000566244125'f32 + 0.020000001415610313'f32
  self.size = self.size * 0.75'f32
  self.lifetime = d2i(8.0 / (float64(Math.random()) * 0.8 + 0.2))
  self.color = argbColor(data)

proc destruct(self: SpellParticle) {.impl: "spellparticle_destruct".} =
  discard

proc normalTick(self: SpellParticle) {.impl: "spellparticle_normalTick".} =
  self.oldPos = self.pos
  self.uv = TextureUVCoordinateSet.fromOldSystem((self.baseTex + 7) - (self.age shl 3) div self.lifetime)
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
