import gamemath
import api
import gfxparticlestypes

proc init(self: DripParticle, pos: Vec3, dir: Vec3, data: int32, engine: var ParticleEngine) {.impl: "dripparticle_init".} =
  let zero = Vec3.ZERO
  self.velocity = zero
  let water = ord(self.kind) == 0x17
  self.color.r = (if water: 0.2'f32 else: 1'f32)
  self.color.g = (if water: 0.3'f32 else: 0'f32)
  self.color.b = (if water: 1'f32 else: 0'f32)
  let uv = TextureUVCoordinateSet.fromOldSystem(0x70)
  self.uv = uv
  self.size = 0.3'f32
  self.uv.u0 = uv.offsetWidthPixel(7'f32, 0'f32)
  self.uv.u1 = uv.offsetWidthPixel(9'f32, 0'f32)
  self.uv.v1 = uv.offsetHeightPixel(4'f32, 0'f32)
  self.gravity = 0.06'f32
  self.hangTime = 0x28
  self.lifetime = 0x3c
  self.velocity = zero

proc normalTick(self: DripParticle) {.impl: "dripparticle_normalTick".} =
  self.oldPos = self.pos
  let hang = self.hangTime
  if ord(self.kind) == 0x18:
    self.color.r = 1'f32
    self.color.g = 16'f32 / float32(0x38 - hang)
    self.color.b = 4'f32 / float32(0x30 - hang)
  let vy = self.velocity.y
  self.velocity.y = vy - self.gravity
  self.hangTime = hang - 1
  if 0 < hang:
    self.velocity.x = self.velocity.x * 0.02'f32
    self.velocity.y = (vy - self.gravity) * 0.02'f32
    self.velocity.z = 0.02'f32 * self.velocity.z
  self.move(self.velocity)
  var vx = self.velocity.x * 0.98'f32
  self.velocity.x = vx
  self.velocity.y = self.velocity.y * 0.98'f32
  var vz = 0.98'f32 * self.velocity.z
  self.velocity.z = vz
  if self.onGround:
    if ord(self.kind) == 0x17:
      self.lifetime = 0
      discard self.region.getLevel2().addParticle(ParticleType(0x15), self.pos, Vec3(), 0)
      vx = self.velocity.x
      vz = self.velocity.z
    self.velocity.x = vx * 0.7'f32
    self.velocity.z = vz * 0.7'f32
  let fb = self.region.getBlockAndData(initBlockPos(self.pos))
  let material = Block.mBlocks[fb.id.value].getMaterial()
  if material.isLiquid() or material.isSolid():
    let top = floor(self.pos.y) + 1'f32 - LiquidBlock.getHeightFromData(int32(fb.data))
    if self.pos.y < top:
      self.lifetime = 0

proc getParticleLightColor(self: DripParticle, partialTicks: float32): Color {.impl: "dripparticle_getParticleLightColor".} =
  if ord(self.kind) == 0x17:
    Particle_getParticleLightColor(self, partialTicks)
  else:
    Color.WHITE

proc destruct(self: DripParticle) {.impl: "dripparticle_destruct".} =
  discard
