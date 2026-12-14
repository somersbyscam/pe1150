import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: ItemSpriteRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, item: Item, glint: bool) {.impl: "itemspriterenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.listener = newAppPlatformListener()
  self.item = item
  construct(self.mesh)
  self.glint = glint
  self.unk54 = 1.2'f32

proc destruct(self: ItemSpriteRenderer) {.impl: "itemspriterenderer_destruct".} =
  destruct(self.mesh)
  AppPlatformListener_destruct(self.listener)
  EntityRenderer_destruct(self)

proc render(self: ItemSpriteRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "itemspriterenderer_render".} =
  if not self.mesh.isValid():
    self.buildQuad(entity, self.mesh)
  self.renderQuad(entity, self.mesh, pos, yaw, partialTicks)

proc buildQuad(self: ItemSpriteRenderer, entity: Entity, mesh: var MceMesh) {.impl: "itemspriterenderer_buildQuad".} =
  let uv = self.getIcon(entity)
  let tessellator = Tessellator.instance
  let u1 = uv.u1
  let u0 = uv.u0
  let v0 = uv.v0
  let v1 = uv.v1
  tessellator.begin(4)
  tessellator.normal(Vec3.UNIT_Z)
  tessellator.vertexUV(-0.5'f32, -0.25'f32, 0'f32, u0, v1)
  tessellator.vertexUV(0.5'f32, -0.25'f32, 0'f32, u1, v1)
  tessellator.vertexUV(0.5'f32, 0.75'f32, 0'f32, u1, v0)
  tessellator.vertexUV(-0.5'f32, 0.75'f32, 0'f32, u0, v0)
  var built = tessellator.`end`(nil, false)
  mesh.assign(built)
  destruct(built)

proc renderQuad(self: ItemSpriteRenderer, entity: Entity, mesh: var MceMesh, pos: Vec3, a3: float32, a4: float32) {.impl: "itemspriterenderer_renderQuad".} =
  var mref = worldStack().push()
  translatePos(mref.deref()[], pos.x, pos.y, pos.z)
  matScale(mref.deref()[], 0.5'f32)
  glmRotate(mref.deref()[], 180'f32 - self.dispatcher.getCameraRot().y, 0, 1, 0)
  glmRotate(mref.deref()[], -self.dispatcher.getCameraRot().x, 1, 0, 0)
  let oldScale = entity.unkd0
  matScale(mref.deref()[], (entity.unkcc - oldScale) * a4 + oldScale)
  if self.isGlint(entity):
    EntityShaderManager(self).setupFoilShaderParameters(entity, self.getIcon(entity)[], a4)
    if BaseEntityRenderer(self).forceTessellateIntercept():
      let uv = self.getIcon(entity)
      let tessellator = Tessellator.instance
      let u0 = uv.u0
      let v0 = uv.v0
      let u1 = uv.u1
      let v1 = uv.v1
      tessellator.begin(4)
      tessellator.normal(Vec3.UNIT_Z)
      tessellator.vertexUV(-0.5'f32, -0.25'f32, 0'f32, u0, v1)
      tessellator.vertexUV(0.5'f32, -0.25'f32, 0'f32, u1, v1)
      tessellator.vertexUV(0.5'f32, 0.75'f32, 0'f32, u1, v0)
      tessellator.vertexUV(-0.5'f32, 0.75'f32, 0'f32, u0, v0)
      tessellator.triggerIntercept(self.unk64, ItemRenderer.getGraphics(self.item))
    else:
      mesh.render(self.unk64, ItemRenderer.getGraphics(self.item), self.unk70, 0, 0)
  else:
    EntityShaderManager(self).setupShaderParameters(entity, a4)
    if BaseEntityRenderer(self).forceTessellateIntercept():
      let uv = self.getIcon(entity)
      let tessellator = Tessellator.instance
      let u0 = uv.u0
      let v0 = uv.v0
      let u1 = uv.u1
      let v1 = uv.v1
      tessellator.begin(4)
      tessellator.normal(Vec3.UNIT_Z)
      tessellator.vertexUV(-0.5'f32, -0.25'f32, 0'f32, u0, v1)
      tessellator.vertexUV(0.5'f32, -0.25'f32, 0'f32, u1, v1)
      tessellator.vertexUV(0.5'f32, 0.75'f32, 0'f32, u1, v0)
      tessellator.vertexUV(-0.5'f32, 0.75'f32, 0'f32, u0, v0)
      tessellator.triggerIntercept(EntityShaderManager(self).getTransparentEntityMaterial(), ItemRenderer.getGraphics(self.item))
    else:
      mesh.render(EntityShaderManager(self).getTransparentEntityMaterial(), ItemRenderer.getGraphics(self.item), 0, 0)
  destruct(mref)

proc onAppSuspended(self: ItemSpriteRenderer) {.impl: "itemspriterenderer_onAppSuspended".} =
  self.mesh.reset()

proc getIcon(self: ItemSpriteRenderer, a0: Entity): ptr TextureUVCoordinateSet {.impl: "itemspriterenderer_getIcon".} =
  self.item.getIcon(0, 0, false)

proc isGlint(self: ItemSpriteRenderer, entity: Entity): bool {.impl: "itemspriterenderer_isGlint".} =
  self.glint

proc tessellateQuad(self: ItemSpriteRenderer, tessellator: Tessellator, entity: Entity) {.impl: "itemspriterenderer_tessellateQuad".} =
  let uv = self.getIcon(entity)
  let u1 = uv.u1
  let u0 = uv.u0
  let v0 = uv.v0
  let v1 = uv.v1
  tessellator.begin(4)
  tessellator.normal(Vec3.UNIT_Z)
  tessellator.vertexUV(-0.5'f32, -0.25'f32, 0'f32, u0, v1)
  tessellator.vertexUV(0.5'f32, -0.25'f32, 0'f32, u1, v1)
  tessellator.vertexUV(0.5'f32, 0.75'f32, 0'f32, u1, v0)
  tessellator.vertexUV(-0.5'f32, 0.75'f32, 0'f32, u0, v0)
