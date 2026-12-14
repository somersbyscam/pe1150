import api

proc makeScreenController(self: TexturePackTab, model: MinecraftScreenModel): ScreenController {.impl: "texturepacktab_makeScreenController".} =
  nil

proc destruct(self: TexturePackTab) {.impl: "texturepacktab_destruct".} =
  discard
