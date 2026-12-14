import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: ExperienceOrbRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: float32) {.impl: "experienceorbrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.listener = newAppPlatformListener()
  self.unk90 = a2
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/experience_orb"), false)
  self.unk54 = 0.8'f32

proc render(self: ExperienceOrbRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "experienceorbrenderer_render".} =
  var mref = worldStack().push()
  translatePos(mref.deref()[], pos.x, pos.y, pos.z)
  matScale(mref.deref()[], self.unk90)
  let icon = ExperienceOrb(entity).getIconIndex()
  let time = (float32(entity.tickCount) + partialTicks) * 0.5'f32
  let red = (mthTable(ftoi(time * mthSinScale())) + 1'f32) * 0.5'f32
  let blue = (1'f32 + mthTable(ftoi((mthPi() * 1.3333334'f32 + time) * mthSinScale()))) * 0.1'f32
  let tint = Color(r: red, g: 1'f32, b: blue, a: 0.5'f32)
  let yaw = 180'f32 - self.dispatcher.getCameraRot().y
  glmRotate(mref.deref()[], yaw, 0, 1, 0)
  let pitch = self.dispatcher.getCameraRot().x * -0.75'f32
  glmRotate(mref.deref()[], pitch, 1, 0, 0)
  EntityShaderManager(self).setupShaderParameters(1'f32, tint, false)
  var material = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "entity_custom")
  let tessellator = tessInstance()
  tessellator.begin(4'i32)
  tessellator.normal(Vec3.UNIT_Y)
  let rounded = ((icon shr 31) and 3) + icon
  let column = (icon - (rounded and 0xffffffc'i32)) * 16
  let row = (rounded * 4) and not 15'i32
  let u0 = float32(column) * 0.015625'f32
  let v1 = float32(row + 16) * 0.015625'f32
  tessellator.vertexUV(-0.5'f32, -0.25'f32, 0'f32, u0, v1)
  let u1 = float32(column + 16) * 0.015625'f32
  tessellator.vertexUV(0.5'f32, -0.25'f32, 0'f32, u1, v1)
  let v0 = float32(row) * 0.015625'f32
  tessellator.vertexUV(0.5'f32, 0.75'f32, 0'f32, u1, v0)
  tessellator.vertexUV(-0.5'f32, 0.75'f32, 0'f32, u0, v0)
  if not BaseEntityRenderer(self).forceTessellateIntercept():
    tessellator.draw(material, self.texture)
  else:
    tessellator.triggerIntercept(material, self.texture)
  destruct(material)
  destruct(mref)

proc destruct(self: ExperienceOrbRenderer) {.impl: "experienceorbrenderer_destruct".} =
  destruct(self.texture)
  AppPlatformListener_destruct(self.listener)
  EntityRenderer_destruct(self)
