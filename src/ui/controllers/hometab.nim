import api

proc makeScreenController(self: HomeTab, model: MinecraftScreenModel): ScreenController {.impl: "hometab_makeScreenController".} =
  nil

proc destruct(self: HomeTab) {.impl: "hometab_destruct".} =
  discard
