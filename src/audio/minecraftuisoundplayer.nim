import api

proc construct(self: MinecraftUISoundPlayer, game: MinecraftGame) {.impl: "minecraftuisoundplayer_construct".} =
  self.game = game

proc destruct(self: MinecraftUISoundPlayer) {.impl: "minecraftuisoundplayer_destruct".} =
  discard

proc play(self: MinecraftUISoundPlayer, name: string, volume: float32, pitch: float32) {.impl: "minecraftuisoundplayer_play".} =
  self.game.playUI(name, volume, pitch)
