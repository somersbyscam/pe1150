import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: PaintingRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "paintingrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.listener = newAppPlatformListener()
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "textures/painting/kz"), false)

proc destruct(self: PaintingRenderer) {.impl: "paintingrenderer_destruct".} =
  destruct(self.texture)
  for mesh in self.meshes.mvalues:
    destruct(mesh)
  self.meshes.clear()
  AppPlatformListener_destruct(self.listener)
  EntityRenderer_destruct(self)

proc onAppSuspended(self: PaintingRenderer) {.impl: "paintingrenderer_onAppSuspended".} =
  for mesh in self.meshes.mvalues:
    destruct(mesh)
  self.meshes.clear()

proc render(self: PaintingRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "paintingrenderer_render".} =
  let painting = Painting(entity)
  let mesh = self.getMesh(painting.getCurrentMotive())
  var mref = worldStack().push()
  translatePos(mref.deref()[], pos.x, pos.y, pos.z)
  glmRotate(mref.deref()[], yaw, 0, 1, 0)
  EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, partialTicks, false)
  matScale(mref.deref()[], 0.0625'f32)
  if not BaseEntityRenderer(self).forceTessellateIntercept():
    mesh[].render(EntityShaderManager(self).getTransparentEntityMaterial(), self.texture, 0'u32, 0'u32)
  else:
    let motive = painting.getCurrentMotive()
    let w = motive[].getWidth()
    let h = motive[].getHeight()
    let u = motive[].getUo()
    let v = motive[].getVo()
    self.tessellatePainting(tessInstance(), w, h, u, v)
    tessInstance().triggerIntercept(EntityShaderManager(self).getTransparentEntityMaterial(), self.texture)
  destruct(mref)

proc getMesh(self: PaintingRenderer, motive: ptr Motive): ptr MceMesh {.impl: "paintingrenderer_getMesh".} =
  let key = cast[uint](motive)
  result = self.meshes.getPtr(key)
  if result != nil:
    return
  var empty: MceMesh
  construct(empty)
  self.meshes.emplace(key, empty)
  result = self.meshes.getPtr(key)
  let w = motive[].getWidth()
  let h = motive[].getHeight()
  let u = motive[].getUo()
  let v = motive[].getVo()
  self.tessellatePainting(tessInstance(), w, h, u, v)
  var built = tessInstance().`end`(nil, false)
  result[].assign(built)
  destruct(built)

proc tessellate(self: PaintingRenderer, tessellator: Tessellator, motive: ptr Motive) {.impl: "paintingrenderer_tessellate".} =
  if motive != nil:
    let w = motive[].getWidth()
    let h = motive[].getHeight()
    let u = motive[].getUo()
    let v = motive[].getVo()
    self.tessellatePainting(tessellator, w, h, u, v)

proc buildPainting(self: PaintingRenderer, w: int32, h: int32, u: int32, v: int32): MceMesh {.impl: "paintingrenderer_buildPainting".} =
  self.tessellatePainting(tessInstance(), w, h, u, v)
  tessInstance().`end`(nil, false)

proc tessellatePainting(self: PaintingRenderer, tessellator: Tessellator, w: int32, h: int32, u: int32, v: int32) {.impl: "paintingrenderer_tessellatePainting".} =
  tessellator.begin(0'i32)
  const unit = 0.00390625'f32
  if not (15'i32 < w):
    return
  let left = float32(-w) * 0.5'f32
  let lower = float32(-h) * 0.5'f32
  var column = 0'i32
  while true:
    if 15'i32 < h:
      let edge = column * 16 + 16
      let x1 = float32(edge) + left
      let x2 = float32(column * 16) + left
      let u2 = float32(w + u + column * -16) * unit
      let u1 = float32((w + u) - edge) * unit
      var row = 0'i32
      var top = 16'i32
      var texel = v + -16'i32 + h
      while true:
        row += 1
        let yTop = float32(top) + lower
        let yBottom = float32(top - 16) + lower
        let v1 = float32(texel + 16) * unit
        tessellator.normal(Vec3.NEG_UNIT_Z)
        tessellator.vertexUV(x1, yBottom, -0.5'f32, u1, v1)
        tessellator.vertexUV(x2, yBottom, -0.5'f32, u2, v1)
        tessellator.vertexUV(x2, yTop, -0.5'f32, u2, float32(texel) * unit)
        tessellator.vertexUV(x1, yTop, -0.5'f32, u1, float32(texel) * unit)
        tessellator.normal(Vec3.UNIT_Z)
        tessellator.vertexUV(x1, yTop, 0.5'f32, 0.75'f32, 0'f32)
        tessellator.vertexUV(x2, yTop, 0.5'f32, 0.8125'f32, 0'f32)
        tessellator.vertexUV(x2, yBottom, 0.5'f32, 0.8125'f32, 0.0625'f32)
        tessellator.vertexUV(x1, yBottom, 0.5'f32, 0.75'f32, 0.0625'f32)
        tessellator.normal(Vec3.UNIT_Y)
        tessellator.vertexUV(x1, yTop, -0.5'f32, 0.75'f32, 0.001953125'f32)
        tessellator.vertexUV(x2, yTop, -0.5'f32, 0.8125'f32, 0.001953125'f32)
        tessellator.vertexUV(x2, yTop, 0.5'f32, 0.8125'f32, 0.001953125'f32)
        tessellator.vertexUV(x1, yTop, 0.5'f32, 0.75'f32, 0.001953125'f32)
        tessellator.normal(Vec3.NEG_UNIT_Y)
        tessellator.vertexUV(x1, yBottom, 0.5'f32, 0.75'f32, 0.001953125'f32)
        tessellator.vertexUV(x2, yBottom, 0.5'f32, 0.8125'f32, 0.001953125'f32)
        tessellator.vertexUV(x2, yBottom, -0.5'f32, 0.8125'f32, 0.001953125'f32)
        tessellator.vertexUV(x1, yBottom, -0.5'f32, 0.75'f32, 0.001953125'f32)
        tessellator.normal(Vec3.UNIT_X)
        tessellator.vertexUV(x1, yTop, 0.5'f32, 0.751953125'f32, 0'f32)
        tessellator.vertexUV(x1, yBottom, 0.5'f32, 0.751953125'f32, 0.0625'f32)
        tessellator.vertexUV(x1, yBottom, -0.5'f32, 0.751953125'f32, 0.0625'f32)
        tessellator.vertexUV(x1, yTop, -0.5'f32, 0.751953125'f32, 0'f32)
        tessellator.normal(Vec3.NEG_UNIT_X)
        tessellator.vertexUV(x2, yTop, -0.5'f32, 0.751953125'f32, 0'f32)
        tessellator.vertexUV(x2, yBottom, -0.5'f32, 0.751953125'f32, 0.0625'f32)
        tessellator.vertexUV(x2, yBottom, 0.5'f32, 0.751953125'f32, 0.0625'f32)
        tessellator.vertexUV(x2, yTop, 0.5'f32, 0.751953125'f32, 0'f32)
        top += 16
        texel += -16
        if not (row < h div 16'i32):
          break
    column += 1
    if not (column < w div 16'i32):
      break
