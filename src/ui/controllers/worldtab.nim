import api

proc makeScreenController(self: WorldTab, model: MinecraftScreenModel): ScreenController {.impl: "worldtab_makeScreenController".} =
  nil

proc destruct(self: WorldTab) {.impl: "worldtab_destruct".} =
  discard
