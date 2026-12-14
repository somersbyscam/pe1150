import api

proc construct(self: WolfRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr) {.impl: "wolfrenderer_construct".} =
  let model = newWolfModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/wolf/wolf"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.5'f32)
  destruct(skin)
  self.textures[0] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/wolf/wolf_angry"), false)
  self.textures[1] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/wolf/wolf_tame"), false)

proc getBob(self: WolfRenderer, mob: Mob, partialTicks: float32): float32 {.impl: "wolfrenderer_getBob".} =
  Wolf(mob).getTailAngle(partialTicks)

proc render(self: WolfRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "wolfrenderer_render".} =
  var color = PaletteColor(0)
  if entity.isTame():
    color = entity.getColor()
  entity.unke4 = Palette.getColor(color)
  let angry = entity.getStatusFlag(EntityFlags(0x18))
  let owned = entity.getPlayerOwner() != nil
  if angry:
    self.renderModel(self.model, self.textures[0], entity, pos, yaw, partialTicks)
  elif owned:
    self.renderModel(self.model, self.textures[1], entity, pos, yaw, partialTicks)
  else:
    self.renderModel(self.model, self.skin, entity, pos, yaw, partialTicks)

proc destruct(self: WolfRenderer) {.impl: "wolfrenderer_destruct".} =
  destruct(self.textures[1])
  destruct(self.textures[0])
  MobRenderer_destruct(self)
