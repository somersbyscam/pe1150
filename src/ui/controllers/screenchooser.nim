import api
import game/achievements/progress
import game/achievements/screen
import game/components/componentstypes
import std/strutils

proc interactionModelOf(options: Options): InteractionModel =
  InteractionModel(if options.getUIProfile() == 0: 1 else: 0)

type
  ScreenBuild = object
    repo: ptr UIDefRepository
    vars: JsonValue
    registry: ref NameRegistry

proc beginScreen(self: ScreenChooser): ScreenBuild =
  discard getTimeS()
  result.repo = cast[ptr UIDefRepository](self.game.getUIDefRepo())
  result.vars = self.createGlobalVars()
  result.registry = self.game.getInput().getNameRegistry()

proc finishScreen(self: ScreenChooser, build: var ScreenBuild, name: string, controller: ScreenController): BaseScreen =
  let game = self.game
  controller.addStaticScreenVars(build.vars)
  let font = game.getFont()
  let runeFont = game.getRuneFont()
  let unicodeFont = game.getUnicodeFont()
  let smoothFont = game.getSmoothFont()
  let factory = newUIControlFactory(build.repo[], build.vars, build.registry[], self.soundPlayer, font, runeFont, unicodeFont, smoothFont, game.getTextures())
  let tree = newVisualTree()
  let root = factory.createControlTree(name, tree, nil, ChildInsertPosition(1), nil)
  tree.initRootControl(root)
  tree.setMeasureStrategy(game.getUIMeasureStrategy())
  if root != nil:
    var strategy = game.getUIMeasureStrategy()
    result = newScreenView(build.registry[], game.keyboardManager, controller, tree, factory, strategy)
  discard getTimeS()

template createScreen(self: ScreenChooser, name: string, model: MinecraftScreenModel, controller: untyped): BaseScreen =
  var build = self.beginScreen()
  self.finishScreen(build, name, controller)

proc createScreenSetupStrategy(client: ClientInstance, id: int32): AbstractScreenSetupCleanupStrategy =
  case id
  of 0: newDefaultUIScreenSetupCleanupStrategy(client)
  of 1: newDefaultLevelDrawSetupCleanupStrategy(client)
  of 2: newDefaultMonoscopicScreenSetupCleanupStrategy(client)
  of 3: newHoloUIScreenSetupCleanupStrategy(client)
  of 4: newHoloIngameUIScreenSetupCleanupStrategy(client)
  of 5: newHoloPlayspaceSetupCleanupStrategy(client)
  of 6: newHoloScreenSetupCleanupStrategy(client)
  of 7: newHoloViewerSetupCleanupStrategy(client)
  of 8: newHoloRealitySetupCleanupStrategy(client)
  of 9:
    if (client.getHoloInput().holographicMode() and 0xff) != 0 and not client.getOptions().getVRLivingRoomMode():
      newHoloHUDScreenSetupCleanupStrategy(client)
    else:
      newDefaultUIScreenSetupCleanupStrategy(client)
  else: nil

proc uiStrategyId(self: ScreenChooser, checkRenderMode: bool): int32 =
  var custom = false
  if checkRenderMode:
    custom = (self.client.getHoloInput().getUIRenderMode() and 0xff) != 0
  let holographic = self.client.getHoloInput().holographicMode() and 0xff
  if not custom and holographic == 1:
    if not self.client.getGameRenderer().level.isNil:
      return 4
    return 3
  0

