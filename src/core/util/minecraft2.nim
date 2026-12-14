import api

proc destruct(self: MinecraftApiPlayerInterface) {.impl: "minecraft2_destruct".} =
  discard

proc destruct(self: MinecraftApiApi) {.impl: "minecraft2_destructV2".} =
  discard

proc init(self: MinecraftApiApi, a0: string, a1: FilePathManager, a2: proc (): int64 {.closure, raises: [].}, a3: proc (): int64 {.closure, raises: [].}): bool {.impl: "minecraft2_init".} =
  true

proc restart(self: MinecraftApiApi, a0: bool, a1: string): bool {.impl: "minecraft2_restart".} =
  true

proc tick(self: MinecraftApiApi) {.impl: "minecraft2_tick".} =
  discard

proc reportTelemetry(self: MinecraftApiApi, eventing: MinecraftEventing) {.impl: "minecraft2_reportTelemetry".} =
  discard

proc discoverInstalledPlugins(self: MinecraftApiApi) {.impl: "minecraft2_discoverInstalledPlugins".} =
  discard

proc loadSelectedPlugins(self: MinecraftApiApi) {.impl: "minecraft2_loadSelectedPlugins".} =
  discard

proc initializeLoadedPlugins(self: MinecraftApiApi) {.impl: "minecraft2_initializeLoadedPlugins".} =
  discard

proc players(self: MinecraftApiApi): MinecraftApiPlayerInterface {.impl: "minecraft2_players".} =
  self.playerInterface

proc network(self: MinecraftApiApi): MinecraftApiNetworkInterface {.impl: "minecraft2_network".} =
  self.networkInterface

proc handlePlayerJoinedEvent(self: MinecraftApiPlayerInterface, player: Player): bool {.impl: "minecraft2_handlePlayerJoinedEvent".} =
  false

proc handlePlayerLeftEvent(self: MinecraftApiPlayerInterface, player: Player): bool {.impl: "minecraft2_handlePlayerLeftEvent".} =
  false

proc destruct(self: MinecraftApiNetworkInterface) {.impl: "minecraft2_destructV3".} =
  discard

proc handleChatEvent(self: MinecraftApiNetworkInterface, player: Player, kind: TextPacketType, text: string): bool {.impl: "minecraft2_handleChatEvent".} =
  false
