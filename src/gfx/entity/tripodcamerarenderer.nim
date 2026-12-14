import api

proc construct(self: TripodCameraRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "tripodcamerarenderer_construct".} =
  let model = newTripodCameraModel(self)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/camera_tripod"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0'f32)
  destruct(skin)

proc render(self: TripodCameraRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "tripodcamerarenderer_render".} =
  MobRenderer_render(self, entity, pos, yaw, partialTicks)

proc setupColorOverlay(self: TripodCameraRenderer, entity: Entity, color: Color, partialTicks: float32) {.impl: "tripodcamerarenderer_setupColorOverlay".} =
  self.setupShaderParameters(entity, color, partialTicks, false)

proc destruct(self: TripodCameraRenderer) {.impl: "tripodcamerarenderer_destruct".} =
  MobRenderer_destruct(self)
