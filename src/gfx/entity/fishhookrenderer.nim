import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: FishHookRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "fishhookrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.listener = newAppPlatformListener()
  construct(self.hookMesh)
  construct(self.lineMesh)
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/fishhook"), false)

proc destruct(self: FishHookRenderer) {.impl: "fishhookrenderer_destruct".} =
  destruct(self.texture)
  destruct(self.lineMesh)
  destruct(self.hookMesh)
  AppPlatformListener_destruct(self.listener)
  EntityRenderer_destruct(self)

proc onAppSuspended(self: FishHookRenderer) {.impl: "fishhookrenderer_onAppSuspended".} =
  self.hookMesh.reset()

proc render(self: FishHookRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "fishhookrenderer_render".} =
  if not self.hookMesh.isValid():
    let tessellator = Tessellator.instance
    self.tessellate(tessellator)
    var built = tessellator.`end`(nil, false)
    self.hookMesh.assign(built)
    destruct(built)
  var mref = worldStack().push()
  translatePos(mref.deref()[], pos.x, pos.y, pos.z)
  let oldScale = entity.unkd0
  let scale = (entity.unkcc - oldScale) * partialTicks + oldScale
  matScale(mref.deref()[], scale)
  EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, partialTicks, false)
  if BaseEntityRenderer(self).forceTessellateIntercept():
    let tessellator = Tessellator.instance
    self.tessellate(tessellator)
    tessellator.triggerIntercept(EntityShaderManager(self).getTransparentEntityMaterial(), self.texture)
  else:
    self.hookMesh.render(EntityShaderManager(self).getTransparentEntityMaterial(), self.texture, 0, 0)
  destruct(mref)

proc tessellate(self: FishHookRenderer, tessellator: Tessellator) {.impl: "fishhookrenderer_tessellate".} =
  let negY = Vec3(x: -Vec3.UNIT_Y.x, y: -Vec3.UNIT_Y.y, z: -Vec3.UNIT_Y.z)
  let negX = Vec3(x: -Vec3.UNIT_X.x, y: -Vec3.UNIT_X.y, z: -Vec3.UNIT_X.z)
  tessellator.begin(McePrimitiveMode(1), 0x24'i32)
  tessellator.normal(negY)
  tessellator.vertexUV(-0.1'f32, 0.1'f32, -0.1'f32, 0'f32, 0'f32)
  tessellator.vertexUV(-0.1'f32, 0.1'f32, 0.1'f32, 0.125'f32, 0'f32)
  tessellator.vertexUV(0.1'f32, 0.1'f32, 0.1'f32, 0.125'f32, 1'f32)
  tessellator.vertexUV(0.1'f32, 0.1'f32, -0.1'f32, 0'f32, 1'f32)
  tessellator.normal(Vec3.UNIT_Y)
  tessellator.vertexUV(-0.1'f32, -0.1'f32, -0.1'f32, 0.125'f32, 0'f32)
  tessellator.vertexUV(-0.1'f32, -0.1'f32, 0.1'f32, 0.25'f32, 0'f32)
  tessellator.vertexUV(0.1'f32, -0.1'f32, 0.1'f32, 0.25'f32, 1'f32)
  tessellator.vertexUV(0.1'f32, -0.1'f32, -0.1'f32, 0.125'f32, 1'f32)
  tessellator.normal(Vec3.UNIT_X)
  tessellator.vertexUV(-0.1'f32, -0.1'f32, -0.1'f32, 0.25'f32, 0'f32)
  tessellator.vertexUV(-0.1'f32, -0.1'f32, 0.1'f32, 0.375'f32, 0'f32)
  tessellator.vertexUV(-0.1'f32, 0.1'f32, 0.1'f32, 0.375'f32, 1'f32)
  tessellator.vertexUV(-0.1'f32, 0.1'f32, -0.1'f32, 0.25'f32, 1'f32)
  tessellator.normal(negX)
  tessellator.vertexUV(0.1'f32, -0.1'f32, -0.1'f32, 0.375'f32, 0'f32)
  tessellator.vertexUV(0.1'f32, -0.1'f32, 0.1'f32, 0.5'f32, 0'f32)
  tessellator.vertexUV(0.1'f32, 0.1'f32, 0.1'f32, 0.5'f32, 1'f32)
  tessellator.vertexUV(0.1'f32, 0.1'f32, -0.1'f32, 0.375'f32, 1'f32)

  tessellator.normal(Vec3.UNIT_X)
  tessellator.vertexUV(-0.1'f32, -0.1'f32, -0.1'f32, 0.5'f32, 0'f32)
  tessellator.vertexUV(0.1'f32, -0.1'f32, -0.1'f32, 0.625'f32, 0'f32)
  tessellator.vertexUV(0.1'f32, 0.1'f32, -0.1'f32, 0.625'f32, 1'f32)
  tessellator.vertexUV(-0.1'f32, 0.1'f32, -0.1'f32, 0.5'f32, 1'f32)
  tessellator.normal(negX)
  tessellator.vertexUV(-0.1'f32, -0.1'f32, 0.1'f32, 0.625'f32, 0'f32)
  tessellator.vertexUV(0.1'f32, -0.1'f32, 0.1'f32, 0.75'f32, 0'f32)
  tessellator.vertexUV(0.1'f32, 0.1'f32, 0.1'f32, 0.75'f32, 1'f32)
  tessellator.vertexUV(-0.1'f32, 0.1'f32, 0.1'f32, 0.625'f32, 1'f32)
  tessellator.normal(Vec3.UNIT_X)
  tessellator.vertexUV(-0.1666666716337204'f32, -0.1'f32, 0'f32, 0.75'f32, 0'f32)
  tessellator.vertexUV(0.0333333313465118'f32, -0.1'f32, 0'f32, 0.875'f32, 0'f32)
  tessellator.vertexUV(0.0333333313465118'f32, -0.3'f32, 0'f32, 0.875'f32, 1'f32)
  tessellator.vertexUV(-0.1666666716337204'f32, -0.3'f32, 0'f32, 0.75'f32, 1'f32)
  tessellator.normal(Vec3.UNIT_X)
  tessellator.vertexUV(-0.1'f32, 0.1'f32, 0'f32, 0.875'f32, 1'f32)
  tessellator.vertexUV(0.1'f32, 0.1'f32, 0'f32, 1'f32, 1'f32)
  tessellator.vertexUV(0.1'f32, 0.3'f32, 0'f32, 1'f32, 0'f32)
  tessellator.vertexUV(-0.1'f32, 0.3'f32, 0'f32, 0.875'f32, 0'f32)
  tessellator.normal(Vec3.UNIT_Z)
  tessellator.vertexUV(0'f32, 0.1'f32, -0.1'f32, 0.875'f32, 1'f32)
  tessellator.vertexUV(0'f32, 0.1'f32, 0.1'f32, 1'f32, 1'f32)
  tessellator.vertexUV(0'f32, 0.3'f32, 0.1'f32, 1'f32, 0'f32)
  tessellator.vertexUV(0'f32, 0.3'f32, -0.1'f32, 0.875'f32, 0'f32)
