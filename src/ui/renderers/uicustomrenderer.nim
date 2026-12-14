import api

proc preRenderSetup(self: UICustomRenderer) {.impl: "uicustomrenderer_preRenderSetup".} = discard

proc update(self: UICustomRenderer, client: ClientInstance, owner: UIControl): bool {.impl: "uicustomrenderer_update".} = true

proc getCustomId(self: UICustomRenderer): int32 {.impl: "uicustomrenderer_getCustomId".} = 0

proc getNumRenderPasses(self: UICustomRenderer): int32 {.impl: "uicustomrenderer_getNumRenderPasses".} = 1

proc getMaterialName(self: UICustomRenderer, pass: int32): string {.impl: "uicustomrenderer_getMaterialName".} = ""

proc getRequiresPreRenderSetup(self: UICustomRenderer, pass: int32): bool {.impl: "uicustomrenderer_getRequiresPreRenderSetup".} = false

proc destruct(self: UICustomRenderer) {.impl: "uicustomrenderer_destruct".} = discard

proc getBatchType(self: UICustomRenderer): int32 {.impl: "uicustomrenderer_getBatchType".} = 0

proc getResourceLocation(self: UICustomRenderer, pass: int32, a1: int32): ResourceLocation {.impl: "uicustomrenderer_getResourceLocation".} =
  ResourceLocation(path: "", fileSystem: ResourceFileSystem(0))
