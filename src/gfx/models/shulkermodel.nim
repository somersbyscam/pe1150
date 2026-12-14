import api
import gfxmodelstypes

proc construct(self: ShulkerModel, geometry: GeometryPtr) {.impl: "shulkermodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "shulker")
  construct(self.head, 0, 0, 64, 32)
  construct(self.lid, 0, 0, 64, 32)
  construct(self.base, 0, 0, 64, 32)
  self.registerParts(self.lid)
  self.registerParts(self.base)
  self.registerParts(self.head)
  self.activeMaterial = addr self.defaultMaterial
  discard self.lid.load(geometry, "lid", nil)
  discard self.base.load(geometry, "base", nil)
  discard self.head.load(geometry, "head", nil)

proc attachTransform(m: ptr Matrix, face: int32) =
  case face
  of 1:
    glmRotate(m[], 180.0'f32, 1.0'f32, 0.0'f32, 0.0'f32)
    for i in 0 .. 3:
      m.m[12 + i] = m.m[12 + i] - (m.m[4 + i] + m.m[4 + i])
  of 2:
    glmRotate(m[], 180.0'f32, 0.0'f32, 0.0'f32, 1.0'f32)
    glmRotate(m[], 90.0'f32, 1.0'f32, 0.0'f32, 0.0'f32)
    for i in 0 .. 3:
      m.m[12 + i] = (m.m[8 + i] - m.m[4 + i]) + m.m[12 + i]
  of 3:
    glmRotate(m[], 90.0'f32, 1.0'f32, 0.0'f32, 0.0'f32)
    for i in 0 .. 3:
      m.m[12 + i] = (-m.m[4 + i] - m.m[8 + i]) + m.m[12 + i]
  of 4:
    glmRotate(m[], -90.0'f32, 0.0'f32, 0.0'f32, 1.0'f32)
    glmRotate(m[], 90.0'f32, 1.0'f32, 0.0'f32, 0.0'f32)
    for i in 0 .. 3:
      m.m[12 + i] = (-m.m[i] - m.m[4 + i]) + m.m[12 + i]
  of 5:
    glmRotate(m[], 90.0'f32, 0.0'f32, 0.0'f32, 1.0'f32)
    glmRotate(m[], 90.0'f32, 1.0'f32, 0.0'f32, 0.0'f32)
    for i in 0 .. 3:
      m.m[12 + i] = (m.m[i] - m.m[4 + i]) + m.m[12 + i]
  else:
    discard

proc render(self: ShulkerModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "shulkermodel_render".} =
  let peek = Shulker(entity).getClientPeekAmount(bob - float32(entity.tickCount))
  self.peekAmount = peek
  self.peekAngle = (peek + 0.5'f32) * Math.PI
  self.setupAnim(time, r, bob, yRot, xRot, scale)
  var mref = MatrixStack.World.push()
  if not entity.isInvisible():
    self.lid.render(self, scale, false)
    self.base.render(self, scale, false)
  let m = mref.deref()
  attachTransform(m, Shulker(entity).getAttachFace())
  self.head.render(self, scale, false)
  destruct(mref)

proc setupAnim(self: ShulkerModel, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "shulkermodel_setupAnim".} =
  let ss = Math.mSinScale
  var f3 = mthTable(ftoi(ss * self.peekAngle))
  let pi = Math.PI
  var y: float32
  if not (self.peekAngle > pi):
    y = 16.0'f32
  else:
    y = mthTable(ftoi(bob * 0.1'f32 * ss)) * 0.7'f32 + 16.0'f32
  y = 8.0'f32 * f3 + y
  self.lid.setPos(Vec3(x: 0.0'f32, y: y, z: 0.0'f32))
  var f2 = 0.0'f32
  if not (0.3'f32 >= self.peekAmount):
    f3 = f3 + -1.0'f32
    f3 = f3 * f3
    f2 = f3 * f3 * 0.125'f32 * pi
  self.lid.rot.y = f2
  let degrad = Math.DEGRAD
  self.head.rot.x = xRot * degrad
  self.head.rot.y = yRot * degrad

proc destruct(self: ShulkerModel) {.impl: "shulkermodel_destruct".} =
  destruct(self.base)
  destruct(self.lid)
  destruct(self.head)
  destruct(self.defaultMaterial)
  Model_destruct(self)
