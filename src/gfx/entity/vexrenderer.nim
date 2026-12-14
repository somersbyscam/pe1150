import ../models/gfxmodelstypes
import api

proc construct(self: VexRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: VexModel) {.impl: "vexrenderer_construct".} =
  let armor1 = newHumanoidModel(1'f32, 0'f32, 0x40, 0x20)
  let armor2 = newHumanoidModel(0.5'f32, 0'f32, 0x40, 0x20)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/vex/vex"), false)
  construct(HumanoidMobRenderer(self), dispatcher, a2, armor1, armor2, skin, 0.5'f32)
  destruct(skin)
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/vex/vex"), false)
  self.chargingTexture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/vex/vex_charging"), false)
  self.model.activeTexture = addr self.texture

proc render(self: VexRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "vexrenderer_render".} =
  HumanoidMobRenderer_render(self, entity, pos, yaw, partialTicks)

proc setupScale(self: VexRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "vexrenderer_setupScale".} =
  matScale(matrix, 0.4'f32)

proc getSkinPtr(self: VexRenderer, entity: Entity): var MceTexturePtr {.impl: "vexrenderer_getSkinPtr".} =
  if entity.getStatusFlag(EntityFlags(0x29)):
    return self.chargingTexture
  self.texture

proc destruct(self: VexRenderer) {.impl: "vexrenderer_destruct".} =
  destruct(self.chargingTexture)
  destruct(self.texture)
  HumanoidMobRenderer_destruct(self)
