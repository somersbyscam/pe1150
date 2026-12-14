proc newAppPlatform_android*(): AppPlatform_android =
  result = AppPlatform_android()
  construct(result)
proc initJStringToString*(env: pointer, jstr: pointer): JStringToString = construct(result, env, jstr)
proc newAppPlatform_android23*(): AppPlatform_android23 =
  result = AppPlatform_android23()
  construct(result)
proc initGameControllerHandler_Android*(): GameControllerHandler_Android = construct(result)
proc initJavaEnv*(): JavaEnv = construct(result)
proc initJVMAttacher*(vm: pointer): JVMAttacher = construct(result, vm)
proc newClientInstance*(minecraftGame: MinecraftGame, iMinecraftApp: IMinecraftApp, soundEngine: SoundEngine, minecraftApiApi: MinecraftApiApi, a4: ptr FilePathManager, minecraftEventing: MinecraftEventing): ClientInstance =
  result = ClientInstance()
  construct(result, minecraftGame, iMinecraftApp, soundEngine, minecraftApiApi, a4, minecraftEventing)
proc initPingedCompatibleServer*(): PingedCompatibleServer = construct(result)
proc initPingedCompatibleServer*(other: PingedCompatibleServer): PingedCompatibleServer = construct(result, other)
proc initThirdPartyInfo*(other: ThirdPartyInfo): ThirdPartyInfo = construct(result, other)
proc initSocialGameConnectionInfo*(address: RakSystemAddress, thirdParty: ThirdPartyInfo): SocialGameConnectionInfo = construct(result, address, thirdParty)
proc newMinecraftGame*(a0: int32, a1: pointer): MinecraftGame =
  result = MinecraftGame()
  construct(result, a0, a1)
proc initSemVersion*(other: SemVersion): SemVersion = construct(result, other)
proc initLevelSummary*(other: LevelSummary): LevelSummary = construct(result, other)
proc initMceGlobalConstantBuffers*(): MceGlobalConstantBuffers = construct(result)
proc initResourceLocationPair*(other: ResourceLocationPair): ResourceLocationPair = construct(result, other)
proc newFont*(fontName: string, unicodeFontName: string, textureGroup: MceTextureGroup): Font =
  result = Font()
  construct(result, fontName, unicodeFontName, textureGroup)
proc initRandom*(): Random = construct(result)
proc newGuiData*(client: ClientInstance): GuiData =
  result = GuiData()
  construct(result, client)
proc initGuiMessage*(other: GuiMessage): GuiMessage = construct(result, other)
proc initGuiMessage*(user: string, message: string, ttl: int32, forceVisible: bool): GuiMessage = construct(result, user, message, ttl, forceVisible)
proc initGuiMessage*(): GuiMessage = construct(result)
proc initEffectDisplayInfo*(): EffectDisplayInfo = construct(result)
proc initMobEffectsLayout*(game: MinecraftGame): MobEffectsLayout = construct(result, game)
proc newMobEffectsOverlay*(client: ClientInstance): MobEffectsOverlay =
  result = MobEffectsOverlay()
  construct(result, client)
proc initPixelCalc*(pixelsPerMillimeter: float32): PixelCalc = construct(result, pixelsPerMillimeter)
proc newWorldGenerationProgressHandler*(a0: bool, callback: proc () {.closure, raises: [].}): WorldGenerationProgressHandler =
  result = WorldGenerationProgressHandler()
  construct(result, a0, callback)
proc newResourceLoadProgressHandler*(): ResourceLoadProgressHandler =
  result = ResourceLoadProgressHandler()
  construct(result)
proc newImportExportProgressHandler*(a0: string): ImportExportProgressHandler =
  result = ImportExportProgressHandler()
  construct(result, a0)
proc newGameServerConnectProgressHandler*(callback: proc () {.closure, raises: [].}): GameServerConnectProgressHandler =
  result = GameServerConnectProgressHandler()
  construct(result, callback)
proc newResourcePackProgressHandler*(): ResourcePackProgressHandler =
  result = ResourcePackProgressHandler()
  construct(result)
proc newResourcePackCopyProgressHandler*(a0: string, a1: proc () {.closure, raises: [].}): ResourcePackCopyProgressHandler =
  result = ResourcePackCopyProgressHandler()
  construct(result, a0, a1)
proc newMakeInfiniteProgressHandler*(levelSummary: LevelSummary, storageVersion: StorageVersion, a2: proc () {.closure, raises: [].}): MakeInfiniteProgressHandler =
  result = MakeInfiniteProgressHandler()
  construct(result, levelSummary, storageVersion, a2)
proc newFileCopyProgressHandler*(a0: string, resourceLocation: ResourceLocation, a2: bool, a3: string, a4: bool, a5: proc (a0: bool) {.closure, raises: [].}): FileCopyProgressHandler =
  result = FileCopyProgressHandler()
  construct(result, a0, resourceLocation, a2, a3, a4, a5)
proc initScreenRenderer*(): ScreenRenderer = construct(result)
proc initTitleMessage*(): TitleMessage = construct(result)
proc initWorldTemplateManager*(entitlements: var EntitlementManager, factory: var PackManifestFactory, contentCatalog: var ContentCatalogService): WorldTemplateManager = construct(result, entitlements, factory, contentCatalog)
proc newPlayScreenController*(model: PlayScreenModel, defaultTab: PlayScreenDefaultTab): PlayScreenController =
  result = PlayScreenController()
  construct(result, model, defaultTab)
proc initLocalWorldInfo*(other: LocalWorldInfo): LocalWorldInfo = construct(result, other)
proc initNetworkWorldInfo*(other: NetworkWorldInfo): NetworkWorldInfo = construct(result, other)
proc initExternalServer*(other: ExternalServer): ExternalServer = construct(result, other)
proc initFilePickerSettings*(other: FilePickerSettings): FilePickerSettings = construct(result, other)
proc newInventoryScreen*(game: MinecraftGame, client: ClientInstance, craftingType: CraftingType, pos: BlockPos): InventoryScreen =
  result = InventoryScreen()
  construct(result, game, client, craftingType, pos)
proc newCategoryButton*(id: int32, selectedButton: ptr ImageButton, unselectedLayer: NinePatchLayer, selectedLayer: NinePatchLayer): CategoryButton =
  result = CategoryButton()
  construct(result, id, selectedButton, unselectedLayer, selectedLayer)
proc newCItem*(inst: ItemInstance, recipe: Recipe, text: string): CItem =
  result = CItem()
  construct(result, inst, recipe, text)
proc newMinecraftScreenModel*(game: MinecraftGame, client: ClientInstance): MinecraftScreenModel =
  result = MinecraftScreenModel()
  construct(result, game, client)
proc newTextPacket*(textType: TextPacketType, source: string, message: string, parameters: seq[string]): TextPacket =
  result = TextPacket()
  construct(result, textType, source, message, parameters)
proc initMinecraftScreenModelSkinPackCollectionInfo*(): MinecraftScreenModelSkinPackCollectionInfo = construct(result)
proc initMinecraftScreenModelSkinPackCollectionInfo*(other: MinecraftScreenModelSkinPackCollectionInfo): MinecraftScreenModelSkinPackCollectionInfo = construct(result, other)
proc newPlayScreenModel*(game: MinecraftGame, client: ClientInstance): PlayScreenModel =
  result = PlayScreenModel()
  construct(result, game, client)
proc initSkinModel*(): SkinModel = construct(result)
proc initSkinPackModel*(): SkinPackModel = construct(result)
proc newScreen*(game: MinecraftGame, client: ClientInstance): Screen =
  result = Screen()
  construct(result, game, client)
proc newScreenChooser*(game: MinecraftGame, client: ClientInstance, canInvite: bool): ScreenChooser =
  result = ScreenChooser()
  construct(result, game, client, canInvite)
proc newScreenController*(registry: var NameRegistry): ScreenController =
  result = ScreenController()
  construct(result, registry)
proc newScreenView*(nameRegistry: var NameRegistry, keyboardManager: KeyboardManager, controller: ScreenController, visualTree: VisualTree, controlFactory: UIControlFactory, measureStrategy: var UIMeasureStrategy): ScreenView =
  result = ScreenView()
  construct(result, nameRegistry, keyboardManager, controller, visualTree, controlFactory, measureStrategy)
proc initScreenRenderBatch*(): ScreenRenderBatch = construct(result)
proc initUIDefNamespace*(name: string): UIDefNamespace = construct(result, name)
proc initUIDefRepository*(): UIDefRepository = construct(result)
proc newPackReport*(other: PackReport): PackReport =
  result = PackReport()
  construct(result, other)
proc initUIDefRepositoryDefEntry*(other: UIDefRepositoryDefEntry): UIDefRepositoryDefEntry = construct(result, other)
proc initUIResolvedDef*(variableStack: ptr seq[ptr JsonValue], nameRegistry: ptr NameRegistry, namespace: string, name: string, def: ptr JsonValue, baseDef: ptr JsonValue): UIResolvedDef = construct(result, variableStack, nameRegistry, namespace, name, def, baseDef)
proc initUIResolvedDef*(variableStack: ptr seq[ptr JsonValue], def: ptr JsonValue): UIResolvedDef = construct(result, variableStack, def)
proc initUIResolvedDef*(other: UIResolvedDef): UIResolvedDef = construct(result, other)
proc initUiLayoutOffset*(other: UiLayoutOffset): UiLayoutOffset = construct(result, other)
proc initUIModification*(value: var JsonValue, controlsArray: bool): UIModification = construct(result, value, controlsArray)
proc newUIResourcePackMergeStrategy*(name: string, json: var JsonValue, reports: var seq[PackReport]): UIResourcePackMergeStrategy =
  result = UIResourcePackMergeStrategy()
  construct(result, name, json, reports)
proc initUiSliceSize*(): UiSliceSize = construct(result)
proc initUiSliceSize*(size: float32): UiSliceSize = construct(result, size)
proc initUiSliceSize*(a0: float32, a1: float32, a2: float32, a3: float32): UiSliceSize = construct(result, a0, a1, a2, a3)
proc initUiAxisOffset*(): UiAxisOffset = construct(result)
proc initUiAxisOffset*(axisType: UiLayoutAxisType, value: float32, operation: UiLayoutAxisOperation): UiAxisOffset = construct(result, axisType, value, operation)
proc initUiAxisOffsetContainer*(): UiAxisOffsetContainer = construct(result)
proc initUiLayoutOffset*(): UiLayoutOffset = construct(result)
proc initUiLayoutOffset*(json: JsonValue): UiLayoutOffset = construct(result, json)
proc initUiLayoutOffset*(x: string, y: string): UiLayoutOffset = construct(result, x, y)
proc initUiLayoutOffset*(size: GlmVec2): UiLayoutOffset = construct(result, size)
proc initUiLayoutOffset*(xAxisType: UiLayoutAxisType, x: float32, yAxisType: UiLayoutAxisType, y: float32): UiLayoutOffset = construct(result, xAxisType, x, yAxisType, y)
proc newHolographicPlatform*(): HolographicPlatform =
  result = HolographicPlatform()
  construct(result)
proc newMinecraftInputHandler*(client: ClientInstance): MinecraftInputHandler =
  result = MinecraftInputHandler()
  construct(result, client)
proc newMinecraftInputRenderContext*(client: ClientInstance): MinecraftInputRenderContext =
  result = MinecraftInputRenderContext()
  construct(result, client)
proc newMinecraftBindingFactory*(inputHandler: MinecraftInputHandler): MinecraftBindingFactory =
  result = MinecraftBindingFactory()
  construct(result, inputHandler)
proc newMinecraftInputMappingFactory*(a0: bool, eduMode: bool): MinecraftInputMappingFactory =
  result = MinecraftInputMappingFactory()
  construct(result, a0, eduMode)
proc initTouchTurnInteractBinding*(a0: string, a1: string, a2: string, a3: string): TouchTurnInteractBinding = construct(result, a0, a1, a2, a3)
proc initInputMapping*(other: InputMapping): InputMapping = construct(result, other)
proc initMouseInputMapping*(other: MouseInputMapping): MouseInputMapping = construct(result, other)
proc initTouchInputMapping*(other: TouchInputMapping): TouchInputMapping = construct(result, other)
proc initGameControllerInputMapping*(other: GameControllerInputMapping): GameControllerInputMapping = construct(result, other)
proc initGGVInputMapping*(other: GGVInputMapping): GGVInputMapping = construct(result, other)
proc initTouchTurnInteractBinding*(other: TouchTurnInteractBinding): TouchTurnInteractBinding = construct(result, other)
proc initTouchTextButtonBinding*(other: TouchTextButtonBinding): TouchTextButtonBinding = construct(result, other)
proc initTouchGlyphButtonBinding*(other: TouchGlyphButtonBinding): TouchGlyphButtonBinding = construct(result, other)
proc initTouchGlyphButtonBinding*(a0: string, a1: string, a2: string, colors: ButtonColors, a4: int32, a5: int32, a6: int32, a7: int32, a8: bool, a9: int32, a10: float32, a11: bool): TouchGlyphButtonBinding = construct(result, a0, a1, a2, colors, a4, a5, a6, a7, a8, a9, a10, a11)
proc initTouchTextButtonBinding*(a0: string, a1: string, a2: string, a3: string, colors: ButtonColors, a5: int32, a6: int32, a7: int32, a8: int32, a9: bool, a10: int32): TouchTextButtonBinding = construct(result, a0, a1, a2, a3, colors, a5, a6, a7, a8, a9, a10)
proc newMinecraftKeyboardManager*(): MinecraftKeyboardManager =
  result = MinecraftKeyboardManager()
  construct(result)
proc newMoveInputHandler*(inputHandler: InputHandler, options: Options): MoveInputHandler =
  result = MoveInputHandler()
  construct(result, inputHandler, options)
proc newRemappingLayout*(): RemappingLayout =
  result = RemappingLayout()
  construct(result)
proc newVoiceSystem*(): VoiceSystem =
  result = VoiceSystem()
  construct(result)
proc newGeometryGroup*(resourcePackManager: ResourcePackManager, resourceLoadManager: var ResourceLoadManager): GeometryGroup =
  result = GeometryGroup()
  construct(result, resourcePackManager, resourceLoadManager)
proc initGeometryPtr*(): GeometryPtr = construct(result)
proc initGeometryPtr*(group: GeometryGroup, geometry: Geometry): GeometryPtr = construct(result, group, geometry)
proc initGeometryPtr*(other: var GeometryPtr): GeometryPtr = construct(result, other)
proc newSkinGeometryGroup*(resourcePackManager: ResourcePackManager, loadManager: var ResourceLoadManager): SkinGeometryGroup =
  result = SkinGeometryGroup()
  construct(result, resourcePackManager, loadManager)
proc newClientNetworkHandler*(network: NetworkHandler, sender: PacketSender, keyManager: PrivateKeyManager, game: MinecraftGame, level: Level, commands: var MinecraftCommands): ClientNetworkHandler =
  result = ClientNetworkHandler()
  construct(result, network, sender, keyManager, game, level, commands)
proc newClientNetworkHandler*(network: NetworkHandler, sender: PacketSender, keyManager: PrivateKeyManager, game: MinecraftGame, commands: var MinecraftCommands): ClientNetworkHandler =
  result = ClientNetworkHandler()
  construct(result, network, sender, keyManager, game, commands)
proc newLegacyClientNetworkHandler*(client: ClientInstance, serverId: NetworkIdentifier, network: NetworkHandler, sender: PacketSender, keyManager: PrivateKeyManager, soundPlayer: SoundPlayer, certificate: Certificate, commands: var MinecraftCommands): LegacyClientNetworkHandler =
  result = LegacyClientNetworkHandler()
  construct(result, client, serverId, network, sender, keyManager, soundPlayer, certificate, commands)
proc newMinecraftOptionValue*(game: MinecraftGame): MinecraftOptionValue =
  result = MinecraftOptionValue()
  construct(result, game)
proc newOptions*(path: string, vrMode: bool, optionValues: OptionValueInterface, a3: bool): Options =
  result = Options()
  construct(result, path, vrMode, optionValues, a3)
proc newOption*(id: OptionID, captionId: string, saveTag: string, optionType: OptionType): Option =
  result = Option()
  construct(result, id, captionId, saveTag, optionType)
proc initOptionObserver*(other: OptionObserver): OptionObserver = construct(result, other)
proc newFloatOption*(id: OptionID, captionId: string, saveTag: string, value: float32, min: float32, max: float32): FloatOption =
  result = FloatOption()
  construct(result, id, captionId, saveTag, value, min, max)
proc newInputModeFloatOption*(id: OptionID, captionId: string, saveTag: string, value: float32, min: float32, max: float32): InputModeFloatOption =
  result = InputModeFloatOption()
  construct(result, id, captionId, saveTag, value, min, max)
proc newBoolOption*(id: OptionID, captionId: string, saveTag: string, value: bool): BoolOption =
  result = BoolOption()
  construct(result, id, captionId, saveTag, value)
proc newInputModeBoolOption*(id: OptionID, captionId: string, saveTag: string, value: bool): InputModeBoolOption =
  result = InputModeBoolOption()
  construct(result, id, captionId, saveTag, value)
proc newInputModeBoolOption*(id: OptionID, captionId: string, saveTag: string, a3: bool, a4: bool, a5: bool, a6: bool): InputModeBoolOption =
  result = InputModeBoolOption()
  construct(result, id, captionId, saveTag, a3, a4, a5, a6)
proc newIntOption*(id: OptionID, captionId: string, saveTag: string, value: int32, values: seq[int32], a5: bool): IntOption =
  result = IntOption()
  construct(result, id, captionId, saveTag, value, values, a5)
proc newIntOption*(id: OptionID, captionId: string, saveTag: string, value: int32, a4: bool, min: int32, max: int32): IntOption =
  result = IntOption()
  construct(result, id, captionId, saveTag, value, a4, min, max)
proc newEnumOption*(id: OptionID, captionId: string, saveTag: string, value: int32, values: seq[int32], names: HashMap[int32, string]): EnumOption =
  result = EnumOption()
  construct(result, id, captionId, saveTag, value, values, names)
proc newVec3Option*(id: OptionID, captionId: string, saveTag: string, value: Vec3): Vec3Option =
  result = Vec3Option()
  construct(result, id, captionId, saveTag, value)
proc newStringOption*(id: OptionID, captionId: string, saveTag: string, value: string): StringOption =
  result = StringOption()
  construct(result, id, captionId, saveTag, value)
proc newParticle*(region: BlockSource, kind: ParticleType): Particle =
  result = Particle()
  construct(result, region, kind)
proc initParticleEngine*(options: Options, level: Level, textures: MceTextureGroup, seasons: var SeasonsRenderer): ParticleEngine = construct(result, options, level, textures, seasons)
proc newCritParticle*(region: BlockSource, kind: ParticleType): CritParticle =
  result = CritParticle()
  construct(result, region, kind)
proc newFlameParticle*(region: BlockSource, kind: ParticleType): FlameParticle =
  result = FlameParticle()
  construct(result, region, kind)
proc newLavaParticle*(region: BlockSource, kind: ParticleType): LavaParticle =
  result = LavaParticle()
  construct(result, region, kind)
proc newHeartParticle*(region: BlockSource, kind: ParticleType): HeartParticle =
  result = HeartParticle()
  construct(result, region, kind)
proc newSuspendedTownParticle*(region: BlockSource, kind: ParticleType): SuspendedTownParticle =
  result = SuspendedTownParticle()
  construct(result, region, kind)
proc newPortalParticle*(region: BlockSource, kind: ParticleType): PortalParticle =
  result = PortalParticle()
  construct(result, region, kind)
proc newSpellParticle*(region: BlockSource, kind: ParticleType): SpellParticle =
  result = SpellParticle()
  construct(result, region, kind)
proc newAngryVillagerParticle*(region: BlockSource, kind: ParticleType): AngryVillagerParticle =
  result = AngryVillagerParticle()
  construct(result, region, kind)
proc newHappyVillagerParticle*(region: BlockSource, kind: ParticleType): HappyVillagerParticle =
  result = HappyVillagerParticle()
  construct(result, region, kind)
proc newWaterDropParticle*(region: BlockSource, kind: ParticleType): WaterDropParticle =
  result = WaterDropParticle()
  construct(result, region, kind)
proc newSplashParticle*(region: BlockSource, kind: ParticleType): SplashParticle =
  result = SplashParticle()
  construct(result, region, kind)
proc newRainSplashParticle*(region: BlockSource, kind: ParticleType): RainSplashParticle =
  result = RainSplashParticle()
  construct(result, region, kind)
proc newTakeAnimationParticle*(level: Level, item: ItemEntity, target: Entity, offset: Vec3): TakeAnimationParticle =
  result = TakeAnimationParticle()
  construct(result, level, item, target, offset)
proc newTerrainParticle*(region: BlockSource, kind: ParticleType): TerrainParticle =
  result = TerrainParticle()
  construct(result, region, kind)
proc newTrackingEmitter*(region: BlockSource, kind: ParticleType): TrackingEmitter =
  result = TrackingEmitter()
  construct(result, region, kind)
proc newWaterWakeParticle*(region: BlockSource, kind: ParticleType): WaterWakeParticle =
  result = WaterWakeParticle()
  construct(result, region, kind)
proc newClientSkinInfoData*(): ClientSkinInfoData =
  result = ClientSkinInfoData()
  construct(result)
proc newLocalPlayer*(clientInstance: ClientInstance, level: Level, a2: string, gameType: GameType, networkIdentifier: NetworkIdentifier, mceUUID: MceUUID, certificate: Certificate): LocalPlayer =
  result = LocalPlayer()
  construct(result, clientInstance, level, a2, gameType, networkIdentifier, mceUUID, certificate)
proc newMobArmorEquipmentPacket*(mob: Mob): MobArmorEquipmentPacket =
  result = MobArmorEquipmentPacket()
  construct(result, mob)
proc newRemotePlayer*(localPlayer: LocalPlayer, packetSender: PacketSender, gameType: GameType, networkIdentifier: NetworkIdentifier, mceUUID: MceUUID): RemotePlayer =
  result = RemotePlayer()
  construct(result, localPlayer, packetSender, gameType, networkIdentifier, mceUUID)
proc initSkin*(serializable: string, name: string, geometryName: string, location: ResourceLocation, skinType: SkinSkinType, guiScale: float32, capeName: string): Skin = construct(result, serializable, name, geometryName, location, skinType, guiScale, capeName)
proc initSkin*(serializable: string, name: string, geometryName: string, path: string, skinType: SkinSkinType, guiScale: float32, capeName: string): Skin = construct(result, serializable, name, geometryName, path, skinType, guiScale, capeName)
proc newSkinPack*(packType: SkinPackSkinPackType, serializableName: string, name: string, skins: seq[Skin], a4: bool): SkinPack =
  result = SkinPack()
  construct(result, packType, serializableName, name, skins, a4)
proc newSkinPack*(packType: SkinPackSkinPackType, serializableName: string, name: string, id: MceUUID, skins: seq[Skin], a5: bool): SkinPack =
  result = SkinPack()
  construct(result, packType, serializableName, name, id, skins, a5)
proc initSkin*(other: Skin): Skin = construct(result, other)
proc newSkinRepository*(options: Options, geometryGroup: SkinGeometryGroup, textureGroup: MceTextureGroup, customSkinLocation: ResourceLocation, factory: var PackManifestFactory, entitlements: var EntitlementManager, storeCatalog: var StoreCatalogRepository, a7: uint64): SkinRepository =
  result = SkinRepository()
  construct(result, options, geometryGroup, textureGroup, customSkinLocation, factory, entitlements, storeCatalog, a7)
proc newBlockGraphics*(name: string): BlockGraphics =
  result = BlockGraphics()
  construct(result, name)
proc initBlockEntityRenderDispatcher*(game: MinecraftGame, client: ClientInstance): BlockEntityRenderDispatcher = construct(result, game, client)
proc newChalkboardRenderer*(textures: MceTextureGroup, a1: Font, a2: GeometryGroup): ChalkboardRenderer =
  result = ChalkboardRenderer()
  construct(result, textures, a1, a2)
proc newChestRenderer*(textures: MceTextureGroup): ChestRenderer =
  result = ChestRenderer()
  construct(result, textures)
proc newChestModel*(a0: bool): ChestModel =
  result = ChestModel()
  construct(result, a0)
proc newCommandBlockRenderer*(dispatcher: var BlockEntityRenderDispatcher): CommandBlockRenderer =
  result = CommandBlockRenderer()
  construct(result, dispatcher)
proc newEnchantingTableRenderer*(textures: MceTextureGroup): EnchantingTableRenderer =
  result = EnchantingTableRenderer()
  construct(result, textures)
proc newEndGatewayRenderer*(textures: MceTextureGroup): EndGatewayRenderer =
  result = EndGatewayRenderer()
  construct(result, textures)
proc newMovingBlockEntityRenderer*(textures: MceTextureGroup, a1: BlockTessellator): MovingBlockEntityRenderer =
  result = MovingBlockEntityRenderer()
  construct(result, textures, a1)
proc newPistonBlockEntityRenderer*(textures: MceTextureGroup): PistonBlockEntityRenderer =
  result = PistonBlockEntityRenderer()
  construct(result, textures)
proc newShulkerBoxRenderer*(textures: MceTextureGroup, a1: GeometryGroup): ShulkerBoxRenderer =
  result = ShulkerBoxRenderer()
  construct(result, textures, a1)
proc newShulkerBoxModel*(geometry: GeometryPtr): ShulkerBoxModel =
  result = ShulkerBoxModel()
  construct(result, geometry)
proc newSignRenderer*(textures: MceTextureGroup, a1: Font): SignRenderer =
  result = SignRenderer()
  construct(result, textures, a1)
proc newSignModel*(): SignModel =
  result = SignModel()
  construct(result)
proc newSkullBlockRenderer*(textures: MceTextureGroup): SkullBlockRenderer =
  result = SkullBlockRenderer()
  construct(result, textures)
proc newSkeletonHeadModel*(a0: int32, a1: int32, a2: int32, a3: int32): SkeletonHeadModel =
  result = SkeletonHeadModel()
  construct(result, a0, a1, a2, a3)
proc newStructureBlockRenderer*(textures: MceTextureGroup, blockTessellator: BlockTessellator, dispatcher: var BlockEntityRenderDispatcher): StructureBlockRenderer =
  result = StructureBlockRenderer()
  construct(result, textures, blockTessellator, dispatcher)
proc newEntityRenderDispatcher*(game: MinecraftGame, client: ClientInstance): EntityRenderDispatcher =
  result = EntityRenderDispatcher()
  construct(result, game, client)
proc newSkeletonModel*(geometry: GeometryPtr, a1: bool): SkeletonModel =
  result = SkeletonModel()
  construct(result, geometry, a1)
proc newZombieModel*(geometry: GeometryPtr): ZombieModel =
  result = ZombieModel()
  construct(result, geometry)
proc newSpiderModel*(geometry: GeometryPtr): SpiderModel =
  result = SpiderModel()
  construct(result, geometry)
proc newWitchModel*(geometry: GeometryPtr): WitchModel =
  result = WitchModel()
  construct(result, geometry)
proc newWitchRenderer*(a0: EntityRenderDispatcher, a1: Model, a2: MceTexturePtr): WitchRenderer =
  result = WitchRenderer()
  construct(result, a0, a1, a2)
proc newHuskModel*(geometry: GeometryPtr): HuskModel =
  result = HuskModel()
  construct(result, geometry)
proc newStrayModel*(geometry: GeometryPtr, a1: bool, a2: bool): StrayModel =
  result = StrayModel()
  construct(result, geometry, a1, a2)
proc newEntityRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, hasWaterHole: bool): EntityRenderer =
  result = EntityRenderer()
  construct(result, dispatcher, textures, hasWaterHole)
proc newEvocationFangRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): EvocationFangRenderer =
  result = EvocationFangRenderer()
  construct(result, dispatcher, textures)
proc newEvocationIllagerRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model): EvocationIllagerRenderer =
  result = EvocationIllagerRenderer()
  construct(result, dispatcher, textures, a2)
proc newExperienceOrbRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: float32): ExperienceOrbRenderer =
  result = ExperienceOrbRenderer()
  construct(result, dispatcher, textures, a2)
proc newFallingBlockRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: BlockTessellator): FallingBlockRenderer =
  result = FallingBlockRenderer()
  construct(result, dispatcher, textures, a2)
proc newFireballRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: float32, a3: string): FireballRenderer =
  result = FireballRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newFishHookRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): FishHookRenderer =
  result = FishHookRenderer()
  construct(result, dispatcher, textures)
proc newGhastRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model): GhastRenderer =
  result = GhastRenderer()
  construct(result, dispatcher, textures, a2)
proc newGuardianRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr): GuardianRenderer =
  result = GuardianRenderer()
  construct(result, dispatcher, textures, a2)
proc newHorseRenderer*(a0: EntityRenderDispatcher, a1: Model, a2: Model, a3: MceTextureGroup, a4: float32): HorseRenderer =
  result = HorseRenderer()
  construct(result, a0, a1, a2, a3, a4)
proc newHorseRenderer*(a0: EntityRenderDispatcher, a1: Model, a2: MceTextureGroup, a3: float32): HorseRenderer =
  result = HorseRenderer()
  construct(result, a0, a1, a2, a3)
proc newHumanoidMobRenderer*(dispatcher: EntityRenderDispatcher, model: HumanoidModel, armor1: HumanoidModel, armor2: HumanoidModel, skin: MceTexturePtr, shadowRadius: float32): HumanoidMobRenderer =
  result = HumanoidMobRenderer()
  construct(result, dispatcher, model, armor1, armor2, skin, shadowRadius)
proc newHumanoidMobRenderer*(dispatcher: EntityRenderDispatcher, model: HumanoidModel, armor1: HumanoidModel, armor2: HumanoidModel, baby: HumanoidModel, skin: MceTexturePtr, shadowRadius: float32): HumanoidMobRenderer =
  result = HumanoidMobRenderer()
  construct(result, dispatcher, model, armor1, armor2, baby, skin, shadowRadius)
proc newIronGolemRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: BlockTessellator): IronGolemRenderer =
  result = IronGolemRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newItemFrameRenderer*(textures: MceTextureGroup): ItemFrameRenderer =
  result = ItemFrameRenderer()
  construct(result, textures)
proc newItemRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): ItemRenderer =
  result = ItemRenderer()
  construct(result, dispatcher, textures)
proc newItemSpriteRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, item: Item, glint: bool): ItemSpriteRenderer =
  result = ItemSpriteRenderer()
  construct(result, dispatcher, textures, item, glint)
proc newLavaSlimeRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: LavaSlimeModel): LavaSlimeRenderer =
  result = LavaSlimeRenderer()
  construct(result, dispatcher, textures, a2)
proc newLeashKnotRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model): LeashKnotRenderer =
  result = LeashKnotRenderer()
  construct(result, dispatcher, textures, a2)
proc newLightningBoltRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): LightningBoltRenderer =
  result = LightningBoltRenderer()
  construct(result, dispatcher, textures)
proc newLlamaRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model, a3: float32): LlamaRenderer =
  result = LlamaRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newLlamaSpitRenderer*(a0: EntityRenderDispatcher, a1: Model, a2: MceTextureGroup, a3: float32): LlamaSpitRenderer =
  result = LlamaSpitRenderer()
  construct(result, a0, a1, a2, a3)
proc newMapRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Font): MapRenderer =
  result = MapRenderer()
  construct(result, dispatcher, textures, a2)
proc newMapRendererMapInstance*(a0: MapItemSavedData, a1: MceTextureGroup, a2: var MceTexturePtr, a3: var MceMaterialPtr, a4: var MceMesh, a5: var array[16, MceMesh], a6: Font): MapRendererMapInstance =
  result = MapRendererMapInstance()
  construct(result, a0, a1, a2, a3, a4, a5, a6)
proc newMinecartRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: BlockTessellator): MinecartRenderer =
  result = MinecartRenderer()
  construct(result, dispatcher, textures, a2)
proc newMobRenderer*(dispatcher: EntityRenderDispatcher, model: Model, skin: MceTexturePtr, shadowRadius: float32): MobRenderer =
  result = MobRenderer()
  construct(result, dispatcher, model, skin, shadowRadius)
proc newMushroomCowRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: BlockTessellator, a3: QuadrupedModel, a4: float32): MushroomCowRenderer =
  result = MushroomCowRenderer()
  construct(result, dispatcher, textures, a2, a3, a4)
proc newNpcRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: float32): NpcRenderer =
  result = NpcRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newOcelotRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr): OcelotRenderer =
  result = OcelotRenderer()
  construct(result, dispatcher, textures, a2)
proc newPaintingRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): PaintingRenderer =
  result = PaintingRenderer()
  construct(result, dispatcher, textures)
proc newPigRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: float32): PigRenderer =
  result = PigRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newPlayerRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryGroup, a3: PlayerModel, a4: float32): PlayerRenderer =
  result = PlayerRenderer()
  construct(result, dispatcher, textures, a2, a3, a4)
proc newPolarBearRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model, a3: float32): PolarBearRenderer =
  result = PolarBearRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newRabbitRenderer*(a0: EntityRenderDispatcher, a1: Model, a2: MceTextureGroup, a3: float32): RabbitRenderer =
  result = RabbitRenderer()
  construct(result, a0, a1, a2, a3)
proc newSheepRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model, a3: Model, a4: float32): SheepRenderer =
  result = SheepRenderer()
  construct(result, dispatcher, textures, a2, a3, a4)
proc newShulkerBulletRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model): ShulkerBulletRenderer =
  result = ShulkerBulletRenderer()
  construct(result, dispatcher, textures, a2)
proc newShulkerRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: BlockTessellator): ShulkerRenderer =
  result = ShulkerRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newSilverfishRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: SilverfishModel): SilverfishRenderer =
  result = SilverfishRenderer()
  construct(result, dispatcher, textures, a2)
proc newSkeletonRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: HumanoidModel, a3: HumanoidModel, a4: HumanoidModel, a5: float32): SkeletonRenderer =
  result = SkeletonRenderer()
  construct(result, dispatcher, textures, a2, a3, a4, a5)
proc newSlimeRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: SlimeModel, a3: SlimeModel): SlimeRenderer =
  result = SlimeRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newSnowGolemRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: BlockTessellator): SnowGolemRenderer =
  result = SnowGolemRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newSpiderRenderer*(a0: EntityRenderDispatcher, a1: SpiderModel, a2: MceTextureGroup): SpiderRenderer =
  result = SpiderRenderer()
  construct(result, a0, a1, a2)
proc newSquidRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: float32): SquidRenderer =
  result = SquidRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newStrayRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: HumanoidModel, a3: HumanoidModel, a4: HumanoidModel, a5: HumanoidModel, a6: float32): StrayRenderer =
  result = StrayRenderer()
  construct(result, dispatcher, textures, a2, a3, a4, a5, a6)
proc newThrownPotionRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Item): ThrownPotionRenderer =
  result = ThrownPotionRenderer()
  construct(result, dispatcher, textures, a2)
proc newTntRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: BlockTessellator): TntRenderer =
  result = TntRenderer()
  construct(result, dispatcher, textures, a2)
proc newTripodCameraRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): TripodCameraRenderer =
  result = TripodCameraRenderer()
  construct(result, dispatcher, textures)
proc newVexRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: VexModel): VexRenderer =
  result = VexRenderer()
  construct(result, dispatcher, textures, a2)
proc newVillagerRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr): VillagerRenderer =
  result = VillagerRenderer()
  construct(result, dispatcher, textures, a2)
proc newVillagerZombieRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: GeometryPtr, a4: GeometryPtr, a5: float32): VillagerZombieRenderer =
  result = VillagerZombieRenderer()
  construct(result, dispatcher, textures, a2, a3, a4, a5)
proc newVindicationIllagerRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: VindicationIllagerModel, a3: VindicationIllagerModel, a4: VindicationIllagerModel): VindicationIllagerRenderer =
  result = VindicationIllagerRenderer()
  construct(result, dispatcher, textures, a2, a3, a4)
proc newWitherBossRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryGroup): WitherBossRenderer =
  result = WitherBossRenderer()
  construct(result, dispatcher, textures, a2)
proc newWitherSkullRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): WitherSkullRenderer =
  result = WitherSkullRenderer()
  construct(result, dispatcher, textures)
proc newWolfRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr): WolfRenderer =
  result = WolfRenderer()
  construct(result, dispatcher, textures, a2)
proc newGameRenderer*(a0: ClientInstance): GameRenderer =
  result = GameRenderer()
  construct(result, a0)
proc initHoloHudDriftDynamics*(client: ClientInstance): HoloHudDriftDynamics = construct(result, client)
proc newHolosceneRenderer*(a0: ClientInstance): HolosceneRenderer =
  result = HolosceneRenderer()
  construct(result, a0)
proc newInsideCubeRenderer*(a0: ClientInstance): InsideCubeRenderer =
  result = InsideCubeRenderer()
  construct(result, a0)
proc newItemInHandRenderer*(game: MinecraftGame, client: ClientInstance, blockTessellator: BlockTessellator): ItemInHandRenderer =
  result = ItemInHandRenderer()
  construct(result, game, client, blockTessellator)
proc newLevelRenderer*(client: ClientInstance, level: Level, options: Options, textures: MceTextureGroup, atlas: TextureAtlas, localPlayer: LocalPlayer, holographicPlatform: HolographicPlatform, gameRenderer: GameRenderer, font: Font, soundPlayer: SoundPlayer, geometryGroup: GeometryGroup, soundMapping: SoundMapping): LevelRenderer =
  result = LevelRenderer()
  construct(result, client, level, options, textures, atlas, localPlayer, holographicPlatform, gameRenderer, font, soundPlayer, geometryGroup, soundMapping)
proc newLevelRendererCamera*(levelRenderer: LevelRenderer, region: BlockSource): LevelRendererCamera =
  result = LevelRendererCamera()
  construct(result, levelRenderer, region)
proc newLevelRendererPlayer*(client: ClientInstance, options: Options, level: Level, levelRenderer: LevelRenderer, localPlayer: LocalPlayer, soundPlayer: SoundPlayer, atlas: TextureAtlas, holographicPlatform: HolographicPlatform, soundMapping: SoundMapping): LevelRendererPlayer =
  result = LevelRendererPlayer()
  construct(result, client, options, level, levelRenderer, localPlayer, soundPlayer, atlas, holographicPlatform, soundMapping)
proc newMultisampledGameRenderStageWithFrameBufferObject*(client: ClientInstance): MultisampledGameRenderStageWithFrameBufferObject =
  result = MultisampledGameRenderStageWithFrameBufferObject()
  construct(result, client)
proc initSeasonsRenderer*(textures: MceTextureGroup): SeasonsRenderer = construct(result, textures)
proc newTickingTextureStage*(client: ClientInstance): TickingTextureStage =
  result = TickingTextureStage()
  construct(result, client)
proc newWeatherRenderer*(player: LocalPlayer, options: Options, textures: MceTextureGroup, levelRenderer: LevelRenderer): WeatherRenderer =
  result = WeatherRenderer()
  construct(result, player, options, textures, levelRenderer)
proc initLightTexture*(pair: var TexturePair): LightTexture = construct(result, pair)
proc newBaseEntityRenderer*(): BaseEntityRenderer =
  result = BaseEntityRenderer()
  construct(result)
proc newEntityShaderManager*(): EntityShaderManager =
  result = EntityShaderManager()
  construct(result)
proc newMceMultisampledRenderStageWithFrameBufferObject*(): MceMultisampledRenderStageWithFrameBufferObject =
  result = MceMultisampledRenderStageWithFrameBufferObject()
  construct(result)
proc newMceRenderMaterialGroup*(): MceRenderMaterialGroup =
  result = MceRenderMaterialGroup()
  construct(result)
proc newMceRenderStage*(): MceRenderStage =
  result = MceRenderStage()
  construct(result)
proc newMceShaderGroup*(): MceShaderGroup =
  result = MceShaderGroup()
  construct(result)
proc initTessellatorCurrentVertexPointers*(data: ptr uint8, format: MceVertexFormat): TessellatorCurrentVertexPointers = construct(result, data, format)
proc newTessellator*(parent: MemoryTracker): Tessellator =
  result = Tessellator()
  construct(result, parent)
proc initTessellatorProxy*(tessellator: Tessellator): TessellatorProxy = construct(result, tessellator)
proc newMinecraftUIMeasureStrategy*(client: ClientInstance): MinecraftUIMeasureStrategy =
  result = MinecraftUIMeasureStrategy()
  construct(result, client)
proc initMeasureResult*(text: string, size: GlmVec2, lineWidths: seq[int32], a3: float32): MeasureResult = construct(result, text, size, lineWidths, a3)
proc newMinecraftUIRenderContext*(client: ClientInstance): MinecraftUIRenderContext =
  result = MinecraftUIRenderContext()
  construct(result, client)
proc initMinecraftUIRenderContextPersistentMeshItem*(key: BatchKey, textures: seq[MceTexturePtr], a2: string, a3: uint32): MinecraftUIRenderContextPersistentMeshItem = construct(result, key, textures, a2, a3)
proc newTextureAtlas*(location: ResourceLocation, resourcePackManager: ResourcePackManager, textureGroup: MceTextureGroup): TextureAtlas =
  result = TextureAtlas()
  construct(result, location, resourcePackManager, textureGroup)
proc initTextureAtlasItem*(name: string, count: uint32): TextureAtlasItem = construct(result, name, count)
proc initParsedAtlasNodeElement*(other: ParsedAtlasNodeElement): ParsedAtlasNodeElement = construct(result, other)
proc initTextureAtlasTile*(a0: Color, a1: bool, location: ResourceLocation): TextureAtlasTile = construct(result, a0, a1, location)
proc initTextureAtlasTile*(other: var TextureAtlasTile): TextureAtlasTile = construct(result, other)
proc newTextureTessellator*(tessellator: Tessellator): TextureTessellator =
  result = TextureTessellator()
  construct(result, tessellator)
proc initTextureUVCoordinateSet*(u0: float32, v0: float32, u1: float32, v1: float32, texWidth: uint16, texHeight: uint16, sourceFile: ResourceLocation, weight: float32): TextureUVCoordinateSet = construct(result, u0, v0, u1, v1, texWidth, texHeight, sourceFile, weight)
proc initTextureUVCoordinateSet*(): TextureUVCoordinateSet = construct(result)
proc newDefaultImportContext*(repository: ResourcePackRepository, eventing: MinecraftEventing, toastManager: var ToastManager, path: string): DefaultImportContext =
  result = DefaultImportContext()
  construct(result, repository, eventing, toastManager, path)
proc initExternalContentManager*(levelLoader: var LevelLoader, repository: ResourcePackRepository, factory: var PackManifestFactory, skinRepository: SkinRepository): ExternalContentManager = construct(result, levelLoader, repository, factory, skinRepository)
proc initZipUtilsUnzipSettings*(other: ZipUtilsUnzipSettings): ZipUtilsUnzipSettings = construct(result, other)
proc newScreenshotLoader*(game: MinecraftGame): ScreenshotLoader =
  result = ScreenshotLoader()
  construct(result, game)
proc initDownloadMonitor*(a0: var ContentCatalogService, a1: MinecraftEventing, a2: ResourcePackRepository, a3: ResourcePackManager, a4: var WorldTemplateManager, a5: var ToastManager, a6: SoundEngine, a7: var ExternalContentManager): DownloadMonitor = construct(result, a0, a1, a2, a3, a4, a5, a6, a7)
proc initDownloadMonitorCachedContentDetails*(other: DownloadMonitorCachedContentDetails): DownloadMonitorCachedContentDetails = construct(result, other)
proc newMusicDownloader*(a0: var ExternalContentManager, a1: ResourcePackRepository, a2: ResourcePackManager, a3: var WorldTemplateManager, a4: MinecraftEventing, a5: var ToastManager, a6: SoundEngine, a7: string): MusicDownloader =
  result = MusicDownloader()
  construct(result, a0, a1, a2, a3, a4, a5, a6, a7)
proc newPackDownloader*(a0: var ExternalContentManager, a1: ResourcePackRepository, a2: ResourcePackManager, a3: var WorldTemplateManager, a4: MinecraftEventing, a5: var ToastManager, a6: string, a7: seq[PackIdVersion], a8: string): PackDownloader =
  result = PackDownloader()
  construct(result, a0, a1, a2, a3, a4, a5, a6, a7, a8)
proc newFileDataRequest*(service: ContentCatalogService, url: string, callback: proc (a0: string) {.closure, raises: [].}): FileDataRequest =
  result = FileDataRequest()
  construct(result, service, url, callback)
proc newFileSizeRequest*(service: ServiceClient, url: string, callback: proc (a0: uint64) {.closure, raises: [].}): FileSizeRequest =
  result = FileSizeRequest()
  construct(result, service, url, callback)
proc initToastManager*(game: MinecraftGame): ToastManager = construct(result, game)
proc newToastMessage*(kind: ToastMessageType, title: string, subtitle: string, data: string): ToastMessage =
  result = ToastMessage()
  construct(result, kind, title, subtitle, data)
proc initMusic*(category: MusicCategory, name: string, minDelay: int32, maxDelay: int32): Music = construct(result, category, name, minDelay, maxDelay)
proc initMusicManager*(soundPlayer: SoundPlayer): MusicManager = construct(result, soundPlayer)
proc newSoundEngine*(options: Options, guid: var SoundSystemGUID, resourcePackManager: ResourcePackManager, loadManager: var ResourceLoadManager): SoundEngine =
  result = SoundEngine()
  construct(result, options, guid, resourcePackManager, loadManager)
proc newSoundMapping*(): SoundMapping =
  result = SoundMapping()
  construct(result)
proc initSoundMappingEntityInteractiveSounds*(): SoundMappingEntityInteractiveSounds = construct(result)
proc initSound*(name: string, volume: float32, pitch: float32): Sound = construct(result, name, volume, pitch)
proc initSound*(name: string, minVolume: float32, maxVolume: float32, minPitch: float32, maxPitch: float32): Sound = construct(result, name, minVolume, maxVolume, minPitch, maxPitch)
proc initSound*(json: JsonValue, name: string, minVolume: float32, maxVolume: float32, minPitch: float32, maxPitch: float32): Sound = construct(result, json, name, minVolume, maxVolume, minPitch, maxPitch)
proc initTTSManager*(): TTSManager = construct(result)
proc initDevConsoleLogger*(filePathManager: ptr FilePathManager): DevConsoleLogger = construct(result, filePathManager)
proc initJpegCommentWriter*(game: MinecraftGame): JpegCommentWriter = construct(result, game)
proc newWorldFileDownloadManager*(a0: var LevelArchiver, a1: IFilePicker, a2: IFileChunkDownloader, a3: var UserAuthentication, a4: LevelStorageSource): WorldFileDownloadManager =
  result = WorldFileDownloadManager()
  construct(result, a0, a1, a2, a3, a4)
proc newWorldFileUploadManager*(a0: var LevelArchiver, a1: IFilePicker, a2: IFileChunkUploader, a3: var UserAuthentication, a4: LevelStorageSource, a5: var EntitlementManager): WorldFileUploadManager =
  result = WorldFileUploadManager()
  construct(result, a0, a1, a2, a3, a4, a5)
proc initWorldInfo*(worldType: WorldInfoType): WorldInfo = construct(result, worldType)
proc initLocalWorldInfo*(summary: LevelSummary): LocalWorldInfo = construct(result, summary)
proc initNetworkWorldInfo*(server: var ExternalServer): NetworkWorldInfo = construct(result, server)
proc initNetworkWorldInfo*(server: var PingedCompatibleServer): NetworkWorldInfo = construct(result, server)
proc initNetworkWorldInfo*(game: pointer): NetworkWorldInfo = construct(result, game)
proc initNetworkWorldInfo*(server: ThirdPartyServer): NetworkWorldInfo = construct(result, server)
proc newWorldTemplateInfo*(manifest: WorldTemplatePackManifest, premiumLocked: bool): WorldTemplateInfo =
  result = WorldTemplateInfo()
  construct(result, manifest, premiumLocked)
proc initQueryResponse*(): QueryResponse = construct(result)
proc initThirdPartyServerRepository*(): ThirdPartyServerRepository = construct(result)
proc initThirdPartyServer*(other: ThirdPartyServer): ThirdPartyServer = construct(result, other)
proc newClientCommandOutputSender*(automationClient: AutomationAutomationClient, guiData: GuiData): ClientCommandOutputSender =
  result = ClientCommandOutputSender()
  construct(result, automationClient, guiData)
proc newClientInputCallbacks*(): ClientInputCallbacks =
  result = ClientInputCallbacks()
  construct(result)
proc initExternalServer*(): ExternalServer = construct(result)
proc initExternalServer*(id: int32, name: string, address: string, port: int32): ExternalServer = construct(result, id, name, address, port)
proc initExternalServerFile*(basePath: string): ExternalServerFile = construct(result, basePath)
proc newGameArguments*(game: MinecraftGame): GameArguments =
  result = GameArguments()
  construct(result, game)
proc initLevelLoader*(game: MinecraftGame): LevelLoader = construct(result, game)
proc newButton*(id: int32, msg: string, toggle: bool): Button =
  result = Button()
  construct(result, id, msg, toggle)
proc newButton*(id: int32, x: int32, y: int32, msg: string): Button =
  result = Button()
  construct(result, id, x, y, msg)
proc newButton*(id: int32, x: int32, y: int32, width: int32, height: int32, msg: string, toggle: bool): Button =
  result = Button()
  construct(result, id, x, y, width, height, msg, toggle)
proc newBlankButton*(id: int32): BlankButton =
  result = BlankButton()
  construct(result, id)
proc newBlankButton*(id: int32, x: int32, y: int32, width: int32, height: int32): BlankButton =
  result = BlankButton()
  construct(result, id, x, y, width, height)
proc newTouchTButton*(id: int32, msg: string, game: MinecraftGame, a3: bool, a4: int32): TouchTButton =
  result = TouchTButton()
  construct(result, id, msg, game, a3, a4)
proc newTouchTButton*(id: int32, x: int32, y: int32, msg: string, game: MinecraftGame, a5: int32): TouchTButton =
  result = TouchTButton()
  construct(result, id, x, y, msg, game, a5)
proc newTouchTButton*(id: int32, x: int32, y: int32, w: int32, h: int32, msg: string, game: MinecraftGame, a7: bool, a8: int32): TouchTButton =
  result = TouchTButton()
  construct(result, id, x, y, w, h, msg, game, a7, a8)
proc newTouchTHeader*(id: int32, msg: string): TouchTHeader =
  result = TouchTHeader()
  construct(result, id, msg)
proc newTouchTHeader*(id: int32, x: int32, y: int32, msg: string): TouchTHeader =
  result = TouchTHeader()
  construct(result, id, x, y, msg)
proc newTouchTHeader*(id: int32, x: int32, y: int32, w: int32, h: int32, msg: string): TouchTHeader =
  result = TouchTHeader()
  construct(result, id, x, y, w, h, msg)
proc newTouchHeaderButton*(id: int32, game: MinecraftGame, msg: string, a3: bool, a4: bool): TouchHeaderButton =
  result = TouchHeaderButton()
  construct(result, id, game, msg, a3, a4)
proc newControllerButtonRenderer*(game: MinecraftGame): ControllerButtonRenderer =
  result = ControllerButtonRenderer()
  construct(result, game)
proc newGuiElement*(active: bool, visible: bool, x: int32, y: int32, width: int32, height: int32): GuiElement =
  result = GuiElement()
  construct(result, active, visible, x, y, width, height)
proc newImageButton*(id: int32, msg: string): ImageButton =
  result = ImageButton()
  construct(result, id, msg)
proc newImageButton*(id: int32, msg: string, imageDef: ImageDef): ImageButton =
  result = ImageButton()
  construct(result, id, msg, imageDef)
proc newImageWithBackground*(id: int32): ImageWithBackground =
  result = ImageWithBackground()
  construct(result, id)
proc newTouchInventoryPane*(callback: ptr TouchIInventoryPaneCallback, game: MinecraftGame, area: IntRectangle, a3: int32, a4: float32, a5: int32, a6: int32, a7: int32, a8: bool, a9: bool, a10: bool): TouchInventoryPane =
  result = TouchInventoryPane()
  construct(result, callback, game, area, a3, a4, a5, a6, a7, a8, a9, a10)
proc newLabel*(game: MinecraftGame, text: string, color: Color, a3: int32, a4: int32, width: int32, a6: bool, wrap: bool): Label =
  result = Label()
  construct(result, game, text, color, a3, a4, width, a6, wrap)
proc newLargeImageButton*(id: int32, msg: string): LargeImageButton =
  result = LargeImageButton()
  construct(result, id, msg)
proc newLargeImageButton*(id: int32, msg: string, imageDef: ImageDef): LargeImageButton =
  result = LargeImageButton()
  construct(result, id, msg, imageDef)
proc initNinePatchDescription*(u0: float32, v0: float32, u1: float32, u2: float32, u3: float32, v1: float32, v2: float32, v3: float32, a8: float32, a9: float32, a10: float32, a11: float32): NinePatchDescription = construct(result, u0, v0, u1, u2, u3, v1, v2, v3, a8, a9, a10, a11)
proc newNinePatchLayer*(description: NinePatchDescription, texture: MceTexturePtr, width: float32, height: float32): NinePatchLayer =
  result = NinePatchLayer()
  construct(result, description, texture, width, height)
proc initNinePatchFactory*(textureGroup: MceTextureGroup, location: ResourceLocation): NinePatchFactory = construct(result, textureGroup, location)
proc newScrollingPane*(flags: int32, bounds: IntRectangle, itemRect: IntRectangle, columns: int32, numItems: int32, guiScale: float32, a6: IntRectangle): ScrollingPane =
  result = ScrollingPane()
  construct(result, flags, bounds, itemRect, columns, numItems, guiScale, a6)
proc initScrollBar*(): ScrollBar = construct(result)
proc newUIAnim*(animationType: UiAnimationType, component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry): UIAnim =
  result = UIAnim()
  construct(result, animationType, component, def, nameRegistry)
proc newUIAnimAlpha*(component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry): UIAnimAlpha =
  result = UIAnimAlpha()
  construct(result, component, def, nameRegistry)
proc newUIAnimClip*(component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry): UIAnimClip =
  result = UIAnimClip()
  construct(result, component, def, nameRegistry)
proc newUIAnimColor*(component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry): UIAnimColor =
  result = UIAnimColor()
  construct(result, component, def, nameRegistry)
proc newUIAnimFlipbook*(component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry): UIAnimFlipbook =
  result = UIAnimFlipbook()
  construct(result, component, def, nameRegistry)
proc newUIAnimLayout*(component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry, applyTo: UIAnimLayoutApplyTo): UIAnimLayout =
  result = UIAnimLayout()
  construct(result, component, def, nameRegistry, applyTo)
proc newUIAnimUV*(component: AnimationComponent, def: UIResolvedDef, nameRegistry: var NameRegistry): UIAnimUV =
  result = UIAnimUV()
  construct(result, component, def, nameRegistry)
proc newAnimationComponent*(owner: UIControl, controlFactory: UIControlFactory): AnimationComponent =
  result = AnimationComponent()
  construct(result, owner, controlFactory)
proc newUIAnim*(other: UIAnim): UIAnim =
  result = UIAnim()
  construct(result, other)
proc newUIAnimLayout*(other: UIAnimLayout): UIAnimLayout =
  result = UIAnimLayout()
  construct(result, other)
proc newCustomRenderComponent*(owner: UIControl): CustomRenderComponent =
  result = CustomRenderComponent()
  construct(result, owner)
proc newDataBindingComponent*(owner: UIControl): DataBindingComponent =
  result = DataBindingComponent()
  construct(result, owner)
proc initDataBindingComponentDataBinding*(other: DataBindingComponentDataBinding): DataBindingComponentDataBinding = construct(result, other)
proc newFactoryComponent*(owner: UIControl, controlFactory: UIControlFactory): FactoryComponent =
  result = FactoryComponent()
  construct(result, owner, controlFactory)
proc newFocusComponent*(owner: UIControl): FocusComponent =
  result = FocusComponent()
  construct(result, owner)
proc newGridComponent*(owner: UIControl, controlFactory: UIControlFactory): GridComponent =
  result = GridComponent()
  construct(result, owner, controlFactory)
proc newGridItemComponent*(owner: UIControl): GridItemComponent =
  result = GridItemComponent()
  construct(result, owner)
proc initScreenInputContext*(): ScreenInputContext = construct(result)
proc newInputComponent*(owner: UIControl): InputComponent =
  result = InputComponent()
  construct(result, owner)
proc newLayoutComponent*(owner: UIControl): LayoutComponent =
  result = LayoutComponent()
  construct(result, owner)
proc newMinecraftUISoundPlayer*(game: MinecraftGame): MinecraftUISoundPlayer =
  result = MinecraftUISoundPlayer()
  construct(result, game)
proc newRenderableComponent*(owner: UIControl): RenderableComponent =
  result = RenderableComponent()
  construct(result, owner)
proc newScreenComponent*(owner: UIControl): ScreenComponent =
  result = ScreenComponent()
  construct(result, owner)
proc newScrollViewComponent*(owner: UIControl): ScrollViewComponent =
  result = ScrollViewComponent()
  construct(result, owner)
proc newSliderComponent*(owner: UIControl): SliderComponent =
  result = SliderComponent()
  construct(result, owner)
proc newSliderManagerComponent*(owner: UIControl): SliderManagerComponent =
  result = SliderManagerComponent()
  construct(result, owner)
proc newSpriteComponent*(owner: UIControl): SpriteComponent =
  result = SpriteComponent()
  construct(result, owner)
proc newTextComponent*(owner: UIControl): TextComponent =
  result = TextComponent()
  construct(result, owner)
proc newTextEditComponent*(owner: UIControl): TextEditComponent =
  result = TextEditComponent()
  construct(result, owner)
proc newToggleComponent*(owner: UIControl): ToggleComponent =
  result = ToggleComponent()
  construct(result, owner)
proc newToggleManagerComponent*(owner: UIControl): ToggleManagerComponent =
  result = ToggleManagerComponent()
  construct(result, owner)
proc newUIComponent*(owner: UIControl): UIComponent =
  result = UIComponent()
  construct(result, owner)
proc newUIControl*(screenAction: ControlScreenAction): UIControl =
  result = UIControl()
  construct(result, screenAction)
proc initUIControlControlResolutionInfo*(): UIControlControlResolutionInfo = construct(result)
proc initUIControlControlResolutionInfo*(name: string, scope: NameResolutionScope, callback: proc (a0: UIControl, a1: UIControl) {.closure, raises: [].}): UIControlControlResolutionInfo = construct(result, name, scope, callback)
proc newUIControlFactory*(defRepository: var UIDefRepository, globalVars: var JsonValue, nameRegistry: var NameRegistry, soundPlayer: UISoundPlayer, font0: Font, font1: Font, font2: Font, font3: Font, textures: MceTextureGroup): UIControlFactory =
  result = UIControlFactory()
  construct(result, defRepository, globalVars, nameRegistry, soundPlayer, font0, font1, font2, font3, textures)
proc newUIPropertyBag*(): UIPropertyBag =
  result = UIPropertyBag()
  construct(result)
proc newUIPropertyBag*(json: JsonValue): UIPropertyBag =
  result = UIPropertyBag()
  construct(result, json)
proc initUIPropertyBagPropertyChangedNotificationInfo*(other: UIPropertyBagPropertyChangedNotificationInfo): UIPropertyBagPropertyChangedNotificationInfo = construct(result, other)
proc newVisualTree*(): VisualTree =
  result = VisualTree()
  construct(result)
proc newGuiComponent*(): GuiComponent =
  result = GuiComponent()
  construct(result)
proc newMashupTab*(tabType: MashupTabType): MashupTab =
  result = MashupTab()
  construct(result, tabType)
proc initAnimationController*(): AnimationController = construct(result)
proc newBaseScreen*(): BaseScreen =
  result = BaseScreen()
  construct(result)
proc newAchievementScreenController*(model: MinecraftScreenModel): AchievementScreenController =
  result = AchievementScreenController()
  construct(result, model)
proc newAddExternalServerScreenController*(model: MinecraftScreenModel, serverId: int32): AddExternalServerScreenController =
  result = AddExternalServerScreenController()
  construct(result, model, serverId)
proc newAnvilScreenController*(model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel): AnvilScreenController =
  result = AnvilScreenController()
  construct(result, model, pos, interactionModel)
proc newBeaconScreenController*(model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel): BeaconScreenController =
  result = BeaconScreenController()
  construct(result, model, pos, interactionModel)
proc newBrewingStandScreenController*(model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel): BrewingStandScreenController =
  result = BrewingStandScreenController()
  construct(result, model, pos, interactionModel)
proc newCellularDataWarningScreenController*(model: MinecraftScreenModel, callback: proc (a0: bool) {.closure, raises: [].}): CellularDataWarningScreenController =
  result = CellularDataWarningScreenController()
  construct(result, model, callback)
proc newChalkboardScreenController*(model: MinecraftScreenModel, pos: BlockPos): ChalkboardScreenController =
  result = ChalkboardScreenController()
  construct(result, model, pos)
proc newChatScreenController*(model: MinecraftScreenModel, a1: bool): ChatScreenController =
  result = ChatScreenController()
  construct(result, model, a1)
proc newChestScreenController*(model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel, blockEntityType: BlockEntityType): ChestScreenController =
  result = ChestScreenController()
  construct(result, model, pos, interactionModel, blockEntityType)
proc newChestScreenController*(model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel): ChestScreenController =
  result = ChestScreenController()
  construct(result, model, entityId, interactionModel)
proc newCommandBlockScreenController*(model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel): CommandBlockScreenController =
  result = CommandBlockScreenController()
  construct(result, model, pos, interactionModel)
proc newCommandBlockScreenController*(model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel): CommandBlockScreenController =
  result = CommandBlockScreenController()
  construct(result, model, entityId, interactionModel)
proc initProgressiveTakeButtonData*(): ProgressiveTakeButtonData = construct(result)
proc newContainerScreenController*(model: MinecraftScreenModel, interactionModel: InteractionModel): ContainerScreenController =
  result = ContainerScreenController()
  construct(result, model, interactionModel)
proc newCraftingScreenController*(model: MinecraftScreenModel, unk298: bool, pos: BlockPos): CraftingScreenController =
  result = CraftingScreenController()
  construct(result, model, unk298, pos)
proc newCreditsScreenController*(model: MinecraftScreenModel, callback: proc () {.closure, raises: [].}): CreditsScreenController =
  result = CreditsScreenController()
  construct(result, model, callback)
proc newDeathScreenController*(model: MinecraftScreenModel): DeathScreenController =
  result = DeathScreenController()
  construct(result, model)
proc newDevConsoleScreenController*(model: MinecraftScreenModel): DevConsoleScreenController =
  result = DevConsoleScreenController()
  construct(result, model)
proc newDisconnectScreenController*(model: MinecraftScreenModel, title: string, message: string): DisconnectScreenController =
  result = DisconnectScreenController()
  construct(result, model, title, message)
proc newEnchantingScreenController*(model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel): EnchantingScreenController =
  result = EnchantingScreenController()
  construct(result, model, pos, interactionModel)
proc newEncryptionWarningScreenController*(model: MinecraftScreenModel, callback: proc (a0: bool) {.closure, raises: [].}): EncryptionWarningScreenController =
  result = EncryptionWarningScreenController()
  construct(result, model, callback)
proc newFileDownloadScreenController*(model: MinecraftScreenModel, a1: string, a2: string): FileDownloadScreenController =
  result = FileDownloadScreenController()
  construct(result, model, a1, a2)
proc newFileUploadScreenController*(model: MinecraftScreenModel, a1: string, a2: string, a3: bool): FileUploadScreenController =
  result = FileUploadScreenController()
  construct(result, model, a1, a2, a3)
proc newFurnaceScreenController*(model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel): FurnaceScreenController =
  result = FurnaceScreenController()
  construct(result, model, pos, interactionModel)
proc newGlobalPauseScreenController*(model: MinecraftScreenModel): GlobalPauseScreenController =
  result = GlobalPauseScreenController()
  construct(result, model)
proc newHorseScreenController*(model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel): HorseScreenController =
  result = HorseScreenController()
  construct(result, model, entityId, interactionModel)
proc newHudScreenController*(model: MinecraftScreenModel): HudScreenController =
  result = HudScreenController()
  construct(result, model)
proc newInBedScreenController*(model: MinecraftScreenModel, player: Player): InBedScreenController =
  result = InBedScreenController()
  construct(result, model, player)
proc newLocalWorldUploadScreenController*(model: PlayScreenModel, a1: string): LocalWorldUploadScreenController =
  result = LocalWorldUploadScreenController()
  construct(result, model, a1)
proc newManifestValidationScreenController*(model: MinecraftScreenModel, manifestFactory: var PackManifestFactory, location: ResourceLocation, path: string, a4: bool, packItem: PackContentItem): ManifestValidationScreenController =
  result = ManifestValidationScreenController()
  construct(result, model, manifestFactory, location, path, a4, packItem)
proc newMashupScreenController*(model: MinecraftScreenModel, data: var MashupData, origin: StoreNavigationOrigin): MashupScreenController =
  result = MashupScreenController()
  construct(result, model, data, origin)
proc newMinecraftScreenController*(model: MinecraftScreenModel): MinecraftScreenController =
  result = MinecraftScreenController()
  construct(result, model)
proc newMobEffectScreenController*(model: MinecraftScreenModel): MobEffectScreenController =
  result = MobEffectScreenController()
  construct(result, model)
proc newNoWifiWarningScreenController*(model: MinecraftScreenModel): NoWifiWarningScreenController =
  result = NoWifiWarningScreenController()
  construct(result, model)
proc newNpcInteractScreenController*(model: MinecraftScreenModel, player: Player, entity: Entity, a3: bool): NpcInteractScreenController =
  result = NpcInteractScreenController()
  construct(result, model, player, entity, a3)
proc newPauseScreenController*(model: MinecraftScreenModel): PauseScreenController =
  result = PauseScreenController()
  construct(result, model)
proc initPlayerListInfo*(): PlayerListInfo = construct(result)
proc initPlayerListEntry*(other: PlayerListEntry): PlayerListEntry = construct(result, other)
proc initPlayerListInfo*(other: PlayerListInfo): PlayerListInfo = construct(result, other)
proc newPortfolioScreenController*(model: MinecraftScreenModel): PortfolioScreenController =
  result = PortfolioScreenController()
  construct(result, model)
proc newProgressScreenController*(model: MinecraftScreenModel, title: string, handler: ProgressHandler, a3: bool, a4: bool): ProgressScreenController =
  result = ProgressScreenController()
  construct(result, model, title, handler, a3, a4)
proc newProgressScreenController*(model: MinecraftScreenModel, title: string, handlers: seq[ProgressHandler], a3: bool): ProgressScreenController =
  result = ProgressScreenController()
  construct(result, model, title, handlers, a3)
proc newRedstoneScreenController*(model: MinecraftScreenModel, pos: BlockPos, screenType: RedstoneScreenType, interactionModel: InteractionModel): RedstoneScreenController =
  result = RedstoneScreenController()
  construct(result, model, pos, screenType, interactionModel)
proc newRedstoneScreenController*(model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel): RedstoneScreenController =
  result = RedstoneScreenController()
  construct(result, model, entityId, interactionModel)
proc newSafeZoneScreenController*(model: MinecraftScreenModel): SafeZoneScreenController =
  result = SafeZoneScreenController()
  construct(result, model)
proc newSettingsScreenController*(model: MinecraftScreenModel, world: RealmsWorld, initialTab: SettingsTabIndex): SettingsScreenController =
  result = SettingsScreenController()
  construct(result, model, world, initialTab)
proc newSettingsScreenController*(model: MinecraftScreenModel, levelSummary: LevelSummary, initialTab: SettingsTabIndex, a3: bool): SettingsScreenController =
  result = SettingsScreenController()
  construct(result, model, levelSummary, initialTab, a3)
proc newSettingsScreenController*(model: MinecraftScreenModel, a1: bool, initialTab: SettingsTabIndex): SettingsScreenController =
  result = SettingsScreenController()
  construct(result, model, a1, initialTab)
proc newSettingsScreenController*(model: MinecraftScreenModel, levelSummary: LevelSummary, a2: bool, initialTab: SettingsTabIndex): SettingsScreenController =
  result = SettingsScreenController()
  construct(result, model, levelSummary, a2, initialTab)
proc newSettingsScreenControllerBase*(model: MinecraftScreenModel): SettingsScreenControllerBase =
  result = SettingsScreenControllerBase()
  construct(result, model)
proc newSignScreenController*(model: MinecraftScreenModel, pos: BlockPos, font: Font): SignScreenController =
  result = SignScreenController()
  construct(result, model, pos, font)
proc newSkinPickerScreenController*(model: MinecraftScreenModel): SkinPickerScreenController =
  result = SkinPickerScreenController()
  construct(result, model)
proc newStartMenuScreenController*(model: MinecraftScreenModel): StartMenuScreenController =
  result = StartMenuScreenController()
  construct(result, model)
proc newStructureEditorScreenController*(model: MinecraftScreenModel, pos: BlockPos): StructureEditorScreenController =
  result = StructureEditorScreenController()
  construct(result, model, pos)
proc newToastScreenController*(model: MinecraftScreenModel): ToastScreenController =
  result = ToastScreenController()
  construct(result, model)
proc newTradeScreenController*(model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel): TradeScreenController =
  result = TradeScreenController()
  construct(result, model, entityId, interactionModel)
proc newVRAlignScreenController*(model: MinecraftScreenModel): VRAlignScreenController =
  result = VRAlignScreenController()
  construct(result, model)
proc newVRInformationScreenController*(model: MinecraftScreenModel): VRInformationScreenController =
  result = VRInformationScreenController()
  construct(result, model)
proc newVRSchemeScreenController*(model: MinecraftScreenModel, a1: bool): VRSchemeScreenController =
  result = VRSchemeScreenController()
  construct(result, model, a1)
proc newWorldSettingsScreenController*(model: MinecraftScreenModel, a1: bool): WorldSettingsScreenController =
  result = WorldSettingsScreenController()
  construct(result, model, a1)
proc newWorldSettingsScreenController*(model: MinecraftScreenModel, levelSummary: LevelSummary, a2: bool): WorldSettingsScreenController =
  result = WorldSettingsScreenController()
  construct(result, model, levelSummary, a2)
proc newWorldTemplatesScreenController*(model: PlayScreenModel, a1: bool): WorldTemplatesScreenController =
  result = WorldTemplatesScreenController()
  construct(result, model, a1)
proc newCubemapBackgroundScreen*(game: MinecraftGame, client: ClientInstance): CubemapBackgroundScreen =
  result = CubemapBackgroundScreen()
  construct(result, game, client)
proc newDefaultLevelDrawSetupCleanupStrategy*(client: ClientInstance): DefaultLevelDrawSetupCleanupStrategy =
  result = DefaultLevelDrawSetupCleanupStrategy()
  construct(result, client)
proc newDefaultMonoscopicScreenSetupCleanupStrategy*(client: ClientInstance): DefaultMonoscopicScreenSetupCleanupStrategy =
  result = DefaultMonoscopicScreenSetupCleanupStrategy()
  construct(result, client)
proc newDefaultUIScreenSetupCleanupStrategy*(client: ClientInstance): DefaultUIScreenSetupCleanupStrategy =
  result = DefaultUIScreenSetupCleanupStrategy()
  construct(result, client)
proc newFocusManager*(): FocusManager =
  result = FocusManager()
  construct(result)
proc newHoloHUDScreenSetupCleanupStrategy*(client: ClientInstance): HoloHUDScreenSetupCleanupStrategy =
  result = HoloHUDScreenSetupCleanupStrategy()
  construct(result, client)
proc newHoloIngameUIScreenSetupCleanupStrategy*(client: ClientInstance): HoloIngameUIScreenSetupCleanupStrategy =
  result = HoloIngameUIScreenSetupCleanupStrategy()
  construct(result, client)
proc newHoloPlayspaceSetupCleanupStrategy*(client: ClientInstance): HoloPlayspaceSetupCleanupStrategy =
  result = HoloPlayspaceSetupCleanupStrategy()
  construct(result, client)
proc newHoloRealitySetupCleanupStrategy*(client: ClientInstance): HoloRealitySetupCleanupStrategy =
  result = HoloRealitySetupCleanupStrategy()
  construct(result, client)
proc newHoloScreenSetupCleanupStrategy*(client: ClientInstance): HoloScreenSetupCleanupStrategy =
  result = HoloScreenSetupCleanupStrategy()
  construct(result, client)
proc newHoloUIScreenSetupCleanupStrategy*(client: ClientInstance): HoloUIScreenSetupCleanupStrategy =
  result = HoloUIScreenSetupCleanupStrategy()
  construct(result, client)
proc newHoloViewerSetupCleanupStrategy*(client: ClientInstance): HoloViewerSetupCleanupStrategy =
  result = HoloViewerSetupCleanupStrategy()
  construct(result, client)
proc newInGameLivingRoomScreen*(game: MinecraftGame, client: ClientInstance): InGameLivingRoomScreen =
  result = InGameLivingRoomScreen()
  construct(result, game, client)
proc newInGamePlayScreen*(game: MinecraftGame, client: ClientInstance): InGamePlayScreen =
  result = InGamePlayScreen()
  construct(result, game, client)
proc newInGameRealityModeScreen*(game: MinecraftGame, client: ClientInstance): InGameRealityModeScreen =
  result = InGameRealityModeScreen()
  construct(result, game, client)
proc initScreenCuller*(a0: Vec3, a1: Vec3, a2: Vec3, a3: Vec3, a4: Vec3): ScreenCuller = construct(result, a0, a1, a2, a3, a4)
proc newInGameRealityTransitionScreen*(game: MinecraftGame, client: ClientInstance): InGameRealityTransitionScreen =
  result = InGameRealityTransitionScreen()
  construct(result, game, client)
proc initIntellisenseHandler*(): IntellisenseHandler = construct(result)
proc initLayoutManager*(): LayoutManager = construct(result)
proc initLayoutVariable*(control: UIControl, variableType: LayoutVariableType): LayoutVariable = construct(result, control, variableType)
proc newLayoutVariables*(): LayoutVariables =
  result = LayoutVariables()
  construct(result)
proc newLeaveLevelScreen*(game: MinecraftGame, client: ClientInstance): LeaveLevelScreen =
  result = LeaveLevelScreen()
  construct(result, game, client)
proc newClientInstanceModel*(client: ClientInstance): ClientInstanceModel =
  result = ClientInstanceModel()
  construct(result, client)
proc newClientTestModel*(): ClientTestModel =
  result = ClientTestModel()
  construct(result)
proc initContentManager*(screenModel: MinecraftScreenModel, storeCatalog: var StoreCatalogRepository, contentCatalog: var ContentCatalogService): ContentManager = construct(result, screenModel, storeCatalog, contentCatalog)
proc newPackContentItem*(other: PackContentItem): PackContentItem =
  result = PackContentItem()
  construct(result, other)
proc initManifestContentItem*(other: ManifestContentItem): ManifestContentItem = construct(result, other)
proc newInvalidResourceItem*(source: ContentSource): InvalidResourceItem =
  result = InvalidResourceItem()
  construct(result, source)
proc newContentView*(contentManager: var ContentManager): ContentView =
  result = ContentView()
  construct(result, contentManager)
proc initPackModel*(): PackModel = construct(result)
proc initPackModel*(manifest: PackManifest): PackModel = construct(result, manifest)
proc initRenderGraphContext*(renderContext: var MceRenderContext, camera: var MceCamera, clock: var MceClock, globalConstantBuffers: var MceGlobalConstantBuffers, globalConstantBufferManager: var MceGlobalConstantBufferManager, uiRenderContext: var UIRenderContext, a6: int32, a7: int32, a8: float32): RenderGraphContext = construct(result, renderContext, camera, clock, globalConstantBuffers, globalConstantBufferManager, uiRenderContext, a6, a7, a8)
proc initScreenContext*(context: var RenderGraphContext, a1: uint16): ScreenContext = construct(result, context, a1)
proc initScreenEvent*(): ScreenEvent = construct(result)
proc initBatchKey*(a0: int32, a1: float32, color: Color, texture: ResourceLocation, clippingState: BatchClippingState, a5: string): BatchKey = construct(result, a0, a1, color, texture, clippingState, a5)
proc initBatchKey*(a0: int32, a1: float32, clippingState: BatchClippingState): BatchKey = construct(result, a0, a1, clippingState)
proc initBatchKey*(batchType: UIBatchType, a1: int32, a2: int32, texture0: ResourceLocation, texture1: ResourceLocation, a5: string, clippingState: BatchClippingState): BatchKey = construct(result, batchType, a1, a2, texture0, texture1, a5, clippingState)
proc initComponentRenderBatch*(key: BatchKey): ComponentRenderBatch = construct(result, key)
proc initBatchKey*(other: BatchKey): BatchKey = construct(result, other)
proc initComponentRenderBatch*(other: ComponentRenderBatch): ComponentRenderBatch = construct(result, other)
proc initUIScreenContext*(renderContext: UIRenderContext, a1: int32, a2: int32, a3: float32): UIScreenContext = construct(result, renderContext, a1, a2, a3)
proc initVariableRef*(): VariableRef = construct(result)
proc initVariableRef*(control: UIControl, variableType: LayoutVariableType): VariableRef = construct(result, control, variableType)
proc newExprToken*(value: int32): ExprToken =
  result = ExprToken()
  construct(result, value)
proc newExprToken*(expression: UiExpression): ExprToken =
  result = ExprToken()
  construct(result, expression)
proc newExprToken*(value: float32): ExprToken =
  result = ExprToken()
  construct(result, value)
proc newExprToken*(value: bool): ExprToken =
  result = ExprToken()
  construct(result, value)
proc newExprToken*(text: string): ExprToken =
  result = ExprToken()
  construct(result, text)
proc newExprToken*(value: JsonValue): ExprToken =
  result = ExprToken()
  construct(result, value)
proc newBehaviorActionMapper*(game: MinecraftGame): BehaviorActionMapper =
  result = BehaviorActionMapper()
  construct(result, game)
proc newGamePadRemappingLayout*(controllerType: ControllerType, a1: bool, a2: bool, a3: bool): GamePadRemappingLayout =
  result = GamePadRemappingLayout()
  construct(result, controllerType, a1, a2, a3)
proc newKeyboardRemappingLayout*(a0: bool, eduMode: bool): KeyboardRemappingLayout =
  result = KeyboardRemappingLayout()
  construct(result, a0, eduMode)
proc initKeymapping*(action: string, key: int32): Keymapping = construct(result, action, key)
proc initKeymapping*(action: string, keys: seq[int32]): Keymapping = construct(result, action, keys)
proc initModelPart*(xTexOffs: int32, yTexOffs: int32, texWidth: int32, texHeight: int32): ModelPart = construct(result, xTexOffs, yTexOffs, texWidth, texHeight)
proc initModelPart*(other: var ModelPart): ModelPart = construct(result, other)
proc newGeometry*(name: string, texWidth: int32, texHeight: int32): Geometry =
  result = Geometry()
  construct(result, name, texWidth, texHeight)
proc newGeometry*(name: string, parent: Geometry, texWidth: int32, texHeight: int32): Geometry =
  result = Geometry()
  construct(result, name, parent, texWidth, texHeight)
proc newBlazeModel*(geometry: GeometryPtr): BlazeModel =
  result = BlazeModel()
  construct(result, geometry)
proc newChalkboardModel*(geometry: GeometryPtr): ChalkboardModel =
  result = ChalkboardModel()
  construct(result, geometry)
proc newChickenModel*(geometry: GeometryPtr): ChickenModel =
  result = ChickenModel()
  construct(result, geometry)
proc newCowModel*(geometry: GeometryPtr, a1: bool): CowModel =
  result = CowModel()
  construct(result, geometry, a1)
proc newDragonHeadModel*(): DragonHeadModel =
  result = DragonHeadModel()
  construct(result)
proc newElytraModel*(): ElytraModel =
  result = ElytraModel()
  construct(result)
proc newEnchantingBookModel*(): EnchantingBookModel =
  result = EnchantingBookModel()
  construct(result)
proc newEvocationFangModel*(): EvocationFangModel =
  result = EvocationFangModel()
  construct(result)
proc newEvocationIllagerModel*(geometry: GeometryPtr): EvocationIllagerModel =
  result = EvocationIllagerModel()
  construct(result, geometry)
proc newGhastModel*(geometry: GeometryPtr): GhastModel =
  result = GhastModel()
  construct(result, geometry)
proc newGuardianModel*(geometry: GeometryPtr, a1: bool): GuardianModel =
  result = GuardianModel()
  construct(result, geometry, a1)
proc newHorseModel*(geometry: GeometryPtr): HorseModel =
  result = HorseModel()
  construct(result, geometry)
proc newHumanoidModel*(inflate: float32, yOffset: float32, texWidth: int32, texHeight: int32): HumanoidModel =
  result = HumanoidModel()
  construct(result, inflate, yOffset, texWidth, texHeight)
proc newHumanoidModel*(geometry: GeometryPtr): HumanoidModel =
  result = HumanoidModel()
  construct(result, geometry)
proc newIllagerModel*(geometry: GeometryPtr): IllagerModel =
  result = IllagerModel()
  construct(result, geometry)
proc newIronGolemModel*(geometry: GeometryPtr): IronGolemModel =
  result = IronGolemModel()
  construct(result, geometry)
proc newLavaSlimeModel*(geometry: GeometryPtr): LavaSlimeModel =
  result = LavaSlimeModel()
  construct(result, geometry)
proc newLeashKnotModel*(): LeashKnotModel =
  result = LeashKnotModel()
  construct(result)
proc newLlamaModel*(geometry: GeometryPtr): LlamaModel =
  result = LlamaModel()
  construct(result, geometry)
proc newLlamaSpitModel*(geometry: GeometryPtr): LlamaSpitModel =
  result = LlamaSpitModel()
  construct(result, geometry)
proc newMinecartModel*(): MinecartModel =
  result = MinecartModel()
  construct(result)
proc newModel*(): Model =
  result = Model()
  construct(result)
proc newNPCModel*(geometry: GeometryPtr): NPCModel =
  result = NPCModel()
  construct(result, geometry)
proc newOcelotModel*(geometry: GeometryPtr): OcelotModel =
  result = OcelotModel()
  construct(result, geometry)
proc newPigModel*(geometry: GeometryPtr): PigModel =
  result = PigModel()
  construct(result, geometry)
proc newPistonArmModel*(): PistonArmModel =
  result = PistonArmModel()
  construct(result)
proc newPlayerModel*(geometry: GeometryPtr, geometry2: GeometryPtr): PlayerModel =
  result = PlayerModel()
  construct(result, geometry, geometry2)
proc newPolarBearModel*(geometry: GeometryPtr): PolarBearModel =
  result = PolarBearModel()
  construct(result, geometry)
proc newQuadrupedModel*(geometry: GeometryPtr): QuadrupedModel =
  result = QuadrupedModel()
  construct(result, geometry)
proc newRabbitModel*(geometry: GeometryPtr): RabbitModel =
  result = RabbitModel()
  construct(result, geometry)
proc newSheepModel*(geometry: GeometryPtr): SheepModel =
  result = SheepModel()
  construct(result, geometry)
proc newShulkerBulletModel*(): ShulkerBulletModel =
  result = ShulkerBulletModel()
  construct(result)
proc newShulkerModel*(geometry: GeometryPtr): ShulkerModel =
  result = ShulkerModel()
  construct(result, geometry)
proc newSilverfishModel*(geometry: GeometryPtr): SilverfishModel =
  result = SilverfishModel()
  construct(result, geometry)
proc newSlimeModel*(geometry: GeometryPtr): SlimeModel =
  result = SlimeModel()
  construct(result, geometry)
proc newSnowGolemModel*(geometry: GeometryPtr): SnowGolemModel =
  result = SnowGolemModel()
  construct(result, geometry)
proc newSquidModel*(geometry: GeometryPtr): SquidModel =
  result = SquidModel()
  construct(result, geometry)
proc newTripodCameraModel*(renderer: TripodCameraRenderer): TripodCameraModel =
  result = TripodCameraModel()
  construct(result, renderer)
proc newVexModel*(geometry: GeometryPtr): VexModel =
  result = VexModel()
  construct(result, geometry)
proc newVillagerModel*(geometry: GeometryPtr): VillagerModel =
  result = VillagerModel()
  construct(result, geometry)
proc newVillagerZombieModel*(geometry: GeometryPtr): VillagerZombieModel =
  result = VillagerZombieModel()
  construct(result, geometry)
proc newVindicationIllagerModel*(geometry: GeometryPtr): VindicationIllagerModel =
  result = VindicationIllagerModel()
  construct(result, geometry)
proc newWitherBossModel*(geometry: GeometryPtr, a1: bool): WitherBossModel =
  result = WitherBossModel()
  construct(result, geometry, a1)
proc newWolfModel*(geometry: GeometryPtr): WolfModel =
  result = WolfModel()
  construct(result, geometry)
proc newMultiPlayerLevel*(soundPlayer: SoundPlayer, levelName: string, settings: LevelSettings, eventing: MinecraftEventing, resourcePackManager: ResourcePackManager, structureManager: var StructureManager): MultiPlayerLevel =
  result = MultiPlayerLevel()
  construct(result, soundPlayer, levelName, settings, eventing, resourcePackManager, structureManager)
proc newBlockForceFieldParticle*(region: BlockSource, kind: ParticleType): BlockForceFieldParticle =
  result = BlockForceFieldParticle()
  construct(result, region, kind)
proc newDragonBreathParticle*(region: BlockSource, kind: ParticleType): DragonBreathParticle =
  result = DragonBreathParticle()
  construct(result, region, kind)
proc newEnchantingTableParticle*(region: BlockSource, kind: ParticleType): EnchantingTableParticle =
  result = EnchantingTableParticle()
  construct(result, region, kind)
proc newEndRodParticle*(region: BlockSource, kind: ParticleType): EndRodParticle =
  result = EndRodParticle()
  construct(result, region, kind)
proc newHugeExplosionParticle*(region: BlockSource, kind: ParticleType): HugeExplosionParticle =
  result = HugeExplosionParticle()
  construct(result, region, kind)
proc newHugeExplosionSeedParticle*(region: BlockSource, kind: ParticleType): HugeExplosionSeedParticle =
  result = HugeExplosionSeedParticle()
  construct(result, region, kind)
proc newMobFlameParticle*(region: BlockSource, kind: ParticleType): MobFlameParticle =
  result = MobFlameParticle()
  construct(result, region, kind)
proc newNoteParticle*(region: BlockSource, kind: ParticleType): NoteParticle =
  result = NoteParticle()
  construct(result, region, kind)
proc newBlockTessellator*(tessellator: Tessellator, region: BlockSource): BlockTessellator =
  result = BlockTessellator()
  construct(result, tessellator, region)
proc newBeaconRenderer*(textures: MceTextureGroup): BeaconRenderer =
  result = BeaconRenderer()
  construct(result, textures)
proc newBedRenderer*(textures: MceTextureGroup): BedRenderer =
  result = BedRenderer()
  construct(result, textures)
proc initEntityBlockRenderer*(): EntityBlockRenderer = construct(result)
proc newRenderChunk*(pos: BlockPos): RenderChunk =
  result = RenderChunk()
  construct(result, pos)
proc newRenderChunkBuilder*(source: ChunkSource, tessellator: Tessellator, tracker: MemoryTracker): RenderChunkBuilder =
  result = RenderChunkBuilder()
  construct(result, source, tessellator, tracker)
proc newRenderChunkSorter*(): RenderChunkSorter =
  result = RenderChunkSorter()
  construct(result)
proc newVisibilityExtimator*(): VisibilityExtimator =
  result = VisibilityExtimator()
  construct(result)
proc initVisibilityNode*(empty: bool): VisibilityNode = construct(result, empty)
proc initFrustumData*(): FrustumData = construct(result)
proc initDebugRenderer*(): DebugRenderer = construct(result)
proc newAgentRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: BlockTessellator): AgentRenderer =
  result = AgentRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newArrowRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): ArrowRenderer =
  result = ArrowRenderer()
  construct(result, dispatcher, textures)
proc newBatRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr): BatRenderer =
  result = BatRenderer()
  construct(result, dispatcher, textures, a2)
proc newBlazeRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model): BlazeRenderer =
  result = BlazeRenderer()
  construct(result, dispatcher, textures, a2)
proc newBoatRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): BoatRenderer =
  result = BoatRenderer()
  construct(result, dispatcher, textures)
proc newChickenRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model, a3: float32): ChickenRenderer =
  result = ChickenRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newCreeperRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryGroup): CreeperRenderer =
  result = CreeperRenderer()
  construct(result, dispatcher, textures, a2)
proc newEmptyRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): EmptyRenderer =
  result = EmptyRenderer()
  construct(result, dispatcher, textures)
proc newEnderCrystalRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): EnderCrystalRenderer =
  result = EnderCrystalRenderer()
  construct(result, dispatcher, textures)
proc newEnderDragonRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr): EnderDragonRenderer =
  result = EnderDragonRenderer()
  construct(result, dispatcher, textures, a2)
proc newEnderManRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: BlockTessellator): EnderManRenderer =
  result = EnderManRenderer()
  construct(result, dispatcher, textures, a2, a3)
proc newEnderManModel*(geometry: GeometryPtr): EnderManModel =
  result = EnderManModel()
  construct(result, geometry)
proc newEndermiteRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup): EndermiteRenderer =
  result = EndermiteRenderer()
  construct(result, dispatcher, textures)
proc newEndermiteRenderer*(dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: EndermiteModel): EndermiteRenderer =
  result = EndermiteRenderer()
  construct(result, dispatcher, textures, a2)
proc initChunkVisibilityCache*(): ChunkVisibilityCache = construct(result)
proc newDefaultGameRendererCompositorStage*(client: ClientInstance): DefaultGameRendererCompositorStage =
  result = DefaultGameRendererCompositorStage()
  construct(result, client)
proc newDefaultUIRendererCompositorStage*(client: ClientInstance): DefaultUIRendererCompositorStage =
  result = DefaultUIRendererCompositorStage()
  construct(result, client)
proc initDeferredSound*(): DeferredSound = construct(result)
proc initDeferredSound*(name: string, position: Vec3, a2: float32, a3: float32): DeferredSound = construct(result, name, position, a2, a3)
proc newFullScreenEffectRenderer*(textures: MceTextureGroup): FullScreenEffectRenderer =
  result = FullScreenEffectRenderer()
  construct(result, textures)
proc newLevelBuilder*(level: Level, levelRenderer: LevelRenderer, camera: LevelRendererCamera): LevelBuilder =
  result = LevelBuilder()
  construct(result, level, levelRenderer, camera)
proc newFlipbookTexture*(textureGroup: MceTextureGroup, uv: TextureUVCoordinateSet, location: ResourceLocation, frames: seq[int32], a4: int32, a5: int32, a6: int32): FlipbookTexture =
  result = FlipbookTexture()
  construct(result, textureGroup, uv, location, frames, a4, a5, a6)
proc newTickingTexture*(uv: TextureUVCoordinateSet, replicationCount: int32): TickingTexture =
  result = TickingTexture()
  construct(result, uv, replicationCount)
proc initAchievementData*(other: AchievementData): AchievementData = construct(result, other)
proc newTTSEvent*(): TTSEvent =
  result = TTSEvent()
  construct(result)
proc newTTSEvent*(text: string): TTSEvent =
  result = TTSEvent()
  construct(result, text)
proc newTTSEvent*(text: string, priority: TTSEventPriority): TTSEvent =
  result = TTSEvent()
  construct(result, text, priority)
proc newTTSEvent*(other: TTSEvent): TTSEvent =
  result = TTSEvent()
  construct(result, other)
proc initControllerButtonCoordinates*(): ControllerButtonCoordinates = construct(result)
proc newAnchoredOffsetComponent*(owner: UIControl): AnchoredOffsetComponent =
  result = AnchoredOffsetComponent()
  construct(result, owner)
proc newButtonComponent*(owner: UIControl): ButtonComponent =
  result = ButtonComponent()
  construct(result, owner)
proc newCollectionComponent*(owner: UIControl): CollectionComponent =
  result = CollectionComponent()
  construct(result, owner)
proc newCollectionItemComponent*(owner: UIControl): CollectionItemComponent =
  result = CollectionItemComponent()
  construct(result, owner)
proc newDebugComponent*(owner: UIControl): DebugComponent =
  result = DebugComponent()
  construct(result, owner)
proc newDropdownComponent*(owner: UIControl): DropdownComponent =
  result = DropdownComponent()
  construct(result, owner)
proc newGestureComponent*(owner: UIControl): GestureComponent =
  result = GestureComponent()
  construct(result, owner)
proc newBackgroundRenderer*(): BackgroundRenderer =
  result = BackgroundRenderer()
  construct(result)
proc newEnchantingBookRenderer*(): EnchantingBookRenderer =
  result = EnchantingBookRenderer()
  construct(result)
proc newFlyingItemRenderer*(): FlyingItemRenderer =
  result = FlyingItemRenderer()
  construct(result)
proc newHolographicPostRenderer*(): HolographicPostRenderer =
  result = HolographicPostRenderer()
  construct(result)
proc newHotBarCooldownRenderer*(): HotBarCooldownRenderer =
  result = HotBarCooldownRenderer()
  construct(result)
proc newHotBarDropRenderer*(): HotBarDropRenderer =
  result = HotBarDropRenderer()
  construct(result)
proc newHotBarWipeRenderer*(): HotBarWipeRenderer =
  result = HotBarWipeRenderer()
  construct(result)
proc newHoverTextRenderer*(): HoverTextRenderer =
  result = HoverTextRenderer()
  construct(result)
proc newHudArmorRenderer*(): HudArmorRenderer =
  result = HudArmorRenderer()
  construct(result)
proc newHudBubblesRenderer*(): HudBubblesRenderer =
  result = HudBubblesRenderer()
  construct(result)
proc newHudCursorRenderer*(): HudCursorRenderer =
  result = HudCursorRenderer()
  construct(result)
proc newHudDebugOverlayRenderer*(): HudDebugOverlayRenderer =
  result = HudDebugOverlayRenderer()
  construct(result)
proc newHudHeartRenderer*(): HudHeartRenderer =
  result = HudHeartRenderer()
  construct(result)
proc newHudHorseHeartRenderer*(): HudHorseHeartRenderer =
  result = HudHorseHeartRenderer()
  construct(result)
proc newHudHorseJumpRenderer*(): HudHorseJumpRenderer =
  result = HudHorseJumpRenderer()
  construct(result)
proc newHudHungerRenderer*(): HudHungerRenderer =
  result = HudHungerRenderer()
  construct(result)
proc newHudMobEffectsRenderer*(): HudMobEffectsRenderer =
  result = HudMobEffectsRenderer()
  construct(result)
proc newHudPlayerPositionRenderer*(): HudPlayerPositionRenderer =
  result = HudPlayerPositionRenderer()
  construct(result)
proc newHudProgressRenderer*(): HudProgressRenderer =
  result = HudProgressRenderer()
  construct(result)
proc newHudVignetteRenderer*(): HudVignetteRenderer =
  result = HudVignetteRenderer()
  construct(result)
proc newInventoryItemRenderer*(): InventoryItemRenderer =
  result = InventoryItemRenderer()
  construct(result)
proc newLiveHorseRenderer*(): LiveHorseRenderer =
  result = LiveHorseRenderer()
  construct(result)
proc newLivePlayerRenderer*(): LivePlayerRenderer =
  result = LivePlayerRenderer()
  construct(result)
proc newNameTagRenderer*(): NameTagRenderer =
  result = NameTagRenderer()
  construct(result)
proc newPanoramaRenderer*(): PanoramaRenderer =
  result = PanoramaRenderer()
  construct(result)
proc newPanoramaRenderer*(def: UIResolvedDef): PanoramaRenderer =
  result = PanoramaRenderer()
  construct(result, def)
proc newPaperDollRenderer*(): PaperDollRenderer =
  result = PaperDollRenderer()
  construct(result)
proc newPaperDollRenderer*(def: UIResolvedDef): PaperDollRenderer =
  result = PaperDollRenderer()
  construct(result, def)
proc newProgressBarRenderer*(): ProgressBarRenderer =
  result = ProgressBarRenderer()
  construct(result)
proc newSliderRenderer*(): SliderRenderer =
  result = SliderRenderer()
  construct(result)
proc newSplashTextRenderer*(): SplashTextRenderer =
  result = SplashTextRenderer()
  construct(result)
proc newStructureVolumeRenderer*(): StructureVolumeRenderer =
  result = StructureVolumeRenderer()
  construct(result)
proc newTrialTimerTextRenderer*(): TrialTimerTextRenderer =
  result = TrialTimerTextRenderer()
  construct(result)
proc newScrollbarBoxComponent*(owner: UIControl): ScrollbarBoxComponent =
  result = ScrollbarBoxComponent()
  construct(result, owner)
proc newScrollTrackComponent*(owner: UIControl): ScrollTrackComponent =
  result = ScrollTrackComponent()
  construct(result, owner)
proc newSliderBoxComponent*(owner: UIControl): SliderBoxComponent =
  result = SliderBoxComponent()
  construct(result, owner)
proc newSoundComponent*(owner: UIControl): SoundComponent =
  result = SoundComponent()
  construct(result, owner)
proc newStackPanelComponent*(owner: UIControl): StackPanelComponent =
  result = StackPanelComponent()
  construct(result, owner)
proc newBlockScreenController*(model: MinecraftScreenModel, pos: BlockPos, interactionModel: InteractionModel): BlockScreenController =
  result = BlockScreenController()
  construct(result, model, pos, interactionModel)
proc newBlockScreenController*(model: MinecraftScreenModel, entityId: EntityUniqueID, interactionModel: InteractionModel): BlockScreenController =
  result = BlockScreenController()
  construct(result, model, entityId, interactionModel)
proc newControlsSettingsScreenController*(model: MinecraftScreenModel): ControlsSettingsScreenController =
  result = ControlsSettingsScreenController()
  construct(result, model)
proc initControlsSettingsScreenControllerBindingInfo*(other: ControlsSettingsScreenControllerBindingInfo): ControlsSettingsScreenControllerBindingInfo = construct(result, other)
proc newGeneralSettingsScreenController*(model: MinecraftScreenModel): GeneralSettingsScreenController =
  result = GeneralSettingsScreenController()
  construct(result, model)
proc newResourcePacksScreenController*(model: MinecraftScreenModel, mode: SettingsScreenMode, contentManager: var ContentManager, contentType: ContentType, filterGroup: InvalidPacksFilterGroup, a5: string): ResourcePacksScreenController =
  result = ResourcePacksScreenController()
  construct(result, model, mode, contentManager, contentType, filterGroup, a5)
proc newStorageManagementScreenController*(model: MinecraftScreenModel, contentManager: var ContentManager): StorageManagementScreenController =
  result = StorageManagementScreenController()
  construct(result, model, contentManager)
proc initLayoutRuleTerm*(variable: VariableRef, factor: float32, termType: LayoutRuleTermType): LayoutRuleTerm = construct(result, variable, factor, termType)
proc initLayoutRuleTerm*(variables: seq[VariableRef], factor: float32, termType: LayoutRuleTermType): LayoutRuleTerm = construct(result, variables, factor, termType)
proc initLayoutRuleTerm*(variables: seq[VariableRef], compute: proc (a0: array[3, VariableRef]): float32 {.closure, raises: [].}, termType: LayoutRuleTermType): LayoutRuleTerm = construct(result, variables, compute, termType)
proc initLayoutRuleTerm*(constant: float32, termType: LayoutRuleTermType): LayoutRuleTerm = construct(result, constant, termType)
proc initLayoutRule*(): LayoutRule = construct(result)
proc initLayoutRuleTerm*(other: LayoutRuleTerm): LayoutRuleTerm = construct(result, other)
proc initCube*(): Cube = construct(result)
proc initCube*(pos: Vec3, size: Vec3, inflate: float32, mirror: bool, texSize: Vec2, tex: TextureOffset): Cube = construct(result, pos, size, inflate, mirror, texSize, tex)
proc initPolygonQuad*(): PolygonQuad = construct(result)
proc initPolygonQuad*(v0: ptr VertexPT, v1: ptr VertexPT, v2: ptr VertexPT, v3: ptr VertexPT): PolygonQuad = construct(result, v0, v1, v2, v3)
proc initPolygonQuad*(v0: ptr VertexPT, v1: ptr VertexPT, v2: ptr VertexPT, v3: ptr VertexPT, u0: int32, t0: int32, u1: int32, t1: int32, texWidth: int32, texHeight: int32): PolygonQuad = construct(result, v0, v1, v2, v3, u0, t0, u1, t1, texWidth, texHeight)
proc initPolygonQuad*(v0: ptr VertexPT, v1: ptr VertexPT, v2: ptr VertexPT, v3: ptr VertexPT, u0: float32, t0: float32, u1: float32, t1: float32): PolygonQuad = construct(result, v0, v1, v2, v3, u0, t0, u1, t1)
proc newAgentModel*(geometry: GeometryPtr): AgentModel =
  result = AgentModel()
  construct(result, geometry)
proc newBatModel*(geometry: GeometryPtr): BatModel =
  result = BatModel()
  construct(result, geometry)
proc newBedModel*(): BedModel =
  result = BedModel()
  construct(result)
proc newBoatModel*(): BoatModel =
  result = BoatModel()
  construct(result)
proc newCreeperModel*(geometry: GeometryPtr, a1: bool): CreeperModel =
  result = CreeperModel()
  construct(result, geometry, a1)
proc newEnderCrystalModel*(): EnderCrystalModel =
  result = EnderCrystalModel()
  construct(result)
proc newEnderDragonModel*(geometry: GeometryPtr): EnderDragonModel =
  result = EnderDragonModel()
  construct(result, geometry)
proc newEndermiteModel*(): EndermiteModel =
  result = EndermiteModel()
  construct(result)
proc initAmbientOcclusionCalculator*(pos: BlockPos, blk: Block, cache: var BlockTessellatorCache): AmbientOcclusionCalculator = construct(result, pos, blk, cache)
proc initBlockOccluder*(cache: var BlockTessellatorCache, blk: Block, pos: BlockPos, shape: AABB, faces: seq[int8], noOcclusion: bool): BlockOccluder = construct(result, cache, blk, pos, shape, faces, noOcclusion)
proc initBlockQueueIterator*(queue: var BlockQueue, index: int32): BlockQueueIterator = construct(result, queue, index)
proc newStorageDependencyScreenController*(model: MinecraftScreenModel, contentManager: var ContentManager, items: var seq[ptr ContentItem]): StorageDependencyScreenController =
  result = StorageDependencyScreenController()
  construct(result, model, contentManager, items)
proc newSoundSystemFMOD*(resourceLoader: ResourceLoader, a1: string, a2: string): SoundSystemFMOD =
  result = SoundSystemFMOD()
  construct(result, resourceLoader, a1, a2)
proc initGameControllerManager*(): GameControllerManager = construct(result)
proc newGamePadMapper*(): GamePadMapper =
  result = GamePadMapper()
  construct(result)
proc initNameRegistry*(a0: bool): NameRegistry = construct(result, a0)
proc newDeviceButtonMapper*(): DeviceButtonMapper =
  result = DeviceButtonMapper()
  construct(result)
proc initInputMapping*(): InputMapping = construct(result)
proc initInputMapping*(keyboardMapping: var KeyboardInputMapping, mouseMapping: var MouseInputMapping, touchMapping: var TouchInputMapping, gamePadMapping: var GameControllerInputMapping, motionControllerMapping: var GameControllerInputMapping, ggvMapping: var GGVInputMapping, testAutoMapping: var TestAutoInputMapping, chordMappings: var seq[ChordButtonMapping], deviceButtonMappings: var seq[DeviceButtonMapping]): InputMapping = construct(result, keyboardMapping, mouseMapping, touchMapping, gamePadMapping, motionControllerMapping, ggvMapping, testAutoMapping, chordMappings, deviceButtonMappings)
proc newGazeGestureVoiceMapper*(): GazeGestureVoiceMapper =
  result = GazeGestureVoiceMapper()
  construct(result)
proc initGGDevice*(): GGDevice = construct(result)
proc newGameController*(): GameController =
  result = GameController()
  construct(result)
proc newGameControllerMapper*(): GameControllerMapper =
  result = GameControllerMapper()
  construct(result)
proc newInputDeviceMapper*(): InputDeviceMapper =
  result = InputDeviceMapper()
  construct(result)
proc initInputEventQueue*(): InputEventQueue = construct(result)
proc newInputHandler*(bindingFactory: BindingFactory, mappingFactory: InputMappingFactory, inputMode: InputMode): InputHandler =
  result = InputHandler()
  construct(result, bindingFactory, mappingFactory, inputMode)
proc newKeyboardMapper*(): KeyboardMapper =
  result = KeyboardMapper()
  construct(result)
proc initMouseAction*(action: char, data: char, x: int16, y: int16, pointerId: int32): MouseAction = construct(result, action, data, x, y, pointerId)
proc initMouseAction*(action: char, data: char, x: int16, y: int16, dx: int16, dy: int16, pointerId: int32, forceMotionless: bool): MouseAction = construct(result, action, data, x, y, dx, dy, pointerId, forceMotionless)
proc initMouseDevice*(): MouseDevice = construct(result)
proc newMouseMapper*(): MouseMapper =
  result = MouseMapper()
  construct(result)
proc initRectangleArea*(): RectangleArea = construct(result)
proc initRectangleArea*(x0: float32, y0: float32, x1: float32, y1: float32, unused: bool): RectangleArea = construct(result, x0, y0, x1, y1, unused)
proc initTouchInputMapping*(): TouchInputMapping = construct(result)
proc newTouchMapper*(): TouchMapper =
  result = TouchMapper()
  construct(result)
proc newVoiceDevice*(): VoiceDevice =
  result = VoiceDevice()
  construct(result)
proc newMotionControllerMapper*(): MotionControllerMapper =
  result = MotionControllerMapper()
  construct(result)
proc initButtonChordTracker*(eventQueue: var InputEventQueue, nameRegistry: var NameRegistry): ButtonChordTracker = construct(result, eventQueue, nameRegistry)
proc newTouchControl*(areaCallback: proc (): RectangleArea {.closure, raises: [].}): TouchControl =
  result = TouchControl()
  construct(result, areaCallback)
proc newTouchGlyphButtonControl*(areaCallback: proc (): RectangleArea {.closure, raises: [].}, visibleCallback: proc (): bool {.closure, raises: [].}, buttonId: int16, colors: ButtonColors, a4: int32, a5: int32, a6: int32, a7: int32, a8: bool, a9: int32, a10: float32, a11: string, a12: bool): TouchGlyphButtonControl =
  result = TouchGlyphButtonControl()
  construct(result, areaCallback, visibleCallback, buttonId, colors, a4, a5, a6, a7, a8, a9, a10, a11, a12)
proc newTouchTextButtonControl*(positionCallback: proc (): Vec2 {.closure, raises: [].}, visibleCallback: proc (): bool {.closure, raises: [].}, textCallback: proc (): string {.closure, raises: [].}, buttonId: int16, colors: ButtonColors, a5: int32, a6: int32, a7: int32, a8: int32, a9: bool, a10: int32): TouchTextButtonControl =
  result = TouchTextButtonControl()
  construct(result, positionCallback, visibleCallback, textCallback, buttonId, colors, a5, a6, a7, a8, a9, a10)
proc newTouchTurnInteractControl*(areaCallback: proc (): RectangleArea {.closure, raises: [].}, buttonId0: int16, buttonId1: int16, buttonId2: int16, a4: float32, a5: float32): TouchTurnInteractControl =
  result = TouchTurnInteractControl()
  construct(result, areaCallback, buttonId0, buttonId1, buttonId2, a4, a5)
proc newTouchGuiPassthroughControl*(areaCallback: proc (): RectangleArea {.closure, raises: [].}, buttonId: int16): TouchGuiPassthroughControl =
  result = TouchGuiPassthroughControl()
  construct(result, areaCallback, buttonId)
proc initTouchControlSet*(): TouchControlSet = construct(result)
proc initMceConstantBufferMetaDataManager*(): MceConstantBufferMetaDataManager = construct(result)
proc newMceConstantBufferConstantsBase*(): MceConstantBufferConstantsBase =
  result = MceConstantBufferConstantsBase()
  construct(result)
proc newMceEntityConstants*(): MceEntityConstants =
  result = MceEntityConstants()
  construct(result)
proc newMceFlipbookTextureConstants*(): MceFlipbookTextureConstants =
  result = MceFlipbookTextureConstants()
  construct(result)
proc newMcePerFrameConstants*(): McePerFrameConstants =
  result = McePerFrameConstants()
  construct(result)
proc newMceRenderChunkConstants*(): MceRenderChunkConstants =
  result = MceRenderChunkConstants()
  construct(result)
proc newMceShaderConstants*(): MceShaderConstants =
  result = MceShaderConstants()
  construct(result)
proc newMceTextConstants*(): MceTextConstants =
  result = MceTextConstants()
  construct(result)
proc newMceWeatherConstants*(): MceWeatherConstants =
  result = MceWeatherConstants()
  construct(result)
proc newMceWorldConstants*(): MceWorldConstants =
  result = MceWorldConstants()
  construct(result)
proc newMceWorldConstantsHolographic*(): MceWorldConstantsHolographic =
  result = MceWorldConstantsHolographic()
  construct(result)
proc initMceEnableScissorTest*(enabled: bool, a1: bool): MceEnableScissorTest = construct(result, enabled, a1)
proc initMceEnableScissorTest*(x: float32, y: float32, width: float32, height: float32, a4: bool): MceEnableScissorTest = construct(result, x, y, width, height, a4)
proc initMceGlobalConstantBufferManager*(): MceGlobalConstantBufferManager = construct(result)
proc initMceConstantBufferContainerBase*(): MceConstantBufferContainerBase = construct(result)
proc initMceConstantBufferContainerBase*(other: var MceConstantBufferContainerBase): MceConstantBufferContainerBase = construct(result, other)
proc initMceDeviceInformationBase*(): MceDeviceInformationBase = construct(result)
proc initMceFrameBufferObjectBase*(): MceFrameBufferObjectBase = construct(result)
proc initMceFrameBufferObjectBase*(other: var MceFrameBufferObjectBase): MceFrameBufferObjectBase = construct(result, other)
proc initMceRenderDeviceBase*(): MceRenderDeviceBase = construct(result)
proc newMceShaderConstantBase*(): MceShaderConstantBase =
  result = MceShaderConstantBase()
  construct(result)
proc initMceFrameBufferAttachmentDescription*(): MceFrameBufferAttachmentDescription = construct(result)
proc initMceFrameBufferAttachmentDescription*(width: uint32, height: uint32): MceFrameBufferAttachmentDescription = construct(result, width, height)
proc initMceFrameBufferDescription*(): MceFrameBufferDescription = construct(result)
proc initMceAttribute*(): MceAttribute = construct(result)
proc initMceAttribute*(location: uint32, a1: uint32, field: MceVertexField): MceAttribute = construct(result, location, a1, field)
proc initMceConstantBufferContainer*(): MceConstantBufferContainer = construct(result)
proc initMceConstantBufferContainer*(other: var MceConstantBufferContainer): MceConstantBufferContainer = construct(result, other)
proc initMceDeviceInformation*(): MceDeviceInformation = construct(result)
proc newMceFrameBufferAttachment*(): MceFrameBufferAttachment =
  result = MceFrameBufferAttachment()
  construct(result)
proc newMceFrameBufferAttachment*(other: MceFrameBufferAttachment): MceFrameBufferAttachment =
  result = MceFrameBufferAttachment()
  construct(result, other)
proc initMceFrameBufferObject*(): MceFrameBufferObject = construct(result)
proc initMceFrameBufferObject*(other: var MceFrameBufferObject): MceFrameBufferObject = construct(result, other)
proc initMceRasterizerState*(): MceRasterizerState = construct(result)
proc initMceRasterizerStateDescription*(): MceRasterizerStateDescription = construct(result)
proc initMceRenderContext*(): MceRenderContext = construct(result)
proc initMceRenderDevice*(): MceRenderDevice = construct(result)
proc newMceShader*(vertexProgram: MceShaderProgram, fragmentProgram: MceShaderProgram, geometryProgram: MceShaderProgram): MceShader =
  result = MceShader()
  construct(result, vertexProgram, fragmentProgram, geometryProgram)
proc newMceShaderProgram*(shaderType: MceShaderType, source: var string, header: string, path: string): MceShaderProgram =
  result = MceShaderProgram()
  construct(result, shaderType, source, header, path)
proc initMceTexture*(): MceTexture = construct(result)
proc initMceTexture*(glTexture: uint32): MceTexture = construct(result, glTexture)
proc initMceTexture*(glTexture: uint32, description: MceTextureDescription): MceTexture = construct(result, glTexture, description)
proc initMceConstantBufferContainerOGL*(): MceConstantBufferContainerOGL = construct(result)
proc initMceConstantBufferContainerOGL*(other: var MceConstantBufferContainerOGL): MceConstantBufferContainerOGL = construct(result, other)
proc initMceDepthStencilStateOGL*(): MceDepthStencilStateOGL = construct(result)
proc initMceDeviceInformationOGL*(): MceDeviceInformationOGL = construct(result)
proc initMceFeatureSupportOGL*(): MceFeatureSupportOGL = construct(result)
proc newMceFrameBufferAttachmentOGL*(): MceFrameBufferAttachmentOGL =
  result = MceFrameBufferAttachmentOGL()
  construct(result)
proc newMceFrameBufferAttachmentOGL*(other: MceFrameBufferAttachmentOGL): MceFrameBufferAttachmentOGL =
  result = MceFrameBufferAttachmentOGL()
  construct(result, other)
proc initMceFrameBufferObjectOGL*(): MceFrameBufferObjectOGL = construct(result)
proc initMceFrameBufferObjectOGL*(other: var MceFrameBufferObjectOGL): MceFrameBufferObjectOGL = construct(result, other)
proc initMceRenderContextOGL*(): MceRenderContextOGL = construct(result)
proc newMceShaderOGL*(vertexProgram: MceShaderProgram, fragmentProgram: MceShaderProgram, geometryProgram: MceShaderProgram): MceShaderOGL =
  result = MceShaderOGL()
  construct(result, vertexProgram, fragmentProgram, geometryProgram)
proc newMceShaderProgramOGL*(shaderType: MceShaderType, source: var string, header: string, path: string): MceShaderProgramOGL =
  result = MceShaderProgramOGL()
  construct(result, shaderType, source, header, path)
proc initMceShaderUniformOGL*(name: string, location: int32, a2: int32, primitiveType: MceShaderPrimitiveTypes): MceShaderUniformOGL = construct(result, name, location, a2, primitiveType)
proc initMceTextureOGL*(): MceTextureOGL = construct(result)
proc initMceTextureOGL*(other: var MceTextureOGL): MceTextureOGL = construct(result, other)
proc initMceTextureOGL*(glTexture: uint32): MceTextureOGL = construct(result, glTexture)
proc initMceTextureOGL*(glTexture: uint32, description: MceTextureDescription): MceTextureOGL = construct(result, glTexture, description)
proc newMceMaterialPtr*(): MceMaterialPtr =
  result = MceMaterialPtr()
  construct(result)
proc newMceMaterialPtr*(group: MceRenderMaterialGroup, name: string): MceMaterialPtr =
  result = MceMaterialPtr()
  construct(result, group, name)
proc newMceMaterialPtr*(other: MceMaterialPtr): MceMaterialPtr =
  result = MceMaterialPtr()
  construct(result, other)
proc initMceCamera*(): MceCamera = construct(result)
proc initMatrixStack*(): MatrixStack = construct(result)
proc initMatrixStackMatrixStackRef*(): MatrixStackMatrixStackRef = construct(result)
proc initMatrixStackMatrixStackRef*(stack: var MatrixStack, mat: var Matrix): MatrixStackMatrixStackRef = construct(result, stack, mat)
proc initMatrixStackMatrixStackRef*(other: var MatrixStackMatrixStackRef): MatrixStackMatrixStackRef = construct(result, other)
proc initMceMesh*(): MceMesh = construct(result)
proc initMceMesh*(format: MceVertexFormat, vertexCount: uint32, indexCount: uint32, indexSize: uint8, mode: McePrimitiveMode, data: ptr uint8, temporary: bool): MceMesh = construct(result, format, vertexCount, indexCount, indexSize, mode, data, temporary)
proc initMceMesh*(other: var MceMesh): MceMesh = construct(result, other)
proc initMceRendererSettings*(): MceRendererSettings = construct(result)
proc newMceRenderMaterial*(): MceRenderMaterial =
  result = MceRenderMaterial()
  construct(result)
proc newMceRenderMaterial*(json: JsonValue, parent: MceRenderMaterial): MceRenderMaterial =
  result = MceRenderMaterial()
  construct(result, json, parent)
proc newMceTextureGroup*(resourceLoadManager: var ResourceLoadManager): MceTextureGroup =
  result = MceTextureGroup()
  construct(result, resourceLoadManager)
proc initTexturePair*(width: int32, height: int32): TexturePair = construct(result, width, height)
proc initTexturePair*(description: MceTextureDescription): TexturePair = construct(result, description)
proc initTexturePair*(other: var TexturePair): TexturePair = construct(result, other)
proc initTexturePair*(textureData: MceTextureContainer): TexturePair = construct(result, textureData)
proc newMceTexturePtr*(): MceTexturePtr =
  result = MceTexturePtr()
  construct(result)
proc newMceTexturePtr*(group: MceTextureGroup, location: ResourceLocation, a2: bool): MceTexturePtr =
  result = MceTexturePtr()
  construct(result, group, location, a2)
proc newMceTexturePtr*(other: MceTexturePtr): MceTexturePtr =
  result = MceTexturePtr()
  construct(result, other)
proc initMceUniformMetaData*(): MceUniformMetaData = construct(result)
proc initMceVertexFormat*(): MceVertexFormat = construct(result)
proc initMceConstantBufferMetaData*(): MceConstantBufferMetaData = construct(result)
proc initMceAdapterDescription*(): MceAdapterDescription = construct(result)
proc newMceFrameBufferAttachmentBase*(): MceFrameBufferAttachmentBase =
  result = MceFrameBufferAttachmentBase()
  construct(result)
proc newMceFrameBufferAttachmentBase*(other: MceFrameBufferAttachmentBase): MceFrameBufferAttachmentBase =
  result = MceFrameBufferAttachmentBase()
  construct(result, other)
proc initMceRenderContextBase*(): MceRenderContextBase = construct(result)
proc initMceRenderContextStateBase*(): MceRenderContextStateBase = construct(result)
proc newMceShaderBase*(vertexProgram: MceShaderProgram, fragmentProgram: MceShaderProgram, geometryProgram: MceShaderProgram): MceShaderBase =
  result = MceShaderBase()
  construct(result, vertexProgram, fragmentProgram, geometryProgram)
proc newMceShaderProgramBase*(a0: string, a1: string, shaderType: MceShaderType): MceShaderProgramBase =
  result = MceShaderProgramBase()
  construct(result, a0, a1, shaderType)
proc initMceSwapChainBase*(): MceSwapChainBase = construct(result)
proc initMceTextureBase*(): MceTextureBase = construct(result)
proc initMceTextureBase*(description: MceTextureDescription): MceTextureBase = construct(result, description)
proc initMceTextureBase*(other: var MceTextureBase): MceTextureBase = construct(result, other)
proc initMceBlendStateDescription*(): MceBlendStateDescription = construct(result)
proc initMceBuffer*(): MceBuffer = construct(result)
proc initMceBuffer*(other: var MceBuffer): MceBuffer = construct(result, other)
proc initMceDepthStencilStateDescription*(): MceDepthStencilStateDescription = construct(result)
proc initMceImmediateBuffer*(): MceImmediateBuffer = construct(result)
proc initMceSamplerStateDescription*(): MceSamplerStateDescription = construct(result)
proc initMceStencilFaceDescription*(): MceStencilFaceDescription = construct(result)
proc initMceBufferOGL*(): MceBufferOGL = construct(result)
proc initMceBufferOGL*(other: var MceBufferOGL): MceBufferOGL = construct(result, other)
proc initMceImmediateBufferOGL*(): MceImmediateBufferOGL = construct(result)
proc initMceSamplerStateOGL*(): MceSamplerStateOGL = construct(result)
proc initMceBufferBase*(): MceBufferBase = construct(result)
proc initMceBufferBase*(other: var MceBufferBase): MceBufferBase = construct(result, other)
proc newApp*(argc: int32, argv: pointer): App =
  result = App()
  construct(result, argc, argv)
proc initAppLifecycleContext*(): AppLifecycleContext = construct(result)
proc newAppPlatformListener*(): AppPlatformListener =
  result = AppPlatformListener()
  construct(result)
proc newAppPlatformListener*(a0: bool): AppPlatformListener =
  result = AppPlatformListener()
  construct(result, a0)
proc newUnverifiedCertificate*(rawToken: WebToken, parent: UnverifiedCertificate): UnverifiedCertificate =
  result = UnverifiedCertificate()
  construct(result, rawToken, parent)
proc newWebToken*(other: WebToken): WebToken =
  result = WebToken()
  construct(result, other)
proc newUnverifiedCertificate*(other: UnverifiedCertificate): UnverifiedCertificate =
  result = UnverifiedCertificate()
  construct(result, other)
proc newCertificate*(other: Certificate): Certificate =
  result = Certificate()
  construct(result, other)
proc newCertificate*(unverified: UnverifiedCertificate, parent: Certificate): Certificate =
  result = Certificate()
  construct(result, unverified, parent)
proc newKeyManager*(publicKey: string, system: CryptoAsymmetricSystem): KeyManager =
  result = KeyManager()
  construct(result, publicKey, system)
proc newPrivateKeyManager*(system: CryptoAsymmetricSystem): PrivateKeyManager =
  result = PrivateKeyManager()
  construct(result, system)
proc newPrivateKeyManager*(publicKey: string, privateKey: string, system: CryptoAsymmetricSystem): PrivateKeyManager =
  result = PrivateKeyManager()
  construct(result, publicKey, privateKey, system)
proc newWebToken*(token: string): WebToken =
  result = WebToken()
  construct(result, token)
proc newWebToken*(): WebToken =
  result = WebToken()
  construct(result)
proc newMinecraftEventing*(a0: string): MinecraftEventing =
  result = MinecraftEventing()
  construct(result, a0)
proc newMinecraftEventing*(a0: pointer, a1: string): MinecraftEventing =
  result = MinecraftEventing()
  construct(result, a0, a1)
proc newLocalization*(code: string, fallback: Localization): Localization =
  result = Localization()
  construct(result, code, fallback)
proc newLocalization*(code: string): Localization =
  result = Localization()
  construct(result, code)
proc newCompoundTag*(): CompoundTag =
  result = CompoundTag()
  construct(result)
proc newCompoundTag*(name: string): CompoundTag =
  result = CompoundTag()
  construct(result, name)
proc newCompoundTag*(other: CompoundTag): CompoundTag =
  result = CompoundTag()
  construct(result, other)
proc newDoubleTag*(name: string): DoubleTag =
  result = DoubleTag()
  construct(result, name)
proc newDoubleTag*(name: string, data: float64): DoubleTag =
  result = DoubleTag()
  construct(result, name, data)
proc newFloatTag*(name: string): FloatTag =
  result = FloatTag()
  construct(result, name)
proc newFloatTag*(name: string, data: float32): FloatTag =
  result = FloatTag()
  construct(result, name, data)
proc newInt64Tag*(name: string): Int64Tag =
  result = Int64Tag()
  construct(result, name)
proc newInt64Tag*(name: string, data: int64): Int64Tag =
  result = Int64Tag()
  construct(result, name, data)
proc newIntTag*(name: string): IntTag =
  result = IntTag()
  construct(result, name)
proc newIntTag*(name: string, data: int32): IntTag =
  result = IntTag()
  construct(result, name, data)
proc newShortTag*(name: string): ShortTag =
  result = ShortTag()
  construct(result, name)
proc newShortTag*(name: string, data: int16): ShortTag =
  result = ShortTag()
  construct(result, name, data)
proc newStringTag*(name: string): StringTag =
  result = StringTag()
  construct(result, name)
proc newStringTag*(name: string, data: string): StringTag =
  result = StringTag()
  construct(result, name, data)
proc newTag*(name: string): Tag =
  result = Tag()
  construct(result, name)
proc newReadOnlyBinaryStream*(data: sink string): ReadOnlyBinaryStream =
  result = ReadOnlyBinaryStream()
  construct(result, data)
proc newReadOnlyBinaryStream*(data: var string, copy: bool): ReadOnlyBinaryStream =
  result = ReadOnlyBinaryStream()
  construct(result, data, copy)
proc newBinaryStream*(): BinaryStream =
  result = BinaryStream()
  construct(result)
proc newBinaryStream*(data: sink string): BinaryStream =
  result = BinaryStream()
  construct(result, data)
proc newBinaryStream*(data: var string, copy: bool): BinaryStream =
  result = BinaryStream()
  construct(result, data, copy)
proc newConnectionRequest*(rawToken: WebToken, certificateData: string): ConnectionRequest =
  result = ConnectionRequest()
  construct(result, rawToken, certificateData)
proc newConnectionRequest*(other: ConnectionRequest): ConnectionRequest =
  result = ConnectionRequest()
  construct(result, other)
proc initDebugUdpProxy*(host: string, port: uint16): DebugUdpProxy = construct(result, host, port)
proc newEncryptedNetworkPeer*(peer: NetworkPeer): EncryptedNetworkPeer =
  result = EncryptedNetworkPeer()
  construct(result, peer)
proc newNetworkHandler*(): NetworkHandler =
  result = NetworkHandler()
  construct(result)
proc initNetworkHandlerConnection*(id: NetworkIdentifier, peer: NetworkPeer, time: int64, isLocal: bool): NetworkHandlerConnection = construct(result, id, peer, time, isLocal)
proc initNetworkIdentifier*(guid: ptr RakNetGuid): NetworkIdentifier = construct(result, guid)
proc initNetworkIdentifier*(address: string, port: uint16): NetworkIdentifier = construct(result, address, port)
proc newMobArmorEquipmentPacket*(): MobArmorEquipmentPacket =
  result = MobArmorEquipmentPacket()
  construct(result)
proc newClientboundMapItemDataPacket*(mapId: EntityUniqueID, scale: int8, decorations: seq[(MapItemSavedDataTrackedMapEntityUniqueId, ref MapDecoration)], pixels: seq[uint32], startX: int32, startY: int32, width: int32, height: int32): ClientboundMapItemDataPacket =
  result = ClientboundMapItemDataPacket()
  construct(result, mapId, scale, decorations, pixels, startX, startY, width, height)
proc newClientboundMapItemDataPacket*(): ClientboundMapItemDataPacket =
  result = ClientboundMapItemDataPacket()
  construct(result)
proc newClientboundMapItemDataPacket*(mapData: MapItemSavedData, level: Level): ClientboundMapItemDataPacket =
  result = ClientboundMapItemDataPacket()
  construct(result, mapData, level)
proc newCommandBlockUpdatePacket*(region: BlockSource, blockEntity: CommandBlockEntity): CommandBlockUpdatePacket =
  result = CommandBlockUpdatePacket()
  construct(result, region, blockEntity)
proc newCommandBlockUpdatePacket*(runtimeId: EntityRuntimeID, commandBlock: BaseCommandBlock): CommandBlockUpdatePacket =
  result = CommandBlockUpdatePacket()
  construct(result, runtimeId, commandBlock)
proc newCommandStepPacket*(): CommandStepPacket =
  result = CommandStepPacket()
  construct(result)
proc newCommandStepPacket*(context: CommandContext): CommandStepPacket =
  result = CommandStepPacket()
  construct(result, context)
proc newEventPacket*(player: Player, data: EventPacketData): EventPacket =
  result = EventPacket()
  construct(result, player, data)
proc newEventPacket*(player: Player, data: EventPacketData, details: EventPacketEventDetails): EventPacket =
  result = EventPacket()
  construct(result, player, data, details)
proc initEventPacketEventDetails*(other: EventPacketEventDetails): EventPacketEventDetails = construct(result, other)
proc newEventPacket*(): EventPacket =
  result = EventPacket()
  construct(result)
proc newEventPacket*(player: Player, achievementId: MinecraftEventingAchievementIds, usePlayerId: bool): EventPacket =
  result = EventPacket()
  construct(result, player, achievementId, usePlayerId)
proc newEventPacket*(player: Player, dimension: DimensionId): EventPacket =
  result = EventPacket()
  construct(result, player, dimension)
proc newEventPacket*(player: Player, fromDimension: DimensionId, toDimension: DimensionId): EventPacket =
  result = EventPacket()
  construct(result, player, fromDimension, toDimension)
proc newEventPacket*(player: Player, entity: Entity, interactionType: MinecraftEventingInteractionType): EventPacket =
  result = EventPacket()
  construct(result, player, entity, interactionType)
proc newEventPacket*(player: Player, killer: Entity, victim: Mob, cause: EntityDamageCause): EventPacket =
  result = EventPacket()
  construct(result, player, killer, victim, cause)
proc newEventPacket*(player: Player, a1: int16, a2: uint32, a3: int16): EventPacket =
  result = EventPacket()
  construct(result, player, a1, a2, a3)
proc newEventPacket*(player: Player, a1: int32, cause: EntityDamageCause): EventPacket =
  result = EventPacket()
  construct(result, player, a1, cause)
proc newEventPacket*(player: Player, a1: int32, entity: Entity): EventPacket =
  result = EventPacket()
  construct(result, player, a1, entity)
proc newEventPacket*(player: Player, agentResult: EventPacketAgentResult, a2: string, a3: string, a4: string): EventPacket =
  result = EventPacket()
  construct(result, player, agentResult, a2, a3, a4)
proc newEventPacket*(player: Player, agentResult: EventPacketAgentResult, a2: string, a3: string, a4: int32): EventPacket =
  result = EventPacket()
  construct(result, player, agentResult, a2, a3, a4)
proc initEventPacketEventDetails*(): EventPacketEventDetails = construct(result)
proc initEventPacketEventDetails*(a0: string, a1: string): EventPacketEventDetails = construct(result, a0, a1)
proc newInventoryActionPacket*(): InventoryActionPacket =
  result = InventoryActionPacket()
  construct(result)
proc newInventoryActionPacket*(action: InventoryAction): InventoryActionPacket =
  result = InventoryActionPacket()
  construct(result, action)
proc newInventoryActionPacket*(action: InventoryAction, item: ItemInstance): InventoryActionPacket =
  result = InventoryActionPacket()
  construct(result, action, item)
proc newInventoryActionPacket*(item: ItemInstance, a1: int32, a2: int32): InventoryActionPacket =
  result = InventoryActionPacket()
  construct(result, item, a1, a2)
proc initMoveEntityPacketData*(entity: Entity): MoveEntityPacketData = construct(result, entity)
proc newUpdateAttributesPacket*(): UpdateAttributesPacket =
  result = UpdateAttributesPacket()
  construct(result)
proc newUpdateAttributesPacket*(mob: Mob, handles: seq[AttributeInstanceHandle]): UpdateAttributesPacket =
  result = UpdateAttributesPacket()
  construct(result, mob, handles)
proc initUpdateAttributesPacketAttributeData*(instance: AttributeInstance): UpdateAttributesPacketAttributeData = construct(result, instance)
proc initUpdateAttributesPacketAttributeData*(): UpdateAttributesPacketAttributeData = construct(result)
proc newRakNetInstance*(callbacks: NetworkHandler, ipSupport: NetworkHandler): RakNetInstance =
  result = RakNetInstance()
  construct(result, callbacks, ipSupport)
proc newRakNetInstanceRakNetNetworkPeer*(rakPeer: RakNetRakPeerInterface, id: NetworkIdentifier): RakNetInstanceRakNetNetworkPeer =
  result = RakNetInstanceRakNetNetworkPeer()
  construct(result, rakPeer, id)
proc newRakNetServerLocator*(rakNetInstance: RakNetInstance, ipSupport: NetworkHandler): RakNetServerLocator =
  result = RakNetServerLocator()
  construct(result, rakNetInstance, ipSupport)
proc initRakPeerHelper*(ipSupport: NetworkHandler): RakPeerHelper = construct(result, ipSupport)
proc newServerNetworkHandler*(callbacks: GameCallbacks, level: Level, gameMode: GameMode, network: NetworkHandler, keyManager: PrivateKeyManager, locator: ServerLocator, sender: PacketSender, skinFactory: var SkinInfoFactory, whitelist: var Whitelist, ops: var OpsList, hostPlayer: Player, hostUuid: MceUUID, a12: int32, a13: bool, a14: seq[string], a15: string, maxPlayers: int32, commands: var MinecraftCommands, api: MinecraftApiApi, app: IMinecraftApp, a20: HashMap[PackIdVersion, string]): ServerNetworkHandler =
  result = ServerNetworkHandler()
  construct(result, callbacks, level, gameMode, network, keyManager, locator, sender, skinFactory, whitelist, ops, hostPlayer, hostUuid, a12, a13, a14, a15, maxPlayers, commands, api, app, a20)
proc initResourcePackInfoData*(id: MceUUID, version: SemVersion, size: uint64, contentKey: string): ResourcePackInfoData = construct(result, id, version, size, contentKey)
proc newMobArmorEquipmentPacket*(other: MobArmorEquipmentPacket): MobArmorEquipmentPacket =
  result = MobArmorEquipmentPacket()
  construct(result, other)
proc newStartGamePacket*(settings: LevelSettings, uniqueId: EntityUniqueID, runtimeId: EntityRuntimeID, gameType: GameType, spawn: Vec3, rotation: Vec2, levelId: string, worldName: string, templateName: string, isTrial: bool, time: uint64): StartGamePacket =
  result = StartGamePacket()
  construct(result, settings, uniqueId, runtimeId, gameType, spawn, rotation, levelId, worldName, templateName, isTrial, time)
proc initThirdPartyServer*(): ThirdPartyServer = construct(result)
proc initThirdPartyInfo*(): ThirdPartyInfo = construct(result)
proc initThirdPartyInfo*(creatorId: string, whitelistUrl: string, xblRequired: bool): ThirdPartyInfo = construct(result, creatorId, whitelistUrl, xblRequired)
proc newAppPlatform*(): AppPlatform =
  result = AppPlatform()
  construct(result)
proc initAppPlatformHardwareInformation*(): AppPlatformHardwareInformation = construct(result)
proc newBackgroundWorker*(name: string, async: bool): BackgroundWorker =
  result = BackgroundWorker()
  construct(result, name, async)
proc initScheduler*(): Scheduler = construct(result)
proc initSemaphore*(async: bool): Semaphore = construct(result, async)
proc newTaskGroup*(pool: var WorkerPool, name: string): TaskGroup =
  result = TaskGroup()
  construct(result, pool, name)
proc initWorkerPool*(scheduler: var Scheduler, name: string, workerCount: uint32, async: bool): WorkerPool = construct(result, scheduler, name, workerCount, async)
proc initZipUtilsZipFileRestrictions*(): ZipUtilsZipFileRestrictions = construct(result)
proc initZipUtilsZipSettings*(): ZipUtilsZipSettings = construct(result)
proc initZipUtilsZipSettings*(level: ZipUtilsZipCompressionLevel): ZipUtilsZipSettings = construct(result, level)
proc initZipUtilsUnzipSettings*(): ZipUtilsUnzipSettings = construct(result)
proc newZipUtilsZipProgress*(): ZipUtilsZipProgress =
  result = ZipUtilsZipProgress()
  construct(result)
proc newAppResourceLoader*(getPath: proc (): string {.closure, raises: [].}): AppResourceLoader =
  result = AppResourceLoader()
  construct(result, getPath)
proc newJsonMergeStrategy*(name: string, root: var JsonValue, preMerge: proc (a0: var JsonValue, a1: JsonValue): bool {.closure, raises: [].}): JsonMergeStrategy =
  result = JsonMergeStrategy()
  construct(result, name, root, preMerge)
proc newPackReport*(): PackReport =
  result = PackReport()
  construct(result)
proc newPackManifest*(manifestType: ManifestType): PackManifest =
  result = PackManifest()
  construct(result, manifestType)
proc initResourceMetadata*(): ResourceMetadata = construct(result)
proc newWorldTemplatePackManifest*(): WorldTemplatePackManifest =
  result = WorldTemplatePackManifest()
  construct(result)
proc newWorldTemplatePackManifest*(other: PackManifest): WorldTemplatePackManifest =
  result = WorldTemplatePackManifest()
  construct(result, other)
proc newPackManifest*(other: PackManifest): PackManifest =
  result = PackManifest()
  construct(result, other)
proc initResourceMetadata*(other: ResourceMetadata): ResourceMetadata = construct(result, other)
proc initResourceInformation*(other: ResourceInformation): ResourceInformation = construct(result, other)
proc initPackManifestFactory*(eventing: MinecraftEventing): PackManifestFactory = construct(result, eventing)
proc newPackLoadError*(): PackLoadError =
  result = PackLoadError()
  construct(result)
proc newPackLoadError*(errorValue: PackParseErrorType, parameters: seq[string]): PackLoadError =
  result = PackLoadError()
  construct(result, errorValue, parameters)
proc newPackDiscoveryError*(): PackDiscoveryError =
  result = PackDiscoveryError()
  construct(result)
proc newPackDiscoveryError*(errorValue: PackParseErrorType, parameters: seq[string]): PackDiscoveryError =
  result = PackDiscoveryError()
  construct(result, errorValue, parameters)
proc newDirectoryPackSource*(path: string, packType: PackType, origin: PackOrigin, contentKeys: HashMap[string, string]): DirectoryPackSource =
  result = DirectoryPackSource()
  construct(result, path, packType, origin, contentKeys)
proc initInPackagePackSourcePackMetaData*(path: string, a1: bool, category: PackCategory): InPackagePackSourcePackMetaData = construct(result, path, a1, category)
proc newInPackagePackSource*(packType: PackType): InPackagePackSource =
  result = InPackagePackSource()
  construct(result, packType)
proc newCompositePackSource*(sources: seq[PackSource]): CompositePackSource =
  result = CompositePackSource()
  construct(result, sources)
proc newResourceLoadManagerResourceLoadTask*(manager: var ResourceLoadManager, loadType: ResourceLoadType, dependentResource: ResourceLoadType, loadCallback: proc () {.closure, raises: [].}, completeCallback: proc () {.closure, raises: [].}): ResourceLoadManagerResourceLoadTask =
  result = ResourceLoadManagerResourceLoadTask()
  construct(result, manager, loadType, dependentResource, loadCallback, completeCallback)
proc newResourcePack*(strategy: PackAccessStrategy, category: PackCategory, origin: PackOrigin, hidden: bool): ResourcePack =
  result = ResourcePack()
  construct(result, strategy, category, origin, hidden)
proc newResourcePackManager*(getPath: proc (): string {.closure, raises: [].}): ResourcePackManager =
  result = ResourcePackManager()
  construct(result, getPath)
proc initResourceLocationPair*(location: ResourceLocation, identity: PackIdVersion): ResourceLocationPair = construct(result, location, identity)
proc initInvalidPacksFilterGroup*(): InvalidPacksFilterGroup = construct(result)
proc newResourcePackRepository*(eventing: MinecraftEventing, factory: var PackManifestFactory, entitlements: ptr EntitlementManager, filePathManager: ptr FilePathManager): ResourcePackRepository =
  result = ResourcePackRepository()
  construct(result, eventing, factory, entitlements, filePathManager)
proc initResourcePackRepositoryKnownPackInfo*(): ResourcePackRepositoryKnownPackInfo = construct(result)
proc initResourcePackRepositoryKnownPackInfo*(other: ResourcePackRepositoryKnownPackInfo): ResourcePackRepositoryKnownPackInfo = construct(result, other)
proc newResourcePackStack*(packs: seq[ResourcePack], repository: ResourcePackRepository): ResourcePackStack =
  result = ResourcePackStack()
  construct(result, packs, repository)
proc newResourcePackStack*(identities: seq[PackIdVersion], repository: ResourcePackRepository): ResourcePackStack =
  result = ResourcePackStack()
  construct(result, identities, repository)
proc newUIPackError*(): UIPackError =
  result = UIPackError()
  construct(result)
proc newUIPackError*(errorValue: UIPackErrorType, parameters: seq[string]): UIPackError =
  result = UIPackError()
  construct(result, errorValue, parameters)
proc newZipPackAccessStrategy*(location: ResourceLocation, encrypted: bool, subPath: string): ZipPackAccessStrategy =
  result = ZipPackAccessStrategy()
  construct(result, location, encrypted, subPath)
proc initZipFile*(fileInterface: FileInterface, path: string, mutex: pointer): ZipFile = construct(result, fileInterface, path, mutex)
proc newCommandContext*(commandName: string, overloadName: string, version: uint8, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): CommandContext =
  result = CommandContext()
  construct(result, commandName, overloadName, version, origin, input, output)
proc newCommandContext*(commandName: string, overloadName: string, version: uint8, step: int32, isDone: bool, kind: CommandContextType, sourceId: NetworkIdentifier, origin: CommandOrigin, input: JsonValue, output: JsonValue): CommandContext =
  result = CommandContext()
  construct(result, commandName, overloadName, version, step, isDone, kind, sourceId, origin, input, output)
proc newDedicatedServerCommandOrigin*(requestId: string, minecraft: Minecraft): DedicatedServerCommandOrigin =
  result = DedicatedServerCommandOrigin()
  construct(result, requestId, minecraft)
proc newPlayerCommandOrigin*(player: Player): PlayerCommandOrigin =
  result = PlayerCommandOrigin()
  construct(result, player)
proc newBlockCommandOrigin*(region: BlockSource, pos: BlockPos): BlockCommandOrigin =
  result = BlockCommandOrigin()
  construct(result, region, pos)
proc newMinecartBlockCommandOrigin*(region: BlockSource, minecartId: EntityUniqueID): MinecartBlockCommandOrigin =
  result = MinecartBlockCommandOrigin()
  construct(result, region, minecartId)
proc newDevConsoleCommandOrigin*(): DevConsoleCommandOrigin =
  result = DevConsoleCommandOrigin()
  construct(result)
proc newDevConsoleCommandOrigin*(playerId: EntityUniqueID, level: Level): DevConsoleCommandOrigin =
  result = DevConsoleCommandOrigin()
  construct(result, playerId, level)
proc newClientAutomationCommandOrigin*(requestId: string): ClientAutomationCommandOrigin =
  result = ClientAutomationCommandOrigin()
  construct(result, requestId)
proc newAutomationPlayerCommandOrigin*(requestId: string, player: Player): AutomationPlayerCommandOrigin =
  result = AutomationPlayerCommandOrigin()
  construct(result, requestId, player)
proc newVirtualCommandOrigin*(outputReceiver: CommandOrigin, origin: CommandOrigin, pos: BlockPos): VirtualCommandOrigin =
  result = VirtualCommandOrigin()
  construct(result, outputReceiver, origin, pos)
proc newVirtualCommandOrigin*(outputReceiver: CommandOrigin, entity: Entity, pos: BlockPos): VirtualCommandOrigin =
  result = VirtualCommandOrigin()
  construct(result, outputReceiver, entity, pos)
proc newEntityCommandOrigin*(entity: Entity): EntityCommandOrigin =
  result = EntityCommandOrigin()
  construct(result, entity)
proc newGameArgumentCommandOrigin*(): GameArgumentCommandOrigin =
  result = GameArgumentCommandOrigin()
  construct(result)
proc initCommandOriginData*(): CommandOriginData = construct(result)
proc initCommandOriginData*(other: CommandOriginData): CommandOriginData = construct(result, other)
proc newCommandOutputSender*(automationClient: AutomationAutomationClient): CommandOutputSender =
  result = CommandOutputSender()
  construct(result, automationClient)
proc newCommandOverload*(name: string, inputParameters: seq[CommandParameter], requiredParameterCount: uint8, outputParameters: seq[CommandParameter]): CommandOverload =
  result = CommandOverload()
  construct(result, name, inputParameters, requiredParameterCount, outputParameters)
proc newCommandParser*(minecraft: Minecraft): CommandParser =
  result = CommandParser()
  construct(result, minecraft)
proc initCommandParserIntellisenseAutoCompleteOption*(a0: string, a1: string, a2: string, a3: uint32, a4: uint32, a5: uint32): CommandParserIntellisenseAutoCompleteOption = construct(result, a0, a1, a2, a3, a4, a5)
proc initCommandParserIntellisenseCommandOverload*(name: string, version: int32, a2: string, a3: string, parameters: seq[CommandParameter]): CommandParserIntellisenseCommandOverload = construct(result, name, version, a2, a3, parameters)
proc initCommandFormatString*(other: CommandFormatString): CommandFormatString = construct(result, other)
proc initCommandParserIntellisenseAutoCompleteOption*(other: CommandParserIntellisenseAutoCompleteOption): CommandParserIntellisenseAutoCompleteOption = construct(result, other)
proc initCommandParserCommandExtraction*(tokens: seq[string], kind: CommandParameterType, a2: string): CommandParserCommandExtraction = construct(result, tokens, kind, a2)
proc newCommandPropertyBag*(): CommandPropertyBag =
  result = CommandPropertyBag()
  construct(result)
proc newCommandPropertyBag*(json: JsonValue): CommandPropertyBag =
  result = CommandPropertyBag()
  construct(result, json)
proc initCommandFormatString*(format: string): CommandFormatString = construct(result, format)
proc newCommandResultFormatter*(overload: CommandOverload): CommandResultFormatter =
  result = CommandResultFormatter()
  construct(result, overload)
proc newDefaultCommandStringResultFormatter*(overload: CommandOverload): DefaultCommandStringResultFormatter =
  result = DefaultCommandStringResultFormatter()
  construct(result, overload)
proc newCommandStringResultFormatter*(overload: CommandOverload, formatStrings: seq[CommandFormatString]): CommandStringResultFormatter =
  result = CommandStringResultFormatter()
  construct(result, overload, formatStrings)
proc newCommandStringErrorFormatter*(overload: CommandOverload): CommandStringErrorFormatter =
  result = CommandStringErrorFormatter()
  construct(result, overload)
proc initCommandTarget*(origin: CommandOrigin, selectType: TargetSelectType, json: JsonValue): CommandTarget = construct(result, origin, selectType, json)
proc initCommandTarget*(origin: CommandOrigin, entity: Entity): CommandTarget = construct(result, origin, entity)
proc initCommandTargetIterator*(target: var CommandTarget): CommandTargetIterator = construct(result, target)
proc initCommandTargetIterator*(target: var CommandTarget, index: int32): CommandTargetIterator = construct(result, target, index)
proc initMinecraftCommands*(minecraft: Minecraft, automationClient: AutomationAutomationClient): MinecraftCommands = construct(result, minecraft, automationClient)
proc initRelativeBlockPos*(x: int32, relativeX: bool, y: int32, relativeY: bool, z: int32, relativeZ: bool): RelativeBlockPos = construct(result, x, relativeX, y, relativeY, z, relativeZ)
proc initRelativeBlockPos*(): RelativeBlockPos = construct(result)
proc initOpsList*(a0: bool): OpsList = construct(result, a0)
proc initServerInstance*(app: IMinecraftApp, whitelist: var Whitelist, opsList: var OpsList, filePathManager: ptr FilePathManager, maxPlayerIdleTime: int64, a5: string, a6: string, a7: string, a8: string, a9: string, settings: LevelSettings, api: MinecraftApiApi, a12: int32, a13: bool, a14: int32, a15: int32, a16: int32, a17: bool, a18: seq[string], a19: string, a20: bool, uuid: MceUUID, eventing: MinecraftEventing, resourcePackRepository: ResourcePackRepository, resourcePackManager: ResourcePackManager, clientResourcePackManager: ResourcePackManager): ServerInstance = construct(result, app, whitelist, opsList, filePathManager, maxPlayerIdleTime, a5, a6, a7, a8, a9, settings, api, a12, a13, a14, a15, a16, a17, a18, a19, a20, uuid, eventing, resourcePackRepository, resourcePackManager, clientResourcePackManager)
proc newServerLevel*(soundPlayer: SoundPlayer, levelStorage: LevelStorage, levelName: string, settings: LevelSettings, eventing: MinecraftEventing, serverResourcePackManager: ResourcePackManager, clientResourcePackManager: ResourcePackManager, structureManager: var StructureManager, commands: var MinecraftCommands): ServerLevel =
  result = ServerLevel()
  construct(result, soundPlayer, levelStorage, levelName, settings, eventing, serverResourcePackManager, clientResourcePackManager, structureManager, commands)
proc newServerPlayer*(level: Level, packetSender: PacketSender, networkHandler: NetworkHandler, gameType: GameType, clientId: NetworkIdentifier, onPlayerLoaded: proc (a0: ServerPlayer) {.closure, raises: [].}, skin: SkinInfoData, uuid: MceUUID, certificate: Certificate, a9: int32, api: MinecraftApiApi): ServerPlayer =
  result = ServerPlayer()
  construct(result, level, packetSender, networkHandler, gameType, clientId, onPlayerLoaded, skin, uuid, certificate, a9, api)
proc newFileDownloadManager*(filePicker: IFilePicker, downloader: IFileChunkDownloader): FileDownloadManager =
  result = FileDownloadManager()
  construct(result, filePicker, downloader)
proc newEncryptedFileInterface*(key: string, fileSystem: ResourceFileSystem): EncryptedFileInterface =
  result = EncryptedFileInterface()
  construct(result, key, fileSystem)
proc initZlibFileInterfaceWrapper*(fileInterface: FileInterface): ZlibFileInterfaceWrapper = construct(result, fileInterface)
proc initFilePickerSettings*(): FilePickerSettings = construct(result)
proc initUploadChunkInfo*(index: int32, startByte: uint64, endByte: uint64): UploadChunkInfo = construct(result, index, startByte, endByte)
proc initUploadChunkManager*(): UploadChunkManager = construct(result)
proc initUploadChunkManager*(fileSize: uint64, chunkSize: uint32): UploadChunkManager = construct(result, fileSize, chunkSize)
proc newIFileChunkUploader*(): IFileChunkUploader =
  result = IFileChunkUploader()
  construct(result)
proc initFileUploadManagerMultiPartStreamHelper*(): FileUploadManagerMultiPartStreamHelper = construct(result)
proc newFileUploadManager*(filePicker: IFilePicker, uploader: IFileChunkUploader): FileUploadManager =
  result = FileUploadManager()
  construct(result, filePicker, uploader)
proc initJsonUtilScopeMarker*(name: string): JsonUtilScopeMarker = construct(result, name)
proc initJsonUtilScopeMarker*(other: var JsonUtilScopeMarker): JsonUtilScopeMarker = construct(result, other)
proc initPerfTimer*(threadId: uint32): PerfTimer = construct(result, threadId)
proc initScopedProfileTag*(group: cstring, name: cstring, line: int32): ScopedProfileTag = construct(result, group, name, line)
proc initProfilerLite*(): ProfilerLite = construct(result)
proc newPoolAllocator*(blockSize: int32): PoolAllocator =
  result = PoolAllocator()
  construct(result, blockSize)
proc newResourcePackFileDownloaderManager*(sender: PacketSender, id: NetworkIdentifier): ResourcePackFileDownloaderManager =
  result = ResourcePackFileDownloaderManager()
  construct(result, sender, id)
proc newResourcePackFileUploadManager*(filePicker: IFilePicker, uploader: IFileChunkUploader): ResourcePackFileUploadManager =
  result = ResourcePackFileUploadManager()
  construct(result, filePicker, uploader)
proc initResourcePackTransmissionManager*(): ResourcePackTransmissionManager = construct(result)
proc newServerFileChunkUploader*(packetSender: PacketSender, networkId: NetworkIdentifier): ServerFileChunkUploader =
  result = ServerFileChunkUploader()
  construct(result, packetSender, networkId)
proc newResourcePackChunkDataPacket*(packId: string, chunkIndex: int32, progress: uint64, data: seq[uint8]): ResourcePackChunkDataPacket =
  result = ResourcePackChunkDataPacket()
  construct(result, packId, chunkIndex, progress, data)
proc initStreamFileDownloaderDownloadInfo*(): StreamFileDownloaderDownloadInfo = construct(result)
proc initStreamFileDownloaderDownloadInfo*(a0: string): StreamFileDownloaderDownloadInfo = construct(result, a0)
proc newStreamFileDownloader*(): StreamFileDownloader =
  result = StreamFileDownloader()
  construct(result)
proc newSystemFilePicker*(): SystemFilePicker =
  result = SystemFilePicker()
  construct(result)
proc initTimer*(ticksPerSecond: float32): Timer = construct(result, ticksPerSecond)
proc newAutomationAutomationClient*(app: IMinecraftApp): AutomationAutomationClient =
  result = AutomationAutomationClient()
  construct(result, app)
proc initAutomationMessageHeader*(): AutomationMessageHeader = construct(result)
proc initAutomationMessageHeader*(requestId: string, purpose: AutomationMessagePurpose, version: int32): AutomationMessageHeader = construct(result, requestId, purpose, version)
proc newRakWebSocketClient*(proxy: TcpProxy): RakWebSocketClient =
  result = RakWebSocketClient()
  construct(result, proxy)
proc newRakWebSocketDataFrame*(): RakWebSocketDataFrame =
  result = RakWebSocketDataFrame()
  construct(result)
proc initRakWebSocketDataFrameHeader*(): RakWebSocketDataFrameHeader = construct(result)
proc initRakWebSocketDataFrameHeader*(fin: bool, rsv1: bool, rsv2: bool, rsv3: bool, mask: bool, opCode: OpCode, payloadLength: uint8): RakWebSocketDataFrameHeader = construct(result, fin, rsv1, rsv2, rsv3, mask, opCode, payloadLength)
proc initRakWebSocketDataFrameParser*(a0: bool): RakWebSocketDataFrameParser = construct(result, a0)
proc initAutomationResponse*(message: string): AutomationResponse = construct(result, message)
proc newRakTcpProxy*(): RakTcpProxy =
  result = RakTcpProxy()
  construct(result)
proc initAttribute*(name: string, mode: RedefinitionMode, syncable: bool): Attribute = construct(result, name, mode, syncable)
proc initAttributeBuffInfo*(kind: AttributeBuffType): AttributeBuffInfo = construct(result, kind)
proc newAttributeBuff*(amount: float32, operand: int32, kind: AttributeBuffType): AttributeBuff =
  result = AttributeBuff()
  construct(result, amount, operand, kind)
proc newInstantaneousAttributeBuff*(amount: float32, kind: AttributeBuffType): InstantaneousAttributeBuff =
  result = InstantaneousAttributeBuff()
  construct(result, amount, kind)
proc newTemporalAttributeBuff*(amount: float32, duration: int32, kind: AttributeBuffType, serializable: bool, name: string): TemporalAttributeBuff =
  result = TemporalAttributeBuff()
  construct(result, amount, duration, kind, serializable, name)
proc newAttributeInstance*(map: ptr BaseAttributeMap, attribute: ptr Attribute): AttributeInstance =
  result = AttributeInstance()
  construct(result, map, attribute)
proc newAttributeInstance*(): AttributeInstance =
  result = AttributeInstance()
  construct(result)
proc newAttributeInstance*(other: AttributeInstance): AttributeInstance =
  result = AttributeInstance()
  construct(result, other)
proc newAttributeModifier*(id: MceUUID, name: string, amount: float32, operation: int32, operand: int32, serialize: bool): AttributeModifier =
  result = AttributeModifier()
  construct(result, id, name, amount, operation, operand, serialize)
proc newAttributeModifier*(): AttributeModifier =
  result = AttributeModifier()
  construct(result)
proc newContainer*(containerType: ContainerType): Container =
  result = Container()
  construct(result, containerType)
proc newContainer*(containerType: ContainerType, name: string, customName: bool): Container =
  result = Container()
  construct(result, containerType, name, customName)
proc initContainerItemStack*(): ContainerItemStack = construct(result)
proc initContainerItemStack*(item: ItemInstance): ContainerItemStack = construct(result, item)
proc initAutoPlaceItem*(name: string, flag: bool): AutoPlaceItem = construct(result, name, flag)
proc initAutoPlaceResult*(name: string, value: int32): AutoPlaceResult = construct(result, name, value)
proc newContainerController*(model: ContainerModel, dropItemsOnDelete: bool): ContainerController =
  result = ContainerController()
  construct(result, model, dropItemsOnDelete)
proc newAnvilContainerManagerController*(model: AnvilContainerManagerModel): AnvilContainerManagerController =
  result = AnvilContainerManagerController()
  construct(result, model)
proc newBeaconContainerManagerController*(model: BeaconContainerManagerModel): BeaconContainerManagerController =
  result = BeaconContainerManagerController()
  construct(result, model)
proc newBrewingStandContainerManagerController*(model: BrewingStandContainerManagerModel): BrewingStandContainerManagerController =
  result = BrewingStandContainerManagerController()
  construct(result, model)
proc newChestContainerManagerController*(model: ChestContainerManagerModel): ChestContainerManagerController =
  result = ChestContainerManagerController()
  construct(result, model)
proc newCommandBlockContainerManagerController*(model: BaseCommandBlockContainerManagerModel): CommandBlockContainerManagerController =
  result = CommandBlockContainerManagerController()
  construct(result, model)
proc newContainerManagerController*(model: ContainerManagerModel): ContainerManagerController =
  result = ContainerManagerController()
  construct(result, model)
proc newCraftingContainerManagerController*(model: CraftingContainerManagerModel): CraftingContainerManagerController =
  result = CraftingContainerManagerController()
  construct(result, model)
proc newEnchantingContainerManagerController*(model: EnchantingContainerManagerModel): EnchantingContainerManagerController =
  result = EnchantingContainerManagerController()
  construct(result, model)
proc newFurnaceContainerManagerController*(model: FurnaceContainerManagerModel): FurnaceContainerManagerController =
  result = FurnaceContainerManagerController()
  construct(result, model)
proc newHorseContainerManagerController*(model: HorseContainerManagerModel): HorseContainerManagerController =
  result = HorseContainerManagerController()
  construct(result, model)
proc newHudContainerManagerController*(model: HudContainerManagerModel): HudContainerManagerController =
  result = HudContainerManagerController()
  construct(result, model)
proc newLevelContainerManagerController*(model: LevelContainerManagerModel): LevelContainerManagerController =
  result = LevelContainerManagerController()
  construct(result, model)
proc newTradeContainerManagerController*(model: TradeContainerManagerModel): TradeContainerManagerController =
  result = TradeContainerManagerController()
  construct(result, model)
proc newAnvilContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos): AnvilContainerManagerModel =
  result = AnvilContainerManagerModel()
  construct(result, containerId, player, pos)
proc newBaseCommandBlockContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos): BaseCommandBlockContainerManagerModel =
  result = BaseCommandBlockContainerManagerModel()
  construct(result, containerId, player, pos)
proc newBaseCommandBlockContainerManagerModel*(containerId: ContainerID, player: Player, entityId: EntityUniqueID): BaseCommandBlockContainerManagerModel =
  result = BaseCommandBlockContainerManagerModel()
  construct(result, containerId, player, entityId)
proc newBeaconContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos): BeaconContainerManagerModel =
  result = BeaconContainerManagerModel()
  construct(result, containerId, player, pos)
proc newBrewingStandContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos): BrewingStandContainerManagerModel =
  result = BrewingStandContainerManagerModel()
  construct(result, containerId, player, pos)
proc newChestContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos, blockEntityType: BlockEntityType): ChestContainerManagerModel =
  result = ChestContainerManagerModel()
  construct(result, containerId, player, pos, blockEntityType)
proc newChestContainerManagerModel*(containerId: ContainerID, player: Player, entityId: EntityUniqueID): ChestContainerManagerModel =
  result = ChestContainerManagerModel()
  construct(result, containerId, player, entityId)
proc newCommandBlockContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos): CommandBlockContainerManagerModel =
  result = CommandBlockContainerManagerModel()
  construct(result, containerId, player, pos)
proc newCommandBlockContainerManagerModel*(containerId: ContainerID, player: Player, entityId: EntityUniqueID): CommandBlockContainerManagerModel =
  result = CommandBlockContainerManagerModel()
  construct(result, containerId, player, entityId)
proc newContainerManagerModel*(containerId: ContainerID, player: Player): ContainerManagerModel =
  result = ContainerManagerModel()
  construct(result, containerId, player)
proc newCraftingContainerManagerModel*(containerId: ContainerID, player: Player, isWorkBench: bool, pos: BlockPos): CraftingContainerManagerModel =
  result = CraftingContainerManagerModel()
  construct(result, containerId, player, isWorkBench, pos)
proc newDispenserContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos): DispenserContainerManagerModel =
  result = DispenserContainerManagerModel()
  construct(result, containerId, player, pos)
proc newDropperContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos): DropperContainerManagerModel =
  result = DropperContainerManagerModel()
  construct(result, containerId, player, pos)
proc newEnchantingContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos): EnchantingContainerManagerModel =
  result = EnchantingContainerManagerModel()
  construct(result, containerId, player, pos)
proc newFurnaceContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos): FurnaceContainerManagerModel =
  result = FurnaceContainerManagerModel()
  construct(result, containerId, player, pos)
proc newHopperContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos): HopperContainerManagerModel =
  result = HopperContainerManagerModel()
  construct(result, containerId, player, pos)
proc newHopperContainerManagerModel*(containerId: ContainerID, player: Player, entityId: EntityUniqueID): HopperContainerManagerModel =
  result = HopperContainerManagerModel()
  construct(result, containerId, player, entityId)
proc newHorseContainerManagerModel*(containerId: ContainerID, player: Player, entityId: EntityUniqueID): HorseContainerManagerModel =
  result = HorseContainerManagerModel()
  construct(result, containerId, player, entityId)
proc newHudContainerManagerModel*(containerId: ContainerID, player: Player): HudContainerManagerModel =
  result = HudContainerManagerModel()
  construct(result, containerId, player)
proc newLevelContainerManagerModel*(containerId: ContainerID, player: Player, pos: BlockPos, blockEntityType: BlockEntityType): LevelContainerManagerModel =
  result = LevelContainerManagerModel()
  construct(result, containerId, player, pos, blockEntityType)
proc newLevelContainerManagerModel*(containerId: ContainerID, player: Player, entityId: EntityUniqueID): LevelContainerManagerModel =
  result = LevelContainerManagerModel()
  construct(result, containerId, player, entityId)
proc newTradeContainerManagerModel*(containerId: ContainerID, player: Player, entityId: EntityUniqueID): TradeContainerManagerModel =
  result = TradeContainerManagerModel()
  construct(result, containerId, player, entityId)
proc newArmorContainerModel*(enumName: ContainerEnumName, size: int32, player: Player): ArmorContainerModel =
  result = ArmorContainerModel()
  construct(result, enumName, size, player)
proc initItemIndexPair*(inst: ItemInstance, index: int32): ItemIndexPair = construct(result, inst, index)
proc newContainerModel*(enumName: ContainerEnumName, size: int32, offset: int32): ContainerModel =
  result = ContainerModel()
  construct(result, enumName, size, offset)
proc newFilteredContainerModel*(enumName: ContainerEnumName, size: int32, filter: ContainerItemFilter): FilteredContainerModel =
  result = FilteredContainerModel()
  construct(result, enumName, size, filter)
proc newFixedInventoryContainerModel*(enumName: ContainerEnumName, player: Player, offset: int32): FixedInventoryContainerModel =
  result = FixedInventoryContainerModel()
  construct(result, enumName, player, offset)
proc newHudContainerModel*(enumName: ContainerEnumName, player: Player): HudContainerModel =
  result = HudContainerModel()
  construct(result, enumName, player)
proc newInventoryContainerModel*(enumName: ContainerEnumName, size: int32, player: Player, offset: int32): InventoryContainerModel =
  result = InventoryContainerModel()
  construct(result, enumName, size, player, offset)
proc newFilteredInventoryContainerModel*(enumName: ContainerEnumName, size: int32, player: Player, offset: int32, filter: ContainerItemFilter): FilteredInventoryContainerModel =
  result = FilteredInventoryContainerModel()
  construct(result, enumName, size, player, offset, filter)
proc newLevelContainerModel*(enumName: ContainerEnumName, size: int32, player: Player, offset: int32, blockEntityType: BlockEntityType, pos: BlockPos): LevelContainerModel =
  result = LevelContainerModel()
  construct(result, enumName, size, player, offset, blockEntityType, pos)
proc newLevelContainerModel*(enumName: ContainerEnumName, size: int32, player: Player, offset: int32, entityId: EntityUniqueID): LevelContainerModel =
  result = LevelContainerModel()
  construct(result, enumName, size, player, offset, entityId)
proc newOffhandContainerModel*(enumName: ContainerEnumName, size: int32, player: Player): OffhandContainerModel =
  result = OffhandContainerModel()
  construct(result, enumName, size, player)
proc newMobEffect*(id: int32, resourceName: string, descriptionId: string, harmful: bool, color: int32, icon: int32): MobEffect =
  result = MobEffect()
  construct(result, id, resourceName, descriptionId, harmful, color, icon)
proc initMobEffectInstance*(): MobEffectInstance = construct(result)
proc initMobEffectInstance*(id: int32): MobEffectInstance = construct(result, id)
proc initMobEffectInstance*(id: int32, duration: int32): MobEffectInstance = construct(result, id, duration)
proc initMobEffectInstance*(id: int32, duration: int32, amplifier: int32): MobEffectInstance = construct(result, id, duration, amplifier)
proc initMobEffectInstance*(id: int32, duration: int32, amplifier: int32, ambient: bool, effectVisible: bool): MobEffectInstance = construct(result, id, duration, amplifier, ambient, effectVisible)
proc initAgentRenderData*(): AgentRenderData = construct(result)
proc newAgent*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Agent =
  result = Agent()
  construct(result, definitions, identifier)
proc newAgentBodyControl*(mob: Mob): AgentBodyControl =
  result = AgentBodyControl()
  construct(result, mob)
proc newAgentLookControl*(agent: Agent): AgentLookControl =
  result = AgentLookControl()
  construct(result, agent)
proc newBodyControl*(mob: Mob): BodyControl =
  result = BodyControl()
  construct(result, mob)
proc newLookControl*(mob: Mob): LookControl =
  result = LookControl()
  construct(result, mob)
proc newMoveControl*(mob: Mob): MoveControl =
  result = MoveControl()
  construct(result, mob)
proc newPathNavigation*(mob: Mob): PathNavigation =
  result = PathNavigation()
  construct(result, mob)
proc newChicken*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Chicken =
  result = Chicken()
  construct(result, definitions, identifier)
proc newIronGolem*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): IronGolem =
  result = IronGolem()
  construct(result, definitions, identifier)
proc newPolarBear*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): PolarBear =
  result = PolarBear()
  construct(result, definitions, identifier)
proc newRabbit*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Rabbit =
  result = Rabbit()
  construct(result, definitions, identifier)
proc newSheep*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Sheep =
  result = Sheep()
  construct(result, definitions, identifier)
proc newSquid*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Squid =
  result = Squid()
  construct(result, definitions, identifier)
proc newWolf*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Wolf =
  result = Wolf()
  construct(result, definitions, identifier)
proc newWitherBoss*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): WitherBoss =
  result = WitherBoss()
  construct(result, definitions, identifier)
proc newWitherDoNothingGoal*(wither: WitherBoss): WitherDoNothingGoal =
  result = WitherDoNothingGoal()
  construct(result, wither)
proc initAngryComponent*(mob: Mob): AngryComponent = construct(result, mob)
proc initBoostableComponent*(mob: Mob): BoostableComponent = construct(result, mob)
proc initBossComponent*(mob: Mob, darkenSky: bool): BossComponent = construct(result, mob, darkenSky)
proc newCommandBlockComponent*(entity: Entity): CommandBlockComponent =
  result = CommandBlockComponent()
  construct(result, entity)
proc newContainerComponent*(entity: Entity): ContainerComponent =
  result = ContainerComponent()
  construct(result, entity)
proc initSlotDescriptor*(): SlotDescriptor = construct(result)
proc newEquippableComponent*(entity: Entity): EquippableComponent =
  result = EquippableComponent()
  construct(result, entity)
proc initSlotDescriptor*(other: SlotDescriptor): SlotDescriptor = construct(result, other)
proc initDefinitionTrigger*(other: DefinitionTrigger): DefinitionTrigger = construct(result, other)
proc initDefinitionFilter*(other: DefinitionFilter): DefinitionFilter = construct(result, other)
proc initNpcComponent*(entity: Entity): NpcComponent = construct(result, entity)
proc newTradeableComponent*(entity: Entity): TradeableComponent =
  result = TradeableComponent()
  construct(result, entity)
proc initMerchantRecipe*(other: MerchantRecipe): MerchantRecipe = construct(result, other)
proc newEntity*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Entity =
  result = Entity()
  construct(result, definitions, identifier)
proc newEntity*(level: Level): Entity =
  result = Entity()
  construct(result, level)
proc newEntity*(region: BlockSource, name: string): Entity =
  result = Entity()
  construct(result, region, name)
proc newAddEntityPacket*(entity: Entity): AddEntityPacket =
  result = AddEntityPacket()
  construct(result, entity)
proc newRopeSystem*(): RopeSystem =
  result = RopeSystem()
  construct(result)
proc newEntityDamageSource*(name: string): EntityDamageSource =
  result = EntityDamageSource()
  construct(result, name)
proc newEntityDamageSource*(cause: EntityDamageCause): EntityDamageSource =
  result = EntityDamageSource()
  construct(result, cause)
proc newRemovedEntityDamageByType*(cause: EntityDamageCause, entityType: EntityType): RemovedEntityDamageByType =
  result = RemovedEntityDamageByType()
  construct(result, cause, entityType)
proc newEntityDamageByEntitySource*(entity: Entity, cause: EntityDamageCause): EntityDamageByEntitySource =
  result = EntityDamageByEntitySource()
  construct(result, entity, cause)
proc newEntityDamageByChildEntitySource*(damagingEntity: Entity, entity: Entity, cause: EntityDamageCause): EntityDamageByChildEntitySource =
  result = EntityDamageByChildEntitySource()
  construct(result, damagingEntity, entity, cause)
proc newEntityDamageByBlockSource*(fullBlock: FullBlock, cause: EntityDamageCause): EntityDamageByBlockSource =
  result = EntityDamageByBlockSource()
  construct(result, fullBlock, cause)
proc newEntityDefinition*(name: string): EntityDefinition =
  result = EntityDefinition()
  construct(result, name)
proc initEntityDefinitionDescriptor*(): EntityDefinitionDescriptor = construct(result)
proc newTriggerDescription*(): TriggerDescription =
  result = TriggerDescription()
  construct(result)
proc newAgeableDescription*(): AgeableDescription =
  result = AgeableDescription()
  construct(result)
proc newAngryDescription*(): AngryDescription =
  result = AngryDescription()
  construct(result)
proc newLeashableDescription*(): LeashableDescription =
  result = LeashableDescription()
  construct(result)
proc newLookAtDescription*(): LookAtDescription =
  result = LookAtDescription()
  construct(result)
proc newMountTameableDescription*(): MountTameableDescription =
  result = MountTameableDescription()
  construct(result)
proc newNameableDescription*(): NameableDescription =
  result = NameableDescription()
  construct(result)
proc newPeekDescription*(): PeekDescription =
  result = PeekDescription()
  construct(result)
proc newProjectileDescription*(): ProjectileDescription =
  result = ProjectileDescription()
  construct(result)
proc newRailActivatorDescription*(): RailActivatorDescription =
  result = RailActivatorDescription()
  construct(result)
proc newSittableDescription*(): SittableDescription =
  result = SittableDescription()
  construct(result)
proc newTameableDescription*(): TameableDescription =
  result = TameableDescription()
  construct(result)
proc newTargetNearbyDescription*(): TargetNearbyDescription =
  result = TargetNearbyDescription()
  construct(result)
proc newTimerDescription*(): TimerDescription =
  result = TimerDescription()
  construct(result)
proc initDefinitionEvent*(other: DefinitionEvent): DefinitionEvent = construct(result, other)
proc initGoalDefinition*(): GoalDefinition = construct(result)
proc initGoalDefinition*(other: GoalDefinition): GoalDefinition = construct(result, other)
proc initEntityDefinitionDiffList*(group: EntityDefinitionGroup): EntityDefinitionDiffList = construct(result, group)
proc initEntityDefinitionDescriptor*(other: var EntityDefinitionDescriptor): EntityDefinitionDescriptor = construct(result, other)
proc newEntityDefinitionGroup*(resourcePackManager: ResourcePackManager, unused: bool): EntityDefinitionGroup =
  result = EntityDefinitionGroup()
  construct(result, resourcePackManager, unused)
proc initEntityDefinitionIdentifier*(): EntityDefinitionIdentifier = construct(result)
proc initEntityDefinitionIdentifier*(namespace: string, identifier: string, initEvent: string): EntityDefinitionIdentifier = construct(result, namespace, identifier, initEvent)
proc initEntityDefinitionIdentifier*(other: EntityDefinitionIdentifier): EntityDefinitionIdentifier = construct(result, other)
proc initEntityDefinitionIdentifier*(fullName: cstring): EntityDefinitionIdentifier = construct(result, fullName)
proc initEntityDefinitionIdentifier*(fullName: string): EntityDefinitionIdentifier = construct(result, fullName)
proc initEntityDefinitionIdentifier*(entityType: EntityType): EntityDefinitionIdentifier = construct(result, entityType)
proc initEntityDefinitionPtr*(): EntityDefinitionPtr = construct(result)
proc initEntityDefinitionPtr*(group: EntityDefinitionGroup, def: EntityDefinition): EntityDefinitionPtr = construct(result, group, def)
proc initEntityDefinitionPtr*(other: var EntityDefinitionPtr): EntityDefinitionPtr = construct(result, other)
proc initEntityInteraction*(noCapture: bool): EntityInteraction = construct(result, noCapture)
proc initEntityMapping*(primaryName: string, alternateName: string): EntityMapping = construct(result, primaryName, alternateName)
proc initEntityMapping*(namespace: string, primaryName: string, alternateName: string): EntityMapping = construct(result, namespace, primaryName, alternateName)
proc initEntityMapping*(other: EntityMapping): EntityMapping = construct(result, other)
proc newFishingHook*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): FishingHook =
  result = FishingHook()
  construct(result, definitions, identifier)
proc initFishRewardMgr*(): FishRewardMgr = construct(result)
proc newFishReward*(item: ItemInstance, weight: int32): FishReward =
  result = FishReward()
  construct(result, item, weight)
proc newLightningBolt*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): LightningBolt =
  result = LightningBolt()
  construct(result, definitions, identifier)
proc initHopper*(moveItemSpeed: int32, isEntity: bool): Hopper = construct(result, moveItemSpeed, isEntity)
proc initBoatPaddle*(): BoatPaddle = construct(result)
proc newBoat*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Boat =
  result = Boat()
  construct(result, definitions, identifier)
proc newExperienceOrb*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): ExperienceOrb =
  result = ExperienceOrb()
  construct(result, definitions, identifier)
proc newEyeOfEnder*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): EyeOfEnder =
  result = EyeOfEnder()
  construct(result, definitions, identifier)
proc newFallingBlock*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): FallingBlock =
  result = FallingBlock()
  construct(result, definitions, identifier)
proc newFallingBlock*(region: BlockSource, pos: Vec3, fullBlock: FullBlock, creative: bool): FallingBlock =
  result = FallingBlock()
  construct(result, region, pos, fullBlock, creative)
proc newFallingBlock*(region: BlockSource): FallingBlock =
  result = FallingBlock()
  construct(result, region)
proc newItemEntity*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): ItemEntity =
  result = ItemEntity()
  construct(result, definitions, identifier)
proc newItemEntity*(region: BlockSource, pos: Vec3, item: ItemInstance, throwTime: int32, a4: float32, fromFishing: bool): ItemEntity =
  result = ItemEntity()
  construct(result, region, pos, item, throwTime, a4, fromFishing)
proc newItemEntity*(region: BlockSource): ItemEntity =
  result = ItemEntity()
  construct(result, region)
proc newAddItemEntityPacket*(entity: ItemEntity): AddItemEntityPacket =
  result = AddItemEntityPacket()
  construct(result, entity)
proc newMinecart*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Minecart =
  result = Minecart()
  construct(result, definitions, identifier)
proc newMinecartChest*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): MinecartChest =
  result = MinecartChest()
  construct(result, definitions, identifier)
proc newMinecartCommandBlock*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): MinecartCommandBlock =
  result = MinecartCommandBlock()
  construct(result, definitions, identifier)
proc newMinecartHopper*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): MinecartHopper =
  result = MinecartHopper()
  construct(result, definitions, identifier)
proc newMinecartRideable*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): MinecartRideable =
  result = MinecartRideable()
  construct(result, definitions, identifier)
proc newMinecartTNT*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): MinecartTNT =
  result = MinecartTNT()
  construct(result, definitions, identifier)
proc newPrimedTnt*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): PrimedTnt =
  result = PrimedTnt()
  construct(result, definitions, identifier)
proc newTripodCamera*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): TripodCamera =
  result = TripodCamera()
  construct(result, definitions, identifier)
proc newLeashFenceKnotEntity*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): LeashFenceKnotEntity =
  result = LeashFenceKnotEntity()
  construct(result, definitions, identifier)
proc newMob*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Mob =
  result = Mob()
  construct(result, definitions, identifier)
proc newMob*(level: Level): Mob =
  result = Mob()
  construct(result, level)
proc initSensing*(mob: Mob): Sensing = construct(result, mob)
proc newBlaze*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Blaze =
  result = Blaze()
  construct(result, definitions, identifier)
proc newCreeper*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Creeper =
  result = Creeper()
  construct(result, definitions, identifier)
proc newEnderDragon*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): EnderDragon =
  result = EnderDragon()
  construct(result, definitions, identifier)
proc newEnderMan*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): EnderMan =
  result = EnderMan()
  construct(result, definitions, identifier)
proc newEndermanLeaveBlockGoal*(enderman: EnderMan): EndermanLeaveBlockGoal =
  result = EndermanLeaveBlockGoal()
  construct(result, enderman)
proc newEndermanTakeBlockGoal*(enderman: EnderMan): EndermanTakeBlockGoal =
  result = EndermanTakeBlockGoal()
  construct(result, enderman)
proc newEndermite*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Endermite =
  result = Endermite()
  construct(result, definitions, identifier)
proc newEvocationIllager*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): EvocationIllager =
  result = EvocationIllager()
  construct(result, definitions, identifier)
proc newGhast*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Ghast =
  result = Ghast()
  construct(result, definitions, identifier)
proc newGuardian*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Guardian =
  result = Guardian()
  construct(result, definitions, identifier)
proc newHumanoidMonster*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): HumanoidMonster =
  result = HumanoidMonster()
  construct(result, definitions, identifier)
proc newLavaSlime*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): LavaSlime =
  result = LavaSlime()
  construct(result, definitions, identifier)
proc newMonster*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Monster =
  result = Monster()
  construct(result, definitions, identifier)
proc newPigZombie*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): PigZombie =
  result = PigZombie()
  construct(result, definitions, identifier)
proc newShulker*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Shulker =
  result = Shulker()
  construct(result, definitions, identifier)
proc newSilverfish*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Silverfish =
  result = Silverfish()
  construct(result, definitions, identifier)
proc newSilverfishWakeUpFriendsGoal*(silverfish: Silverfish): SilverfishWakeUpFriendsGoal =
  result = SilverfishWakeUpFriendsGoal()
  construct(result, silverfish)
proc newSilverfishMergeWithStoneGoal*(silverfish: Silverfish): SilverfishMergeWithStoneGoal =
  result = SilverfishMergeWithStoneGoal()
  construct(result, silverfish)
proc newSkeleton*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Skeleton =
  result = Skeleton()
  construct(result, definitions, identifier)
proc newSlime*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Slime =
  result = Slime()
  construct(result, definitions, identifier)
proc newSpider*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Spider =
  result = Spider()
  construct(result, definitions, identifier)
proc newCaveSpider*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): CaveSpider =
  result = CaveSpider()
  construct(result, definitions, identifier)
proc newVex*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Vex =
  result = Vex()
  construct(result, definitions, identifier)
proc newVindicationIllager*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): VindicationIllager =
  result = VindicationIllager()
  construct(result, definitions, identifier)
proc newWitch*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Witch =
  result = Witch()
  construct(result, definitions, identifier)
proc newZombie*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Zombie =
  result = Zombie()
  construct(result, definitions, identifier)
proc newZombieVillager*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): ZombieVillager =
  result = ZombieVillager()
  construct(result, definitions, identifier)
proc initMotive*(name: string, width: int32, height: int32, uo: int32, vo: int32, isPublic: bool): Motive = construct(result, name, width, height, uo, vo, isPublic)
proc initMovementInterpolator*(): MovementInterpolator = construct(result)
proc newNpc*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Npc =
  result = Npc()
  construct(result, definitions, identifier)
proc newVillager*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Villager =
  result = Villager()
  construct(result, definitions, identifier)
proc newPainting*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Painting =
  result = Painting()
  construct(result, definitions, identifier)
proc newPainting*(region: BlockSource): Painting =
  result = Painting()
  construct(result, region)
proc newPainting*(region: BlockSource, pos: BlockPos, dir: int32): Painting =
  result = Painting()
  construct(result, region, pos, dir)
proc newPainting*(region: BlockSource, pos: BlockPos, dir: int32, motiveName: string): Painting =
  result = Painting()
  construct(result, region, pos, dir, motiveName)
proc newAddPaintingPacket*(painting: Painting): AddPaintingPacket =
  result = AddPaintingPacket()
  construct(result, painting)
proc initAbility*(): Ability = construct(result)
proc initAbility*(value: bool, options: AbilityOptions): Ability = construct(result, value, options)
proc initAbility*(value: float32, options: AbilityOptions): Ability = construct(result, value, options)
proc initAbilities*(): Abilities = construct(result)
proc initPermissionsHandler*(): PermissionsHandler = construct(result)
proc newPlayer*(level: Level, packetSender: PacketSender, gameType: GameType, clientId: NetworkIdentifier, skin: SkinInfoData, uuid: MceUUID, certificate: Certificate, api: MinecraftApiApi): Player =
  result = Player()
  construct(result, level, packetSender, gameType, clientId, skin, uuid, certificate, api)
proc newAddPlayerPacket*(player: Player): AddPlayerPacket =
  result = AddPlayerPacket()
  construct(result, player)
proc newPlayerInventoryProxy*(inventory: Inventory): PlayerInventoryProxy =
  result = PlayerInventoryProxy()
  construct(result, inventory)
proc newServerSkinInfoData*(): ServerSkinInfoData =
  result = ServerSkinInfoData()
  construct(result)
proc initSkinAdjustments*(): SkinAdjustments = construct(result)
proc newSkinInfoData*(): SkinInfoData =
  result = SkinInfoData()
  construct(result)
proc newArrow*(shooter: Mob, power: float32, item: ptr ItemInstance): Arrow =
  result = Arrow()
  construct(result, shooter, power, item)
proc newArrow*(shooter: Mob, target: Mob, power: float32, uncertainty: float32, item: ptr ItemInstance): Arrow =
  result = Arrow()
  construct(result, shooter, target, power, uncertainty, item)
proc newArrow*(shooter: Mob, name: string, item: ptr ItemInstance): Arrow =
  result = Arrow()
  construct(result, shooter, name, item)
proc newArrow*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Arrow =
  result = Arrow()
  construct(result, definitions, identifier)
proc newDragonFireball*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): DragonFireball =
  result = DragonFireball()
  construct(result, definitions, identifier)
proc newEvocationFang*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): EvocationFang =
  result = EvocationFang()
  construct(result, definitions, identifier)
proc newExperiencePotion*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): ExperiencePotion =
  result = ExperiencePotion()
  construct(result, definitions, identifier)
proc newFireball*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Fireball =
  result = Fireball()
  construct(result, definitions, identifier)
proc newLargeFireball*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): LargeFireball =
  result = LargeFireball()
  construct(result, definitions, identifier)
proc newLlamaSpit*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): LlamaSpit =
  result = LlamaSpit()
  construct(result, definitions, identifier)
proc initProjectileFactory*(level: Level): ProjectileFactory = construct(result, level)
proc newShulkerBullet*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): ShulkerBullet =
  result = ShulkerBullet()
  construct(result, definitions, identifier)
proc newSmallFireball*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): SmallFireball =
  result = SmallFireball()
  construct(result, definitions, identifier)
proc newSnowball*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Snowball =
  result = Snowball()
  construct(result, definitions, identifier)
proc newThrowable*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Throwable =
  result = Throwable()
  construct(result, definitions, identifier)
proc newThrowable*(region: BlockSource, name: string): Throwable =
  result = Throwable()
  construct(result, region, name)
proc newThrowable*(shooter: Mob, name: string): Throwable =
  result = Throwable()
  construct(result, shooter, name)
proc newThrowable*(region: BlockSource, name: string, pos: Vec3): Throwable =
  result = Throwable()
  construct(result, region, name, pos)
proc newThrownEgg*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): ThrownEgg =
  result = ThrownEgg()
  construct(result, definitions, identifier)
proc newThrownEnderpearl*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): ThrownEnderpearl =
  result = ThrownEnderpearl()
  construct(result, definitions, identifier)
proc newThrownEnderpearl*(region: BlockSource): ThrownEnderpearl =
  result = ThrownEnderpearl()
  construct(result, region)
proc newThrownEnderpearl*(thrower: Mob): ThrownEnderpearl =
  result = ThrownEnderpearl()
  construct(result, thrower)
proc newThrownEnderpearl*(region: BlockSource, pos: Vec3): ThrownEnderpearl =
  result = ThrownEnderpearl()
  construct(result, region, pos)
proc newThrownPotion*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): ThrownPotion =
  result = ThrownPotion()
  construct(result, definitions, identifier)
proc newWitherSkull*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): WitherSkull =
  result = WitherSkull()
  construct(result, definitions, identifier)
proc initSynchedEntityData*(): SynchedEntityData = construct(result)
proc initSynchedEntityData*(other: var SynchedEntityData): SynchedEntityData = construct(result, other)
proc newGameMode*(packetSender: PacketSender, level: Level): GameMode =
  result = GameMode()
  construct(result, packetSender, level)
proc newBaseContainerMenu*(player: Player, containerType: ContainerType): BaseContainerMenu =
  result = BaseContainerMenu()
  construct(result, player, containerType)
proc newCraftingContainer*(width: int32, height: int32): CraftingContainer =
  result = CraftingContainer()
  construct(result, width, height)
proc newEnderChestContainer*(): EnderChestContainer =
  result = EnderChestContainer()
  construct(result)
proc newFillingContainer*(player: Player, numTotalSlots: int32, numLinkedSlots: int32, containerType: ContainerType): FillingContainer =
  result = FillingContainer()
  construct(result, player, numTotalSlots, numLinkedSlots, containerType)
proc newFixedInventoryContainer*(player: Player, size: int32): FixedInventoryContainer =
  result = FixedInventoryContainer()
  construct(result, player, size)
proc newInventoryMenu*(player: Player, container: Container): InventoryMenu =
  result = InventoryMenu()
  construct(result, player, container)
proc initPotion*(): Potion = construct(result)
proc initPotion*(prefix: string): Potion = construct(result, prefix)
proc initPotion*(prefix: string, descriptionId: string, effect: MobEffectInstance): Potion = construct(result, prefix, descriptionId, effect)
proc initPotion*(descriptionId: string, effect: MobEffectInstance): Potion = construct(result, descriptionId, effect)
proc initPotionBrewingIngredient*(item: Item, data: int32): PotionBrewingIngredient = construct(result, item, data)
proc initArmorItemArmorMaterial*(durabilityMultiplier: int32, defense0: int32, defense1: int32, defense2: int32, defense3: int32, enchantValue: int32): ArmorItemArmorMaterial = construct(result, durabilityMultiplier, defense0, defense1, defense2, defense3, enchantValue)
proc newArmorItem*(name: string, id: int32, material: var ArmorItemArmorMaterial, modelIndex: int32, slot: ArmorSlot): ArmorItem =
  result = ArmorItem()
  construct(result, name, id, material, modelIndex, slot)
proc newClockItem*(name: string, id: int32): ClockItem =
  result = ClockItem()
  construct(result, name, id)
proc initClockItemSpriteCalculator*(): ClockItemSpriteCalculator = construct(result)
proc newCompassItem*(name: string, id: int32): CompassItem =
  result = CompassItem()
  construct(result, name, id)
proc initCompassItemSpriteCalculator*(): CompassItemSpriteCalculator = construct(result)
proc initFurnaceRecipes*(): FurnaceRecipes = construct(result)
proc initItemPack*(): ItemPack = construct(result)
proc initItemPack*(other: var ItemPack): ItemPack = construct(result, other)
proc newMapCloningRecipe*(): MapCloningRecipe =
  result = MapCloningRecipe()
  construct(result)
proc newMapCloningRecipe*(id: MceUUID): MapCloningRecipe =
  result = MapCloningRecipe()
  construct(result, id)
proc newMapExtendingRecipe*(id: MceUUID): MapExtendingRecipe =
  result = MapExtendingRecipe()
  construct(result, id)
proc newMapExtendingRecipe*(): MapExtendingRecipe =
  result = MapExtendingRecipe()
  construct(result)
proc newMapUpgradingRecipe*(): MapUpgradingRecipe =
  result = MapUpgradingRecipe()
  construct(result)
proc newMapUpgradingRecipe*(id: MceUUID): MapUpgradingRecipe =
  result = MapUpgradingRecipe()
  construct(result, id)
proc newRecipe*(other: Recipe): Recipe =
  result = Recipe()
  construct(result, other)
proc newRecipes*(): Recipes =
  result = Recipes()
  construct(result)
proc newRepairItemRecipe*(id: ptr MceUUID): RepairItemRecipe =
  result = RepairItemRecipe()
  construct(result, id)
proc newShapedRecipe*(width: int32, height: int32, ingredients: seq[ItemInstance], results: seq[ItemInstance], id: ptr MceUUID): ShapedRecipe =
  result = ShapedRecipe()
  construct(result, width, height, ingredients, results, id)
proc newShapedRecipe*(other: ShapedRecipe): ShapedRecipe =
  result = ShapedRecipe()
  construct(result, other)
proc newShapelessRecipe*(ingredients: seq[ItemInstance], results: seq[ItemInstance], id: ptr MceUUID): ShapelessRecipe =
  result = ShapelessRecipe()
  construct(result, ingredients, results, id)
proc newShapelessRecipe*(other: ShapelessRecipe): ShapelessRecipe =
  result = ShapelessRecipe()
  construct(result, other)
proc newShulkerBoxRecipe*(ingredients: seq[ItemInstance], results: seq[ItemInstance], id: ptr MceUUID): ShulkerBoxRecipe =
  result = ShulkerBoxRecipe()
  construct(result, ingredients, results, id)
proc newEmptyMapItem*(): EmptyMapItem =
  result = EmptyMapItem()
  construct(result)
proc newEnchant*(enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32): Enchant =
  result = Enchant()
  construct(result, enchantType, frequency, stringId, description, primarySlots, secondarySlots)
proc initEnchantmentInstance*(): EnchantmentInstance = construct(result)
proc initEnchantmentInstance*(enchantType: int32, level: int32): EnchantmentInstance = construct(result, enchantType, level)
proc newFishingEnchant*(enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32): FishingEnchant =
  result = FishingEnchant()
  construct(result, enchantType, frequency, stringId, description, primarySlots, secondarySlots)
proc newFrostWalkerEnchant*(enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32): FrostWalkerEnchant =
  result = FrostWalkerEnchant()
  construct(result, enchantType, frequency, stringId, description, primarySlots, secondarySlots)
proc initItemEnchants*(slot: int32): ItemEnchants = construct(result, slot)
proc initItemEnchants*(slot: int32, list: ListTag): ItemEnchants = construct(result, slot, list)
proc initItemEnchants*(other: var ItemEnchants): ItemEnchants = construct(result, other)
proc newLootEnchant*(enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32): LootEnchant =
  result = LootEnchant()
  construct(result, enchantType, frequency, stringId, description, primarySlots, secondarySlots)
proc newMeleeWeaponEnchant*(enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32): MeleeWeaponEnchant =
  result = MeleeWeaponEnchant()
  construct(result, enchantType, frequency, stringId, description, primarySlots, secondarySlots)
proc newMendingEnchant*(enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32): MendingEnchant =
  result = MendingEnchant()
  construct(result, enchantType, frequency, stringId, description, primarySlots, secondarySlots)
proc newProtectionEnchant*(enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32): ProtectionEnchant =
  result = ProtectionEnchant()
  construct(result, enchantType, frequency, stringId, description, primarySlots, secondarySlots)
proc newSwimEnchant*(enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32): SwimEnchant =
  result = SwimEnchant()
  construct(result, enchantType, frequency, stringId, description, primarySlots, secondarySlots)
proc initFoodItemComponent*(item: Item): FoodItemComponent = construct(result, item)
proc newItem*(name: string, id: int16): Item =
  result = Item()
  construct(result, name, id)
proc newCoalItem*(name: string, id: int32): CoalItem =
  result = CoalItem()
  construct(result, name, id)
proc initItemInstance*(): ItemInstance = construct(result)
proc initItemInstance*(blk: Block): ItemInstance = construct(result, blk)
proc initItemInstance*(blk: Block, count: int32): ItemInstance = construct(result, blk, count)
proc initItemInstance*(blk: Block, count: int32, aux: int32): ItemInstance = construct(result, blk, count, aux)
proc initItemInstance*(item: Item): ItemInstance = construct(result, item)
proc initItemInstance*(item: Item, count: int32): ItemInstance = construct(result, item, count)
proc initItemInstance*(item: Item, count: int32, aux: int32): ItemInstance = construct(result, item, count, aux)
proc initItemInstance*(item: Item, count: int32, aux: int32, userData: CompoundTag): ItemInstance = construct(result, item, count, aux, userData)
proc initItemInstance*(id: int32, count: int32, aux: int32): ItemInstance = construct(result, id, count, aux)
proc initItemInstance*(id: int32, count: int32, aux: int32, userData: CompoundTag): ItemInstance = construct(result, id, count, aux, userData)
proc initItemInstance*(other: ItemInstance): ItemInstance = construct(result, other)
proc newLeadItem*(name: string, id: int32): LeadItem =
  result = LeadItem()
  construct(result, name, id)
proc newLingeringPotionItem*(name: string, id: int32): LingeringPotionItem =
  result = LingeringPotionItem()
  construct(result, name, id)
proc newMapItem*(): MapItem =
  result = MapItem()
  construct(result)
proc newMinecartItem*(name: string, id: int32, minecartType: MinecartType): MinecartItem =
  result = MinecartItem()
  construct(result, name, id, minecartType)
proc newMonsterPlacerItem*(name: string, id: int32): MonsterPlacerItem =
  result = MonsterPlacerItem()
  construct(result, name, id)
proc newPickaxeItem*(name: string, id: int32, tier: var ItemTier): PickaxeItem =
  result = PickaxeItem()
  construct(result, name, id, tier)
proc newPotionItem*(name: string, id: int32): PotionItem =
  result = PotionItem()
  construct(result, name, id)
proc initSeedItemComponent*(item: Item): SeedItemComponent = construct(result, item)
proc newShovelItem*(name: string, id: int32, tier: var ItemTier): ShovelItem =
  result = ShovelItem()
  construct(result, name, id, tier)
proc newShulkerBoxBlockItem*(name: string, id: int32, parentBlock: Block): ShulkerBoxBlockItem =
  result = ShulkerBoxBlockItem()
  construct(result, name, id, parentBlock)
proc newSkullItem*(name: string, id: int32): SkullItem =
  result = SkullItem()
  construct(result, name, id)
proc newSplashPotionItem*(name: string, id: int32): SplashPotionItem =
  result = SplashPotionItem()
  construct(result, name, id)
proc initMerchantRecipe*(tag: CompoundTag): MerchantRecipe = construct(result, tag)
proc initMerchantRecipe*(buyA: ItemInstance, buyB: ItemInstance, sell: ItemInstance): MerchantRecipe = construct(result, buyA, buyB, sell)
proc initMerchantRecipe*(buyA: ItemInstance, buyB: ItemInstance, sell: ItemInstance, uses: int32, maxUses: int32): MerchantRecipe = construct(result, buyA, buyB, sell, uses, maxUses)
proc initMerchantRecipe*(buyA: ItemInstance, sell: ItemInstance): MerchantRecipe = construct(result, buyA, sell)
proc initMerchantRecipe*(buyA: ItemInstance, sell: Item): MerchantRecipe = construct(result, buyA, sell)
proc initMerchantRecipe*(buyA: ItemInstance, sell: Block): MerchantRecipe = construct(result, buyA, sell)
proc newMerchantRecipeList*(): MerchantRecipeList =
  result = MerchantRecipeList()
  construct(result)
proc newMerchantRecipeList*(tag: CompoundTag): MerchantRecipeList =
  result = MerchantRecipeList()
  construct(result, tag)
proc newSpawnData*(): SpawnData =
  result = SpawnData()
  construct(result)
proc newSpawnData*(tag: CompoundTag): SpawnData =
  result = SpawnData()
  construct(result, tag)
proc newSpawnData*(weight: int32, entityType: EntityType): SpawnData =
  result = SpawnData()
  construct(result, weight, entityType)
proc newSpawnData*(other: SpawnData): SpawnData =
  result = SpawnData()
  construct(result, other)
proc newBaseMobSpawner*(kind: EntityType): BaseMobSpawner =
  result = BaseMobSpawner()
  construct(result, kind)
proc newBiome*(id: int32, biomeType: BiomeBiomeType, decorator: BiomeDecorator): Biome =
  result = Biome()
  construct(result, id, biomeType, decorator)
proc initMobSpawnerData*(entityType: EntityType, weight: int32, minCount: int32, maxCount: int32, onSpawnHerd: proc (a0: var seq[Mob], a1: var Random) {.closure, raises: [].}, onSelectEntity: proc (a0: var Random): EntityDefinitionIdentifier {.closure, raises: [].}, a6: bool): MobSpawnerData = construct(result, entityType, weight, minCount, maxCount, onSpawnHerd, onSelectEntity, a6)
proc initMobSpawnerData*(other: MobSpawnerData): MobSpawnerData = construct(result, other)
proc newOceanBiome*(id: int32): OceanBiome =
  result = OceanBiome()
  construct(result, id)
proc newBiomeDecorator*(): BiomeDecorator =
  result = BiomeDecorator()
  construct(result)
proc newDesertBiome*(id: int32): DesertBiome =
  result = DesertBiome()
  construct(result, id)
proc newExtremeHillsBiome*(id: int32, extraTrees: bool): ExtremeHillsBiome =
  result = ExtremeHillsBiome()
  construct(result, id, extraTrees)
proc newForestBiome*(id: int32, forestType: int32): ForestBiome =
  result = ForestBiome()
  construct(result, id, forestType)
proc newHellBiome*(id: int32): HellBiome =
  result = HellBiome()
  construct(result, id)
proc newIceBiome*(id: int32, spikes: bool): IceBiome =
  result = IceBiome()
  construct(result, id, spikes)
proc newJungleBiome*(id: int32, isEdge: bool): JungleBiome =
  result = JungleBiome()
  construct(result, id, isEdge)
proc newMesaBiome*(id: int32, brycePillars: bool, hasForest: bool): MesaBiome =
  result = MesaBiome()
  construct(result, id, brycePillars, hasForest)
proc newMushroomIslandBiome*(id: int32): MushroomIslandBiome =
  result = MushroomIslandBiome()
  construct(result, id)
proc newMutatedBiome*(id: int32, base: Biome): MutatedBiome =
  result = MutatedBiome()
  construct(result, id, base)
proc newMutatedBirchForest*(id: int32, base: Biome): MutatedBirchForest =
  result = MutatedBirchForest()
  construct(result, id, base)
proc newPlainsBiome*(id: int32): PlainsBiome =
  result = PlainsBiome()
  construct(result, id)
proc newSavannaBiome*(id: int32): SavannaBiome =
  result = SavannaBiome()
  construct(result, id)
proc newStoneBeachBiome*(id: int32): StoneBeachBiome =
  result = StoneBeachBiome()
  construct(result, id)
proc newSwampBiome*(id: int32): SwampBiome =
  result = SwampBiome()
  construct(result, id)
proc newTaigaBiome*(id: int32, taigaType: int32): TaigaBiome =
  result = TaigaBiome()
  construct(result, id, taigaType)
proc newTheEndBiome*(id: int32): TheEndBiome =
  result = TheEndBiome()
  construct(result, id)
proc newAnvilBlock*(name: string, id: int32, material: Material): AnvilBlock =
  result = AnvilBlock()
  construct(result, name, id, material)
proc initBaseRailBlockRail*(region: BlockSource, pos: BlockPos): BaseRailBlockRail = construct(result, region, pos)
proc newBaseRailBlock*(name: string, id: int32, usesDataBit: bool): BaseRailBlock =
  result = BaseRailBlock()
  construct(result, name, id, usesDataBit)
proc newBedBlock*(name: string, id: int32): BedBlock =
  result = BedBlock()
  construct(result, name, id)
proc newBlock*(name: string, id: int32, material: Material): Block =
  result = Block()
  construct(result, name, id, material)
proc initBlockState*(): BlockState = construct(result)
proc newBookshelfBlock*(name: string, id: int32): BookshelfBlock =
  result = BookshelfBlock()
  construct(result, name, id)
proc newBrewingStandBlock*(name: string, id: int32): BrewingStandBlock =
  result = BrewingStandBlock()
  construct(result, name, id)
proc newCactusBlock*(name: string, id: int32): CactusBlock =
  result = CactusBlock()
  construct(result, name, id)
proc newCakeBlock*(name: string, id: int32): CakeBlock =
  result = CakeBlock()
  construct(result, name, id)
proc newCarrotBlock*(name: string, id: int32): CarrotBlock =
  result = CarrotBlock()
  construct(result, name, id)
proc newCauldronBlock*(name: string, id: int32): CauldronBlock =
  result = CauldronBlock()
  construct(result, name, id)
proc newChestBlock*(name: string, id: int32, chestType: ChestBlockChestType, materialType: MaterialType): ChestBlock =
  result = ChestBlock()
  construct(result, name, id, chestType, materialType)
proc newChorusFlowerBlock*(name: string, id: int32): ChorusFlowerBlock =
  result = ChorusFlowerBlock()
  construct(result, name, id)
proc newChorusPlantBlock*(name: string, id: int32): ChorusPlantBlock =
  result = ChorusPlantBlock()
  construct(result, name, id)
proc newClayBlock*(name: string, id: int32): ClayBlock =
  result = ClayBlock()
  construct(result, name, id)
proc newClothBlock*(name: string, id: int32): ClothBlock =
  result = ClothBlock()
  construct(result, name, id)
proc newClothBlock*(name: string, id: int32, a2: int32): ClothBlock =
  result = ClothBlock()
  construct(result, name, id, a2)
proc newCocoaBlock*(name: string, id: int32): CocoaBlock =
  result = CocoaBlock()
  construct(result, name, id)
proc newColoredBlock*(name: string, id: int32, material: Material): ColoredBlock =
  result = ColoredBlock()
  construct(result, name, id, material)
proc newCommandBlock*(name: string, id: int32, mode: CommandBlockMode): CommandBlock =
  result = CommandBlock()
  construct(result, name, id, mode)
proc newComparatorBlock*(name: string, id: int32, on: bool): ComparatorBlock =
  result = ComparatorBlock()
  construct(result, name, id, on)
proc newConcreteBlock*(name: string, id: int32): ConcreteBlock =
  result = ConcreteBlock()
  construct(result, name, id)
proc newConcreteBlock*(name: string, id: int32, a2: int32): ConcreteBlock =
  result = ConcreteBlock()
  construct(result, name, id, a2)
proc newConcretePowderBlock*(name: string, id: int32): ConcretePowderBlock =
  result = ConcretePowderBlock()
  construct(result, name, id)
proc newCropBlock*(name: string, id: int32): CropBlock =
  result = CropBlock()
  construct(result, name, id)
proc newDaylightDetectorBlock*(name: string, id: int32, isInverted: bool): DaylightDetectorBlock =
  result = DaylightDetectorBlock()
  construct(result, name, id, isInverted)
proc newDeadBush*(name: string, id: int32): DeadBush =
  result = DeadBush()
  construct(result, name, id)
proc newDetectorRailBlock*(name: string, id: int32): DetectorRailBlock =
  result = DetectorRailBlock()
  construct(result, name, id)
proc newDirtBlock*(name: string, id: int32): DirtBlock =
  result = DirtBlock()
  construct(result, name, id)
proc newDispenserBlock*(name: string, id: int32): DispenserBlock =
  result = DispenserBlock()
  construct(result, name, id)
proc newDoorBlock*(name: string, id: int32, material: Material, doorType: DoorBlockDoorType): DoorBlock =
  result = DoorBlock()
  construct(result, name, id, material, doorType)
proc newDoublePlantBlock*(name: string, id: int32): DoublePlantBlock =
  result = DoublePlantBlock()
  construct(result, name, id)
proc newDragonEggBlock*(name: string, id: int32): DragonEggBlock =
  result = DragonEggBlock()
  construct(result, name, id)
proc newDropperBlock*(name: string, id: int32): DropperBlock =
  result = DropperBlock()
  construct(result, name, id)
proc newEnchantingTableBlock*(name: string, id: int32): EnchantingTableBlock =
  result = EnchantingTableBlock()
  construct(result, name, id)
proc newEnderChestBlock*(name: string, id: int32): EnderChestBlock =
  result = EnderChestBlock()
  construct(result, name, id)
proc newEndGatewayBlock*(name: string, id: int32): EndGatewayBlock =
  result = EndGatewayBlock()
  construct(result, name, id)
proc newEndPortalBlock*(name: string, id: int32): EndPortalBlock =
  result = EndPortalBlock()
  construct(result, name, id)
proc newEndPortalFrameBlock*(name: string, id: int32): EndPortalFrameBlock =
  result = EndPortalFrameBlock()
  construct(result, name, id)
proc initEndPortalShape*(region: BlockSource, pos: BlockPos): EndPortalShape = construct(result, region, pos)
proc newEndRodBlock*(name: string, id: int32): EndRodBlock =
  result = EndRodBlock()
  construct(result, name, id)
proc initBaseCommandBlock*(): BaseCommandBlock = construct(result)
proc newBeaconBlockEntity*(pos: BlockPos): BeaconBlockEntity =
  result = BeaconBlockEntity()
  construct(result, pos)
proc initBeaconBeamSection*(): BeaconBeamSection = construct(result)
proc newBlockEntity*(`type`: BlockEntityType, pos: BlockPos, id: string): BlockEntity =
  result = BlockEntity()
  construct(result, `type`, pos, id)
proc newBrewingStandBlockEntity*(pos: BlockPos): BrewingStandBlockEntity =
  result = BrewingStandBlockEntity()
  construct(result, pos)
proc newCauldronBlockEntity*(pos: BlockPos): CauldronBlockEntity =
  result = CauldronBlockEntity()
  construct(result, pos)
proc newChalkboardBlockEntity*(pos: BlockPos): ChalkboardBlockEntity =
  result = ChalkboardBlockEntity()
  construct(result, pos)
proc newChestBlockEntity*(`type`: BlockEntityType, id: string, rendererId: BlockEntityRendererId, pos: BlockPos, trapped: bool): ChestBlockEntity =
  result = ChestBlockEntity()
  construct(result, `type`, id, rendererId, pos, trapped)
proc newCommandBlockEntity*(pos: BlockPos, mode: CommandBlockMode): CommandBlockEntity =
  result = CommandBlockEntity()
  construct(result, pos, mode)
proc newComparatorBlockEntity*(pos: BlockPos): ComparatorBlockEntity =
  result = ComparatorBlockEntity()
  construct(result, pos)
proc newDaylightDetectorBlockEntity*(pos: BlockPos): DaylightDetectorBlockEntity =
  result = DaylightDetectorBlockEntity()
  construct(result, pos)
proc newDispenserBlockEntity*(pos: BlockPos): DispenserBlockEntity =
  result = DispenserBlockEntity()
  construct(result, pos)
proc newDispenserBlockEntity*(pos: BlockPos, `type`: BlockEntityType): DispenserBlockEntity =
  result = DispenserBlockEntity()
  construct(result, pos, `type`)
proc newDropperBlockEntity*(pos: BlockPos): DropperBlockEntity =
  result = DropperBlockEntity()
  construct(result, pos)
proc newDropperBlockEntity*(pos: BlockPos, `type`: BlockEntityType): DropperBlockEntity =
  result = DropperBlockEntity()
  construct(result, pos, `type`)
proc newEnchantingTableEntity*(pos: BlockPos): EnchantingTableEntity =
  result = EnchantingTableEntity()
  construct(result, pos)
proc newEnderChestBlockEntity*(`type`: BlockEntityType, id: string, rendererId: BlockEntityRendererId, pos: BlockPos): EnderChestBlockEntity =
  result = EnderChestBlockEntity()
  construct(result, `type`, id, rendererId, pos)
proc newEndGatewayBlockEntity*(pos: BlockPos): EndGatewayBlockEntity =
  result = EndGatewayBlockEntity()
  construct(result, pos)
proc newEndPortalBlockEntity*(pos: BlockPos): EndPortalBlockEntity =
  result = EndPortalBlockEntity()
  construct(result, pos)
proc newFlowerPotBlockEntity*(pos: BlockPos): FlowerPotBlockEntity =
  result = FlowerPotBlockEntity()
  construct(result, pos)
proc newFurnaceBlockEntity*(pos: BlockPos): FurnaceBlockEntity =
  result = FurnaceBlockEntity()
  construct(result, pos)
proc newHopperBlockEntity*(pos: BlockPos): HopperBlockEntity =
  result = HopperBlockEntity()
  construct(result, pos)
proc newItemFrameBlockEntity*(pos: BlockPos): ItemFrameBlockEntity =
  result = ItemFrameBlockEntity()
  construct(result, pos)
proc newItemFrameBlockEntity*(pos: BlockPos, `type`: BlockEntityType): ItemFrameBlockEntity =
  result = ItemFrameBlockEntity()
  construct(result, pos, `type`)
proc newMobSpawnerBlockEntity*(pos: BlockPos): MobSpawnerBlockEntity =
  result = MobSpawnerBlockEntity()
  construct(result, pos)
proc newDefaultMobSpawner*(owner: MobSpawnerBlockEntity): DefaultMobSpawner =
  result = DefaultMobSpawner()
  construct(result, owner)
proc newMovingBlock*(name: string, id: int32): MovingBlock =
  result = MovingBlock()
  construct(result, name, id)
proc newMovingBlockEntity*(pos: BlockPos): MovingBlockEntity =
  result = MovingBlockEntity()
  construct(result, pos)
proc newMusicBlockEntity*(pos: BlockPos): MusicBlockEntity =
  result = MusicBlockEntity()
  construct(result, pos)
proc newNetherReactorBlockEntity*(pos: BlockPos): NetherReactorBlockEntity =
  result = NetherReactorBlockEntity()
  construct(result, pos)
proc newPistonBlockEntity*(pos: BlockPos, sticky: bool): PistonBlockEntity =
  result = PistonBlockEntity()
  construct(result, pos, sticky)
proc newShulkerBoxBlockEntity*(`type`: BlockEntityType, id: string, rendererId: BlockEntityRendererId, pos: BlockPos): ShulkerBoxBlockEntity =
  result = ShulkerBoxBlockEntity()
  construct(result, `type`, id, rendererId, pos)
proc newSignBlockEntity*(pos: BlockPos): SignBlockEntity =
  result = SignBlockEntity()
  construct(result, pos)
proc newSkullBlockEntity*(pos: BlockPos): SkullBlockEntity =
  result = SkullBlockEntity()
  construct(result, pos)
proc initStructureEditorData*(): StructureEditorData = construct(result)
proc initStructureEditorData*(other: StructureEditorData): StructureEditorData = construct(result, other)
proc newStructureBlockEntity*(pos: BlockPos): StructureBlockEntity =
  result = StructureBlockEntity()
  construct(result, pos)
proc newEntityBlock*(name: string, id: int32, material: Material): EntityBlock =
  result = EntityBlock()
  construct(result, name, id, material)
proc newFaceDirectionalBlock*(name: string, id: int32, material: Material): FaceDirectionalBlock =
  result = FaceDirectionalBlock()
  construct(result, name, id, material)
proc newFarmBlock*(name: string, id: int32): FarmBlock =
  result = FarmBlock()
  construct(result, name, id)
proc newFenceBlock*(name: string, id: int32, material: Material): FenceBlock =
  result = FenceBlock()
  construct(result, name, id, material)
proc newFenceGateBlock*(name: string, id: int32, woodType: WoodBlockType): FenceGateBlock =
  result = FenceGateBlock()
  construct(result, name, id, woodType)
proc newFireBlock*(name: string, id: int32): FireBlock =
  result = FireBlock()
  construct(result, name, id)
proc newFlowerBlock*(name: string, id: int32, flowerType: FlowerBlockType): FlowerBlock =
  result = FlowerBlock()
  construct(result, name, id, flowerType)
proc newFlowerPotBlock*(name: string, id: int32): FlowerPotBlock =
  result = FlowerPotBlock()
  construct(result, name, id)
proc newFrostedIceBlock*(name: string, id: int32, packed: bool): FrostedIceBlock =
  result = FrostedIceBlock()
  construct(result, name, id, packed)
proc newFurnaceBlock*(name: string, id: int32, lit: bool): FurnaceBlock =
  result = FurnaceBlock()
  construct(result, name, id, lit)
proc newGlassBlock*(name: string, id: int32, material: Material, a3: bool): GlassBlock =
  result = GlassBlock()
  construct(result, name, id, material, a3)
proc newGlazedTerracottaBlock*(name: string, id: int32): GlazedTerracottaBlock =
  result = GlazedTerracottaBlock()
  construct(result, name, id)
proc newGrassBlock*(name: string, id: int32): GrassBlock =
  result = GrassBlock()
  construct(result, name, id)
proc newGrassPathBlock*(name: string, id: int32): GrassPathBlock =
  result = GrassPathBlock()
  construct(result, name, id)
proc newGravelBlock*(name: string, id: int32): GravelBlock =
  result = GravelBlock()
  construct(result, name, id)
proc newHalfTransparentBlock*(name: string, id: int32, material: Material, a3: bool): HalfTransparentBlock =
  result = HalfTransparentBlock()
  construct(result, name, id, material, a3)
proc newHayBlockBlock*(name: string, id: int32): HayBlockBlock =
  result = HayBlockBlock()
  construct(result, name, id)
proc newHeavyBlock*(name: string, id: int32, material: Material): HeavyBlock =
  result = HeavyBlock()
  construct(result, name, id, material)
proc newHopperBlock*(name: string, id: int32): HopperBlock =
  result = HopperBlock()
  construct(result, name, id)
proc newHugeMushroomBlock*(name: string, id: int32, material: Material, mushroomType: HugeMushroomBlockType): HugeMushroomBlock =
  result = HugeMushroomBlock()
  construct(result, name, id, material, mushroomType)
proc newIceBlock*(name: string, id: int32, packed: bool): IceBlock =
  result = IceBlock()
  construct(result, name, id, packed)
proc newInvisibleBlock*(name: string, id: int32, material: Material): InvisibleBlock =
  result = InvisibleBlock()
  construct(result, name, id, material)
proc newItemFrameBlock*(name: string, id: int32): ItemFrameBlock =
  result = ItemFrameBlock()
  construct(result, name, id)
proc newLadderBlock*(name: string, id: int32): LadderBlock =
  result = LadderBlock()
  construct(result, name, id)
proc newLeafBlock*(name: string, id: int32): LeafBlock =
  result = LeafBlock()
  construct(result, name, id)
proc newLeverBlock*(name: string, id: int32): LeverBlock =
  result = LeverBlock()
  construct(result, name, id)
proc newLightGemBlock*(name: string, id: int32, material: Material): LightGemBlock =
  result = LightGemBlock()
  construct(result, name, id, material)
proc newLiquidBlock*(name: string, id: int32, material: Material): LiquidBlock =
  result = LiquidBlock()
  construct(result, name, id, material)
proc newLiquidBlockDynamic*(name: string, id: int32, material: Material): LiquidBlockDynamic =
  result = LiquidBlockDynamic()
  construct(result, name, id, material)
proc newLiquidBlockStatic*(name: string, id: int32, dynamicId: BlockID, material: Material): LiquidBlockStatic =
  result = LiquidBlockStatic()
  construct(result, name, id, dynamicId, material)
proc newMagmaBlock*(name: string, id: int32): MagmaBlock =
  result = MagmaBlock()
  construct(result, name, id)
proc newMelonBlock*(name: string, id: int32): MelonBlock =
  result = MelonBlock()
  construct(result, name, id)
proc newMetalBlock*(name: string, id: int32): MetalBlock =
  result = MetalBlock()
  construct(result, name, id)
proc newMobSpawnerBlock*(name: string, id: int32): MobSpawnerBlock =
  result = MobSpawnerBlock()
  construct(result, name, id)
proc newMonsterEggBlock*(name: string, id: int32): MonsterEggBlock =
  result = MonsterEggBlock()
  construct(result, name, id)
proc newMultiTextureBlock*(name: string, id: int32, a2: Material): MultiTextureBlock =
  result = MultiTextureBlock()
  construct(result, name, id, a2)
proc newMushroomBlock*(name: string, id: int32): MushroomBlock =
  result = MushroomBlock()
  construct(result, name, id)
proc newMyceliumBlock*(name: string, id: int32): MyceliumBlock =
  result = MyceliumBlock()
  construct(result, name, id)
proc newNetherReactorBlock*(name: string, id: int32, a2: Material): NetherReactorBlock =
  result = NetherReactorBlock()
  construct(result, name, id, a2)
proc newNetherWartBlock*(name: string, id: int32): NetherWartBlock =
  result = NetherWartBlock()
  construct(result, name, id)
proc newNewLeafBlock*(name: string, id: int32): NewLeafBlock =
  result = NewLeafBlock()
  construct(result, name, id)
proc newNewLogBlock*(name: string, id: int32): NewLogBlock =
  result = NewLogBlock()
  construct(result, name, id)
proc newNoteBlock*(name: string, id: int32): NoteBlock =
  result = NoteBlock()
  construct(result, name, id)
proc newObserverBlock*(name: string, id: int32): ObserverBlock =
  result = ObserverBlock()
  construct(result, name, id)
proc newObsidianBlock*(name: string, id: int32, a2: bool): ObsidianBlock =
  result = ObsidianBlock()
  construct(result, name, id, a2)
proc newOldLeafBlock*(name: string, id: int32): OldLeafBlock =
  result = OldLeafBlock()
  construct(result, name, id)
proc newOldLogBlock*(name: string, id: int32): OldLogBlock =
  result = OldLogBlock()
  construct(result, name, id)
proc newOreBlock*(name: string, id: int32): OreBlock =
  result = OreBlock()
  construct(result, name, id)
proc newPistonArmBlock*(name: string, id: int32): PistonArmBlock =
  result = PistonArmBlock()
  construct(result, name, id)
proc newPistonBlock*(name: string, id: int32, a2: PistonBlockType): PistonBlock =
  result = PistonBlock()
  construct(result, name, id, a2)
proc newPodzolBlock*(name: string, id: int32): PodzolBlock =
  result = PodzolBlock()
  construct(result, name, id)
proc newPortalBlock*(name: string, id: int32): PortalBlock =
  result = PortalBlock()
  construct(result, name, id)
proc initPortalShape*(region: BlockSource, pos: BlockPos, axis: int32): PortalShape = construct(result, region, pos, axis)
proc newPotatoBlock*(name: string, id: int32): PotatoBlock =
  result = PotatoBlock()
  construct(result, name, id)
proc newPoweredRailBlock*(name: string, id: int32): PoweredRailBlock =
  result = PoweredRailBlock()
  construct(result, name, id)
proc newPressurePlateBlock*(name: string, id: int32, a2: Material, a3: PressurePlateBlockSensitivity): PressurePlateBlock =
  result = PressurePlateBlock()
  construct(result, name, id, a2, a3)
proc newPrismarineBlock*(name: string, id: int32): PrismarineBlock =
  result = PrismarineBlock()
  construct(result, name, id)
proc newPumpkinBlock*(name: string, id: int32, a2: bool): PumpkinBlock =
  result = PumpkinBlock()
  construct(result, name, id, a2)
proc newQuartzBlockBlock*(name: string, id: int32): QuartzBlockBlock =
  result = QuartzBlockBlock()
  construct(result, name, id)
proc newRailBlock*(name: string, id: int32): RailBlock =
  result = RailBlock()
  construct(result, name, id)
proc newRedstoneBlock*(name: string, id: int32): RedstoneBlock =
  result = RedstoneBlock()
  construct(result, name, id)
proc newRedstoneLampBlock*(name: string, id: int32, a2: bool): RedstoneLampBlock =
  result = RedstoneLampBlock()
  construct(result, name, id, a2)
proc newRedStoneOreBlock*(name: string, id: int32, a2: bool): RedStoneOreBlock =
  result = RedStoneOreBlock()
  construct(result, name, id, a2)
proc newRedstoneTorchBlock*(name: string, id: int32, a2: bool): RedstoneTorchBlock =
  result = RedstoneTorchBlock()
  construct(result, name, id, a2)
proc newRedStoneWireBlock*(name: string, id: int32): RedStoneWireBlock =
  result = RedStoneWireBlock()
  construct(result, name, id)
proc newReedBlock*(name: string, id: int32): ReedBlock =
  result = ReedBlock()
  construct(result, name, id)
proc newRepeaterBlock*(name: string, id: int32, a2: bool): RepeaterBlock =
  result = RepeaterBlock()
  construct(result, name, id, a2)
proc newRotatedPillarBlock*(name: string, id: int32, a2: Material): RotatedPillarBlock =
  result = RotatedPillarBlock()
  construct(result, name, id, a2)
proc newSandBlock*(name: string, id: int32): SandBlock =
  result = SandBlock()
  construct(result, name, id)
proc newSandStoneBlock*(name: string, id: int32): SandStoneBlock =
  result = SandStoneBlock()
  construct(result, name, id)
proc newSapling*(name: string, id: int32): Sapling =
  result = Sapling()
  construct(result, name, id)
proc newSeaLanternBlock*(name: string, id: int32): SeaLanternBlock =
  result = SeaLanternBlock()
  construct(result, name, id)
proc newShulkerBoxBlock*(name: string, id: int32): ShulkerBoxBlock =
  result = ShulkerBoxBlock()
  construct(result, name, id)
proc newSignBlock*(name: string, id: int32, a2: bool): SignBlock =
  result = SignBlock()
  construct(result, name, id, a2)
proc newSkullBlock*(name: string, id: int32): SkullBlock =
  result = SkullBlock()
  construct(result, name, id)
proc newSlabBlock*(name: string, id: int32, a2: bool, a3: Material): SlabBlock =
  result = SlabBlock()
  construct(result, name, id, a2, a3)
proc newSlimeBlock*(name: string, id: int32, a2: Material): SlimeBlock =
  result = SlimeBlock()
  construct(result, name, id, a2)
proc newSnowBlock*(name: string, id: int32): SnowBlock =
  result = SnowBlock()
  construct(result, name, id)
proc newSoulSandBlock*(name: string, id: int32): SoulSandBlock =
  result = SoulSandBlock()
  construct(result, name, id)
proc newSpongeBlock*(name: string, id: int32, a2: Material): SpongeBlock =
  result = SpongeBlock()
  construct(result, name, id, a2)
proc newStairBlock*(name: string, id: int32, a2: Block, a3: int32): StairBlock =
  result = StairBlock()
  construct(result, name, id, a2, a3)
proc newStemBlock*(name: string, id: int32, a2: Block): StemBlock =
  result = StemBlock()
  construct(result, name, id, a2)
proc newStoneBlock*(name: string, id: int32): StoneBlock =
  result = StoneBlock()
  construct(result, name, id)
proc newStoneButtonBlock*(name: string, id: int32): StoneButtonBlock =
  result = StoneButtonBlock()
  construct(result, name, id)
proc newStonecutterBlock*(name: string, id: int32): StonecutterBlock =
  result = StonecutterBlock()
  construct(result, name, id)
proc newStoneSlabBlock*(name: string, id: int32, a2: bool): StoneSlabBlock =
  result = StoneSlabBlock()
  construct(result, name, id, a2)
proc newStoneSlabBlock2*(name: string, id: int32, a2: bool): StoneSlabBlock2 =
  result = StoneSlabBlock2()
  construct(result, name, id, a2)
proc newTallGrass*(name: string, id: int32): TallGrass =
  result = TallGrass()
  construct(result, name, id)
proc newThinFenceBlock*(name: string, id: int32, a2: Material, a3: bool): ThinFenceBlock =
  result = ThinFenceBlock()
  construct(result, name, id, a2, a3)
proc newTntBlock*(name: string, id: int32): TntBlock =
  result = TntBlock()
  construct(result, name, id)
proc newTopSnowBlock*(name: string, id: int32): TopSnowBlock =
  result = TopSnowBlock()
  construct(result, name, id)
proc newTorchBlock*(name: string, id: int32): TorchBlock =
  result = TorchBlock()
  construct(result, name, id)
proc newTransparentBlock*(name: string, id: int32, a2: Material, a3: bool): TransparentBlock =
  result = TransparentBlock()
  construct(result, name, id, a2, a3)
proc newTrapDoorBlock*(name: string, id: int32, a2: Material): TrapDoorBlock =
  result = TrapDoorBlock()
  construct(result, name, id, a2)
proc newTripWireBlock*(name: string, id: int32): TripWireBlock =
  result = TripWireBlock()
  construct(result, name, id)
proc newTripWireHookBlock*(name: string, id: int32): TripWireHookBlock =
  result = TripWireHookBlock()
  construct(result, name, id)
proc newVineBlock*(name: string, id: int32): VineBlock =
  result = VineBlock()
  construct(result, name, id)
proc newWallBlock*(name: string, id: int32, a2: Material): WallBlock =
  result = WallBlock()
  construct(result, name, id, a2)
proc newWallBlock*(name: string, id: int32, a2: Block): WallBlock =
  result = WallBlock()
  construct(result, name, id, a2)
proc newWaterlilyBlock*(name: string, id: int32): WaterlilyBlock =
  result = WaterlilyBlock()
  construct(result, name, id)
proc newWebBlock*(name: string, id: int32): WebBlock =
  result = WebBlock()
  construct(result, name, id)
proc newWeightedPressurePlateBlock*(name: string, id: int32, a2: Material, a3: int32): WeightedPressurePlateBlock =
  result = WeightedPressurePlateBlock()
  construct(result, name, id, a2, a3)
proc newWoodBlock*(name: string, id: int32): WoodBlock =
  result = WoodBlock()
  construct(result, name, id)
proc newWoodButtonBlock*(name: string, id: int32): WoodButtonBlock =
  result = WoodButtonBlock()
  construct(result, name, id)
proc newWoodSlabBlockItem*(name: string, id: int32): WoodSlabBlockItem =
  result = WoodSlabBlockItem()
  construct(result, name, id)
proc newWoodSlabBlock*(name: string, id: int32, a2: bool): WoodSlabBlock =
  result = WoodSlabBlock()
  construct(result, name, id, a2)
proc newWoolCarpetBlock*(name: string, id: int32): WoolCarpetBlock =
  result = WoolCarpetBlock()
  construct(result, name, id)
proc newWorkbenchBlock*(name: string, id: int32): WorkbenchBlock =
  result = WorkbenchBlock()
  construct(result, name, id)
proc initPatternEntry*(blockId: BlockID, predicate: proc (a0: BlockSource, a1: BlockPos, a2: BlockID): bool {.closure, raises: [].}): PatternEntry = construct(result, blockId, predicate)
proc newBlockPatternBuilder*(region: BlockSource): BlockPatternBuilder =
  result = BlockPatternBuilder()
  construct(result, region)
proc initBlockPos*(v: Vec3): BlockPos = construct(result, v)
proc initBlockPos*(x: float32, y: float32, z: float32): BlockPos = construct(result, x, y, z)
proc initBlockPos*(cp: ChunkPos, y: int32): BlockPos = construct(result, cp, y)
proc initBlockPosIterator*(a: BlockPos, b: BlockPos): BlockPosIterator = construct(result, a, b)
proc newBlockSource*(level: Level, dimension: Dimension, source: ChunkSource, publicSource: bool, allowUnpopulatedChunks: bool): BlockSource =
  result = BlockSource()
  construct(result, level, dimension, source, publicSource, allowUnpopulatedChunks)
proc initBlockTickingQueueBlockTick*(pos: BlockPos, id: BlockID, tick: Tick, priority: int32): BlockTickingQueueBlockTick = construct(result, pos, id, tick, priority)
proc newChunkSource*(dimension: Dimension, side: int32): ChunkSource =
  result = ChunkSource()
  construct(result, dimension, side)
proc newChunkSource*(parent: ChunkSource): ChunkSource =
  result = ChunkSource()
  construct(result, parent)
proc newChunkViewSource*(parent: ChunkSource, mode: ChunkSourceLoadMode): ChunkViewSource =
  result = ChunkViewSource()
  construct(result, parent, mode)
proc newEmptyChunkSource*(dimension: Dimension): EmptyChunkSource =
  result = EmptyChunkSource()
  construct(result, dimension)
proc newLevelChunk*(dimension: Dimension, pos: ChunkPos, readOnly: bool): LevelChunk =
  result = LevelChunk()
  construct(result, dimension, pos, readOnly)
proc newNetworkChunkSource*(dimension: Dimension): NetworkChunkSource =
  result = NetworkChunkSource()
  construct(result, dimension)
proc newPlayerChunkSource*(player: Player, mainSource: ChunkSource, radius: int32, chunkCallback: proc (a0: LevelChunk) {.closure, raises: [].}): PlayerChunkSource =
  result = PlayerChunkSource()
  construct(result, player, mainSource, radius, chunkCallback)
proc initPostprocessingManager*(): PostprocessingManager = construct(result)
proc initPostprocessingManagerOwns*(pos: ChunkPos): PostprocessingManagerOwns = construct(result, pos)
proc initPostprocessingManagerOwns*(): PostprocessingManagerOwns = construct(result)
proc initSubChunk*(maxSkyLight: bool, fullyLit: bool): SubChunk = construct(result, maxSkyLight, fullyLit)
proc initSubChunkRelighter*(source: BlockSource, subChunkIndex: uint32, chunkPos: ChunkPos, a3: bool, a4: bool): SubChunkRelighter = construct(result, source, subChunkIndex, chunkPos, a3, a4)
proc initChunkBlockPos*(pos: BlockPos): ChunkBlockPos = construct(result, pos)
proc initChunkPos*(pos: BlockPos): ChunkPos = construct(result, pos)
proc initChunkPos*(v: Vec3): ChunkPos = construct(result, v)
proc newDimension*(level: Level, id: DimensionId, height: int16): Dimension =
  result = Dimension()
  construct(result, level, id, height)
proc initEndDragonFight*(region: BlockSource): EndDragonFight = construct(result, region)
proc newTheEndDimension*(level: Level): TheEndDimension =
  result = TheEndDimension()
  construct(result, level)
proc newHellDimension*(level: Level): HellDimension =
  result = HellDimension()
  construct(result, level)
proc newNormalDimension*(level: Level): NormalDimension =
  result = NormalDimension()
  construct(result, level)
proc initExplosion*(region: BlockSource, source: Entity, pos: Vec3, radius: float32, a4: bool): Explosion = construct(result, region, source, pos, radius, a4)
proc newLevel*(soundPlayer: SoundPlayer, levelStorage: LevelStorage, levelName: string, settings: LevelSettings, isClientSide: bool, eventing: MinecraftEventing, resourcePackManager: ResourcePackManager, structureManager: var StructureManager): Level =
  result = Level()
  construct(result, soundPlayer, levelStorage, levelName, settings, isClientSide, eventing, resourcePackManager, structureManager)
proc newPlayerListPacket*(uuid: MceUUID): PlayerListPacket =
  result = PlayerListPacket()
  construct(result, uuid)
proc initLevelArchiver*(filePathManager: ptr FilePathManager, resourcePackRepository: ResourcePackRepository, messageCallback: proc (a0: string) {.closure, raises: [].}): LevelArchiver = construct(result, filePathManager, resourcePackRepository, messageCallback)
proc initZipUtilsZipSettings*(other: ZipUtilsZipSettings): ZipUtilsZipSettings = construct(result, other)
proc newBirchFeature*(placer: Entity, superBirch: bool): BirchFeature =
  result = BirchFeature()
  construct(result, placer, superBirch)
proc newBlockBlobFeature*(blockId: BlockID, radius: int32): BlockBlobFeature =
  result = BlockBlobFeature()
  construct(result, blockId, radius)
proc newClayFeature*(radius: int32): ClayFeature =
  result = ClayFeature()
  construct(result, radius)
proc newEndPodiumFeature*(active: bool): EndPodiumFeature =
  result = EndPodiumFeature()
  construct(result, active)
proc initFancyTreeFeatureFoliageCoords*(pos: BlockPos, branchBase: int32): FancyTreeFeatureFoliageCoords = construct(result, pos, branchBase)
proc newFancyTreeFeature*(placer: Entity): FancyTreeFeature =
  result = FancyTreeFeature()
  construct(result, placer)
proc newFeature*(placer: Entity): Feature =
  result = Feature()
  construct(result, placer)
proc newFlowerFeature*(blockId: BlockID): FlowerFeature =
  result = FlowerFeature()
  construct(result, blockId)
proc newGroundBushFeature*(trunkType: int32, leafType: int32): GroundBushFeature =
  result = GroundBushFeature()
  construct(result, trunkType, leafType)
proc newHugeMushroomFeature*(): HugeMushroomFeature =
  result = HugeMushroomFeature()
  construct(result)
proc newHugeMushroomFeature*(forcedType: int32): HugeMushroomFeature =
  result = HugeMushroomFeature()
  construct(result, forcedType)
proc newIcePatchFeature*(radius: int32): IcePatchFeature =
  result = IcePatchFeature()
  construct(result, radius)
proc newJungleTreeFeature*(placer: Entity): JungleTreeFeature =
  result = JungleTreeFeature()
  construct(result, placer)
proc newMegaJungleTreeFeature*(placer: Entity, baseHeight: int32, heightInterval: int32, trunkType: int32, leafType: int32): MegaJungleTreeFeature =
  result = MegaJungleTreeFeature()
  construct(result, placer, baseHeight, heightInterval, trunkType, leafType)
proc newMegaPineTreeFeature*(placer: Entity, isSpruce: bool): MegaPineTreeFeature =
  result = MegaPineTreeFeature()
  construct(result, placer, isSpruce)
proc newMegaTreeFeature*(placer: Entity, baseHeight: int32, heightInterval: int32, trunkType: int32, leafType: int32): MegaTreeFeature =
  result = MegaTreeFeature()
  construct(result, placer, baseHeight, heightInterval, trunkType, leafType)
proc newOreFeature*(blockId: BlockID, count: int32): OreFeature =
  result = OreFeature()
  construct(result, blockId, count)
proc newOreFeature*(blockId: BlockID, blockData: uint8, count: int32): OreFeature =
  result = OreFeature()
  construct(result, blockId, blockData, count)
proc newPineFeature*(placer: Entity): PineFeature =
  result = PineFeature()
  construct(result, placer)
proc newRoofTreeFeature*(placer: Entity): RoofTreeFeature =
  result = RoofTreeFeature()
  construct(result, placer)
proc newSandFeature*(blockId: BlockID, radius: int32): SandFeature =
  result = SandFeature()
  construct(result, blockId, radius)
proc newSavannaTreeFeature*(placer: Entity): SavannaTreeFeature =
  result = SavannaTreeFeature()
  construct(result, placer)
proc initSpikeFeatureEndSpike*(centerX: int32, centerZ: int32, radius: int32, height: int32, guarded: bool): SpikeFeatureEndSpike = construct(result, centerX, centerZ, radius, height, guarded)
proc newSpikeFeature*(spike: ptr SpikeFeatureEndSpike): SpikeFeature =
  result = SpikeFeature()
  construct(result, spike)
proc newSpringFeature*(blockId: BlockID): SpringFeature =
  result = SpringFeature()
  construct(result, blockId)
proc newSpruceFeature*(placer: Entity): SpruceFeature =
  result = SpruceFeature()
  construct(result, placer)
proc newSwampTreeFeature*(): SwampTreeFeature =
  result = SwampTreeFeature()
  construct(result)
proc newTallGrassFeature*(blockId: BlockID, blockData: uint8): TallGrassFeature =
  result = TallGrassFeature()
  construct(result, blockId, blockData)
proc newTreeFeature*(placer: Entity, trunkType: int32, leafType: int32, jungleFeatures: bool): TreeFeature =
  result = TreeFeature()
  construct(result, placer, trunkType, leafType, jungleFeatures)
proc newFlatLevelSource*(dimension: Dimension, layers: string): FlatLevelSource =
  result = FlatLevelSource()
  construct(result, dimension, layers)
proc initStructureManager*(): StructureManager = construct(result)
proc newStructureTemplate*(): StructureTemplate =
  result = StructureTemplate()
  construct(result)
proc newStructureTemplate*(other: StructureTemplate): StructureTemplate =
  result = StructureTemplate()
  construct(result, other)
proc initStructureBlockInfo*(pos: BlockPos, tag: CompoundTag, blk: FullBlock): StructureBlockInfo = construct(result, pos, tag, blk)
proc initStructureBlockInfo*(other: StructureBlockInfo): StructureBlockInfo = construct(result, other)
proc initStructureEntityInfo*(pos: Vec3, blockPos: BlockPos, tag: CompoundTag): StructureEntityInfo = construct(result, pos, blockPos, tag)
proc initStructureEntityInfo*(other: StructureEntityInfo): StructureEntityInfo = construct(result, other)
proc initBlockPalette*(): BlockPalette = construct(result)
proc initStructureSettings*(): StructureSettings = construct(result)
proc initStructureSettings*(mirror: Mirror, rotation: Rotation, ignoreEntities: bool, ignoreBlock: Block, box: BoundingBox): StructureSettings = construct(result, mirror, rotation, ignoreEntities, ignoreBlock, box)
proc initBlockPlacementProcessor*(settings: StructureSettings): BlockPlacementProcessor = construct(result, settings)
proc initPerlinSimplexNoise*(seed: uint32, levels: int32): PerlinSimplexNoise = construct(result, seed, levels)
proc initPerlinSimplexNoise*(random: var Random, levels: int32): PerlinSimplexNoise = construct(result, random, levels)
proc initSimplexNoise*(random: var Random): SimplexNoise = construct(result, random)
proc newEndGatewayChunkSource*(parent: ChunkSource, entryPos: BlockPos, exitOrigin: BlockPos, radius: int32): EndGatewayChunkSource =
  result = EndGatewayChunkSource()
  construct(result, parent, entryPos, exitOrigin, radius)
proc newHellRandomLevelSource*(dimension: Dimension, seed: uint32): HellRandomLevelSource =
  result = HellRandomLevelSource()
  construct(result, dimension, seed)
proc newLargeFeature*(): LargeFeature =
  result = LargeFeature()
  construct(result)
proc newRandomLevelSource*(dimension: Dimension, seed: uint32, legacyDevice: bool): RandomLevelSource =
  result = RandomLevelSource()
  construct(result, dimension, seed, legacyDevice)
proc newTheEndRandomLevelSource*(dimension: Dimension, seed: uint32): TheEndRandomLevelSource =
  result = TheEndRandomLevelSource()
  construct(result, dimension, seed)
proc initLevelSettings*(): LevelSettings = construct(result)
proc initLevelSettings*(levelData: LevelData, dimension: DimensionId): LevelSettings = construct(result, levelData, dimension)
proc initLevelSettings*(seed: uint32, gameType: GameType, difficulty: Difficulty, dimension: DimensionId, generator: GeneratorType, defaultSpawn: BlockPos, achievementsDisabled: bool, time: int32, eduWorld: bool, rainLevel: float32, lightningLevel: float32, multiplayerGame: bool, lanBroadcast: bool, xblBroadcast: bool, commandsEnabled: bool, texturepacksRequired: bool, gameRules: GameRules): LevelSettings = construct(result, seed, gameType, difficulty, dimension, generator, defaultSpawn, achievementsDisabled, time, eduWorld, rainLevel, lightningLevel, multiplayerGame, lanBroadcast, xblBroadcast, commandsEnabled, texturepacksRequired, gameRules)
proc newMaterial*(materialType: MaterialType, settings: MaterialSettings, translucency: float32): Material =
  result = Material()
  construct(result, materialType, settings, translucency)
proc initBinaryHeap*(): BinaryHeap = construct(result)
proc initNode*(pos: BlockPos): Node = construct(result, pos)
proc initNode*(other: Node): Node = construct(result, other)
proc newPath*(nodes: seq[ptr Node]): Path =
  result = Path()
  construct(result, nodes)
proc initPathFinder*(region: BlockSource, b0: bool, b1: bool, b2: bool, b3: bool, b4: bool): PathFinder = construct(result, region, b0, b1, b2, b3, b4)
proc initPortalRecord*(pos: BlockPos): PortalRecord = construct(result, pos)
proc initPortalRecord*(pos: BlockPos, span: int32, xa: int32, za: int32): PortalRecord = construct(result, pos, span, xa, za)
proc newPortalForcer*(level: Level): PortalForcer =
  result = PortalForcer()
  construct(result, level)
proc initRuntimeLightingManager*(dimension: Dimension): RuntimeLightingManager = construct(result, dimension)
proc initMapDecoration*(): MapDecoration = construct(result)
proc initMapDecoration*(img: MapDecorationType, x: int8, y: int8, rot: int8, label: string, color: Color): MapDecoration = construct(result, img, x, y, rot, label, color)
proc newMapItemSavedData*(mapId: EntityUniqueID): MapItemSavedData =
  result = MapItemSavedData()
  construct(result, mapId)
proc newMapItemSavedDataTrackedMapEntity*(id: MapItemSavedDataTrackedMapEntityUniqueId, region: BlockSource): MapItemSavedDataTrackedMapEntity =
  result = MapItemSavedDataTrackedMapEntity()
  construct(result, id, region)
proc initSeasons*(dimension: Dimension): Seasons = construct(result, dimension)
proc initSpawner*(level: Level, definitions: EntityDefinitionGroup): Spawner = construct(result, level, definitions)
proc newExternalFileLevelStorageSource*(filePathManager: ptr FilePathManager): ExternalFileLevelStorageSource =
  result = ExternalFileLevelStorageSource()
  construct(result, filePathManager)
proc initGameRule*(): GameRule = construct(result)
proc initGameRule*(value: bool, syncToClients: bool, save: bool): GameRule = construct(result, value, syncToClients, save)
proc initGameRule*(value: int32, syncToClients: bool, save: bool): GameRule = construct(result, value, syncToClients, save)
proc initGameRule*(value: float32, syncToClients: bool, save: bool): GameRule = construct(result, value, syncToClients, save)
proc initGameRules*(): GameRules = construct(result)
proc initAdventureSettings*(): AdventureSettings = construct(result)
proc newLevelData*(): LevelData =
  result = LevelData()
  construct(result)
proc newLevelData*(settings: LevelSettings, levelName: string, generator: GeneratorType, spawn: BlockPos, achievementsDisabled: bool, eduLevel: bool, rainLevel: float32, lightningLevel: float32): LevelData =
  result = LevelData()
  construct(result, settings, levelName, generator, spawn, achievementsDisabled, eduLevel, rainLevel, lightningLevel)
proc newLevelData*(tag: CompoundTag): LevelData =
  result = LevelData()
  construct(result, tag)
proc newLevelData*(other: LevelData): LevelData =
  result = LevelData()
  construct(result, other)
proc initLevelSummary*(): LevelSummary = construct(result)
proc initLevelSummary*(id: string, name: string, lastPlayed: int32, gameType: GameType, difficulty: Difficulty, seed: int32, networkVersion: int32, sizeOnDisk: uint64, a8: bool, a9: bool, a10: bool, a11: bool, eduLevel: bool, storageVersion: StorageVersion, a14: string, a15: string): LevelSummary = construct(result, id, name, lastPlayed, gameType, difficulty, seed, networkVersion, sizeOnDisk, a8, a9, a10, a11, eduLevel, storageVersion, a14, a15)
proc initLevelSummary*(levelData: LevelData, id: string): LevelSummary = construct(result, levelData, id)
proc newLootTable*(dir: string): LootTable =
  result = LootTable()
  construct(result, dir)
proc initLootTableContext*(luck: float32, level: Level, thisEntity: Entity, killerPlayer: Player, deathSource: EntityDamageSource): LootTableContext = construct(result, luck, level, thisEntity, killerPlayer, deathSource)
proc initLootTableContextBuilder*(level: Level): LootTableContextBuilder = construct(result, level)
proc newSavedDataStorage*(levelStorage: LevelStorage): SavedDataStorage =
  result = SavedDataStorage()
  construct(result, levelStorage)
proc initTickNextTickData*(pos: BlockPos, blockId: BlockID, tick: Tick, priorityOffset: int32): TickNextTickData = construct(result, pos, blockId, tick, priorityOffset)
proc newWeather*(dimension: Dimension): Weather =
  result = Weather()
  construct(result, dimension)
proc newMinecraft*(app: IMinecraftApp, gameCallbacks: GameCallbacks, skinInfoFactory: var SkinInfoFactory, soundPlayer: SoundPlayer, api: MinecraftApiApi, whitelist: var Whitelist, opsList: var OpsList, filePathManager: ptr FilePathManager, maxPlayerIdleTime: int64, eventing: MinecraftEventing): Minecraft =
  result = Minecraft()
  construct(result, app, gameCallbacks, skinInfoFactory, soundPlayer, api, whitelist, opsList, filePathManager, maxPlayerIdleTime, eventing)
proc initAABB*(): AABB = construct(result)
proc initAABB*(x0: float32, y0: float32, z0: float32, x1: float32, y1: float32, z1: float32): AABB = construct(result, x0, y0, z0, x1, y1, z1)
proc initAABB*(min: Vec3, max: Vec3): AABB = construct(result, min, max)
proc initAABB*(min: Vec3, size: float32): AABB = construct(result, min, size)
proc initHitResult*(pos: Vec3): HitResult = construct(result, pos)
proc initHitResult*(): HitResult = construct(result)
proc initHitResult*(blockPos: BlockPos, face: int8, pos: Vec3): HitResult = construct(result, blockPos, face, pos)
proc initHitResult*(entity: Entity): HitResult = construct(result, entity)
proc initHitResult*(other: HitResult): HitResult = construct(result, other)
proc initHitResult*(entity: Entity, pos: Vec3): HitResult = construct(result, entity, pos)
proc initRopeParams*(): RopeParams = construct(result)
proc initRopeParams*(startPin: Vec3, endPin: Vec3, a2: float32): RopeParams = construct(result, startPin, endPin, a2)
proc initRopePoint*(pos: Vec3): RopePoint = construct(result, pos)
proc initRopePointsRef*(points: var RopePoints, mutex: pointer): RopePointsRef = construct(result, points, mutex)
proc initVec3*(pos: BlockPos): Vec3 = construct(result, pos)
proc initVec3*(pos: Pos): Vec3 = construct(result, pos)
proc initCircuitSceneGraph*(): CircuitSceneGraph = construct(result)
proc initCircuitSceneGraphPendingEntry*(other: var CircuitSceneGraphPendingEntry): CircuitSceneGraphPendingEntry = construct(result, other)
proc initCircuitSceneGraphPendingEntry*(pos: BlockPos, component: BaseCircuitComponent): CircuitSceneGraphPendingEntry = construct(result, pos, component)
proc initCircuitSystem*(): CircuitSystem = construct(result)
proc newBaseCircuitComponent*(): BaseCircuitComponent =
  result = BaseCircuitComponent()
  construct(result)
proc newComparatorCapacitor*(): ComparatorCapacitor =
  result = ComparatorCapacitor()
  construct(result)
proc newConsumerComponent*(): ConsumerComponent =
  result = ConsumerComponent()
  construct(result)
proc newPistonConsumer*(): PistonConsumer =
  result = PistonConsumer()
  construct(result)
proc newPoweredBlockComponent*(connections: uint8): PoweredBlockComponent =
  result = PoweredBlockComponent()
  construct(result, connections)
proc newProducerComponent*(): ProducerComponent =
  result = ProducerComponent()
  construct(result)
proc newPulseCapacitor*(): PulseCapacitor =
  result = PulseCapacitor()
  construct(result)
proc newRedstoneTorchCapacitor*(): RedstoneTorchCapacitor =
  result = RedstoneTorchCapacitor()
  construct(result)
proc newRepeaterCapacitor*(): RepeaterCapacitor =
  result = RepeaterCapacitor()
  construct(result)
proc newTransporterComponent*(): TransporterComponent =
  result = TransporterComponent()
  construct(result)
proc initGameVersion*(major: uint32, minor: uint32, patch: uint32, revision: uint32): GameVersion = construct(result, major, minor, patch, revision)
proc initGameVersion*(tag: ListTag): GameVersion = construct(result, tag)
proc initGameVersion*(): GameVersion = construct(result)
proc newByteArrayTag*(name: string): ByteArrayTag =
  result = ByteArrayTag()
  construct(result, name)
proc newByteArrayTag*(name: string, data: TagMemoryChunk): ByteArrayTag =
  result = ByteArrayTag()
  construct(result, name, data)
proc newByteTag*(name: string): ByteTag =
  result = ByteTag()
  construct(result, name)
proc newByteTag*(name: string, data: uint8): ByteTag =
  result = ByteTag()
  construct(result, name, data)
proc newIntArrayTag*(name: string): IntArrayTag =
  result = IntArrayTag()
  construct(result, name)
proc newIntArrayTag*(name: string, data: TagMemoryChunk): IntArrayTag =
  result = IntArrayTag()
  construct(result, name, data)
proc newListTag*(): ListTag =
  result = ListTag()
  construct(result)
proc newListTag*(name: string): ListTag =
  result = ListTag()
  construct(result, name)
proc newBatchedNetworkPeer*(peer: NetworkPeer): BatchedNetworkPeer =
  result = BatchedNetworkPeer()
  construct(result, peer)
proc newCompressedNetworkPeer*(peer: NetworkPeer): CompressedNetworkPeer =
  result = CompressedNetworkPeer()
  construct(result, peer)
proc newLocalConnector*(callbacks: NetworkHandler, localId: NetworkIdentifier): LocalConnector =
  result = LocalConnector()
  construct(result, callbacks, localId)
proc newLoopbackPacketSender*(network: NetworkHandler): LoopbackPacketSender =
  result = LoopbackPacketSender()
  construct(result, network)
proc newNetworkStatistics*(network: NetworkHandler): NetworkStatistics =
  result = NetworkStatistics()
  construct(result, network)
proc initPlayerListEntry*(player: Player): PlayerListEntry = construct(result, player)
proc initBackgroundTask*(groupState: ref TaskGroupState, task: proc (): bool {.closure, raises: [].}, callback: proc () {.closure, raises: [].}, priority: int32, backDownCount: int32): BackgroundTask = construct(result, groupState, task, callback, priority, backDownCount)
proc initBackgroundTask*(other: BackgroundTask): BackgroundTask = construct(result, other)
proc initBackgroundTask*(): BackgroundTask = construct(result)
proc newDirectoryPackAccessStrategy*(location: ResourceLocation, recurse: bool): DirectoryPackAccessStrategy =
  result = DirectoryPackAccessStrategy()
  construct(result, location, recurse)
proc newDirectoryPackWithEncryptionAccessStrategy*(location: ResourceLocation): DirectoryPackWithEncryptionAccessStrategy =
  result = DirectoryPackWithEncryptionAccessStrategy()
  construct(result, location)
proc newCommand*(name: string, permissionLevel: CommandPermissionLevel, description: string): Command =
  result = Command()
  construct(result, name, permissionLevel, description)
proc newCommand*(other: Command, version: uint8): Command =
  result = Command()
  construct(result, other, version)
proc initCommandParameter*(name: string, kind: CommandParameterType, optional: bool, targetData: TargetParamData, unkc: string): CommandParameter = construct(result, name, kind, optional, targetData, unkc)
proc initCommandCoordinator*(minecraft: Minecraft): CommandCoordinator = construct(result, minecraft)
proc newIFileChunkDownloader*(): IFileChunkDownloader =
  result = IFileChunkDownloader()
  construct(result)
proc initUniqueLock*(mutex: var SharedMutex): UniqueLock = construct(result, mutex)
proc initSharedLock*(mutex: var SharedMutex): SharedLock = construct(result, mutex)
proc newMultiplyValueAmplifier*(factor: float32): MultiplyValueAmplifier =
  result = MultiplyValueAmplifier()
  construct(result, factor)
proc newShiftedValueAmplifier*(base: int32, factor: float32): ShiftedValueAmplifier =
  result = ShiftedValueAmplifier()
  construct(result, base, factor)
proc newShiftedDurationAmplifier*(interval: int32): ShiftedDurationAmplifier =
  result = ShiftedDurationAmplifier()
  construct(result, interval)
proc newExhaustionAttributeDelegate*(instance: AttributeInstance): ExhaustionAttributeDelegate =
  result = ExhaustionAttributeDelegate()
  construct(result, instance)
proc newHealthAttributeDelegate*(instance: AttributeInstance, mob: Mob): HealthAttributeDelegate =
  result = HealthAttributeDelegate()
  construct(result, instance, mob)
proc newHungerAttributeDelegate*(instance: AttributeInstance, player: Player): HungerAttributeDelegate =
  result = HungerAttributeDelegate()
  construct(result, instance, player)
proc newAnvilResultContainerController*(model: ContainerModel): AnvilResultContainerController =
  result = AnvilResultContainerController()
  construct(result, model)
proc newArmorContainerController*(model: ContainerModel): ArmorContainerController =
  result = ArmorContainerController()
  construct(result, model)
proc newBeaconPaymentContainerController*(model: ContainerModel): BeaconPaymentContainerController =
  result = BeaconPaymentContainerController()
  construct(result, model)
proc newBrewingStandInputContainerController*(model: ContainerModel): BrewingStandInputContainerController =
  result = BrewingStandInputContainerController()
  construct(result, model)
proc newBrewingStandResultContainerController*(model: ContainerModel): BrewingStandResultContainerController =
  result = BrewingStandResultContainerController()
  construct(result, model)
proc newCraftingOutputContainerController*(model: ContainerModel): CraftingOutputContainerController =
  result = CraftingOutputContainerController()
  construct(result, model)
proc newEnchantingInputContainerController*(model: ContainerModel): EnchantingInputContainerController =
  result = EnchantingInputContainerController()
  construct(result, model)
proc newEnchantingMaterialContainerController*(model: ContainerModel): EnchantingMaterialContainerController =
  result = EnchantingMaterialContainerController()
  construct(result, model)
proc newFurnaceFuelContainerController*(model: ContainerModel): FurnaceFuelContainerController =
  result = FurnaceFuelContainerController()
  construct(result, model)
proc newFurnaceInputContainerController*(model: ContainerModel): FurnaceInputContainerController =
  result = FurnaceInputContainerController()
  construct(result, model)
proc newFurnaceResultContainerController*(model: ContainerModel): FurnaceResultContainerController =
  result = FurnaceResultContainerController()
  construct(result, model)
proc newHorseEquipContainerController*(model: ContainerModel): HorseEquipContainerController =
  result = HorseEquipContainerController()
  construct(result, model)
proc newOffhandContainerController*(model: ContainerModel): OffhandContainerController =
  result = OffhandContainerController()
  construct(result, model)
proc newShulkerBoxContainerController*(model: ContainerModel): ShulkerBoxContainerController =
  result = ShulkerBoxContainerController()
  construct(result, model)
proc newTradeIngredientContainerController*(model: ContainerModel): TradeIngredientContainerController =
  result = TradeIngredientContainerController()
  construct(result, model)
proc newTradeResultContainerController*(model: ContainerModel): TradeResultContainerController =
  result = TradeResultContainerController()
  construct(result, model)
proc newAbsorptionMobEffect*(id: int32, resourceName: string, descriptionId: string, harmful: bool, color: int32, icon: int32): AbsorptionMobEffect =
  result = AbsorptionMobEffect()
  construct(result, id, resourceName, descriptionId, harmful, color, icon)
proc newAttackDamageMobEffect*(id: int32, resourceName: string, descriptionId: string, harmful: bool, color: int32, icon: int32): AttackDamageMobEffect =
  result = AttackDamageMobEffect()
  construct(result, id, resourceName, descriptionId, harmful, color, icon)
proc initActionQueue*(): ActionQueue = construct(result)
proc newDynamicJumpControl*(mob: Mob): DynamicJumpControl =
  result = DynamicJumpControl()
  construct(result, mob)
proc newHopMoveControl*(mob: Mob): HopMoveControl =
  result = HopMoveControl()
  construct(result, mob)
proc newJumpControl*(mob: Mob): JumpControl =
  result = JumpControl()
  construct(result, mob)
proc initJumpInfo*(speedModifier: float32, jumpPower: float32, jumpDelay: int32, jumpDuration: int32): JumpInfo = construct(result, speedModifier, jumpPower, jumpDelay, jumpDuration)
proc newShulkerBodyControl*(mob: Mob): ShulkerBodyControl =
  result = ShulkerBodyControl()
  construct(result, mob)
proc newSlimeMoveControl*(mob: Mob): SlimeMoveControl =
  result = SlimeMoveControl()
  construct(result, mob)
proc newSwimMoveControl*(mob: Mob): SwimMoveControl =
  result = SwimMoveControl()
  construct(result, mob)
proc newVexMoveControl*(mob: Mob): VexMoveControl =
  result = VexMoveControl()
  construct(result, mob)
proc newGoal*(): Goal =
  result = Goal()
  construct(result)
proc initGoalSelectorInternalGoal*(priority: int32, goal: Goal): GoalSelectorInternalGoal = construct(result, priority, goal)
proc initGoalSelectorInternalGoal*(other: var GoalSelectorInternalGoal): GoalSelectorInternalGoal = construct(result, other)
proc newGuardianAttackGoal*(guardian: Guardian): GuardianAttackGoal =
  result = GuardianAttackGoal()
  construct(result, guardian)
proc newHarvestFarmBlockGoal*(mob: Mob, speed: float32): HarvestFarmBlockGoal =
  result = HarvestFarmBlockGoal()
  construct(result, mob, speed)
proc newLeapAtTargetGoal*(mob: Mob, yd: float32, mustBeOnGround: bool): LeapAtTargetGoal =
  result = LeapAtTargetGoal()
  construct(result, mob, yd, mustBeOnGround)
proc newLookAtEntityGoal*(mob: Mob, filter: DefinitionFilter, lookDistance: float32, probability: float32, minLookTime: int32, maxLookTime: int32, angleOfViewX: int32, angleOfViewY: int32): LookAtEntityGoal =
  result = LookAtEntityGoal()
  construct(result, mob, filter, lookDistance, probability, minLookTime, maxLookTime, angleOfViewX, angleOfViewY)
proc newLookAtTradingPlayerGoal*(mob: Mob, filter: DefinitionFilter, lookDistance: float32, probability: float32, minLookTime: int32, maxLookTime: int32, angleOfViewX: int32, angleOfViewY: int32): LookAtTradingPlayerGoal =
  result = LookAtTradingPlayerGoal()
  construct(result, mob, filter, lookDistance, probability, minLookTime, maxLookTime, angleOfViewX, angleOfViewY)
proc newMakeLoveGoal*(villager: Villager): MakeLoveGoal =
  result = MakeLoveGoal()
  construct(result, villager)
proc newReceiveLoveGoal*(villager: Villager): ReceiveLoveGoal =
  result = ReceiveLoveGoal()
  construct(result, villager)
proc newMeleeAttackGoal*(mob: Mob, speed: float32, trackTarget: bool, attackTypes: EntityCategory, a4: int32, a5: float32): MeleeAttackGoal =
  result = MeleeAttackGoal()
  construct(result, mob, speed, trackTarget, attackTypes, a4, a5)
proc newMountPathingGoal*(mob: Mob, speed: float32, targetDist: float32, trackTarget: bool): MountPathingGoal =
  result = MountPathingGoal()
  construct(result, mob, speed, targetDist, trackTarget)
proc newMoveIndoorsGoal*(villager: Villager, speed: float32): MoveIndoorsGoal =
  result = MoveIndoorsGoal()
  construct(result, villager, speed)
proc newMoveThroughVillageGoal*(mob: Mob, speed: float32, onlyAtNight: bool): MoveThroughVillageGoal =
  result = MoveThroughVillageGoal()
  construct(result, mob, speed, onlyAtNight)
proc newMoveToBlockGoal*(mob: Mob, speed: float32, searchRange: int32, goalDist: float32): MoveToBlockGoal =
  result = MoveToBlockGoal()
  construct(result, mob, speed, searchRange, goalDist)
proc newMoveTowardsRestrictionGoal*(mob: Mob, speed: float32): MoveTowardsRestrictionGoal =
  result = MoveTowardsRestrictionGoal()
  construct(result, mob, speed)
proc newMoveTowardsTargetGoal*(mob: Mob, speed: float32, within: float32): MoveTowardsTargetGoal =
  result = MoveTowardsTargetGoal()
  construct(result, mob, speed, within)
proc newOcelotAttackGoal*(mob: Mob, a1: float32, a2: float32, a3: float32): OcelotAttackGoal =
  result = OcelotAttackGoal()
  construct(result, mob, a1, a2, a3)
proc newOcelotSitOnBlockGoal*(mob: Mob, speed: float32): OcelotSitOnBlockGoal =
  result = OcelotSitOnBlockGoal()
  construct(result, mob, speed)
proc newOfferFlowerGoal*(golem: IronGolem): OfferFlowerGoal =
  result = OfferFlowerGoal()
  construct(result, golem)
proc newOpenDoorGoal*(mob: Mob, closeDoor: bool): OpenDoorGoal =
  result = OpenDoorGoal()
  construct(result, mob, closeDoor)
proc newOwnerHurtByTargetGoal*(mob: Mob, targetTypes: seq[MobDescriptor]): OwnerHurtByTargetGoal =
  result = OwnerHurtByTargetGoal()
  construct(result, mob, targetTypes)
proc newOwnerHurtTargetGoal*(mob: Mob, targetTypes: seq[MobDescriptor]): OwnerHurtTargetGoal =
  result = OwnerHurtTargetGoal()
  construct(result, mob, targetTypes)
proc newPanicGoal*(mob: Mob, speed: float32, a2: bool): PanicGoal =
  result = PanicGoal()
  construct(result, mob, speed, a2)
proc newPickupItemsGoal*(mob: Mob, speed: float32, a2: bool, a3: int32, goalDist: float32): PickupItemsGoal =
  result = PickupItemsGoal()
  construct(result, mob, speed, a2, a3, goalDist)
proc newPlayerRideTamedGoal*(mob: Mob): PlayerRideTamedGoal =
  result = PlayerRideTamedGoal()
  construct(result, mob)
proc newPlayGoal*(villager: Villager, speed: float32): PlayGoal =
  result = PlayGoal()
  construct(result, villager, speed)
proc newRaidGardenGoal*(mob: Mob, speed: float32, searchRange: int32, goalDist: float32, a4: int32, a5: int32, a6: int32, blocks: seq[Block]): RaidGardenGoal =
  result = RaidGardenGoal()
  construct(result, mob, speed, searchRange, goalDist, a4, a5, a6, blocks)
proc newRandomLookAroundGoal*(mob: Mob, a1: int32, a2: int32): RandomLookAroundGoal =
  result = RandomLookAroundGoal()
  construct(result, mob, a1, a2)
proc newRandomStrollGoal*(mob: Mob, speed: float32, xzDist: int32, yDist: int32): RandomStrollGoal =
  result = RandomStrollGoal()
  construct(result, mob, speed, xzDist, yDist)
proc newRangedAttackGoal*(mob: Mob, speed: float32, intervalMin: int32, intervalMax: int32, attackRadius: float32, a5: int32, a6: int32, a7: int32, a8: int32): RangedAttackGoal =
  result = RangedAttackGoal()
  construct(result, mob, speed, intervalMin, intervalMax, attackRadius, a5, a6, a7, a8)
proc newRestrictOpenDoorGoal*(mob: Mob): RestrictOpenDoorGoal =
  result = RestrictOpenDoorGoal()
  construct(result, mob)
proc newRestrictSunGoal*(mob: Mob): RestrictSunGoal =
  result = RestrictSunGoal()
  construct(result, mob)
proc newRunAroundLikeCrazyGoal*(mob: Mob, speed: float32): RunAroundLikeCrazyGoal =
  result = RunAroundLikeCrazyGoal()
  construct(result, mob, speed)
proc newSendEventGoal*(mob: Mob, spells: seq[SendEventData]): SendEventGoal =
  result = SendEventGoal()
  construct(result, mob, spells)
proc newShareItemsGoal*(mob: Mob, types: seq[MobDescriptor], speed: float32, a3: int32, goalDist: float32): ShareItemsGoal =
  result = ShareItemsGoal()
  construct(result, mob, types, speed, a3, goalDist)
proc newShulkerPeekGoal*(mob: Mob): ShulkerPeekGoal =
  result = ShulkerPeekGoal()
  construct(result, mob)
proc newSitGoal*(mob: Mob): SitGoal =
  result = SitGoal()
  construct(result, mob)
proc newSkeletonHorseTrapGoal*(horse: Horse, a1: int32, a2: float32): SkeletonHorseTrapGoal =
  result = SkeletonHorseTrapGoal()
  construct(result, horse, a1, a2)
proc newSlimeAttackGoal*(mob: Mob): SlimeAttackGoal =
  result = SlimeAttackGoal()
  construct(result, mob)
proc newSlimeFloatGoal*(mob: Mob): SlimeFloatGoal =
  result = SlimeFloatGoal()
  construct(result, mob)
proc newSlimeKeepOnJumpingGoal*(mob: Mob): SlimeKeepOnJumpingGoal =
  result = SlimeKeepOnJumpingGoal()
  construct(result, mob)
proc newSlimeRandomDirectionGoal*(mob: Mob): SlimeRandomDirectionGoal =
  result = SlimeRandomDirectionGoal()
  construct(result, mob)
proc newStompAttackGoal*(mob: Mob, speed: float32, trackTarget: bool, attackTypes: EntityCategory, a4: int32, a5: float32): StompAttackGoal =
  result = StompAttackGoal()
  construct(result, mob, speed, trackTarget, attackTypes, a4, a5)
proc newSummonEntityGoal*(mob: Mob, spells: seq[SummonSpellData]): SummonEntityGoal =
  result = SummonEntityGoal()
  construct(result, mob, spells)
proc newSwellGoal*(creeper: Creeper, startDist: float32, stopDist: float32): SwellGoal =
  result = SwellGoal()
  construct(result, creeper, startDist, stopDist)
proc newTakeFlowerGoal*(mob: Mob): TakeFlowerGoal =
  result = TakeFlowerGoal()
  construct(result, mob)
proc newHurtByTargetGoal*(mob: Mob, targetTypes: seq[MobDescriptor], a2: bool, a3: bool): HurtByTargetGoal =
  result = HurtByTargetGoal()
  construct(result, mob, targetTypes, a2, a3)
proc newNearestAttackableTargetGoal*(mob: Mob, targetTypes: seq[MobDescriptor], within: float32, a3: int32, mustSee: bool, a5: int32, mustReach: bool, a7: bool): NearestAttackableTargetGoal =
  result = NearestAttackableTargetGoal()
  construct(result, mob, targetTypes, within, a3, mustSee, a5, mustReach, a7)
proc newTargetGoal*(mob: Mob, targetTypes: seq[MobDescriptor], mustSee: bool, a3: int32, mustReach: bool, within: float32, a6: bool): TargetGoal =
  result = TargetGoal()
  construct(result, mob, targetTypes, mustSee, a3, mustReach, within, a6)
proc newVexCopyOwnerTargetGoal*(mob: Mob, targetTypes: seq[MobDescriptor]): VexCopyOwnerTargetGoal =
  result = VexCopyOwnerTargetGoal()
  construct(result, mob, targetTypes)
proc newWitherTargetHighestDamage*(wither: WitherBoss, targetTypes: seq[MobDescriptor]): WitherTargetHighestDamage =
  result = WitherTargetHighestDamage()
  construct(result, wither, targetTypes)
proc newTemptGoal*(mob: Mob, speed: float32, items: seq[int16], canGetScared: bool, within: float32): TemptGoal =
  result = TemptGoal()
  construct(result, mob, speed, items, canGetScared, within)
proc newTradeWithPlayerGoal*(mob: Mob): TradeWithPlayerGoal =
  result = TradeWithPlayerGoal()
  construct(result, mob)
proc newVexRandomMoveGoal*(mob: Mob): VexRandomMoveGoal =
  result = VexRandomMoveGoal()
  construct(result, mob)
proc newWitherRandomAttackPosGoal*(mob: Mob, speed: float32, xzDist: int32, yDist: int32): WitherRandomAttackPosGoal =
  result = WitherRandomAttackPosGoal()
  construct(result, mob, speed, xzDist, yDist)
proc newDoorInfo*(pos: BlockPos, dx: int32, dz: int32, timeStamp: int32): DoorInfo =
  result = DoorInfo()
  construct(result, pos, dx, dz, timeStamp)
proc newVillage*(level: Level): Village =
  result = Village()
  construct(result, level)
proc newVillages*(id: string): Villages =
  result = Villages()
  construct(result, id)
proc newVillages*(level: Level): Villages =
  result = Villages()
  construct(result, level)
proc newAnimal*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Animal =
  result = Animal()
  construct(result, definitions, identifier)
proc newBat*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Bat =
  result = Bat()
  construct(result, definitions, identifier)
proc newCow*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Cow =
  result = Cow()
  construct(result, definitions, identifier)
proc newMushroomCow*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): MushroomCow =
  result = MushroomCow()
  construct(result, definitions, identifier)
proc newHorse*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Horse =
  result = Horse()
  construct(result, definitions, identifier)
proc newLlama*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Llama =
  result = Llama()
  construct(result, definitions, identifier)
proc newOcelot*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Ocelot =
  result = Ocelot()
  construct(result, definitions, identifier)
proc newPig*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): Pig =
  result = Pig()
  construct(result, definitions, identifier)
proc newSnowGolem*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): SnowGolem =
  result = SnowGolem()
  construct(result, definitions, identifier)
proc newAreaEffectCloud*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): AreaEffectCloud =
  result = AreaEffectCloud()
  construct(result, definitions, identifier)
proc newBehaviorFactory*(): BehaviorFactory =
  result = BehaviorFactory()
  construct(result)
proc initBehaviorTreeDefinitionPtr*(): BehaviorTreeDefinitionPtr = construct(result)
proc initBehaviorTreeDefinitionPtr*(group: var BehaviorTreeGroup, def: BehaviorTreeDefinition): BehaviorTreeDefinitionPtr = construct(result, group, def)
proc initBehaviorTreeDefinitionPtr*(other: var BehaviorTreeDefinitionPtr): BehaviorTreeDefinitionPtr = construct(result, other)
proc initBehaviorTreeGroup*(resourcePackManager: ResourcePackManager, factory: BehaviorFactory): BehaviorTreeGroup = construct(result, resourcePackManager, factory)
proc newBehaviorTreeDefinition*(name: string): BehaviorTreeDefinition =
  result = BehaviorTreeDefinition()
  construct(result, name)
proc newActivateToolNode*(): ActivateToolNode =
  result = ActivateToolNode()
  construct(result)
proc newBehaviorNode*(): BehaviorNode =
  result = BehaviorNode()
  construct(result)
proc newBreakBlockNode*(): BreakBlockNode =
  result = BreakBlockNode()
  construct(result)
proc newSequenceBehaviorNode*(): SequenceBehaviorNode =
  result = SequenceBehaviorNode()
  construct(result)
proc newSelectorBehaviorNode*(): SelectorBehaviorNode =
  result = SelectorBehaviorNode()
  construct(result)
proc newRepeatUntilSuccessNode*(): RepeatUntilSuccessNode =
  result = RepeatUntilSuccessNode()
  construct(result)
proc newRepeatUntilFailureNode*(): RepeatUntilFailureNode =
  result = RepeatUntilFailureNode()
  construct(result)
proc newInverterNode*(): InverterNode =
  result = InverterNode()
  construct(result)
proc newFindBlockNode*(): FindBlockNode =
  result = FindBlockNode()
  construct(result)
proc newFlyNode*(): FlyNode =
  result = FlyNode()
  construct(result)
proc newGetInteractionPositionForBlockNode*(): GetInteractionPositionForBlockNode =
  result = GetInteractionPositionForBlockNode()
  construct(result)
proc newLookAtBlockNode*(): LookAtBlockNode =
  result = LookAtBlockNode()
  construct(result)
proc newMoveNode*(): MoveNode =
  result = MoveNode()
  construct(result)
proc newMoveToNode*(): MoveToNode =
  result = MoveToNode()
  construct(result)
proc newPlaceBlockNode*(): PlaceBlockNode =
  result = PlaceBlockNode()
  construct(result)
proc newSubtreeNode*(): SubtreeNode =
  result = SubtreeNode()
  construct(result)
proc newEnderCrystal*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): EnderCrystal =
  result = EnderCrystal()
  construct(result, definitions, identifier)
proc initAddRiderComponent*(entity: Entity): AddRiderComponent = construct(result, entity)
proc initAgeableComponent*(entity: Entity): AgeableComponent = construct(result, entity)
proc newAgentCommandComponent*(entity: Entity): AgentCommandComponent =
  result = AgentCommandComponent()
  construct(result, entity)
proc initBehaviorComponent*(entity: Entity): BehaviorComponent = construct(result, entity)
proc newBreathableComponent*(mob: Mob): BreathableComponent =
  result = BreathableComponent()
  construct(result, mob)
proc initBreedableType*(): BreedableType = construct(result)
proc newBreedableComponent*(mob: Mob): BreedableComponent =
  result = BreedableComponent()
  construct(result, mob)
proc initBreedableType*(other: BreedableType): BreedableType = construct(result, other)
proc initDamageSensorComponent*(entity: Entity): DamageSensorComponent = construct(result, entity)
proc initEnvironmentSensorComponent*(entity: Entity): EnvironmentSensorComponent = construct(result, entity)
proc initExplodeComponent*(entity: Entity): ExplodeComponent = construct(result, entity)
proc initHealableComponent*(mob: Mob): HealableComponent = construct(result, mob)
proc initHopperComponent*(entity: Entity): HopperComponent = construct(result, entity)
proc initInteraction*(): Interaction = construct(result)
proc initInteractComponent*(entity: Entity): InteractComponent = construct(result, entity)
proc initInteraction*(other: Interaction): Interaction = construct(result, other)
proc newLeashableComponent*(mob: Mob): LeashableComponent =
  result = LeashableComponent()
  construct(result, mob)
proc initLookAtComponent*(mob: Mob): LookAtComponent = construct(result, mob)
proc initMountTamingComponent*(entity: Entity): MountTamingComponent = construct(result, entity)
proc initNameAction*(): NameAction = construct(result)
proc newNameableComponent*(entity: Entity): NameableComponent =
  result = NameableComponent()
  construct(result, entity)
proc initPeekComponent*(entity: Entity): PeekComponent = construct(result, entity)
proc newProjectileComponent*(entity: Entity): ProjectileComponent =
  result = ProjectileComponent()
  construct(result, entity)
proc newImpactDamageSubcomponent*(): ImpactDamageSubcomponent =
  result = ImpactDamageSubcomponent()
  construct(result)
proc newOnHitSubcomponent*(): OnHitSubcomponent =
  result = OnHitSubcomponent()
  construct(result)
proc newStickInGroundSubcomponent*(): StickInGroundSubcomponent =
  result = StickInGroundSubcomponent()
  construct(result)
proc newCatchFireSubcomponent*(): CatchFireSubcomponent =
  result = CatchFireSubcomponent()
  construct(result)
proc newIgniteSubcomponent*(): IgniteSubcomponent =
  result = IgniteSubcomponent()
  construct(result)
proc newGrantXPSubcomponent*(): GrantXPSubcomponent =
  result = GrantXPSubcomponent()
  construct(result)
proc newMobEffectSubcomponent*(): MobEffectSubcomponent =
  result = MobEffectSubcomponent()
  construct(result)
proc newSplashPotionEffectSubcomponent*(): SplashPotionEffectSubcomponent =
  result = SplashPotionEffectSubcomponent()
  construct(result)
proc newSpawnAoECloudSubcomponent*(): SpawnAoECloudSubcomponent =
  result = SpawnAoECloudSubcomponent()
  construct(result)
proc newTeleportToSubcomponent*(): TeleportToSubcomponent =
  result = TeleportToSubcomponent()
  construct(result)
proc newHurtOwnerSubcomponent*(): HurtOwnerSubcomponent =
  result = HurtOwnerSubcomponent()
  construct(result)
proc newSpawnChanceSubcomponent*(): SpawnChanceSubcomponent =
  result = SpawnChanceSubcomponent()
  construct(result)
proc newDouseFireSubcomponent*(): DouseFireSubcomponent =
  result = DouseFireSubcomponent()
  construct(result)
proc newEntityDefinitionEventSubcomponent*(): EntityDefinitionEventSubcomponent =
  result = EntityDefinitionEventSubcomponent()
  construct(result)
proc newRemoveOnHitSubcomponent*(): RemoveOnHitSubcomponent =
  result = RemoveOnHitSubcomponent()
  construct(result)
proc newParticleOnHitSubcomponent*(): ParticleOnHitSubcomponent =
  result = ParticleOnHitSubcomponent()
  construct(result)
proc initRailActivatorComponent*(entity: Entity): RailActivatorComponent = construct(result, entity)
proc initRailMovementComponent*(entity: Entity): RailMovementComponent = construct(result, entity)
proc initRideableComponent*(entity: Entity): RideableComponent = construct(result, entity)
proc initScaleByAgeComponent*(entity: Entity): ScaleByAgeComponent = construct(result, entity)
proc initShareableComponent*(entity: Entity): ShareableComponent = construct(result, entity)
proc newShooterComponent*(entity: Entity): ShooterComponent =
  result = ShooterComponent()
  construct(result, entity)
proc newSitComponent*(entity: Entity): SitComponent =
  result = SitComponent()
  construct(result, entity)
proc newSpawnEntityComponent*(entity: Entity): SpawnEntityComponent =
  result = SpawnEntityComponent()
  construct(result, entity)
proc newTameableComponent*(entity: Entity): TameableComponent =
  result = TameableComponent()
  construct(result, entity)
proc initTargetNearbyComponent*(entity: Entity): TargetNearbyComponent = construct(result, entity)
proc initTeleportComponent*(mob: Mob): TeleportComponent = construct(result, mob)
proc initTimerComponent*(entity: Entity): TimerComponent = construct(result, entity)
proc initTransformationComponent*(entity: Entity): TransformationComponent = construct(result, entity)
proc initTripodCameraComponent*(entity: Entity): TripodCameraComponent = construct(result, entity)
proc initDefinitionEvent*(): DefinitionEvent = construct(result)
proc initDefinitionFilter*(name: string, value: string): DefinitionFilter = construct(result, name, value)
proc initDefinitionFilter*(name: string, value: bool): DefinitionFilter = construct(result, name, value)
proc newHangingEntity*(definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier): HangingEntity =
  result = HangingEntity()
  construct(result, definitions, identifier)
proc newHangingEntity*(region: BlockSource, name: string): HangingEntity =
  result = HangingEntity()
  construct(result, region, name)
proc newHangingEntity*(region: BlockSource, name: string, pos: BlockPos, dir: int32): HangingEntity =
  result = HangingEntity()
  construct(result, region, name, pos, dir)
proc newInventory*(player: Player): Inventory =
  result = Inventory()
  construct(result, player)
proc newSurvivalMode*(packetSender: PacketSender, level: Level): SurvivalMode =
  result = SurvivalMode()
  construct(result, packetSender, level)
proc initGameSession*(network: NetworkHandler, serverHandler: ServerNetworkHandler, sender: LoopbackPacketSender, clientHandler: NetEventCallback, level: Level, gameMode: GameMode): GameSession = construct(result, network, serverHandler, sender, clientHandler, level, gameMode)
proc initGameSession*(network: NetworkHandler, callback: NetEventCallback, sender: LoopbackPacketSender): GameSession = construct(result, network, callback, sender)
proc newArrowItem*(name: string, id: int32): ArrowItem =
  result = ArrowItem()
  construct(result, name, id)
proc newAuxDataBlockItem*(name: string, id: int32, parentBlock: Block): AuxDataBlockItem =
  result = AuxDataBlockItem()
  construct(result, name, id, parentBlock)
proc newBlockItem*(name: string, id: int32): BlockItem =
  result = BlockItem()
  construct(result, name, id)
proc newBlockPlanterItem*(name: string, id: int32, blk: Block, useBlockDescription: bool): BlockPlanterItem =
  result = BlockPlanterItem()
  construct(result, name, id, blk, useBlockDescription)
proc newBoatItem*(name: string, id: int32): BoatItem =
  result = BoatItem()
  construct(result, name, id)
proc newBottleItem*(name: string, id: int32): BottleItem =
  result = BottleItem()
  construct(result, name, id)
proc newBowItem*(name: string, id: int32): BowItem =
  result = BowItem()
  construct(result, name, id)
proc newBucketItem*(name: string, id: int32): BucketItem =
  result = BucketItem()
  construct(result, name, id)
proc newCameraItemComponent*(item: Item): CameraItemComponent =
  result = CameraItemComponent()
  construct(result, item)
proc newCarrotOnAStickItem*(name: string, id: int32): CarrotOnAStickItem =
  result = CarrotOnAStickItem()
  construct(result, name, id)
proc newChorusFruit*(name: string, id: int32): ChorusFruit =
  result = ChorusFruit()
  construct(result, name, id)
proc newComplexItem*(name: string, id: int32): ComplexItem =
  result = ComplexItem()
  construct(result, name, id)
proc newDoorItem*(name: string, id: int32, material: Material, doorType: DoorBlockDoorType): DoorItem =
  result = DoorItem()
  construct(result, name, id, material, doorType)
proc newDyePowderItem*(name: string, id: int32): DyePowderItem =
  result = DyePowderItem()
  construct(result, name, id)
proc newEnchantedBookItem*(name: string, id: int32): EnchantedBookItem =
  result = EnchantedBookItem()
  construct(result, name, id)
proc newBowEnchant*(enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32): BowEnchant =
  result = BowEnchant()
  construct(result, enchantType, frequency, stringId, description, primarySlots, secondarySlots)
proc newDiggingEnchant*(enchantType: int32, frequency: int32, stringId: string, description: string, primarySlots: int32, secondarySlots: int32): DiggingEnchant =
  result = DiggingEnchant()
  construct(result, enchantType, frequency, stringId, description, primarySlots, secondarySlots)
proc newEndCrystalItem*(name: string, id: int32): EndCrystalItem =
  result = EndCrystalItem()
  construct(result, name, id)
proc newEnderEyeItem*(name: string, id: int32): EnderEyeItem =
  result = EnderEyeItem()
  construct(result, name, id)
proc newEnderpearlItem*(name: string, id: int32): EnderpearlItem =
  result = EnderpearlItem()
  construct(result, name, id)
proc newExperiencePotionItem*(name: string, id: int32): ExperiencePotionItem =
  result = ExperiencePotionItem()
  construct(result, name, id)
proc newFireChargeItem*(name: string, id: int32): FireChargeItem =
  result = FireChargeItem()
  construct(result, name, id)
proc newFishingRodItem*(name: string, id: int32): FishingRodItem =
  result = FishingRodItem()
  construct(result, name, id)
proc newFlintAndSteelItem*(name: string, id: int32): FlintAndSteelItem =
  result = FlintAndSteelItem()
  construct(result, name, id)
proc newHangingEntityItem*(name: string, id: int32, entityType: EntityType): HangingEntityItem =
  result = HangingEntityItem()
  construct(result, name, id, entityType)
proc newHatchetItem*(name: string, id: int32, tier: var ItemTier): HatchetItem =
  result = HatchetItem()
  construct(result, name, id, tier)
proc newHoeItem*(name: string, id: int32, tier: ItemTier): HoeItem =
  result = HoeItem()
  construct(result, name, id, tier)
proc newHorseArmorItem*(name: string, id: int32, unk: int32, tier: HorseArmorItemHorseArmorTier): HorseArmorItem =
  result = HorseArmorItem()
  construct(result, name, id, unk, tier)
proc newBeachBiome*(id: int32): BeachBiome =
  result = BeachBiome()
  construct(result, id)
proc newBiomeSource*(seed: uint32): BiomeSource =
  result = BiomeSource()
  construct(result, seed)
proc newBiomeSource*(seed: uint32, generator: GeneratorType): BiomeSource =
  result = BiomeSource()
  construct(result, seed, generator)
proc initBiomeSourceBiomeArea*(box: BoundingBox, scale: uint32, fill: Biome): BiomeSourceBiomeArea = construct(result, box, scale, fill)
proc newFixedBiomeSource*(seed: uint32, biomeId: int32): FixedBiomeSource =
  result = FixedBiomeSource()
  construct(result, seed, biomeId)
proc newMutatedSavannaBiome*(id: int32, base: Biome): MutatedSavannaBiome =
  result = MutatedSavannaBiome()
  construct(result, id, base)
proc newActivatorRailBlock*(name: string, id: int32): ActivatorRailBlock =
  result = ActivatorRailBlock()
  construct(result, name, id)
proc newAirBlock*(name: string, id: int32, material: Material): AirBlock =
  result = AirBlock()
  construct(result, name, id, material)
proc newBasePressurePlateBlock*(name: string, id: int32, material: Material): BasePressurePlateBlock =
  result = BasePressurePlateBlock()
  construct(result, name, id, material)
proc newBeaconBlock*(name: string, id: int32): BeaconBlock =
  result = BeaconBlock()
  construct(result, name, id)
proc newBedrockBlock*(name: string, id: int32): BedrockBlock =
  result = BedrockBlock()
  construct(result, name, id)
proc newBeetrootBlock*(name: string, id: int32): BeetrootBlock =
  result = BeetrootBlock()
  construct(result, name, id)
proc newBushBlock*(name: string, id: int32, material: Material): BushBlock =
  result = BushBlock()
  construct(result, name, id, material)
proc newButtonBlock*(name: string, id: int32, sensitive: bool): ButtonBlock =
  result = ButtonBlock()
  construct(result, name, id, sensitive)
proc newDiodeBlock*(name: string, id: int32, on: bool): DiodeBlock =
  result = DiodeBlock()
  construct(result, name, id, on)
proc newBedBlockEntity*(pos: BlockPos): BedBlockEntity =
  result = BedBlockEntity()
  construct(result, pos)
proc newLogBlock*(name: string, id: int32): LogBlock =
  result = LogBlock()
  construct(result, name, id)
proc initChunkRefCount*(): ChunkRefCount = construct(result)
proc initChunkRefCount*(chunk: LevelChunk, refCount: int32): ChunkRefCount = construct(result, chunk, refCount)
proc initChunkRefCount*(other: var ChunkRefCount): ChunkRefCount = construct(result, other)
proc initDirtyTicksCounter*(): DirtyTicksCounter = construct(result)
proc newMainChunkSource*(parent: ChunkSource): MainChunkSource =
  result = MainChunkSource()
  construct(result, parent)
proc newWorldLimitChunkSource*(parent: ChunkSource, origin: BlockPos): WorldLimitChunkSource =
  result = WorldLimitChunkSource()
  construct(result, parent, origin)
proc newHellSpringFeature*(blockId: BlockID, insideRock: bool): HellSpringFeature =
  result = HellSpringFeature()
  construct(result, blockId, insideRock)
proc newLakeFeature*(blockId: BlockID): LakeFeature =
  result = LakeFeature()
  construct(result, blockId)
proc newLakeFeature*(blockId: BlockID, emptyBlockId: BlockID): LakeFeature =
  result = LakeFeature()
  construct(result, blockId, emptyBlockId)
proc newMonsterRoomFeature*(): MonsterRoomFeature =
  result = MonsterRoomFeature()
  construct(result)
proc newEndCityFeature*(levelSource: TheEndRandomLevelSource): EndCityFeature =
  result = EndCityFeature()
  construct(result, levelSource)
proc newEndCityStart*(): EndCityStart =
  result = EndCityStart()
  construct(result)
proc newEndCityStart*(dimension: Dimension, source: TheEndRandomLevelSource, random: var Random, chunkPos: ChunkPos): EndCityStart =
  result = EndCityStart()
  construct(result, dimension, source, random, chunkPos)
proc newEndCityPiecesTowerBridgeGenerator*(): EndCityPiecesTowerBridgeGenerator =
  result = EndCityPiecesTowerBridgeGenerator()
  construct(result)
proc newEndCityPiecesEndCityPiece*(manager: var StructureManager): EndCityPiecesEndCityPiece =
  result = EndCityPiecesEndCityPiece()
  construct(result, manager)
proc newEndCityPiecesEndCityPiece*(manager: var StructureManager, name: string, pos: BlockPos, rotation: Rotation, overwrite: bool): EndCityPiecesEndCityPiece =
  result = EndCityPiecesEndCityPiece()
  construct(result, manager, name, pos, rotation, overwrite)
proc newMineshaftStart*(dimension: Dimension, random: var Random, chunkPos: ChunkPos): MineshaftStart =
  result = MineshaftStart()
  construct(result, dimension, random, chunkPos)
proc initMineshaftData*(isMesa: bool): MineshaftData = construct(result, isMesa)
proc newMineshaftRoom*(data: var MineshaftData): MineshaftRoom =
  result = MineshaftRoom()
  construct(result, data)
proc newMineshaftRoom*(data: var MineshaftData, genDepth: int32, random: var Random, x: int32, z: int32): MineshaftRoom =
  result = MineshaftRoom()
  construct(result, data, genDepth, random, x, z)
proc newMineshaftCorridor*(data: var MineshaftData): MineshaftCorridor =
  result = MineshaftCorridor()
  construct(result, data)
proc newMineshaftCorridor*(data: var MineshaftData, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): MineshaftCorridor =
  result = MineshaftCorridor()
  construct(result, data, genDepth, random, box, direction)
proc newMineshaftCrossing*(data: var MineshaftData): MineshaftCrossing =
  result = MineshaftCrossing()
  construct(result, data)
proc newMineshaftCrossing*(data: var MineshaftData, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): MineshaftCrossing =
  result = MineshaftCrossing()
  construct(result, data, genDepth, random, box, direction)
proc newMineshaftStairs*(data: var MineshaftData): MineshaftStairs =
  result = MineshaftStairs()
  construct(result, data)
proc newMineshaftStairs*(data: var MineshaftData, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): MineshaftStairs =
  result = MineshaftStairs()
  construct(result, data, genDepth, random, box, direction)
proc newNetherBridgeFeature*(): NetherBridgeFeature =
  result = NetherBridgeFeature()
  construct(result)
proc newNetherBridgeStart*(): NetherBridgeStart =
  result = NetherBridgeStart()
  construct(result)
proc newNetherBridgeStart*(dimension: Dimension, random: var Random, chunkX: int32, chunkZ: int32): NetherBridgeStart =
  result = NetherBridgeStart()
  construct(result, dimension, random, chunkX, chunkZ)
proc newNetherBridgePiece*(): NetherBridgePiece =
  result = NetherBridgePiece()
  construct(result)
proc newNetherBridgePiece*(genDepth: int32): NetherBridgePiece =
  result = NetherBridgePiece()
  construct(result, genDepth)
proc newNBBridgeCrossing*(): NBBridgeCrossing =
  result = NBBridgeCrossing()
  construct(result)
proc newNBBridgeCrossing*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBBridgeCrossing =
  result = NBBridgeCrossing()
  construct(result, genDepth, random, box, direction)
proc newNBBridgeCrossing*(random: var Random, x: int32, z: int32): NBBridgeCrossing =
  result = NBBridgeCrossing()
  construct(result, random, x, z)
proc newNBStartPiece*(): NBStartPiece =
  result = NBStartPiece()
  construct(result)
proc newNBStartPiece*(random: var Random, x: int32, z: int32): NBStartPiece =
  result = NBStartPiece()
  construct(result, random, x, z)
proc newNBBridgeStraight*(): NBBridgeStraight =
  result = NBBridgeStraight()
  construct(result)
proc newNBBridgeStraight*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBBridgeStraight =
  result = NBBridgeStraight()
  construct(result, genDepth, random, box, direction)
proc newNBBridgeEndFiller*(): NBBridgeEndFiller =
  result = NBBridgeEndFiller()
  construct(result)
proc newNBBridgeEndFiller*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBBridgeEndFiller =
  result = NBBridgeEndFiller()
  construct(result, genDepth, random, box, direction)
proc newNBRoomCrossing*(): NBRoomCrossing =
  result = NBRoomCrossing()
  construct(result)
proc newNBRoomCrossing*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBRoomCrossing =
  result = NBRoomCrossing()
  construct(result, genDepth, random, box, direction)
proc newNBStairsRoom*(): NBStairsRoom =
  result = NBStairsRoom()
  construct(result)
proc newNBStairsRoom*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBStairsRoom =
  result = NBStairsRoom()
  construct(result, genDepth, random, box, direction)
proc newNBMonsterThrone*(): NBMonsterThrone =
  result = NBMonsterThrone()
  construct(result)
proc newNBMonsterThrone*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBMonsterThrone =
  result = NBMonsterThrone()
  construct(result, genDepth, random, box, direction)
proc newNBCastleEntrance*(): NBCastleEntrance =
  result = NBCastleEntrance()
  construct(result)
proc newNBCastleEntrance*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBCastleEntrance =
  result = NBCastleEntrance()
  construct(result, genDepth, random, box, direction)
proc newNBCastleStalkRoom*(): NBCastleStalkRoom =
  result = NBCastleStalkRoom()
  construct(result)
proc newNBCastleStalkRoom*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBCastleStalkRoom =
  result = NBCastleStalkRoom()
  construct(result, genDepth, random, box, direction)
proc newNBCastleSmallCorridorPiece*(): NBCastleSmallCorridorPiece =
  result = NBCastleSmallCorridorPiece()
  construct(result)
proc newNBCastleSmallCorridorPiece*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBCastleSmallCorridorPiece =
  result = NBCastleSmallCorridorPiece()
  construct(result, genDepth, random, box, direction)
proc newNBCastleSmallCorridorCrossingPiece*(): NBCastleSmallCorridorCrossingPiece =
  result = NBCastleSmallCorridorCrossingPiece()
  construct(result)
proc newNBCastleSmallCorridorCrossingPiece*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBCastleSmallCorridorCrossingPiece =
  result = NBCastleSmallCorridorCrossingPiece()
  construct(result, genDepth, random, box, direction)
proc newNBCastleSmallCorridorRightTurnPiece*(): NBCastleSmallCorridorRightTurnPiece =
  result = NBCastleSmallCorridorRightTurnPiece()
  construct(result)
proc newNBCastleSmallCorridorRightTurnPiece*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBCastleSmallCorridorRightTurnPiece =
  result = NBCastleSmallCorridorRightTurnPiece()
  construct(result, genDepth, random, box, direction)
proc newNBCastleSmallCorridorLeftTurnPiece*(): NBCastleSmallCorridorLeftTurnPiece =
  result = NBCastleSmallCorridorLeftTurnPiece()
  construct(result)
proc newNBCastleSmallCorridorLeftTurnPiece*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBCastleSmallCorridorLeftTurnPiece =
  result = NBCastleSmallCorridorLeftTurnPiece()
  construct(result, genDepth, random, box, direction)
proc newNBCastleCorridorStairsPiece*(): NBCastleCorridorStairsPiece =
  result = NBCastleCorridorStairsPiece()
  construct(result)
proc newNBCastleCorridorStairsPiece*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBCastleCorridorStairsPiece =
  result = NBCastleCorridorStairsPiece()
  construct(result, genDepth, random, box, direction)
proc newNBCastleCorridorTBalconyPiece*(): NBCastleCorridorTBalconyPiece =
  result = NBCastleCorridorTBalconyPiece()
  construct(result)
proc newNBCastleCorridorTBalconyPiece*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): NBCastleCorridorTBalconyPiece =
  result = NBCastleCorridorTBalconyPiece()
  construct(result, genDepth, random, box, direction)
proc newOceanMonumentFeature*(): OceanMonumentFeature =
  result = OceanMonumentFeature()
  construct(result)
proc newOceanMonumentStart*(): OceanMonumentStart =
  result = OceanMonumentStart()
  construct(result)
proc newOceanMonumentStart*(dimension: Dimension, random: var Random, chunkX: int32, chunkZ: int32): OceanMonumentStart =
  result = OceanMonumentStart()
  construct(result, dimension, random, chunkX, chunkZ)
proc newRoomDefinition*(): RoomDefinition =
  result = RoomDefinition()
  construct(result)
proc newRoomDefinition*(index: int32): RoomDefinition =
  result = RoomDefinition()
  construct(result, index)
proc newOceanMonumentPiece*(): OceanMonumentPiece =
  result = OceanMonumentPiece()
  construct(result)
proc newOceanMonumentPiece*(genDepth: int32): OceanMonumentPiece =
  result = OceanMonumentPiece()
  construct(result, genDepth)
proc newOceanMonumentPiece*(direction: var int32, box: var BoundingBox): OceanMonumentPiece =
  result = OceanMonumentPiece()
  construct(result, direction, box)
proc newOceanMonumentPiece*(genDepth: int32, direction: var int32, def: RoomDefinition, width: int32, height: int32, depth: int32): OceanMonumentPiece =
  result = OceanMonumentPiece()
  construct(result, genDepth, direction, def, width, height, depth)
proc newMonumentBuilding*(random: var Random, x: int32, z: int32, direction: var int32): MonumentBuilding =
  result = MonumentBuilding()
  construct(result, random, x, z, direction)
proc newMonumentBuilding*(): MonumentBuilding =
  result = MonumentBuilding()
  construct(result)
proc newOceanMonumentEntryRoom*(): OceanMonumentEntryRoom =
  result = OceanMonumentEntryRoom()
  construct(result)
proc newOceanMonumentEntryRoom*(direction: var int32, def: RoomDefinition): OceanMonumentEntryRoom =
  result = OceanMonumentEntryRoom()
  construct(result, direction, def)
proc newOceanMonumentSimpleRoom*(): OceanMonumentSimpleRoom =
  result = OceanMonumentSimpleRoom()
  construct(result)
proc newOceanMonumentSimpleRoom*(direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentSimpleRoom =
  result = OceanMonumentSimpleRoom()
  construct(result, direction, def, random)
proc newOceanMonumentSimpleTopRoom*(): OceanMonumentSimpleTopRoom =
  result = OceanMonumentSimpleTopRoom()
  construct(result)
proc newOceanMonumentSimpleTopRoom*(direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentSimpleTopRoom =
  result = OceanMonumentSimpleTopRoom()
  construct(result, direction, def, random)
proc newOceanMonumentDoubleYRoom*(): OceanMonumentDoubleYRoom =
  result = OceanMonumentDoubleYRoom()
  construct(result)
proc newOceanMonumentDoubleYRoom*(direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentDoubleYRoom =
  result = OceanMonumentDoubleYRoom()
  construct(result, direction, def, random)
proc newOceanMonumentDoubleXRoom*(): OceanMonumentDoubleXRoom =
  result = OceanMonumentDoubleXRoom()
  construct(result)
proc newOceanMonumentDoubleXRoom*(direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentDoubleXRoom =
  result = OceanMonumentDoubleXRoom()
  construct(result, direction, def, random)
proc newRoomDefinition*(other: RoomDefinition): RoomDefinition =
  result = RoomDefinition()
  construct(result, other)
proc newOceanMonumentDoubleZRoom*(): OceanMonumentDoubleZRoom =
  result = OceanMonumentDoubleZRoom()
  construct(result)
proc newOceanMonumentDoubleZRoom*(direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentDoubleZRoom =
  result = OceanMonumentDoubleZRoom()
  construct(result, direction, def, random)
proc newOceanMonumentDoubleXYRoom*(): OceanMonumentDoubleXYRoom =
  result = OceanMonumentDoubleXYRoom()
  construct(result)
proc newOceanMonumentDoubleXYRoom*(direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentDoubleXYRoom =
  result = OceanMonumentDoubleXYRoom()
  construct(result, direction, def, random)
proc newOceanMonumentDoubleYZRoom*(): OceanMonumentDoubleYZRoom =
  result = OceanMonumentDoubleYZRoom()
  construct(result)
proc newOceanMonumentDoubleYZRoom*(direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentDoubleYZRoom =
  result = OceanMonumentDoubleYZRoom()
  construct(result, direction, def, random)
proc newOceanMonumentCoreRoom*(): OceanMonumentCoreRoom =
  result = OceanMonumentCoreRoom()
  construct(result)
proc newOceanMonumentCoreRoom*(direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentCoreRoom =
  result = OceanMonumentCoreRoom()
  construct(result, direction, def, random)
proc newOceanMonumentWingRoom*(): OceanMonumentWingRoom =
  result = OceanMonumentWingRoom()
  construct(result)
proc newOceanMonumentWingRoom*(direction: var int32, box: var BoundingBox, design: int32, isRightWing: bool): OceanMonumentWingRoom =
  result = OceanMonumentWingRoom()
  construct(result, direction, box, design, isRightWing)
proc newOceanMonumentPenthouse*(): OceanMonumentPenthouse =
  result = OceanMonumentPenthouse()
  construct(result)
proc newOceanMonumentPenthouse*(direction: var int32, box: var BoundingBox): OceanMonumentPenthouse =
  result = OceanMonumentPenthouse()
  construct(result, direction, box)
proc newScatteredFeatureStart*(): ScatteredFeatureStart =
  result = ScatteredFeatureStart()
  construct(result)
proc newScatteredFeatureStart*(chunkX: int32, chunkZ: int32): ScatteredFeatureStart =
  result = ScatteredFeatureStart()
  construct(result, chunkX, chunkZ)
proc newScatteredFeatureStart*(dimension: Dimension, random: var Random, chunkX: int32, chunkZ: int32): ScatteredFeatureStart =
  result = ScatteredFeatureStart()
  construct(result, dimension, random, chunkX, chunkZ)
proc newRandomScatteredLargeFeature*(): RandomScatteredLargeFeature =
  result = RandomScatteredLargeFeature()
  construct(result)
proc newScatteredFeaturePiece*(x: int32, y: int32, z: int32, width: int32, height: int32, depth: int32): ScatteredFeaturePiece =
  result = ScatteredFeaturePiece()
  construct(result, x, y, z, width, height, depth)
proc newDesertPyramidPiece*(x: int32, z: int32): DesertPyramidPiece =
  result = DesertPyramidPiece()
  construct(result, x, z)
proc newJunglePyramidPiece*(x: int32, z: int32): JunglePyramidPiece =
  result = JunglePyramidPiece()
  construct(result, x, z)
proc newSwamplandHut*(x: int32, z: int32): SwamplandHut =
  result = SwamplandHut()
  construct(result, x, z)
proc newIgloo*(x: int32, z: int32): Igloo =
  result = Igloo()
  construct(result, x, z)
proc newStrongholdFeature*(villages: VillageFeature): StrongholdFeature =
  result = StrongholdFeature()
  construct(result, villages)
proc newStrongholdStart*(dimension: Dimension, random: var Random, chunkX: int32, chunkZ: int32): StrongholdStart =
  result = StrongholdStart()
  construct(result, dimension, random, chunkX, chunkZ)
proc newSHStairsDown*(): SHStairsDown =
  result = SHStairsDown()
  construct(result)
proc newSHStairsDown*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHStairsDown =
  result = SHStairsDown()
  construct(result, genDepth, random, box, direction)
proc newSHStairsDown*(genDepth: int32, random: var Random, x: int32, z: int32): SHStairsDown =
  result = SHStairsDown()
  construct(result, genDepth, random, x, z)
proc newSHStartPiece*(): SHStartPiece =
  result = SHStartPiece()
  construct(result)
proc newSHStartPiece*(genDepth: int32, random: var Random, x: int32, z: int32): SHStartPiece =
  result = SHStartPiece()
  construct(result, genDepth, random, x, z)
proc newSHChestCorridor*(): SHChestCorridor =
  result = SHChestCorridor()
  construct(result)
proc newSHChestCorridor*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHChestCorridor =
  result = SHChestCorridor()
  construct(result, genDepth, random, box, direction)
proc newSHFillerCorridor*(): SHFillerCorridor =
  result = SHFillerCorridor()
  construct(result)
proc newSHFillerCorridor*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHFillerCorridor =
  result = SHFillerCorridor()
  construct(result, genDepth, random, box, direction)
proc newSHFiveCrossing*(): SHFiveCrossing =
  result = SHFiveCrossing()
  construct(result)
proc newSHFiveCrossing*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHFiveCrossing =
  result = SHFiveCrossing()
  construct(result, genDepth, random, box, direction)
proc newSHLeftTurn*(): SHLeftTurn =
  result = SHLeftTurn()
  construct(result)
proc newSHLeftTurn*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHLeftTurn =
  result = SHLeftTurn()
  construct(result, genDepth, random, box, direction)
proc newSHRightTurn*(): SHRightTurn =
  result = SHRightTurn()
  construct(result)
proc newSHRightTurn*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHRightTurn =
  result = SHRightTurn()
  construct(result, genDepth, random, box, direction)
proc newSHLibrary*(): SHLibrary =
  result = SHLibrary()
  construct(result)
proc newSHLibrary*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHLibrary =
  result = SHLibrary()
  construct(result, genDepth, random, box, direction)
proc newSHPortalRoom*(): SHPortalRoom =
  result = SHPortalRoom()
  construct(result)
proc newSHPortalRoom*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHPortalRoom =
  result = SHPortalRoom()
  construct(result, genDepth, random, box, direction)
proc newSHPrisonHall*(): SHPrisonHall =
  result = SHPrisonHall()
  construct(result)
proc newSHPrisonHall*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHPrisonHall =
  result = SHPrisonHall()
  construct(result, genDepth, random, box, direction)
proc newSHRoomCrossing*(): SHRoomCrossing =
  result = SHRoomCrossing()
  construct(result)
proc newSHRoomCrossing*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHRoomCrossing =
  result = SHRoomCrossing()
  construct(result, genDepth, random, box, direction)
proc newSHStraight*(): SHStraight =
  result = SHStraight()
  construct(result)
proc newSHStraight*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHStraight =
  result = SHStraight()
  construct(result, genDepth, random, box, direction)
proc newSHStraightStairsDown*(): SHStraightStairsDown =
  result = SHStraightStairsDown()
  construct(result)
proc newSHStraightStairsDown*(genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SHStraightStairsDown =
  result = SHStraightStairsDown()
  construct(result, genDepth, random, box, direction)
proc newTemplateStructurePiece*(genDepth: int32): TemplateStructurePiece =
  result = TemplateStructurePiece()
  construct(result, genDepth)
proc newVillageFeature*(): VillageFeature =
  result = VillageFeature()
  construct(result)
proc newVillageStart*(biomeSource: BiomeSource, random: var Random, chunkX: int32, chunkZ: int32, size: int32): VillageStart =
  result = VillageStart()
  construct(result, biomeSource, random, chunkX, chunkZ, size)
proc newVillagePiece*(): VillagePiece =
  result = VillagePiece()
  construct(result)
proc newVillagePiece*(start: StartPiece, genDepth: int32): VillagePiece =
  result = VillagePiece()
  construct(result, start, genDepth)
proc newStartPiece*(biomeSource: BiomeSource, genDepth: int32, random: var Random, x: int32, z: int32, weights: var seq[PieceWeight], size: int32, abandoned: bool): StartPiece =
  result = StartPiece()
  construct(result, biomeSource, genDepth, random, x, z, weights, size, abandoned)
proc newWell*(start: StartPiece, genDepth: int32, random: var Random, x: int32, z: int32): Well =
  result = Well()
  construct(result, start, genDepth, random, x, z)
proc newSimpleHouse*(): SimpleHouse =
  result = SimpleHouse()
  construct(result)
proc newSimpleHouse*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SimpleHouse =
  result = SimpleHouse()
  construct(result, start, genDepth, random, box, direction)
proc newSmallTemple*(): SmallTemple =
  result = SmallTemple()
  construct(result)
proc newSmallTemple*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SmallTemple =
  result = SmallTemple()
  construct(result, start, genDepth, random, box, direction)
proc newBookHouse*(): BookHouse =
  result = BookHouse()
  construct(result)
proc newBookHouse*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): BookHouse =
  result = BookHouse()
  construct(result, start, genDepth, random, box, direction)
proc newSmallHut*(): SmallHut =
  result = SmallHut()
  construct(result)
proc newSmallHut*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): SmallHut =
  result = SmallHut()
  construct(result, start, genDepth, random, box, direction)
proc newPigHouse*(): PigHouse =
  result = PigHouse()
  construct(result)
proc newPigHouse*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): PigHouse =
  result = PigHouse()
  construct(result, start, genDepth, random, box, direction)
proc newDoubleFarmland*(): DoubleFarmland =
  result = DoubleFarmland()
  construct(result)
proc newDoubleFarmland*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): DoubleFarmland =
  result = DoubleFarmland()
  construct(result, start, genDepth, random, box, direction)
proc newFarmland*(): Farmland =
  result = Farmland()
  construct(result)
proc newFarmland*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): Farmland =
  result = Farmland()
  construct(result, start, genDepth, random, box, direction)
proc newSmithy*(): Smithy =
  result = Smithy()
  construct(result)
proc newSmithy*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): Smithy =
  result = Smithy()
  construct(result, start, genDepth, random, box, direction)
proc newTwoRoomHouse*(): TwoRoomHouse =
  result = TwoRoomHouse()
  construct(result)
proc newTwoRoomHouse*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): TwoRoomHouse =
  result = TwoRoomHouse()
  construct(result, start, genDepth, random, box, direction)
proc newLightPost*(): LightPost =
  result = LightPost()
  construct(result)
proc newLightPost*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): LightPost =
  result = LightPost()
  construct(result, start, genDepth, random, box, direction)
proc newStraightRoad*(): StraightRoad =
  result = StraightRoad()
  construct(result)
proc newStraightRoad*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): StraightRoad =
  result = StraightRoad()
  construct(result, start, genDepth, random, box, direction)
proc newWell*(): Well =
  result = Well()
  construct(result)
proc newWell*(start: StartPiece, genDepth: int32, random: var Random, box: BoundingBox, direction: int32): Well =
  result = Well()
  construct(result, start, genDepth, random, box, direction)
proc newWoodlandMansionFeature*(levelSource: RandomLevelSource): WoodlandMansionFeature =
  result = WoodlandMansionFeature()
  construct(result, levelSource)
proc newWoodlandMansionStart*(): WoodlandMansionStart =
  result = WoodlandMansionStart()
  construct(result)
proc newWoodlandMansionStart*(dimension: Dimension, source: RandomLevelSource, random: var Random, chunkX: int32, chunkZ: int32): WoodlandMansionStart =
  result = WoodlandMansionStart()
  construct(result, dimension, source, random, chunkX, chunkZ)
proc newWoodlandMansionPiecesWoodlandMansionPiece*(manager: var StructureManager, name: string, pos: BlockPos, rotation: Rotation): WoodlandMansionPiecesWoodlandMansionPiece =
  result = WoodlandMansionPiecesWoodlandMansionPiece()
  construct(result, manager, name, pos, rotation)
proc newWoodlandMansionPiecesWoodlandMansionPiece*(manager: var StructureManager, name: string, pos: BlockPos, rotation: Rotation, mirror: Mirror): WoodlandMansionPiecesWoodlandMansionPiece =
  result = WoodlandMansionPiecesWoodlandMansionPiece()
  construct(result, manager, name, pos, rotation, mirror)
proc newWoodlandMansionPiecesWoodlandMansionPiece*(manager: var StructureManager): WoodlandMansionPiecesWoodlandMansionPiece =
  result = WoodlandMansionPiecesWoodlandMansionPiece()
  construct(result, manager)
proc initWoodlandMansionPiecesMansionPiecePlacer*(manager: var StructureManager, random: var Random): WoodlandMansionPiecesMansionPiecePlacer = construct(result, manager, random)
proc newWoodlandMansionPiecesSimpleGrid*(width: int32, height: int32, valueIfOutside: int32): WoodlandMansionPiecesSimpleGrid =
  result = WoodlandMansionPiecesSimpleGrid()
  construct(result, width, height, valueIfOutside)
proc initWoodlandMansionPiecesMansionGrid*(random: var Random): WoodlandMansionPiecesMansionGrid = construct(result, random)
proc initPerlinNoise*(levels: int32): PerlinNoise = construct(result, levels)
proc initPerlinNoise*(seed: uint32, levels: int32, minLevel: int32): PerlinNoise = construct(result, seed, levels, minLevel)
proc initPerlinNoise*(random: var Random, levels: int32, minLevel: int32): PerlinNoise = construct(result, random, levels, minLevel)
proc newLayer*(seedMixup: uint32): Layer =
  result = Layer()
  construct(result, seedMixup)
proc newRareBiomeSpotLayer*(seedMixup: uint32, parent: Layer): RareBiomeSpotLayer =
  result = RareBiomeSpotLayer()
  construct(result, seedMixup, parent)
proc newRegionHillsLayer*(seedMixup: uint32, parent: Layer, riverLayer: Layer): RegionHillsLayer =
  result = RegionHillsLayer()
  construct(result, seedMixup, parent, riverLayer)
proc newRemoveTooMuchOceanLayer*(seedMixup: uint32, parent: Layer): RemoveTooMuchOceanLayer =
  result = RemoveTooMuchOceanLayer()
  construct(result, seedMixup, parent)
proc newRiverInitLayer*(seedMixup: uint32, parent: Layer): RiverInitLayer =
  result = RiverInitLayer()
  construct(result, seedMixup, parent)
proc newRiverLayer*(seedMixup: uint32, parent: Layer): RiverLayer =
  result = RiverLayer()
  construct(result, seedMixup, parent)
proc newRiverMixerLayer*(seedMixup: uint32, biomes: Layer, rivers: Layer): RiverMixerLayer =
  result = RiverMixerLayer()
  construct(result, seedMixup, biomes, rivers)
proc newShoreLayer*(seedMixup: uint32, parent: Layer): ShoreLayer =
  result = ShoreLayer()
  construct(result, seedMixup, parent)
proc newSmoothLayer*(seedMixup: uint32, parent: Layer): SmoothLayer =
  result = SmoothLayer()
  construct(result, seedMixup, parent)
proc newVoronoiZoom*(seedMixup: uint32, parent: Layer): VoronoiZoom =
  result = VoronoiZoom()
  construct(result, seedMixup, parent)
proc newZoomLayer*(seedMixup: uint32, parent: Layer): ZoomLayer =
  result = ZoomLayer()
  construct(result, seedMixup, parent)
proc newDBStorage*(levelId: string, path: string, a2: string, a3: string): DBStorage =
  result = DBStorage()
  construct(result, levelId, path, a2, a3)
proc newEncryptedProxyEnv*(target: LeveldbEnv, key: string, contentId: string): EncryptedProxyEnv =
  result = EncryptedProxyEnv()
  construct(result, target, key, contentId)
proc newLeveldbSequentialFileEncrypted*(file: LeveldbSequentialFile, key: string): LeveldbSequentialFileEncrypted =
  result = LeveldbSequentialFileEncrypted()
  construct(result, file, key)
proc newLeveldbWritableFileEncrypted*(file: LeveldbWritableFile, contentId: string, key: string): LeveldbWritableFileEncrypted =
  result = LeveldbWritableFileEncrypted()
  construct(result, file, contentId, key)
proc newLegacyChunkStorage*(parent: ChunkSource, levelStorage: LevelStorage, storageVersion: StorageVersion): LegacyChunkStorage =
  result = LegacyChunkStorage()
  construct(result, parent, levelStorage, storageVersion)
proc newRegionFile*(directory: string): RegionFile =
  result = RegionFile()
  construct(result, directory)
proc initAABBBucket*(): AABBBucket = construct(result)
proc newCapacitorComponent*(): CapacitorComponent =
  result = CapacitorComponent()
  construct(result)
proc initToken*(text: string): Token = construct(result, text)
proc newAttributeInstanceDelegate*(instance: AttributeInstance): AttributeInstanceDelegate =
  result = AttributeInstanceDelegate()
  construct(result, instance)
proc newAgentCommandsCommand*(player: Player, component: AgentCommandComponent, name: string): AgentCommandsCommand =
  result = AgentCommandsCommand()
  construct(result, player, component, name)
proc newAgentCommandsMoveCommand*(player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection): AgentCommandsMoveCommand =
  result = AgentCommandsMoveCommand()
  construct(result, player, component, direction)
proc newAgentCommandsTurnCommand*(player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection): AgentCommandsTurnCommand =
  result = AgentCommandsTurnCommand()
  construct(result, player, component, direction)
proc newAgentCommandsAttackCommand*(player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection): AgentCommandsAttackCommand =
  result = AgentCommandsAttackCommand()
  construct(result, player, component, direction)
proc newAgentCommandsInspectCommand*(player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection): AgentCommandsInspectCommand =
  result = AgentCommandsInspectCommand()
  construct(result, player, component, direction)
proc newAgentCommandsInspectDataCommand*(player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection): AgentCommandsInspectDataCommand =
  result = AgentCommandsInspectDataCommand()
  construct(result, player, component, direction)
proc newAgentCommandsDetectCommand*(player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection): AgentCommandsDetectCommand =
  result = AgentCommandsDetectCommand()
  construct(result, player, component, direction)
proc newAgentCommandsDetectRedstoneCommand*(player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection): AgentCommandsDetectRedstoneCommand =
  result = AgentCommandsDetectRedstoneCommand()
  construct(result, player, component, direction)
proc newAgentCommandsDestroyCommand*(player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection): AgentCommandsDestroyCommand =
  result = AgentCommandsDestroyCommand()
  construct(result, player, component, direction)
proc newAgentCommandsDropCommand*(player: Player, component: AgentCommandComponent, slot: int32, quantity: int32, direction: AgentCommandsDirection): AgentCommandsDropCommand =
  result = AgentCommandsDropCommand()
  construct(result, player, component, slot, quantity, direction)
proc newAgentCommandsDropAllCommand*(player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection): AgentCommandsDropAllCommand =
  result = AgentCommandsDropAllCommand()
  construct(result, player, component, direction)
proc newAgentCommandsTransferToCommand*(player: Player, component: AgentCommandComponent, a2: int32, a3: int32, a4: int32): AgentCommandsTransferToCommand =
  result = AgentCommandsTransferToCommand()
  construct(result, player, component, a2, a3, a4)
proc newAgentCommandsCollectCommand*(player: Player, component: AgentCommandComponent, a2: int32, specification: AgentCommandsCollectCommandCollectionSpecification): AgentCommandsCollectCommand =
  result = AgentCommandsCollectCommand()
  construct(result, player, component, a2, specification)
proc newAgentCommandsPlaceCommand*(player: Player, component: AgentCommandComponent, item: ItemInstance, slot: int32, direction: AgentCommandsDirection): AgentCommandsPlaceCommand =
  result = AgentCommandsPlaceCommand()
  construct(result, player, component, item, slot, direction)
proc newAgentCommandsGetItemCountCommand*(player: Player, component: AgentCommandComponent, itemCount: int32): AgentCommandsGetItemCountCommand =
  result = AgentCommandsGetItemCountCommand()
  construct(result, player, component, itemCount)
proc newAgentCommandsGetItemSpaceCommand*(player: Player, component: AgentCommandComponent, a2: int32, a3: int32): AgentCommandsGetItemSpaceCommand =
  result = AgentCommandsGetItemSpaceCommand()
  construct(result, player, component, a2, a3)
proc newAgentCommandsGetItemDetailsCommand*(player: Player, component: AgentCommandComponent, item: ItemInstance): AgentCommandsGetItemDetailsCommand =
  result = AgentCommandsGetItemDetailsCommand()
  construct(result, player, component, item)
proc newAgentCommandsTillCommand*(player: Player, component: AgentCommandComponent, itemName: string, direction: AgentCommandsDirection): AgentCommandsTillCommand =
  result = AgentCommandsTillCommand()
  construct(result, player, component, itemName, direction)
proc newAgentCommandExecutionGoal*(mob: Mob): AgentCommandExecutionGoal =
  result = AgentCommandExecutionGoal()
  construct(result, mob)
proc newAvoidMobGoal*(mob: Mob, maxDist: float32, a2: float32, a3: float32, a4: float32): AvoidMobGoal =
  result = AvoidMobGoal()
  construct(result, mob, maxDist, a2, a3, a4)
proc newAvoidMobTypeGoal*(mob: Mob, avoidTypes: seq[MobDescriptor], maxDist: float32, a3: float32, a4: float32, a5: float32): AvoidMobTypeGoal =
  result = AvoidMobTypeGoal()
  construct(result, mob, avoidTypes, maxDist, a3, a4, a5)
proc newBegGoal*(mob: Mob, items: seq[int16], lookDistance: float32, minLookTime: int32, maxLookTime: int32): BegGoal =
  result = BegGoal()
  construct(result, mob, items, lookDistance, minLookTime, maxLookTime)
proc newBreakDoorGoal*(mob: Mob): BreakDoorGoal =
  result = BreakDoorGoal()
  construct(result, mob)
proc newBreedGoal*(mob: Mob, speed: float32): BreedGoal =
  result = BreedGoal()
  construct(result, mob, speed)
proc newChargeAttackGoal*(mob: Mob): ChargeAttackGoal =
  result = ChargeAttackGoal()
  construct(result, mob)
proc newControlledByPlayerGoal*(mob: Mob): ControlledByPlayerGoal =
  result = ControlledByPlayerGoal()
  construct(result, mob)
proc newDefendVillageTargetGoal*(mob: Mob, targetTypes: seq[MobDescriptor]): DefendVillageTargetGoal =
  result = DefendVillageTargetGoal()
  construct(result, mob, targetTypes)
proc newDoorInteractGoal*(mob: Mob): DoorInteractGoal =
  result = DoorInteractGoal()
  construct(result, mob)
proc newDragonChargePlayerGoal*(dragon: EnderDragon): DragonChargePlayerGoal =
  result = DragonChargePlayerGoal()
  construct(result, dragon)
proc newDragonDeathGoal*(dragon: EnderDragon): DragonDeathGoal =
  result = DragonDeathGoal()
  construct(result, dragon)
proc newDragonFlamingGoal*(dragon: EnderDragon): DragonFlamingGoal =
  result = DragonFlamingGoal()
  construct(result, dragon)
proc newDragonHoldingPatternGoal*(dragon: EnderDragon): DragonHoldingPatternGoal =
  result = DragonHoldingPatternGoal()
  construct(result, dragon)
proc newDragonLandingGoal*(dragon: EnderDragon): DragonLandingGoal =
  result = DragonLandingGoal()
  construct(result, dragon)
proc newDragonScanningGoal*(dragon: EnderDragon): DragonScanningGoal =
  result = DragonScanningGoal()
  construct(result, dragon)
proc newDragonStrafePlayerGoal*(dragon: EnderDragon): DragonStrafePlayerGoal =
  result = DragonStrafePlayerGoal()
  construct(result, dragon)
proc newDragonTakeoffGoal*(dragon: EnderDragon): DragonTakeoffGoal =
  result = DragonTakeoffGoal()
  construct(result, dragon)
proc newEatBlockGoal*(mob: Mob, onEat: DefinitionTrigger): EatBlockGoal =
  result = EatBlockGoal()
  construct(result, mob, onEat)
proc newFindMountGoal*(mob: Mob, a1: float32): FindMountGoal =
  result = FindMountGoal()
  construct(result, mob, a1)
proc newFleeSunGoal*(mob: Mob, speed: float32): FleeSunGoal =
  result = FleeSunGoal()
  construct(result, mob, speed)
proc newFloatGoal*(mob: Mob): FloatGoal =
  result = FloatGoal()
  construct(result, mob)
proc newFloatWanderGoal*(mob: Mob, a1: float32, a2: float32, a3: float32): FloatWanderGoal =
  result = FloatWanderGoal()
  construct(result, mob, a1, a2, a3)
proc newFollowCaravanGoal*(mob: Mob, speed: float32, maxCaravanSize: int32, types: seq[MobDescriptor]): FollowCaravanGoal =
  result = FollowCaravanGoal()
  construct(result, mob, speed, maxCaravanSize, types)
proc newFollowOwnerGoal*(mob: Mob, speed: float32, startDist: float32, stopDist: float32): FollowOwnerGoal =
  result = FollowOwnerGoal()
  construct(result, mob, speed, startDist, stopDist)
proc newFollowParentGoal*(mob: Mob, speed: float32): FollowParentGoal =
  result = FollowParentGoal()
  construct(result, mob, speed)
proc newBehaviorDataDataProxy*(name: string, kind: BehaviorDataDataType): BehaviorDataDataProxy =
  result = BehaviorDataDataProxy()
  construct(result, name, kind)
proc initImprovedNoise*(): ImprovedNoise = construct(result)
proc initImprovedNoise*(random: var Random): ImprovedNoise = construct(result, random)
proc newAddDeepOceanLayer*(seedMixup: uint32, parent: Layer): AddDeepOceanLayer =
  result = AddDeepOceanLayer()
  construct(result, seedMixup, parent)
proc newAddEdgeLayer*(seedMixup: uint32, parent: Layer, mode: AddEdgeLayerMode): AddEdgeLayer =
  result = AddEdgeLayer()
  construct(result, seedMixup, parent, mode)
proc newAddIslandLayer*(seedMixup: uint32, parent: Layer): AddIslandLayer =
  result = AddIslandLayer()
  construct(result, seedMixup, parent)
proc newAddMushroomIslandLayer*(seedMixup: uint32, parent: Layer): AddMushroomIslandLayer =
  result = AddMushroomIslandLayer()
  construct(result, seedMixup, parent)
proc newAddSnowLayer*(seedMixup: uint32, parent: Layer): AddSnowLayer =
  result = AddSnowLayer()
  construct(result, seedMixup, parent)
proc newBiomeEdgeLayer*(seedMixup: uint32, parent: Layer, unk2c: bool): BiomeEdgeLayer =
  result = BiomeEdgeLayer()
  construct(result, seedMixup, parent, unk2c)
proc newBiomeInitLayer*(seedMixup: uint32, parent: Layer, generator: GeneratorType): BiomeInitLayer =
  result = BiomeInitLayer()
  construct(result, seedMixup, parent, generator)
proc newFuzzyZoomLayer*(seedMixup: uint32, parent: Layer): FuzzyZoomLayer =
  result = FuzzyZoomLayer()
  construct(result, seedMixup, parent)
proc newIslandLayer*(seedMixup: uint32): IslandLayer =
  result = IslandLayer()
  construct(result, seedMixup)
proc newBackupProxyEnv*(target: LeveldbEnv): BackupProxyEnv =
  result = BackupProxyEnv()
  construct(result, target)
proc newDBChunkStorage*(parent: ChunkSource, storage: DBStorage): DBChunkStorage =
  result = DBChunkStorage()
  construct(result, parent, storage)
proc newLootItemRandomChanceCondition*(chance: float32): LootItemRandomChanceCondition =
  result = LootItemRandomChanceCondition()
  construct(result, chance)
proc newLootItemRandomChanceWithLootingCondition*(chance: float32, lootingMultiplier: float32): LootItemRandomChanceWithLootingCondition =
  result = LootItemRandomChanceWithLootingCondition()
  construct(result, chance, lootingMultiplier)
proc newLootItemRandomChanceWithSpecialModifierCondition*(chance: float32): LootItemRandomChanceWithSpecialModifierCondition =
  result = LootItemRandomChanceWithSpecialModifierCondition()
  construct(result, chance)
proc newLootItemRandomDifficultyChanceCondition*(json: JsonValue): LootItemRandomDifficultyChanceCondition =
  result = LootItemRandomDifficultyChanceCondition()
  construct(result, json)
proc newLeveldbDBImpl*(rawOptions: LeveldbOptions, dbname: string): LeveldbDBImpl =
  result = LeveldbDBImpl()
  construct(result, rawOptions, dbname)
proc initLeveldbLogReader*(file: LeveldbSequentialFile, reporter: LeveldbLogReaderReporter, checksum: bool, initialOffset: uint64): LeveldbLogReader = construct(result, file, reporter, checksum, initialOffset)
proc initLeveldbLogWriter*(dest: LeveldbWritableFile): LeveldbLogWriter = construct(result, dest)
proc initLeveldbLogWriter*(dest: LeveldbWritableFile, destLength: uint64): LeveldbLogWriter = construct(result, dest, destLength)
proc initLeveldbMemTable*(cmp: LeveldbInternalKeyComparator): LeveldbMemTable = construct(result, cmp)
proc initLeveldbTableCache*(dbname: string, options: ptr LeveldbOptions, entries: int32): LeveldbTableCache = construct(result, dbname, options, entries)
proc initLeveldbVersionSet*(dbname: string, options: ptr LeveldbOptions, tableCache: ptr LeveldbTableCache, cmp: LeveldbInternalKeyComparator): LeveldbVersionSet = construct(result, dbname, options, tableCache, cmp)
proc initLeveldbVersionSetBuilder*(vset: ptr LeveldbVersionSet, base: ptr LeveldbVersion): LeveldbVersionSetBuilder = construct(result, vset, base)
proc initLeveldbCompaction*(level: int32): LeveldbCompaction = construct(result, level)
proc initLeveldbWriteBatch*(): LeveldbWriteBatch = construct(result)
proc initLeveldbPortMutex*(): LeveldbPortMutex = construct(result)
proc initLeveldbPortCondVar*(mu: ptr LeveldbPortMutex): LeveldbPortCondVar = construct(result, mu)
proc newLeveldbIterator*(): LeveldbIterator =
  result = LeveldbIterator()
  construct(result)
proc initLeveldbTableBuilder*(a0: LeveldbOptions, a1: LeveldbWritableFile): LeveldbTableBuilder = construct(result, a0, a1)
proc initLeveldbArena*(): LeveldbArena = construct(result)
proc initLeveldbOptions*(): LeveldbOptions = construct(result)
proc initLevelDbStatus*(a0: LeveldbStatusCode, a1: LeveldbSlice, a2: LeveldbSlice): LevelDbStatus = construct(result, a0, a1, a2)
proc initLeveldbLookupKey*(a0: LeveldbSlice, a1: uint64): LeveldbLookupKey = construct(result, a0, a1)
proc initLeveldbBlock*(a0: LeveldbBlockContents): LeveldbBlock = construct(result, a0)
proc initLeveldbBlockBuilder*(a0: ptr LeveldbOptions): LeveldbBlockBuilder = construct(result, a0)
proc initLeveldbFilterBlockBuilder*(a0: LeveldbFilterPolicy): LeveldbFilterBlockBuilder = construct(result, a0)
proc initLeveldbFilterBlockReader*(a0: LeveldbFilterPolicy, a1: LeveldbSlice): LeveldbFilterBlockReader = construct(result, a0, a1)
proc initRakBitStream*(): RakBitStream = construct(result)
proc initRakBitStream*(a0: uint32): RakBitStream = construct(result, a0)
proc initRakBitStream*(a0: ptr uint8, a1: uint32, a2: bool): RakBitStream = construct(result, a0, a1, a2)
proc initCSHA1*(): CSHA1 = construct(result)
proc initRakAddressOrGuid*(a0: ptr RakPacket): RakAddressOrGuid = construct(result, a0)
proc initRakSocketDescriptor*(): RakSocketDescriptor = construct(result)
proc initRakSocketDescriptor*(a0: uint16, a1: cstring): RakSocketDescriptor = construct(result, a0, a1)
proc initRakSystemAddress*(): RakSystemAddress = construct(result)
proc initRakSystemAddress*(a0: cstring): RakSystemAddress = construct(result, a0)
proc initRakSystemAddress*(a0: cstring, a1: uint16): RakSystemAddress = construct(result, a0, a1)
proc initRakNetNetworkAdapter*(): RakNetNetworkAdapter = construct(result)
proc initRakNetGuid*(): RakNetGuid = construct(result)
proc newRakNetRakPeer*(): RakNetRakPeer =
  result = RakNetRakPeer()
  construct(result)
proc initRakNetRakPeerRemoteSystemStruct*(): RakNetRakPeerRemoteSystemStruct = construct(result)
proc initRakNetRakString*(): RakNetRakString = construct(result)
proc initRakNetRakString*(a0: ptr RakNetRakStringSharedString): RakNetRakString = construct(result, a0)
proc initRakNetRakString*(a0: char): RakNetRakString = construct(result, a0)
proc initRakNetRakString*(a0: uint8): RakNetRakString = construct(result, a0)
proc initRakNetRakString*(a0: ptr uint8, a1: pointer): RakNetRakString = construct(result, a0, a1)
proc initRakNetRakString*(a0: cstring, a1: pointer): RakNetRakString = construct(result, a0, a1)
proc initRakNetRakString*(a0: RakNetRakString): RakNetRakString = construct(result, a0)
proc initRakNetRakNetRandom*(): RakNetRakNetRandom = construct(result)
proc initRakNetBPSTrackerTimeAndValue2*(): RakNetBPSTrackerTimeAndValue2 = construct(result)
proc initRakNetBPSTrackerTimeAndValue2*(t: uint64, v1: uint64): RakNetBPSTrackerTimeAndValue2 = construct(result, t, v1)
proc initRakNetBPSTracker*(): RakNetBPSTracker = construct(result)
proc initRakNetReliabilityLayer*(): RakNetReliabilityLayer = construct(result)
proc initRakNetSignaledEvent*(): RakNetSignaledEvent = construct(result)
proc initRakNetSimpleMutex*(): RakNetSimpleMutex = construct(result)
proc initRakNetStringCompressor*(): RakNetStringCompressor = construct(result)
proc initRakNetStringTable*(): RakNetStringTable = construct(result)
proc newRakNetTCPInterface*(): RakNetTCPInterface =
  result = RakNetTCPInterface()
  construct(result)
proc initWSAStartupSingleton*(): WSAStartupSingleton = construct(result)
proc initRakNetCCRakNetSlidingWindow*(): RakNetCCRakNetSlidingWindow = construct(result)
proc initDataStructuresByteQueue*(): DataStructuresByteQueue = construct(result)
proc initRakNetHuffmanEncodingTree*(): RakNetHuffmanEncodingTree = construct(result)
proc initRakNetLocklessUint32_t*(): RakNetLocklessUint32_t = construct(result)
proc initRakNetLocklessUint32_t*(a0: uint32): RakNetLocklessUint32_t = construct(result, a0)
proc newRakNetPluginInterface2*(): RakNetPluginInterface2 =
  result = RakNetPluginInterface2()
  construct(result)
proc newRakNetRakNetSocket2*(): RakNetRakNetSocket2 =
  result = RakNetRakNetSocket2()
  construct(result)
proc newRakNetRNS2_Berkley*(): RakNetRNS2_Berkley =
  result = RakNetRNS2_Berkley()
  construct(result)
proc initMceImageDescription*(width: uint32, height: uint32, format: MceTextureFormat, arraySize: uint32, isCubemap: bool): MceImageDescription = construct(result, width, height, format, arraySize, isCubemap)
proc initMceTextureDescription*(image: MceImageDescription, bindFlags: MceBindFlagsBit): MceTextureDescription = construct(result, image, bindFlags)
proc initMceImageBuffer*(description: MceImageDescription): MceImageBuffer = construct(result, description)
proc initMceImageBuffer*(other: var MceImageBuffer): MceImageBuffer = construct(result, other)
proc initResourceInformation*(description: string, version: SemVersion, uuid: MceUUID, resourceType: string, entry: string): ResourceInformation = construct(result, description, version, uuid, resourceType, entry)
proc initResourceInformation*(description: string, version: SemVersion, uuid: MceUUID, resourceType: ResourceInformationResourceType, entry: string): ResourceInformation = construct(result, description, version, uuid, resourceType, entry)
proc initPackIdVersion*(): PackIdVersion = construct(result)
proc initPackIdVersion*(id: string, version: string): PackIdVersion = construct(result, id, version)
proc initPackIdVersion*(id: MceUUID, version: SemVersion): PackIdVersion = construct(result, id, version)
proc initLegacyPackIdVersion*(id: string, version: string): LegacyPackIdVersion = construct(result, id, version)
proc initMceTextureContainer*(other: var MceTextureContainer): MceTextureContainer = construct(result, other)
proc initMceTextureContainer*(image: var MceImageBuffer): MceTextureContainer = construct(result, image)
proc initMceTextureContainer*(rawImage: var string): MceTextureContainer = construct(result, rawImage)
proc initSemVersion*(): SemVersion = construct(result)
proc initSemVersion*(major: uint16, minor: uint16, patch: uint16, preRelease: string, buildMeta: string, anyVersion: bool): SemVersion = construct(result, major, minor, patch, preRelease, buildMeta, anyVersion)
proc initMceClock*(): MceClock = construct(result)
proc newStopwatchNLast*(n: int32): StopwatchNLast =
  result = StopwatchNLast()
  construct(result, n)
proc newStopwatch*(): Stopwatch =
  result = Stopwatch()
  construct(result)
proc initFilePathManager*(rootPath: string, a1: bool): FilePathManager = construct(result, rootPath, a1)
proc initInitOnce*(action: proc () {.closure, raises: [].}): InitOnce = construct(result, action)
proc initMCRESULT*(success: bool, category: MCCATEGORY, code: uint16): MCRESULT = construct(result, success, category, code)
proc initMCRESULT*(fullCode: int32): MCRESULT = construct(result, fullCode)
proc newMemoryTracker*(name: string, parent: MemoryTracker): MemoryTracker =
  result = MemoryTracker()
  construct(result, name, parent)
proc initPropertyBag*(): PropertyBag = construct(result)
proc initPropertyBag*(json: JsonValue): PropertyBag = construct(result, json)
proc initPropertyBag*(text: string): PropertyBag = construct(result, text)
proc newCryptoAsymmetricAsymmetric*(system: CryptoAsymmetricSystem): CryptoAsymmetricAsymmetric =
  result = CryptoAsymmetricAsymmetric()
  construct(result, system)
proc newCryptoAsymmetricOpenSSLInterface*(system: CryptoAsymmetricSystem): CryptoAsymmetricOpenSSLInterface =
  result = CryptoAsymmetricOpenSSLInterface()
  construct(result, system)
proc newCryptoHashHash*(hashType: CryptoHashHashType): CryptoHashHash =
  result = CryptoHashHash()
  construct(result, hashType)
proc initCryptoHashHMAC*(hashType: CryptoHashHashType, key: string, a2: int32): CryptoHashHMAC = construct(result, hashType, key, a2)
proc newCryptoHashOpenSSLHashInterface*(hashType: CryptoHashHashType): CryptoHashOpenSSLHashInterface =
  result = CryptoHashOpenSSLHashInterface()
  construct(result, hashType)
proc newCryptoPkcs7Pkcs7Verifier*(): CryptoPkcs7Pkcs7Verifier =
  result = CryptoPkcs7Pkcs7Verifier()
  construct(result)
proc initCryptoRandomRandom*(): CryptoRandomRandom = construct(result)
proc newCryptoSymmetricSymmetric*(system: CryptoSymmetricSystem, mode: CryptoSymmetricOperationMode): CryptoSymmetricSymmetric =
  result = CryptoSymmetricSymmetric()
  construct(result, system, mode)
proc newCryptoPkcs7OpenSSLpkcs7Interface*(): CryptoPkcs7OpenSSLpkcs7Interface =
  result = CryptoPkcs7OpenSSLpkcs7Interface()
  construct(result)
proc newCryptoSymmetricOpenSSLSymmetricInterface*(system: CryptoSymmetricSystem, mode: CryptoSymmetricOperationMode): CryptoSymmetricOpenSSLSymmetricInterface =
  result = CryptoSymmetricOpenSSLSymmetricInterface()
  construct(result, system, mode)
