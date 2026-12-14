import api

proc construct(self: TickingTexture, uv: TextureUVCoordinateSet, replicationCount: int32) {.impl: "tickingtexture_construct".} =
  self.uv = uv
  self.replicationCount = replicationCount

proc destruct(self: TickingTexture) {.impl: "tickingtexture_destruct".} = discard

proc render(self: TickingTexture, a0: var RenderGraphContext) {.impl: "tickingtexture_render".} = discard

proc load(self: TickingTexture) {.impl: "tickingtexture_load".} = discard

proc unload(self: TickingTexture) {.impl: "tickingtexture_unload".} = discard

proc getTextureUVCoordinateSet(self: TickingTexture): TextureUVCoordinateSet {.impl: "tickingtexture_getTextureUVCoordinateSet".} =
  self.uv
