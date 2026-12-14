import api

proc construct(self: CommandBlockRenderer, dispatcher: var BlockEntityRenderDispatcher) {.impl: "commandblockrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.dispatcher = addr dispatcher

proc render(self: CommandBlockRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "commandblockrenderer_render".} =
  discard

proc getFont(self: CommandBlockRenderer): Font {.impl: "commandblockrenderer_getFont".} =
  self.dispatcher[].getMinecraftGame().getFont()

proc isRealityFullVRMode(self: CommandBlockRenderer): bool {.impl: "commandblockrenderer_isRealityFullVRMode".} =
  self.dispatcher[].getClientInstance().isRealityFullVRMode()

proc destruct(self: CommandBlockRenderer) {.impl: "commandblockrenderer_destruct".} =
  BlockEntityRenderer_destruct(self)
