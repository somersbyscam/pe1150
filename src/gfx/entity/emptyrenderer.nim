import api

proc construct(self: EmptyRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "emptyrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)

proc destruct(self: EmptyRenderer) {.impl: "emptyrenderer_destruct".} =
  EntityRenderer_destruct(self)

proc render(self: EmptyRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "emptyrenderer_render".} =
  discard
