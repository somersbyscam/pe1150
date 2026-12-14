import api
import gamemath
import gfxmodelstypes

proc construct(self: ElytraModel) {.impl: "elytramodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "elytra")
  construct(self.unk3c, 22, 0, 64, 32)
  construct(self.unk118, 22, 0, 64, 32)
  self.registerParts(self.unk3c)
  self.registerParts(self.unk118)
  self.activeMaterial = addr self.defaultMaterial
  self.unk3c.addBox(Vec3(x: -10.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 10.0'f32, y: 20.0'f32, z: 2.0'f32), 1.0'f32)
  self.unk118.mirror = true
  self.unk118.addBox(Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32), Vec3(x: 10.0'f32, y: 20.0'f32, z: 2.0'f32), 1.0'f32)

proc render(self: ElytraModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "elytramodel_render".} =
  var mref = MatrixStack.World.push()
  let m = mref.deref()
  let t5 = m.m[9] * 0.125'f32
  let t6 = m.m[10] * 0.125'f32
  let t7 = m.m[11] * 0.125'f32
  m.m[12] = m.m[8] * 0.125'f32 + m.m[12]
  m.m[13] = t5 + m.m[13]
  m.m[14] = t6 + m.m[14]
  m.m[15] = t7 + m.m[15]
  self.unk3c.render(self, scale, false)
  self.unk118.render(self, scale, false)
  destruct(mref)

proc setupAnim(self: ElytraModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "elytramodel_setupAnim".} =
  discard

proc prepareMobModel(self: ElytraModel, mob: Mob, time: float32, r: float32, a: float32) {.impl: "elytramodel_prepareMobModel".} =
  let deg = Math.DEGRAD
  let one = 1.0'f32
  var rotX = 15.0'f32 * deg
  var y = self.unk3c.getOrigin().y
  var rotZ = -15.0'f32 * deg
  var rotY = 0.0'f32
  if mob.isGliding():
    let vy = mob.velocity.y
    var glide = one
    if 0.0'f32 > vy:
      let vx = mob.velocity.x
      let vz = mob.velocity.z
      let length = sqrt((vz * vz + vx * vx) + vy * vy)
      let dir = if length >= 9.999999747378752e-05'f32: vy / length else: Vec3.ZERO.y
      glide = one - pow(-dir, 1.5'f32)
    let spread = (20.0'f32 * glide) * deg
    let rest = one - glide
    rotX = rotX * rest + spread
    rotZ = rest * rotZ + (glide * -90.0'f32) * deg
  elif mob.isSneaking():
    rotX = 40.0'f32 * deg
    rotZ = -45.0'f32 * deg
    rotY = deg * 5.0'f32
    y = 3.0'f32
  self.unk3c.pos.x = 5.0'f32
  self.unk3c.pos.y = y
  let oldX = mob.unkd3c
  let oldY = mob.unkd40
  let oldZ = mob.unkd44
  rotX = (rotX - oldX) * 0.10000000149011612'f32 + oldX
  mob.unkd3c = rotX
  rotY = (rotY - oldY) * 0.10000000149011612'f32 + oldY
  mob.unkd40 = rotY
  rotZ = (rotZ - oldZ) * 0.10000000149011612'f32 + oldZ
  mob.unkd44 = rotZ
  self.unk3c.rot.x = rotX
  self.unk3c.rot.y = rotY
  self.unk3c.rot.z = rotZ
  self.unk118.pos.x = -self.unk3c.pos.x
  self.unk118.rot.y = -rotY
  self.unk118.pos.y = self.unk3c.pos.y
  self.unk118.rot.x = rotX
  self.unk118.rot.z = -rotZ

proc destruct(self: ElytraModel) {.impl: "elytramodel_destruct".} =
  destruct(self.unk118)
  destruct(self.unk3c)
  destruct(self.defaultMaterial)
  Model_destruct(self)