proc createSafeZoneSizeVar(size: float32): JsonValue =
  let text = toJson(Util.toString(size * 100.0'f32) & "%")
  result = newJsonArray()
  result[0] = text
  result[1] = text

proc construct(self: ScreenChooser, game: MinecraftGame, client: ClientInstance, canInvite: bool) {.impl: "screenchooser_construct".} =
  self.game = game
  self.client = client
  self.soundPlayer = newMinecraftUISoundPlayer(game)
  self.canInvite = canInvite
  self.playScreen.reset()

proc destruct(self: ScreenChooser) {.impl: "screenchooser_destruct".} =
  discard

proc schedulePopScreen(self: ScreenChooser, count: int32) {.impl: "screenchooser_schedulePopScreen".} =
  self.game.schedulePopScreen(count)

proc setCanInvite(self: ScreenChooser, canInvite: bool) {.impl: "screenchooser_setCanInvite".} =
  self.canInvite = canInvite

proc pushAddEditExternalServerScreen(self: ScreenChooser, a0: int32) {.impl: "screenchooser_pushAddEditExternalServerScreen".} =
  let name = if a0 >= 0: "add_external_server.add_external_server_screen_edit" else: "add_external_server.add_external_server_screen_new"
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen(name, model, newAddExternalServerScreenController(model, a0)), false)

proc pushScreen(self: ScreenChooser, a0: BaseScreen, a1: bool) {.impl: "screenchooser_pushScreen".} =
  let strategy = createScreenSetupStrategy(self.client, self.uiStrategyId(true))
  self.pushScreen(a0, strategy, a1)

proc pushAnvilScreen(self: ScreenChooser, player: Player, pos: BlockPos) {.impl: "screenchooser_pushAnvilScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.game.getOptions())
  self.pushScreen(self.createScreen("anvil.anvil_screen", model, newAnvilScreenController(model, pos, interaction)), false)

proc pushBeaconScreen(self: ScreenChooser, player: Player, pos: BlockPos) {.impl: "screenchooser_pushBeaconScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.game.getOptions())
  self.pushScreen(self.createScreen("beacon.beacon_screen", model, newBeaconScreenController(model, pos, interaction)), false)

proc pushChatScreen(self: ScreenChooser) {.impl: "screenchooser_pushChatScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("chat.chat_screen", model, newChatScreenController(model, false)), false)

proc pushChestScreen(self: ScreenChooser, player: Player, pos: BlockPos) {.impl: "screenchooser_pushChestScreen".} =
  let blockEntity = player.getRegion().getBlockEntity(pos)
  if blockEntity == nil:
    return
  let interaction = interactionModelOf(self.client.getOptions())
  let kind = blockEntity.getType()
  if int32(kind) == 2:
    let name = if ChestBlockEntity(blockEntity).isLargeChest(): "chest.large_chest_screen" else: "chest.small_chest_screen"
    let model = newMinecraftScreenModel(self.game, self.client)
    self.pushScreen(self.createScreen(name, model, newChestScreenController(model, pos, interaction, BlockEntityType(2))), false)
  elif int32(kind) == 0x17:
    let model = newMinecraftScreenModel(self.game, self.client)
    self.pushScreen(self.createScreen("chest.ender_chest_screen", model, newChestScreenController(model, pos, interaction, BlockEntityType(0x17))), false)
  elif int32(kind) == 0x19:
    let model = newMinecraftScreenModel(self.game, self.client)
    self.pushScreen(self.createScreen("chest.shulker_box_screen", model, newChestScreenController(model, pos, interaction, BlockEntityType(0x19))), false)

proc pushChestScreen(self: ScreenChooser, player: Player, entityId: EntityUniqueID) {.impl: "screenchooser_pushChestScreenV2".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.client.getOptions())
  self.pushScreen(self.createScreen("chest.small_chest_screen", model, newChestScreenController(model, entityId, interaction)), false)

proc pushCommandBlockScreen(self: ScreenChooser, player: Player, pos: BlockPos) {.impl: "screenchooser_pushCommandBlockScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.game.getOptions())
  self.pushScreen(self.createScreen("command_block.command_block_screen", model, newCommandBlockScreenController(model, pos, interaction)), false)

proc pushCommandBlockMinecartScreen(self: ScreenChooser, player: Player, entityId: EntityUniqueID) {.impl: "screenchooser_pushCommandBlockMinecartScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.game.getOptions())
  self.pushScreen(self.createScreen("command_block.command_block_screen", model, newCommandBlockScreenController(model, entityId, interaction)), false)

proc pushCoinPurchaseScreen(self: ScreenChooser) {.impl: "screenchooser_pushCoinPurchaseScreen".} =
  discard

proc pushConsoleScreen(self: ScreenChooser) {.impl: "screenchooser_pushConsoleScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("chat.chat_screen", model, newChatScreenController(model, true)), false)

proc pushEditWorldScreen(self: ScreenChooser, levelSummary: LevelSummary) {.impl: "screenchooser_pushEditWorldScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("settings.screen_world_edit", model, newSettingsScreenController(model, levelSummary, false, SettingsTabIndex(0))), false)

proc pushCreateWorldScreen(self: ScreenChooser) {.impl: "screenchooser_pushCreateWorldScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("settings.screen_world_create", model, newSettingsScreenController(model, true, SettingsTabIndex(0))), false)

proc pushCreateWorldFromTemplateScreen(self: ScreenChooser, levelSummary: LevelSummary) {.impl: "screenchooser_pushCreateWorldFromTemplateScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("settings.screen_template_create", model, newSettingsScreenController(model, levelSummary, true, SettingsTabIndex(0))), false)

proc pushDeathScreen(self: ScreenChooser) {.impl: "screenchooser_pushDeathScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("death.death_screen", model, newDeathScreenController(model)), false)

proc pushDevConsole(self: ScreenChooser) {.impl: "screenchooser_pushDevConsole".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("dev_console.dev_console_screen", model, newDevConsoleScreenController(model)), false)

proc pushDispenserScreen(self: ScreenChooser, player: Player, pos: BlockPos) {.impl: "screenchooser_pushDispenserScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.client.getOptions())
  self.pushScreen(self.createScreen("redstone.dispenser_screen", model, newRedstoneScreenController(model, pos, RedstoneScreenType(2), interaction)), false)

proc pushDropperScreen(self: ScreenChooser, player: Player, pos: BlockPos) {.impl: "screenchooser_pushDropperScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.client.getOptions())
  self.pushScreen(self.createScreen("redstone.dropper_screen", model, newRedstoneScreenController(model, pos, RedstoneScreenType(1), interaction)), false)

proc setDisconnectScreen(self: ScreenChooser, a0: string, a1: string, a2: string) {.impl: "screenchooser_setDisconnectScreen".} =
  self.setStartMenuScreen()
  let name = if a2.len == 0: "disconnect.disconnect_screen" else: a2
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen(name, model, newDisconnectScreenController(model, a0, a1)), false)

proc setStartMenuScreen(self: ScreenChooser) {.impl: "screenchooser_setStartMenuScreen".} =
  let holographic = self.client.getHoloInput().holographicMode() and 0xff
  self.pushScreen(newCubemapBackgroundScreen(self.game, self.client), createScreenSetupStrategy(self.client, holographic * 5), true)
  GlobalResourcesCrashRecovery.createMenuLoadLock()
  let model = newMinecraftScreenModel(self.game, self.client)
  let screen = self.createScreen("start.start_screen", model, newStartMenuScreenController(model))
  self.pushScreen(screen, false)
  GlobalResourcesCrashRecovery.deleteMenuLoadLock()
  var location = Matrix.IDENTITY
  let holo = self.client.getHoloInput()
  let distance = -holo.getDefaultIngameUIDistance()
  for i in 0 .. 3:
    location.m[12 + i] = location.m[12 + i] + location.m[8 + i] * distance
  holo.setScreenLocation(location)
  holo.resetBaseFrameOfReference(1.0'f32, false)
  self.client.setClientPlayMode(ClientPlayMode(2))

proc pushBrewingStandScreen(self: ScreenChooser, player: Player, pos: BlockPos) {.impl: "screenchooser_pushBrewingStandScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.client.getOptions())
  self.pushScreen(self.createScreen("brewing_stand.brewing_stand_screen", model, newBrewingStandScreenController(model, pos, interaction)), false)

proc pushCreateWorldUpsellScreen(self: ScreenChooser, a0: bool, a1: RealmsOfferTier, a2: bool, a3: bool, a4: string) {.impl: "screenchooser_pushCreateWorldUpsellScreen".} =
  discard

proc pushEnchantingScreen(self: ScreenChooser, player: Player, pos: BlockPos) {.impl: "screenchooser_pushEnchantingScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.client.getOptions())
  self.pushScreen(self.createScreen("enchanting.enchanting_screen", model, newEnchantingScreenController(model, pos, interaction)), false)

proc pushFurnaceScreen(self: ScreenChooser, player: Player, pos: BlockPos) {.impl: "screenchooser_pushFurnaceScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.client.getOptions())
  self.pushScreen(self.createScreen("furnace.furnace_screen", model, newFurnaceScreenController(model, pos, interaction)), false)

proc pushHopperScreen(self: ScreenChooser, player: Player, pos: BlockPos) {.impl: "screenchooser_pushHopperScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.client.getOptions())
  self.pushScreen(self.createScreen("redstone.hopper_screen", model, newRedstoneScreenController(model, pos, RedstoneScreenType(0), interaction)), false)

proc pushHopperScreen(self: ScreenChooser, player: Player, entityId: EntityUniqueID) {.impl: "screenchooser_pushHopperScreenV2".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.client.getOptions())
  self.pushScreen(self.createScreen("redstone.hopper_screen", model, newRedstoneScreenController(model, entityId, interaction)), false)

proc pushHorseScreen(self: ScreenChooser, player: Player, entityId: EntityUniqueID) {.impl: "screenchooser_pushHorseScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.client.getOptions())
  self.pushScreen(self.createScreen("horse.horse_screen", model, newHorseScreenController(model, entityId, interaction)), false)

proc pushTradeScreen(self: ScreenChooser, player: Player, entityId: EntityUniqueID) {.impl: "screenchooser_pushTradeScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let interaction = interactionModelOf(self.game.getOptions())
  self.pushScreen(self.createScreen("trade.trade_screen", model, newTradeScreenController(model, entityId, interaction)), false)

proc pushInBedScreen(self: ScreenChooser, player: Player) {.impl: "screenchooser_pushInBedScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("bed.in_bed_screen", model, newInBedScreenController(model, player)), false)

proc pushInventoryScreen(self: ScreenChooser, a0: CraftingType) {.impl: "screenchooser_pushInventoryScreen".} =
  let player = self.client.getLocalPlayer()
  if player.isRiding() and player.ride.getContainerComponent() != nil:
    if cast[int8](player.ride.getContainerComponent().container.getContainerType()) != -9'i8:
      discard player.ride.getContainerComponent().openContainer(player)
      return
  if not player.isCreative():
    MinecraftEventing.fireEventAwardAchievement(player, MinecraftEventingAchievementIds(0x28))
    achievementsGrant(player, achOpenInventory)
    MinecraftEventing.fireEventCraftingSessionStart(player, cast[uint32](int32(a0)))
    if self.client.getOptions().getUIProfile() == 0:
      let model = newMinecraftScreenModel(self.game, self.client)
      self.pushScreen(self.createScreen("crafting.survival_inventory_screen", model, newCraftingScreenController(model, false, initBlockPos(player.getPos()))), false)
    else:
      self.pushScreen(newInventoryScreen(self.game, self.client, a0, BlockPos(x: 0, y: 0, z: 0)), false)
  elif self.client.getOptions().getUIProfile() == 0:
    let model = newMinecraftScreenModel(self.game, self.client)
    self.pushScreen(self.createScreen("crafting.creative_inventory_screen", model, newCraftingScreenController(model, false, initBlockPos(player.getPos()))), false)
  else:
    self.pushScreen(newInventoryScreen(self.game, self.client, CraftingType(0), BlockPos(x: 0, y: 0, z: 0)), false)

proc pushLanguageScreen(self: ScreenChooser) {.impl: "screenchooser_pushLanguageScreen".} =
  self.pushOptionsScreen(SettingsTabIndex(0x12), true)

proc pushOptionsScreen(self: ScreenChooser, a0: SettingsTabIndex, a1: bool) {.impl: "screenchooser_pushOptionsScreen".} =
  var name = "settings.screen_controls_and_settings"
  let level = self.client.getLevel()
  if level == nil:
    GlobalResourcesCrashRecovery.createMenuLoadLock()
  else:
    name = "settings.screen_world_controls_and_settings"
  let summary = self.game.getCurrentLevelSummary()
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen(name, model, newSettingsScreenController(model, summary, a0, a1)), false)
  if level == nil:
    GlobalResourcesCrashRecovery.deleteMenuLoadLock()

proc pushInviteScreen(self: ScreenChooser) {.impl: "screenchooser_pushInviteScreen".} =
  discard

proc pushXblOptionalSignInScreen(self: ScreenChooser, a0: string, a1: string, a2: string, a3: string, a4: proc () {.closure, raises: [].}) {.impl: "screenchooser_pushXblOptionalSignInScreen".} =
  a4()

proc pushInviteScreen2(self: ScreenChooser) {.impl: "screenchooser_pushInviteScreen2".} =
  discard

proc pushLocalAchievementScreen(self: ScreenChooser): bool =
  if not achievementsActive: return false
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("local_achievements.achievement_screen", model, newLocalAchievementScreenController(model)), false)
  true

proc pushAchievementScreen(self: ScreenChooser) {.impl: "screenchooser_pushAchievementScreen".} =
  let self {.cursor.} = self
  if self.pushLocalAchievementScreen(): return
  self.pushXblOptionalSignInScreen("gui.achievements", "xbox.achievementssignin.line1", "xbox.achievementssignin.line2", "textures/gui/newgui/CheevList", proc () {.closure, raises: [].} =
    self.pushAchievementScreen2())

proc pushAchievementScreen2(self: ScreenChooser) {.impl: "screenchooser_pushAchievementScreen2".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("achievement.achievement_screen", model, newAchievementScreenController(model)), false)

proc pushPortfolioScreen(self: ScreenChooser) {.impl: "screenchooser_pushPortfolioScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("portfolio.portfolio_screen", model, newPortfolioScreenController(model)), false)

proc pushGlobalPauseScreen(self: ScreenChooser) {.impl: "screenchooser_pushGlobalPauseScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("globalpause.globalpause_screen", model, newGlobalPauseScreenController(model)), false)

proc pushRealmsSettingsScreen(self: ScreenChooser, world: RealmsWorld) {.impl: "screenchooser_pushRealmsSettingsScreen".} =
  discard

proc pushNpcInteractScreen(self: ScreenChooser, player: Player, entity: Entity, a2: bool) {.impl: "screenchooser_pushNpcInteractScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("npc_interact.npc_screen", model, newNpcInteractScreenController(model, player, entity, a2)), false)

proc pushActiveDirectoryAuthenticationScreen(self: ScreenChooser) {.impl: "screenchooser_pushActiveDirectoryAuthenticationScreen".} = discard

proc pushChalkboardScreen(self: ScreenChooser, a0: ChalkboardBlockEntity) {.impl: "screenchooser_pushChalkboardScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("chalkboard.screen", model, newChalkboardScreenController(model, a0.getPosition())), false)

proc pushWorldSeedCatalogScreen(self: ScreenChooser, a0: proc (a0: string, a1: string, a2: string) {.closure, raises: [].}) {.impl: "screenchooser_pushWorldSeedCatalogScreen".} =
  discard

proc pushRealmsPendingInvitesScreen(self: ScreenChooser, a0: bool) {.impl: "screenchooser_pushRealmsPendingInvitesScreen".} =
  discard

proc pushRealmsCreateScreen(self: ScreenChooser, a0: RealmsCreateParams) {.impl: "screenchooser_pushRealmsCreateScreen".} =
  discard

proc pushRealmsWhitelistScreen(self: ScreenChooser, world: RealmsWorld) {.impl: "screenchooser_pushRealmsWhitelistScreen".} =
  discard

proc pushRealmsWarningScreen(self: ScreenChooser, world: RealmsWorld, a1: string, a2: int32) {.impl: "screenchooser_pushRealmsWarningScreen".} =
  discard

proc pushRealmsPurchaseInfoScreen(self: ScreenChooser) {.impl: "screenchooser_pushRealmsPurchaseInfoScreen".} =
  discard

proc pushNoInvitesOrJoiningScreen(self: ScreenChooser) {.impl: "screenchooser_pushNoInvitesOrJoiningScreen".} =
  discard

proc pushNoWifiWarningScreen(self: ScreenChooser) {.impl: "screenchooser_pushNoWifiWarningScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("common.modal_screen", model, newNoWifiWarningScreenController(model)), false)

proc pushAcceptDeclineInvitationScreen(self: ScreenChooser, a0: var string, a1: var string, a2: proc (a0: bool) {.closure, raises: [].}) {.impl: "screenchooser_pushAcceptDeclineInvitationScreen".} =
  discard

proc pushCellularDataWarningScreen(self: ScreenChooser, a0: proc (a0: bool) {.closure, raises: [].}) {.impl: "screenchooser_pushCellularDataWarningScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("common.modal_screen", model, newCellularDataWarningScreenController(model, a0)), false)

proc pushEncryptionWarningScreen(self: ScreenChooser, a0: proc (a0: bool) {.closure, raises: [].}) {.impl: "screenchooser_pushEncryptionWarningScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("common.modal_screen", model, newEncryptionWarningScreenController(model, a0)), false)

proc pushPlayScreen(self: ScreenChooser, a0: PlayScreenDefaultTab) {.impl: "screenchooser_pushPlayScreen".} =
  let model = newPlayScreenModel(self.game, self.client)
  let screen = self.createScreen("play.play_screen", model, newPlayScreenController(model, a0))
  self.playScreen = weak(screen)
  self.pushScreen(screen, false)

proc pushMakeInfiniteScreen(self: ScreenChooser, levelSummary: LevelSummary, a1: StorageVersion) {.impl: "screenchooser_pushMakeInfiniteScreen".} =
  let handler = newMakeInfiniteProgressHandler(levelSummary, a1, nil)
  self.pushProgressScreen("make_infinite", handler, false)

proc pushProgressScreen(self: ScreenChooser, a0: string, a1: ProgressHandler, a2: bool) {.impl: "screenchooser_pushProgressScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("progress.world_loading_progress_screen", model, newProgressScreenController(model, a0, a1, a2, false)), false)

proc pushMashupScreen(self: ScreenChooser, a0: var MashupData, a1: StoreNavigationOrigin) {.impl: "screenchooser_pushMashupScreen".} =
  discard

proc isInGame(self: ScreenChooser): bool {.impl: "screenchooser_isInGame".} =
  self.client.getLevel() != nil

proc pushResourcePackPurchaseScreen(self: ScreenChooser, model: StoreCatalogItemModel, a1: StoreNavigationOrigin) {.impl: "screenchooser_pushResourcePackPurchaseScreen".} =
  discard

proc pushStoreHomeScreen(self: ScreenChooser, a0: string) {.impl: "screenchooser_pushStoreHomeScreen".} =
  discard

proc pushSkinPackPurchaseScreen(self: ScreenChooser, a0: string, a1: string) {.impl: "screenchooser_pushSkinPackPurchaseScreen".} =
  discard

proc pushSkinPackUpsellScreen(self: ScreenChooser, a0: string, a1: string, a2: int32) {.impl: "screenchooser_pushSkinPackUpsellScreen".} =
  discard

proc pushSkinPickerScreen(self: ScreenChooser) {.impl: "screenchooser_pushSkinPickerScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("skin_picker.skin_picker_screen", model, newSkinPickerScreenController(model)), false)

proc pushStoreItemListScreen(self: ScreenChooser, a0: string, a1: string, a2: string) {.impl: "screenchooser_pushStoreItemListScreen".} =
  discard

proc pushStructureEditor(self: ScreenChooser, pos: BlockPos) {.impl: "screenchooser_pushStructureEditor".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("structure_editor.structure_editor_screen", model, newStructureEditorScreenController(model, pos)), false)

proc pushThirdPartyStoreScreen(self: ScreenChooser) {.impl: "screenchooser_pushThirdPartyStoreScreen".} =
  discard

proc pushPatchNotesScreen(self: ScreenChooser, a0: ref PatchNotesModel) {.impl: "screenchooser_pushPatchNotesScreen".} =
  discard

proc pushPauseScreen(self: ScreenChooser) {.impl: "screenchooser_pushPauseScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("pause.pause_screen", model, newPauseScreenController(model)), false)

proc pushProgressScreen(self: ScreenChooser, a0: string, a1: seq[ProgressHandler], a2: bool) {.impl: "screenchooser_pushProgressScreenV2".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("progress.world_loading_progress_screen", model, newProgressScreenController(model, a0, a1, a2)), false)

proc pushModalProgressScreen(self: ScreenChooser, a0: string, a1: ProgressHandler, a2: bool, a3: bool) {.impl: "screenchooser_pushModalProgressScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("progress.modal_progress_screen", model, newProgressScreenController(model, a0, a1, a2, a3)), false)

proc pushRealmsJoinProgressScreen(self: ScreenChooser, a0: string, a1: ProgressHandler, a2: ProgressHandler, a3: bool) {.impl: "screenchooser_pushRealmsJoinProgressScreen".} =
  discard

proc pushNetherProgressScreen(self: ScreenChooser, a0: bool) {.impl: "screenchooser_pushNetherProgressScreen".} =
  let handler = newWorldGenerationProgressHandler(a0, nil)
  self.pushProgressScreen("nether", handler, false)

proc pushNetworkProgressScreen(self: ScreenChooser, a0: string, a1: ProgressHandler) {.impl: "screenchooser_pushNetworkProgressScreen".} =
  var handlers: seq[ProgressHandler]
  handlers.add a1
  handlers.add newResourcePackProgressHandler()
  handlers.add newWorldGenerationProgressHandler(false, nil)
  handlers.add newResourceLoadProgressHandler()
  self.pushProgressScreen(a0, handlers, true)

proc pushImportExportProgressScreen(self: ScreenChooser, a0: string, a1: string) {.impl: "screenchooser_pushImportExportProgressScreen".} =
  let handler = newImportExportProgressHandler(a0)
  self.pushProgressScreen(a1, handler, false)

proc pushFileUploadProgressScreen(self: ScreenChooser, a0: string, a1: string, a2: bool) {.impl: "screenchooser_pushFileUploadProgressScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("file_upload.file_transmission_screen", model, newFileUploadScreenController(model, a0, a1, a2)), false)

proc pushFileDownloadProgressScreen(self: ScreenChooser, a0: string, a1: string) {.impl: "screenchooser_pushFileDownloadProgressScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("file_upload.file_transmission_screen", model, newFileDownloadScreenController(model, a0, a1)), false)

proc pushDlcProgressScreen(self: ScreenChooser, a0: seq[string], a1: proc (a0: bool) {.closure, raises: [].}, a2: bool) {.impl: "screenchooser_pushDlcProgressScreen".} =
  discard

proc pushSafeZoneScreen(self: ScreenChooser) {.impl: "screenchooser_pushSafeZoneScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("safe_zone.safe_zone_screen", model, newSafeZoneScreenController(model)), false)

proc pushScreen(self: ScreenChooser, a0: BaseScreen, a1: AbstractScreenSetupCleanupStrategy, a2: bool) {.impl: "screenchooser_pushScreenV2".} =
  if a0 == nil:
    return
  a0.setScreenSetupCleanup(a1)
  self.game.pushScreen(a0, a2)

proc setActiveDirectoryAuthenticationScreen(self: ScreenChooser) {.impl: "screenchooser_setActiveDirectoryAuthenticationScreen".} = discard

proc setLeaveLevelScreen(self: ScreenChooser) {.impl: "screenchooser_setLeaveLevelScreen".} =
  let holographic = self.client.getHoloInput().holographicMode() and 0xff
  self.pushScreen(newLeaveLevelScreen(self.game, self.client), createScreenSetupStrategy(self.client, holographic * 5), true)

proc pushXblFirstLaunchScreen(self: ScreenChooser) {.impl: "screenchooser_pushXblFirstLaunchScreen".} =
  discard

proc pushConvertPurchasesToXBLScreen(self: ScreenChooser, a0: proc (a0: bool) {.closure, raises: [].}) {.impl: "screenchooser_pushConvertPurchasesToXBLScreen".} =
  discard

proc pushWorkbenchScreen(self: ScreenChooser, pos: BlockPos, a1: bool) {.impl: "screenchooser_pushWorkbenchScreen".} =
  if self.client.getOptions().getUIProfile() == 0:
    MinecraftEventing.fireEventAwardAchievement(self.client.getLocalPlayer(), MinecraftEventingAchievementIds(0x28))
    achievementsGrant(self.client.getLocalPlayer(), achOpenInventory)
    MinecraftEventing.fireEventCraftingSessionStart(self.client.getLocalPlayer(), 2'u32)
    let model = newMinecraftScreenModel(self.game, self.client)
    let screen = self.createScreen("crafting.crafting_screen", model, newCraftingScreenController(model, a1, pos))
    screen.setAssociatedBlockPos(pos)
    self.pushScreen(screen, false)
  else:
    self.pushScreen(newInventoryScreen(self.game, self.client, CraftingType(2), pos), false)

proc pushSignScreen(self: ScreenChooser, pos: BlockPos) {.impl: "screenchooser_pushSignScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("sign.sign_screen", model, newSignScreenController(model, pos, self.game.getFont())), false)

proc pushRealityScreen(self: ScreenChooser) {.impl: "screenchooser_pushRealityScreen".} =
  self.pushScreen(newInGameRealityModeScreen(self.game, self.client), newHoloRealitySetupCleanupStrategy(self.client), true)

proc pushRealityModeTransitionScreen(self: ScreenChooser) {.impl: "screenchooser_pushRealityModeTransitionScreen".} =
  self.pushScreen(newInGameRealityTransitionScreen(self.game, self.client), newHoloRealitySetupCleanupStrategy(self.client), true)

proc getUIScreenSetupStrategy(self: ScreenChooser, a0: bool): int32 {.impl: "screenchooser_getUIScreenSetupStrategy".} = self.uiStrategyId(a0)

proc pushManifestValidationScreen(self: ScreenChooser, a0: var PackManifestFactory, a1: ResourceLocation, a2: string, a3: bool, a4: PackContentItem) {.impl: "screenchooser_pushManifestValidationScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("manifest_validation.manifest_validation_screen", model, newManifestValidationScreenController(model, a0, a1, a2, a3, a4)), false)

proc pushToastScreen(self: ScreenChooser) {.impl: "screenchooser_pushToastScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let screen = self.createScreen("toast_screen.toast_screen", model, newToastScreenController(model))
  self.pushScreen(screen, createScreenSetupStrategy(self.client, self.uiStrategyId(true)), false)

proc pushDebugScreen(self: ScreenChooser) {.impl: "screenchooser_pushDebugScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let screen = self.createScreen("debug_screen.debug_screen", model, newMinecraftScreenController(model))
  var id = 0'i32
  if (self.client.getHoloInput().holographicMode() and 0xff) != 0:
    id = if not self.client.getGameRenderer().level.isNil: 4 else: 3
  self.pushScreen(screen, createScreenSetupStrategy(self.client, id), false)

proc pushHolographicPostRenderScreen(self: ScreenChooser) {.impl: "screenchooser_pushHolographicPostRenderScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let screen = self.createScreen("holographic_postrender_screen.holographic_postrender_screen", model, newMinecraftScreenController(model))
  self.pushScreen(screen, newHoloPlayspaceSetupCleanupStrategy(self.client), false)

proc pushHolographicCursorScreen(self: ScreenChooser) {.impl: "screenchooser_pushHolographicCursorScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let screen = self.createScreen("ui_holo_cursor.ui_holo_cursor", model, newMinecraftScreenController(model))
  self.pushScreen(screen, newDefaultUIScreenSetupCleanupStrategy(self.client), false)

proc pushVRAlignScreen(self: ScreenChooser) {.impl: "screenchooser_pushVRAlignScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("vr_align_screen.vr_align_screen", model, newVRAlignScreenController(model)), false)

proc pushVRControlScreen(self: ScreenChooser, a0: bool) {.impl: "screenchooser_pushVRControlScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("vrscheme.scheme_screen", model, newVRSchemeScreenController(model, a0)), false)

proc pushVRInformationScreen(self: ScreenChooser) {.impl: "screenchooser_pushVRInformationScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("vrscheme.vr_information_screen", model, newVRInformationScreenController(model)), false)

proc pushLocalWorldPickerScreen(self: ScreenChooser, a0: string) {.impl: "screenchooser_pushLocalWorldPickerScreen".} =
  let model = newPlayScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("local_world_picker.local_world_picker_screen", model, newLocalWorldUploadScreenController(model, a0)), false)

proc pushCreditsScreen(self: ScreenChooser, a0: proc () {.closure, raises: [].}) {.impl: "screenchooser_pushCreditsScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("credits.credits_screen", model, newCreditsScreenController(model, a0)), false)

proc pushWorldTemplateScreen(self: ScreenChooser, a0: bool) {.impl: "screenchooser_pushWorldTemplateScreen".} =
  let model = newPlayScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("world_templates.world_templates_screen", model, newWorldTemplatesScreenController(model, a0)), false)

proc pushFileCopyProgressScreen(self: ScreenChooser, a0: string, a1: ResourceLocation, a2: bool, a3: string, a4: bool, a5: proc (a0: bool) {.closure, raises: [].}) {.impl: "screenchooser_pushFileCopyProgressScreen".} =
  let handler = newFileCopyProgressHandler(a0, a1, a2, a3, a4, a5)
  self.pushProgressScreen(a0, handler, false)

proc pushMobEffectsScreen(self: ScreenChooser) {.impl: "screenchooser_pushMobEffectsScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  self.pushScreen(self.createScreen("mob_effect.mob_effect_screen", model, newMobEffectScreenController(model)), false)

proc pushHudScreen(self: ScreenChooser) {.impl: "screenchooser_pushHudScreen".} =
  let model = newMinecraftScreenModel(self.game, self.client)
  let screen = self.createScreen("hud.hud_screen", model, newHudScreenController(model))
  self.pushScreen(screen, createScreenSetupStrategy(self.client, 9), false)

proc setGameplayScreen(self: ScreenChooser) {.impl: "screenchooser_setGameplayScreen".} =
  if (self.client.getHoloInput().holographicMode() and 0xff) == 0:
    self.pushScreen(newInGamePlayScreen(self.game, self.client), newDefaultLevelDrawSetupCleanupStrategy(self.client), true)
  elif not self.client.getOptions().getVRLivingRoomMode():
    self.pushRealityScreen()
  else:
    self.pushScreen(newInGameLivingRoomScreen(self.game, self.client), newHoloScreenSetupCleanupStrategy(self.client), true)

proc pushUpsellScreen(self: ScreenChooser, a0: bool) {.impl: "screenchooser_pushUpsellScreen".} =
  discard

proc getPlayScreen(self: ScreenChooser): WeakRef[BaseScreen] {.impl: "screenchooser_getPlayScreen".} =
  self.playScreen

proc createGlobalVars(self: ScreenChooser): JsonValue {.impl: "screenchooser_createGlobalVars".} =
  let inputMode = self.client.getInput().getCurrentInputMode()
  var edition = AppPlatform.singleton().getEdition()
  let holo = self.client.getHoloInput()
  let buildPlatform = AppPlatform.singleton().getBuildPlatform()
  var archiveSupport = false
  if AppPlatform.singleton().supportsFilePicking():
    archiveSupport = holo.isFeatureEnabled(0x400)
  let imagePicking = holo.isFeatureEnabled(0x800)
  let realmsBeta = AppPlatform.singleton().realmsBeta()
  let level = self.client.getLevel()
  if self.game.isEduMode() or (level != nil and level.getLevelData().isEduLevel()):
    edition = "edu"
  let trial = false
  result = jsonNull()
  result["$game_pad"] = toJson(inputMode == InputMode.gamePad)
  result["$mouse"] = toJson(inputMode == InputMode.mouse)
  result["$touch"] = toJson(inputMode == InputMode.touch)
  result["$trial"] = toJson(trial)
  result["$build_platform_UWP"] = toJson(buildPlatform == 7)
  result["$win10_edition"] = toJson(edition == "win10")
  result["$osx_edition"] = toJson(edition == "osx")
  result["$pocket_edition"] = toJson(edition == "pocket")
  result["$education_edition"] = toJson(edition == "edu")
  result["$world_archive_support"] = toJson(archiveSupport)
  result["$desktop_screen"] = toJson(self.client.getOptions().getUIProfile() == 0)
  result["$pocket_screen"] = toJson(self.client.getOptions().getUIProfile() != 0)
  var holographic = true
  if (holo.holographicMode() and 0xff) == 0:
    holographic = holo.isVRMode()
  result["$is_holographic"] = toJson(holographic)
  result["$gear_vr"] = toJson((holo.holographicMode() and 0xff) != 0 and edition == "pocket")
  result["$is_living_room_mode"] = toJson(self.client.isLivingroomMode())
  result["$is_reality_mode"] = toJson(self.client.isHoloRealityMode())
  result["$realms_beta"] = toJson(realmsBeta)
  result["$fire_tv"] = toJson(edition == "fire_tv")
  result["$is_ios"] = toJson(buildPlatform == 2)
  result["$apple_tv"] = toJson(false)
  result["$is_windows_10_mobile"] = toJson(buildPlatform == 7 and edition == "pocket")
  result["$image_picking_not_supported"] = toJson(not imagePicking)
  result["$pre_release"] = toJson(int32(SharedConstants.IsBeta))
  result["$ios"] = toJson(AppPlatform.singleton().getBuildPlatform() == 2)
  result["$is_console"] = toJson(AppPlatform.singleton().getPlatformType() == 2)
  discard self.game.getOptions()
  result["$safezone_size"] = createSafeZoneSizeVar(Options.mOptions[OptionID.safeZone].getFloat())
  result["$is_mobile_vr"] = toJson(false)
  result["$is_xboxlive_enabled"] = toJson(not trial)
  result["$device_must_be_removed_for_xbl_signin"] = toJson(holo.deviceNeedsToBeRemovedForXblSignin())
  result["$is_publish"] = toJson(true)

proc getSoundPlayer(self: ScreenChooser): MinecraftUISoundPlayer {.impl: "screenchooser_getSoundPlayer".} =
  self.soundPlayer

proc isInBedScreen(self: ScreenChooser, a0: AbstractScreen): bool {.impl: "screenchooser_isInBedScreen".} =
  a0.getScreenName() == "in_bed_screen"

proc isAchievementsScreen(self: ScreenChooser, a0: AbstractScreen): bool {.impl: "screenchooser_isAchievementsScreen".} =
  a0.getScreenName() == "achievement_screen"

proc isModalScreen(self: ScreenChooser, a0: AbstractScreen): bool {.impl: "screenchooser_isModalScreen".} =
  a0.getScreenName() == "modal_screen"

proc isPendingInvitesScreen(self: ScreenChooser, a0: AbstractScreen): bool {.impl: "screenchooser_isPendingInvitesScreen".} =
  a0.getScreenName() == "realms_pending_invitations_screen"

proc isProgressScreen(self: ScreenChooser, a0: AbstractScreen): bool {.impl: "screenchooser_isProgressScreen".} =
  a0.getScreenName().contains("progress_screen")

proc isLevelLoadingProgressScreen(self: ScreenChooser, a0: AbstractScreen): bool {.impl: "screenchooser_isLevelLoadingProgressScreen".} =
  a0.getScreenName().contains("loading_progress_screen")
