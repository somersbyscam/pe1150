import api
import gfxparticlestypes

proc init(self: FallingDustParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "fallingdustparticle_init".} =
  self.color = argbColor(data)
  self.velocity = Vec3.ZERO
  self.roll = Math.TAU * Math.random()
  self.rollSpeed = (Math.random() + -0.5'f32) * 0.1'f32
  let s = self.size * 0.6749999523162842'f32
  self.size = s
  self.baseSize = s
  let k = float32(self.unkdc) * 0.9'f32
  self.lifetime = f2i(k / (Math.random() * 0.8'f32 + 0.2'f32))

proc destruct(self: FallingDustParticle) {.impl: "fallingdustparticle_destruct".} =
  discard

proc normalTick(self: FallingDustParticle) {.impl: "fallingdustparticle_normalTick".} =
  self.oldPos = self.pos
  self.oldRoll = self.roll
  self.roll = self.roll + self.rollSpeed * Math.PI
  self.move(self.velocity)
  let vy = self.velocity.y + -0.003'f32
  self.velocity.y = vy
  if not (-0.14'f32 <= vy):
    self.velocity.y = -0.14'f32

proc render(self: FallingDustParticle, tessellator: Tessellator, partialTicks: float32) {.impl: "fallingdustparticle_render".} =
  let n = self.unkdc
  self.uv = TextureUVCoordinateSet.fromOldSystem((n div 4) - ((self.age div 4) * n) div self.lifetime)
  Particle_render(self, tessellator, partialTicks)

proc getParticleLightColor(self: FallingDustParticle, partialTicks: float32): Color {.impl: "fallingdustparticle_getParticleLightColor".} =
  let bounds = self.aabb.getBounds()
  var bp = initBlockPos(vec3(self.pos.x, bounds.y * 0.66'f32 + -0.3'f32 + self.pos.y, self.pos.z))
  if self.unke4:
    let fb = self.region.getBlockAndData(bp)
    let air = FullBlock.AIR
    if fb.id.value == air.id.value and fb.data == air.data:
      self.unke4 = false
    bp.y = bp.y - 1
  LightTexture.getColorForUV(self.region.getLightColor(bp, Brightness.MIN))
