import api

proc makeScreenController(self: SkinPackTab, model: MinecraftScreenModel): ScreenController {.impl: "skinpacktab_makeScreenController".} =
  nil

proc destruct(self: SkinPackTab) {.impl: "skinpacktab_destruct".} =
  discard

proc getSkinPackName(self: SkinPackTab): string {.impl: "skinpacktab_getSkinPackName".} =
  self.skinPackName
