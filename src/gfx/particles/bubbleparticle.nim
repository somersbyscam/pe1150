import api
import gfxparticlestypes

proc init(self: BubbleParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "bubbleparticle_init".} =
  let size = self.size
  self.size = (nextFloat01(Particle.SharedRandom) * 0.6'f32 + 0.2'f32) * size
  self.velocity.x = Math.random() * 0.04'f32 + -0.02'f32 + dir.x * 0.2'f32
  self.velocity.y = Math.random() * 0.04'f32 + -0.02'f32 + dir.y * 0.2'f32
  self.velocity.z = 0.04'f32 * Math.random() + -0.02'f32 + 0.2'f32 * dir.z
  if data == 0:
    self.color = Color.WHITE
  else:
    self.color = argbColor(data)
  self.uv = TextureUVCoordinateSet.fromOldSystem(int32(ord(data != 0)) * 2 + 0x20)
  self.lifetime = d2i(8.0 / (float64(Math.random()) * 0.8 + 0.2))

proc destruct(self: BubbleParticle) {.impl: "bubbleparticle_destruct".} =
  discard

proc normalTick(self: BubbleParticle) {.impl: "bubbleparticle_normalTick".} =
  self.oldPos = self.pos
  self.velocity.y = self.velocity.y + 0.002'f32
  self.move(self.velocity)
  self.velocity.x = self.velocity.x * 0.85'f32
  self.velocity.y = self.velocity.y * 0.85'f32
  self.velocity.z = 0.85'f32 * self.velocity.z
  if not self.region.getMaterial(initBlockPos(self.pos)).isType(MaterialType(5)):
    self.lifetime = 0
