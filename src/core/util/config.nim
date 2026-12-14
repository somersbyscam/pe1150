import api

proc setScreenSize(self: var Config, width: int32, height: int32, guiScale: float32) {.impl: "config_setScreenSize".} =
  self.width = width
  self.height = height
  self.guiScale = guiScale
  let inv = 1'f32 / guiScale
  self.invGuiScale = inv
  self.guiWidth = ftoi(float32(width) * inv)
  self.guiHeight = ftoi(float32(height) * inv)

proc setDpadScale(self: var Config, scale: PixelCalc) {.impl: "config_setDpadScale".} =
  self.dpadScale = scale

proc setMinecraftGame(self: var Config, game: MinecraftGame) {.impl: "config_setMinecraftGame".} =
  self.minecraftGame = game

proc setOptions(self: var Config, options: Options) {.impl: "config_setOptions".} =
  self.options = options

proc getWidth(self: Config): int32 {.impl: "config_getWidth".} =
  self.width

proc getHeight(self: Config): int32 {.impl: "config_getHeight".} =
  self.height

proc getGuiScale(self: Config): float32 {.impl: "config_getGuiScale".} =
  self.guiScale

proc getInvGuiScale(self: Config): float32 {.impl: "config_getInvGuiScale".} =
  self.invGuiScale

proc getGuiWidth(self: Config): int32 {.impl: "config_getGuiWidth".} =
  self.guiWidth

proc getGuiHeight(self: Config): int32 {.impl: "config_getGuiHeight".} =
  self.guiHeight

proc getDpadScale(self: Config): PixelCalc {.impl: "config_getDpadScale".} =
  self.dpadScale

proc getMinecraftGame(self: Config): MinecraftGame {.impl: "config_getMinecraftGame".} =
  self.minecraftGame

proc getOptions(self: Config): Options {.impl: "config_getOptions".} =
  self.options
