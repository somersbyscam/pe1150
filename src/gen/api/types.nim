type
  MPMCQueue*[T] = object
    queue*: seq[T]
    lock*: bool
  SPSCQueueBlock*[T] = object
    front*: uint32
    localTail*: uint32
    tail*: uint32
    localFront*: uint32
    next*: ptr SPSCQueueBlock[T]
    data*: ptr UncheckedArray[T]
    sizeMask*: uint32
    rawThis*: pointer
  SPSCQueue*[T] = object
    frontBlock*: ptr SPSCQueueBlock[T]
    tailBlock*: ptr SPSCQueueBlock[T]
    largestBlockSize*: uint32
  ThreadLocal*[H] = object
    factory*: proc (): H {.closure, raises: [].}
    locals*: seq[H]
    mutex*: uint32
    keyCreated*: bool
    key*: uint32
  TempEPtr*[T] = object
    entity*: T
    id*: EntityUniqueID
    level* {.cursor.}: Level
    locked*: bool
  LeveldbSkipList*[T, U] = object
    compare*: U
    arena*: ptr LeveldbArena
    head*: ptr LeveldbSkipListNode[T, U]
    maxHeight*: int32
    rnd*: uint32
    hostNodes*: seq[pointer]
  LeveldbSkipListIterator*[T, U] = object
    list*: ptr LeveldbSkipList[T, U]
    node*: ptr LeveldbSkipListNode[T, U]
  LeveldbSkipListNode*[T, U] = object

    key*: T
    next*: UncheckedArray[ptr LeveldbSkipListNode[T, U]]
  DataStructuresHeapHeapNode*[T, U] = object
    weight*: T
    data*: U
  DataStructuresHeap*[T, U] = object
    heap*: DataStructuresList[DataStructuresHeapHeapNode[T, U]]
    optimizeNextSeriesPush*: bool
  DataStructuresList*[T] = object
    listArray*: ptr UncheckedArray[T]
    listSize*: uint32
    allocationSize*: uint32
  DataStructuresMap*[T, U] = object
    mapNodeList*: DataStructuresList[DataStructuresMapMapNode[T, U]]
    lastSearchIndex*: uint32
    lastSearchKey*: T
    lastSearchIndexValid*: bool
  DataStructuresMemoryPoolMemoryWithPage*[T] = object
    userMemory*: T
    parentPage*: ptr DataStructuresMemoryPoolPage[T]
  DataStructuresMemoryPoolPage*[T] = object
    availableStack*: ptr UncheckedArray[ptr DataStructuresMemoryPoolMemoryWithPage[T]]
    availableStackSize*: int32
    blockMemory*: ptr UncheckedArray[DataStructuresMemoryPoolMemoryWithPage[T]]
    next*: ptr DataStructuresMemoryPoolPage[T]
    prev*: ptr DataStructuresMemoryPoolPage[T]
  DataStructuresMemoryPool*[T] = object
    availablePages*: ptr DataStructuresMemoryPoolPage[T]
    unavailablePages*: ptr DataStructuresMemoryPoolPage[T]
    availablePagesSize*: int32
    unavailablePagesSize*: int32
    memoryPoolPageSize*: uint32
  DataStructuresOrderedList*[T, U] = object
    orderedList*: DataStructuresList[U]
  DataStructuresQueue*[T] = object
    queueArray*: ptr UncheckedArray[T]
    head*: uint32
    tail*: uint32
    allocationSize*: uint32
  DataStructuresRangeList*[T] = object
    ranges*: DataStructuresOrderedList[T, DataStructuresRangeNode[T]]
  DataStructuresThreadsafeAllocatingQueue*[T] = object
    memoryPool*: DataStructuresMemoryPool[T]
    memoryPoolMutex*: RakNetSimpleMutex
    queue*: DataStructuresQueue[ptr T]
    queueMutex*: RakNetSimpleMutex
  DataStructuresLinkedListNode*[T] = object
    item*: T
    prev*: ptr DataStructuresLinkedListNode[T]
    next*: ptr DataStructuresLinkedListNode[T]
  DataStructuresLinkedList*[T] = object
    listSize*: uint32
    root*: ptr DataStructuresLinkedListNode[T]
    position*: ptr DataStructuresLinkedListNode[T]
  DataStructuresMapMapNode*[T, U] = object
    mapNodeKey*: T
    mapNodeData*: U
  DataStructuresRangeNode*[T] = object
    minIndex*: T
    maxIndex*: T
  StdFutureResult*[T] = object
    error*: int32
    value*: T
    initialized*: bool
  StdFutureStateObj*[T] = object
    result*: ref StdFutureResult[T]
    mutex*: uint32
    cond*: uint32
    retrieved*: bool
    once*: uint32
    isAsync*: bool
    thread*: uint32
    joinOnce*: uint32
    storage*: ref StdFutureResult[T]
  StdFutureState*[T] = ref StdFutureStateObj[T]
  StdPromise*[T] = object
    future*: StdFutureState[T]
    storage*: ref StdFutureResult[T]
  BlockSoundType* = distinct int32
  LevelSoundEvent* = distinct int32
  LoopingSoundState* = object
    pos*: Vec3
    pitch*: float32
    volume*: float32
  MusicCategory* = distinct int32
  SoundSystemFMODLoopInfo* = object
    name*: string
    channel*: pointer
    sound*: pointer
    unkc*: int32
    state*: LoopingSoundState
    id*: uint64
    callback*: proc (a0: var LoopingSoundState) {.closure, raises: [].}
  SoundSystemFMODSoundInfo* = object
    name*: string
    channel*: pointer
    sound*: pointer
  SoundSystemGUID* = object
    data1*: uint32
    data2*: uint16
    data3*: uint16
    data4*: array[8, uint8]
  TTSEventPriority* = distinct int32
  EventToSoundListMap* = object
    sounds*: HashMap[int32, ref HashMap[int32, Sound]]
    minVolume*: float32
    maxVolume*: float32
    minPitch*: float32
    maxPitch*: float32
  UISoundPlayer* = ref object of RootObj
  MinecraftUISoundPlayer* = ref object of UISoundPlayer
    game* {.cursor.}: MinecraftGame
  Music* = object
    category*: MusicCategory
    name*: string
    minDelay*: int32
    maxDelay*: int32
  MusicManager* = object
    nextMusicDelay*: int32
    random*: Random
    soundPlayer* {.cursor.}: SoundPlayer
    currentMusic*: ptr Music
    currentCategory*: MusicCategory
  SoundPlayer* = ref object of RootObj
  NullSoundPlayer* = ref object of SoundPlayer
  Sound* = object
    name*: string
    minVolume*: float32
    minPitch*: float32
    maxVolume*: float32
    maxPitch*: float32
  SoundEngine* = ref object of SoundPlayer
    soundSystem*: SoundSystemFMOD
    unkc4*: seq[pointer]
    unkd0*: ptr SoundItem
    soundRepository*: SoundRepository
    options* {.cursor.}: Options
    resourcePackManager* {.cursor.}: ResourcePackManager
    muted*: bool
    musicFading*: bool
    unkfe*: bool
    soundMapping*: SoundMapping
    resourceLoadManager*: ptr ResourceLoadManager
    lowMemoryDevice*: bool
  SoundEvent* = ref object of RootObj
    flag*: bool
    name*: string
    loadedLookup*: seq[int32]
    sounds*: seq[SoundItem]
  SoundItem* = object
    loaded*: bool
    soundName*: string
    volume*: float32
    minDistance*: float32
    stream*: bool
    positional*: bool
  SoundMapping* = ref object of RootObj
    eventSounds*: HashMap[int32, Sound]
    entitySounds*: HashMap[int32, ref HashMap[int32, Sound]]
    blockSounds*: HashMap[int32, ref HashMap[int32, Sound]]
    entityInteractiveSounds*: SoundMappingEntityInteractiveSounds
  SoundMappingEntityInteractiveSounds* = object
    blockSounds*: HashMap[int32, ref HashMap[int32, Sound]]
    entitySounds*: HashMap[int32, EventToSoundListMap]
  SoundRepository* = object
    mutex*: uint32
    events*: HashMap[string, SoundEvent]
  SoundSystemBase* = ref object of RootObj
  SoundSystemFMOD* = ref object of SoundSystemBase
    playingSounds*: seq[SoundSystemFMODSoundInfo]
    loops*: seq[SoundSystemFMODLoopInfo]
    pendingLoops*: HashMap[string, SoundSystemFMODLoopInfo]
    nextLoopId*: uint64
    initialized*: bool
    system*: pointer
    masterGroup*: pointer
    soundGroup*: pointer
    musicGroup*: pointer
    musicChannel*: pointer
    loadedSounds*: HashMap[string, pointer]
    lock*: bool
    currentMusicEvent*: string
    currentMusicName*: string
    listenerForward*: Vec3
    listenerUp*: Vec3
    listenerPos*: array[3, float32]
    listenerVelocity*: array[3, float32]
    unkb0*: int32
    resourceLoader* {.cursor.}: ResourceLoader
    unkb8*: string
    unkbc*: string
  TTSEvent* = ref object of RootObj
    text*: string
    priority*: TTSEventPriority
    timestamp*: int32
  TTSManager* = object
    events*: seq[TTSEvent]
    current*: TTSEvent
  AchievementData* = object
    unk0*: string
    unk4*: string
    unk8*: string
    unkc*: string
    unk10*: int32
    unk14*: string
    unk18*: int32
    unk1c*: int32
    unk20*: float32
    unk24*: int32
    unk28*: int32
  ActivationUri* = object
    verb*: string
    arguments*: HashMap[string, string]
  AppPlatformListener* = ref object of RootObj
    platform* {.cursor.}: AppPlatform
    link*: ListLink
  App* = ref object of AppPlatformListener
    initialized*: bool
    wantsToQuit*: bool
    context*: ptr AppContext
  AppLifecycleContext* = object
    transition*: uint8
    hasGraphicsContext*: bool
    focus*: bool
    hasWindowFocus*: bool
  AppContext* = object
  ClientPlayMode* = distinct int32
  InventoryOptions* = object
    searchString*: string
    tab*: int32
  LocalEventRecord* = object
    name*: string
    common*: seq[(string, JsonValue)]
    props*: seq[(string, JsonValue)]
    measurements*: seq[(string, int32, JsonValue)]
  LoadingState* = distinct int32
  LocalPlayerMovementAxis* = distinct int32
  LocalPlayerRegionListener* = object
    onRegionDestroyed*: proc () {.closure, raises: [].}
  MinecraftEventingAcquisitionMethod* = distinct int32
  MinecraftEventingAuthenticationOutcome* = distinct int32
  MinecraftEventingBlockPlacementMethod* = distinct int32
  MinecraftEventingConnectionFailureReason* = distinct int32
  MinecraftEventingEduSignInStage* = distinct int32
  MinecraftEventingExportOutcome* = distinct int32
  MinecraftEventingFileTransmissionDirection* = distinct int32
  MinecraftEventingFileTransmissionState* = distinct int32
  MinecraftEventingFileTransmissionType* = distinct int32
  MinecraftEventingNetworkType* = distinct int32
  MinecraftEventingPurchaseResult* = distinct int32
  MinecraftEventingPurchaseStage* = distinct int32
  MinecraftEventingSignInStage* = distinct int32
  MinecraftEventingTeleportationCause* = distinct int32
  MinecraftEventingUseMethod* = distinct int32
  Offer* = object
  ProfilerLiteTelemetry* = object
  PushNotificationMessage* = object
  RemixExportData* = object
  RequestTelemetry* = object
  ResourcePackResponse* = distinct int32
  SocialGameConnectionInfo* = object
    connectionType*: int16
    hostIp*: string
    port*: int32
    unkc*: string
    thirdParty*: ThirdPartyInfo
  GameCallbacks* = ref object of RootObj
  ClientInstanceCallbacks* = ref object of GameCallbacks
    client* {.cursor.}: ClientInstance
  ClientInstance* = ref object of RootObj
    gameCallbacksBase*: GameCallbacks
    skinInfoFactoryBase*: SkinInfoFactory
    unk8*: int32
    unkc*: int32
    unk10*: int32
    unk14* {.cursor.}: IMinecraftApp
    minecraftGame* {.cursor.}: MinecraftGame
    serverData*: Minecraft
    holoInput*: HolographicPlatform
    voiceSystem*: VoiceSystem
    unk28* {.cursor.}: Entity
    cameraTargetEntity* {.cursor.}: Entity
    localPlayer* {.cursor.}: LocalPlayer
    inProgressBAI*: ref BuildActionIntention
    unk38*: int32
    unk3c*: float32
    unk40*: float32
    realityModeToggleTriggered*: bool
    clientPlayMode*: ClientPlayMode
    unk4c*: bool
    unk50*: int64
    unk58*: bool
    dictationText*: string
    uiWidth*: int32
    uiHeight*: int32
    lastPointerLocation*: Vec3
    unk74*: TaskGroup
    displayPosition*: bool
  ProgressHandler* = ref object of RootObj
    kind*: int32
    loadingBarShown*: bool
  EmptyProgressHandler* = ref object of ProgressHandler
  FileCopyProgressHandlerAlive* = ref object
    weakAnchor*: WeakAnchor
    flag*: bool
  FileCopyProgressHandler* = ref object of ProgressHandler
    unkc*: string
    location*: ResourceLocation
    unk1c*: bool
    unk20*: string
    unk24*: bool
    finished*: bool
    succeeded*: bool
    alive*: FileCopyProgressHandlerAlive
    callback*: proc (a0: bool) {.closure, raises: [].}
  UriListener* = ref object of RootObj
  GameArguments* = ref object of UriListener
    game* {.cursor.}: MinecraftGame
  GameServerConnectProgressHandler* = ref object of ProgressHandler
    started*: bool
    onStartCallback*: proc () {.closure, raises: [].}
  ImportExportProgressHandler* = ref object of EmptyProgressHandler
    unkc*: string
  Entity* = ref object of RootObj
    initMethod*: EntityInitializationMethod
    initParams*: VariantParameterList
    dimensionId*: DimensionId
    added*: bool
    level* {.cursor.}: Level
    definitions* {.cursor.}: EntityDefinitionGroup
    description*: ref EntityDefinitionDescriptor
    uniqueID*: EntityUniqueID
    leashRopeSystem*: RopeSystem
    pos*: Vec3
    posOld*: Vec3
    posPrev*: Vec3
    velocity*: Vec3
    rot*: Vec2
    rotPrev*: Vec2
    unk88*: Vec2
    chunkPos*: ChunkPos
    region* {.cursor.}: BlockSource
    unk9c*: Vec3
    categories*: int32
    entityData*: SynchedEntityData
    sentPacketData*: ref MoveEntityPacketData
    unkc0*: Vec3
    unkcc*: float32
    unkd0*: float32
    unkd4*: bool
    unkd5*: bool
    onGround*: bool
    unkd7*: bool
    unkd8*: bool
    unkd9*: bool
    unkda*: bool
    insideBlockId*: BlockID
    fallDistance*: float32
    unke0*: bool
    unke1*: bool
    unke4*: Color
    unkf4*: int32
    unkf8*: float32
    unkfc*: float32
    lastHitBB*: ptr AABB
    aabb*: AABB
    subBBs*: seq[AABB]
    width*: float32
    height*: float32
    unk134*: float32
    heightOffset*: float32
    unk13c*: float32
    footSize*: float32
    unk144*: float32
    walkDistOld*: float32
    walkDist*: float32
    unk150*: float32
    unk154*: int32
    stuckInWeb*: bool
    immobile*: bool
    inWater*: bool
    unk15c*: float32
    ySlideOffset*: float32
    unk164*: bool
    tickCount*: int32
    invulnerableTime*: int32
    unk170*: bool
    hurtMarked*: bool
    invulnerable*: bool
    fireImmune*: bool
    unk174*: bool
    onFire*: int32
    onMagma*: bool
    unk180*: int32
    unk184*: bool
    unk185*: bool
    portalCooldown*: int32
    portalBlockPos*: BlockPos
    portalEntranceAxis*: int32
    insidePortalTime*: int32
    riders*: seq[Unowned[Entity]]
    ridersToRemove*: seq[Unowned[Entity]]
    riderIDs*: seq[EntityUniqueID]
    ride* {.cursor.}: Entity
    rideID*: EntityUniqueID
    inheritRotationWhenRiding*: bool
    unk1d1*: bool
    unk1d4* {.cursor.}: FishingHook
    unk1d8*: bool
    unk1d9*: bool
    unk1da*: bool
    unk1db*: bool
    teleported*: bool
    unk1e0*: float32
    random*: Random
    unkbb8*: EntityUniqueID
    unkbc0*: bool
    initialized*: bool
    changed*: bool
    removed*: bool
    global*: bool
    autonomous*: bool
    addRiderComponent*: ref AddRiderComponent
    environmentSensorComponent*: ref EnvironmentSensorComponent
    ageableComponent*: ref AgeableComponent
    angryComponent*: ref AngryComponent
    behaviorComponent*: ref BehaviorComponent
    breathableComponent*: BreathableComponent
    breedableComponent*: BreedableComponent
    containerComponent*: ContainerComponent
    explodeComponent*: ref ExplodeComponent
    tameableComponent*: TameableComponent
    sitComponent*: SitComponent
    lookAtComponent*: ref LookAtComponent
    projectileComponent*: ProjectileComponent
    teleportComponent*: ref TeleportComponent
    mountTamingComponent*: ref MountTamingComponent
    timerComponent*: ref TimerComponent
    rideableComponent*: ref RideableComponent
    shooterComponent*: ShooterComponent
    interactComponent*: ref InteractComponent
    equippableComponent*: EquippableComponent
    healableComponent*: ref HealableComponent
    scaleByAgeComponent*: ref ScaleByAgeComponent
    targetNearbyComponent*: ref TargetNearbyComponent
    transformationComponent*: ref TransformationComponent
    boostableComponent*: ref BoostableComponent
    railMovementComponent*: ref RailMovementComponent
    damageSensorComponent*: ref DamageSensorComponent
    leashableComponent*: LeashableComponent
    hopperComponent*: ref HopperComponent
    commandBlockComponent*: CommandBlockComponent
    nameableComponent*: NameableComponent
    railActivatorComponent*: ref RailActivatorComponent
    npcComponent*: ref NpcComponent
    tripodCameraComponent*: ref TripodCameraComponent
    bossComponent*: ref BossComponent
    peekComponent*: ref PeekComponent
    tradeableComponent*: TradeableComponent
    agentCommandComponent*: AgentCommandComponent
    shareableComponent*: ref ShareableComponent
    spawnEntityComponent*: SpawnEntityComponent
    targetID*: EntityUniqueID
    persistent*: bool
    lootDropped*: bool
    restrictRadius*: float32
    restrictCenter*: BlockPos
    lovePartnerID*: EntityUniqueID
    runtimeID*: EntityRuntimeID
    hurtColor*: Color
    enforceRiderRotLimit*: bool
    definitionList*: EntityDefinitionDiffList
    hasLimitedLife*: bool
    limitedLife*: int32
    onewayPhysicsBlocks*: seq[AABB]
    unkcd4*: bool
    unkcd8*: float32
    collidableMobNear*: bool
    collidableMob*: bool
    chainedDamageEffects*: bool
    actionQueue*: ref ActionQueue
  Mob* = ref object of Entity
    yBodyRot*: float32
    yBodyRotOld*: float32
    yHeadRot*: float32
    yHeadRotOld*: float32
    unkcf4*: int32
    hurtTime*: int32
    hurtDuration*: int32
    hurtDir*: float32
    unkd04*: int32
    deathTime*: int32
    attackTime*: int32
    unkd10*: float32
    unkd14*: float32
    unkd18*: int32
    unkd1c*: int32
    unkd20*: bool
    unkd21*: bool
    ambientSoundTime*: int32
    walkAnimSpeedOld*: float32
    walkAnimSpeed*: float32
    unkd30*: float32
    unkd34*: int32
    unkd38*: int32
    unkd3c*: float32
    unkd40*: float32
    unkd44*: float32
    hand*: array[2, ItemInstance]
    handDropChance*: array[2, float32]
    armor*: array[4, ItemInstance]
    armorDropChance*: array[4, float32]
    attributes*: ref BaseAttributeMap
    effects*: seq[MobEffectInstance]
    unke78*: float32
    swinging*: bool
    swingTime*: int32
    noActionTime*: int32
    unke88*: float32
    unke8c*: float32
    flightSpeed*: float32
    unke94*: int32
    unke98*: float32
    unke9c*: float32
    unkea0*: float32
    unkea4*: float32
    riderLockedBodyRot*: float32
    riderRotLimit*: float32
    interpolator*: MovementInterpolator
    unkec8*: int32
    unkecc*: int32
    jumping*: bool
    jumpVelRedux*: bool
    unked4*: int32
    playerJumpScale*: float32
    playerJumpPending*: bool
    speed*: float32
    lookControl*: LookControl
    bodyControl*: BodyControl
    sensing*: ref Sensing
    goalSelector*: GoalSelector
    targetSelector*: GoalSelector
    xxa*: float32
    yya*: float32
    yRotA*: float32
    unkf14*: bool
    surfaceMob*: bool
    unkf16*: bool
    village*: WeakRef[Village]
    wantsJockey*: bool
    unkf24*: int32
    unkf28*: bool
    effectsDirty*: bool
    lookingAtID*: EntityUniqueID
    lastHurtMobID*: EntityUniqueID
    lastHurtByMobID*: EntityUniqueID
    lastHurtByPlayerID*: EntityUniqueID
    caravanHeadID*: EntityUniqueID
    caravanTailID*: EntityUniqueID
    lastHurtMobTimestamp*: int32
    lastHurtByMobTimestamp*: int32
    attackAnimOld*: float32
    attackAnim*: float32
    arrowCount*: int32
    unkf70*: int32
    glidingTicks*: int32
    boundOriginSet*: bool
    boundOrigin*: BlockPos
    navigation*: PathNavigation
    jumpControl*: JumpControl
    moveControl*: MoveControl
    spawnMethod*: MobSpawnMethod
  Player* = ref object of Mob
    unkf98*: int32
    unkf9c*: bool
    unkf9d*: bool
    score*: int32
    bobOld*: float32
    bob*: float32
    unkfac*: bool
    unkfb0*: string
    abilities*: Abilities
    clientId*: NetworkIdentifier
    unk1064*: string
    unk1068*: int32
    unk106c*: int32
    uuid*: MceUUID
    certificate*: Certificate
    unk1084*: int32
    unk1088*: int32
    savedRideId*: EntityUniqueID
    interactTargetId*: EntityUniqueID
    unk109c*: bool
    chunkSource*: PlayerChunkSource
    spawnChunkSource*: PlayerChunkSource
    ownedRegion*: BlockSource
    bedPos*: BlockPos
    bedOffset*: Vec3
    teleportDestination*: Vec3
    unk10d0*: bool
    compassSprite*: CompassItemSpriteCalculator
    clockSprite*: ClockItemSpriteCalculator
    unk10ec*: float32
    unk10f0*: float32
    unk10f4*: float32
    capePosOld*: Vec3
    capePos*: Vec3
    travelledDistance*: float32
    transformDistance*: float32
    containerManager*: IContainerManager
    inventory*: PlayerInventoryProxy
    skin*: SkinInfoData
    hasTeleportDestination*: bool
    unk1129*: bool
    unk112a*: bool
    respawnDimensionId*: DimensionId
    unk1130*: bool
    unk1131*: bool
    itemInUse*: ItemInstance
    itemUseDuration*: int32
    sleepTimer*: int16
    packetSender* {.cursor.}: PacketSender
    bounceStartPos*: BlockPos
    bounceBlock*: FullBlock
    fieldOfViewModifier*: float32
    unk1180*: int32
    hudContainerManagerModel*: HudContainerManagerModel
    enderChestInventory*: EnderChestContainer
    trackedBosses*: seq[EntityUniqueID]
    agentId*: EntityUniqueID
    updateBossGUIBinds*: bool
    updateBossGUIControls*: bool
    positionMode*: PlayerPositionMode
    unk11a8*: int32
    listeners*: seq[Unowned[PlayerListener]]
    unk11b8*: int32
    unk11bc*: bool
    unk11c0*: int32
    respawnPosition*: BlockPos
    forcedRespawn*: bool
    sleeping*: bool
    allPlayersSleeping*: bool
    savedPos*: Vec3
    destroying*: bool
    gameType*: GameType
    enchantmentSeed*: int32
    chunkRadius*: int32
    mapIndex*: int32
    elytraLoop*: uint64
    cooldowns*: seq[int32]
    skinAdjustments*: SkinAdjustments
  LocalPlayer* = ref object of Player
    inventoryMenu*: InventoryMenu
    portalEffectTime*: float32
    oPortalEffectTime*: float32
    clientInstance* {.cursor.}: ClientInstance
    loadingState*: int32
    unk1240*: int32
    unk1244*: int32
    unk1248*: int32
    unk124c*: int16
    flightDelta*: Vec3
    unk125c*: float32
    unk1260*: int32
    lastHmdAngle*: float32
    unk1268*: float32
    unk126c*: float32
    unk1270*: bool
    framewiseStopped*: bool
    unk1272*: bool
    unk1274*: float32
    unk1278*: float32
    unk127c*: float32
    unk1280*: float32
    unk1284*: float32
    unk1288*: float32
    unk128c*: float32
    unk1290*: float32
    unk1294*: float32
    unk1298*: int32
    unk129c*: int32
    autoJumpEnabled*: bool
    unk12a4*: int32
    jumpRidingScale*: float32
    lastSentItem*: ItemInstance
    unk12d8*: int32
    preloadingProgress*: float32
    pendingBoatInput*: bool
    pendingMinecartInput*: bool
    tickCounter*: uint64
    unk12ec*: int32
    unk12f0*: int32
    lastSentArmor*: array[4, ItemInstance]
    lastSentOffhand*: ItemInstance
    lastLinkedSlots*: seq[int32]
    rideStartPos*: Vec3
    rideDistance*: float32
    rideStartTick*: uint64
    regionListeners*: seq[ptr LocalPlayerRegionListener]
    headBob*: Vec2
    headBobOld*: Vec2
    unk1410*: int32
    levitationStartY*: float32
    inventoryOptions*: InventoryOptions
    unk141c*: int32
    unk1420*: bool
    leavingLevel*: bool
    teacher*: bool
    armorSnapshot*: array[4, ItemInstance]
    vrMoveAngle*: float32
    structureFeature*: int8
    activatedItem*: ItemInstance
    itemActivationTicks*: int32
    activationOffsetX*: float32
    activationOffsetY*: float32
  MakeInfiniteProgressHandler* = ref object of ProgressHandler
    stage*: int32
    levelSummary*: LevelSummary
    storageVersion*: StorageVersion
    pending*: HashSetStd[ChunkPos]
    area*: ChunkGridArea
    chunkStorage*: ChunkSource
    levelStorage*: LevelStorage
    done*: bool
    callback*: proc () {.closure, raises: [].}
    progress*: float32
    messages*: array[3, string]
  MinecraftEventing* = ref object of RootObj
    userManager*: pointer
    unk4*: string
    eventManager*: pointer
    tickCounter*: uint64
    visitedBiomes*: seq[int32]
    storagePath*: string
    playerSessionId*: string
    unk28*: string
    achievementsValid*: bool
    achievementsAlways*: bool
    optionsObserver*: proc () {.closure, raises: [].}
    unk38*: int32
    commonProperties*: seq[(string, JsonValue)]
    globalProperties*: seq[(string, JsonValue)]
  IMinecraftApp* = ref object of RootObj
  MinecraftGameApp* = ref object of IMinecraftApp
    game* {.cursor.}: MinecraftGame
  ResourcePackListener* = ref object of RootObj
    onActiveResourcePacksChanged*: proc (manager: ResourcePackManager) {.closure, raises: [].}
    onVanillaPackDownloadComplete*: proc () {.closure, raises: [].}
    onLanguageSubpacksChanged*: proc () {.closure, raises: [].}
  MinecraftGameResourcePackListener* = ref object of ResourcePackListener
    game* {.cursor.}: MinecraftGame
  MinecraftGame* = ref object of App
    app*: IMinecraftApp
    keyboardManager*: MinecraftKeyboardManager
    levelListener*: LevelListener
    resourcePackListener*: ResourcePackListener
    unk28*: int32
    screenWidth*: int32
    screenHeight*: int32
    guiScaleIndex*: int32
    unk38*: GameArguments
    levelRenderer*: LevelRenderer
    gameRenderer*: GameRenderer
    holosceneRenderer*: HolosceneRenderer
    externalServer*: ptr ExternalServerFile
    textures*: MceTextureGroup
    font*: Font
    runeFont*: Font
    unicodeFont*: Font
    smoothFont*: Font
    uiMeasureStrategy*: UIMeasureStrategy
    screenStack*: ptr ScreenStack
    mouseGrabbed*: bool
    unk69*: bool
    unk6a*: bool
    unk6b*: bool
    unk6c* {.cursor.}: MinecraftGame
    unk74*: int32
    unk78*: int32
    unk7c*: float32
    unk80*: int32
    unk84*: int32
    unk88* {.cursor.}: MinecraftGame
    unk90*: int32
    unk94*: int32
    unk98*: float32
    unk9c*: int32
    unka0*: int32
    unka4*: ref ServerInstance
    clientInstances*: seq[ClientInstance]
    unkb4*: ref DebugUdpProxy
    input*: MinecraftInputHandler
    guiData*: GuiData
    uiDefRepo*: pointer
    filePathManager*: ptr FilePathManager
    soundEngine*: SoundEngine
    musicManager*: ptr MusicManager
    mobEffectsLayout*: ptr MobEffectsLayout
    userAuthentication*: ptr UserAuthentication
    oculusPlatformMessagePump*: pointer
    downloadMonitor*: ptr DownloadMonitor
    skinRepository*: SkinRepository
    offerRepository*: pointer
    contentCatalogService*: ptr ContentCatalogService
    storeCatalog*: ptr StoreCatalogRepository
    thirdPartyServerRepository*: ptr ThirdPartyServerRepository
    resourcePackRepository*: ResourcePackRepository
    worldTemplateManager*: ptr WorldTemplateManager
    resourcePackManager* {.cursor.}: ResourcePackManager
    devConsoleLogger*: ptr DevConsoleLogger
    geometryGroup*: GeometryGroup
    skinGeometryGroup*: SkinGeometryGroup
    userManager*: pointer
    multiplayer*: pointer
    unk114*: int32
    unk118*: int32
    treatmentService*: pointer
    entitlementManager*: ptr EntitlementManager
    unk124*: int32
    levelArchiver*: ptr LevelArchiver
    unk12c*: int32
    terrainAtlas*: TextureAtlas
    itemAtlas*: TextureAtlas
    screenChooser*: ScreenChooser
    realms*: pointer
    activeDirectoryIdentity*: ptr ActiveDirectoryIdentity
    api*: MinecraftApiApi
    automationClient*: AutomationAutomationClient
    unk154*: bool
    dpadScale*: ref PixelCalc
    unk15c*: int32
    unk160*: int32
    unk164*: int32
    unk168*: int32
    unk16c*: int32
    unk170*: int32
    unk174*: string
    processRegistrationKey*: string
    eduMode*: bool
    launchedFromOculusApp*: bool
    generateDocumentation*: bool
    unk180*: int32
    unk184*: int32
    unk188*: bool
    unk18c*: string
    unk190*: int16
    eventing*: MinecraftEventing
    unk198*: bool
    unk199*: bool
    toastManager*: ptr ToastManager
    levelLoader*: ptr LevelLoader
    contentManager*: ptr ExternalContentManager
    packManifestFactory*: ptr PackManifestFactory
    unk1ac*: bool
    unk1b0*: string
    lastFrameTime*: float64
    unk1bc*: bool
    unk1bd*: bool
    unk1be*: bool
    unk1c0*: seq[uint32]
    unk1e8*: string
    resourcePacksInfoData*: ResourcePacksInfoData
    unk1f0*: int32
    unk1f4*: int32
    unk1f8*: int32
    unk1fc*: int32
    unk200*: int32
    unk204*: int32
    downloadTotalSize*: uint64
    downloadingPacks*: HashSetStd[string]
    downloadProgress*: HashMap[string, uint64]
    unk248*: bool
    resourceLoadManager*: ptr ResourceLoadManager
    options*: Options
    clientRandomId*: uint64
    localKeys*: PrivateKeyManager
    localCertificate*: Certificate
    frameDeadline*: float64
  RemotePlayer* = ref object of Player
    regionListener*: LocalPlayerRegionListener
    unk1214*: int32
    localPlayer* {.cursor.}: LocalPlayer
    wasUsingItem*: bool
    ticked*: bool
  ResourceLoadProgressHandler* = ref object of EmptyProgressHandler
  ResourcePackCopyProgressHandler* = ref object of ProgressHandler
    unkc*: string
    copyDone*: StdFutureState[bool]
    callback*: proc () {.closure, raises: [].}
  ResourcePackProgressHandler* = ref object of ProgressHandler
    unk9*: bool
    unkc*: string
    progress*: float32
    message*: string
    state*: LoadingState
  ResourceLoader* = ref object of RootObj
    getPathCallback*: proc (): string {.closure, raises: [].}
  AppResourceLoader* = ref object of ResourceLoader
  ScreenshotLoader* = ref object of AppResourceLoader
    game* {.cursor.}: MinecraftGame
  WorldGenerationProgressHandler* = ref object of ProgressHandler
    unk9*: bool
    onStartCallback*: proc () {.closure, raises: [].}
  InputDeviceMapper* = ref object of RootObj
    windowWidth*: int32
    windowHeight*: int32
    bindingMode*: InputBindingMode
  BehaviorActionMapper* = ref object of InputDeviceMapper
    actionBindings*: HashMap[int32, seq[int16]]
  BindingFactory* = ref object of RootObj
  ButtonChordTrackerChordButtonDetails* = object
    bit*: uint32
    fullMask*: uint32
    chordNameId*: int16
    stateIndex*: int32
    buttonsIndex*: int32
  ButtonChordTracker* = object
    eventQueue*: ptr InputEventQueue
    nameRegistry*: ptr NameRegistry
    chordsByButton*: HashMap[int16, seq[ButtonChordTrackerChordButtonDetails]]
    chordStates*: seq[uint32]
    chordButtons*: seq[seq[int16]]
    activeChords*: seq[ButtonChordTrackerChordButtonDetails]
  ActionEventActionState* = distinct int32
  AreaBinding* = proc (): RectangleArea {.closure, raises: [].}
  BooleanBinding* = proc (): bool {.closure, raises: [].}
  PointBinding* = proc (): Vec2 {.closure, raises: [].}
  StringBinding* = proc (): string {.closure, raises: [].}
  BuildActionIntention* = object
    kind*: int32
  ButtonColors* = object
    unk0*: array[8, float32]
  ButtonEventData* = object
    id*: int16
    state*: ButtonState
    allowRemap*: bool
  CaretLocationData* = object
    caretLocation*: int32
  ChordButtonMapping* = object
    name*: string
    buttons*: seq[string]
  ControlScreenAction* = ref object of RootObj
  DeviceButtonEvent* = object
    button*: int32
    state*: DeviceButtonState
  DeviceButtonMapping* = object
    name*: string
    button*: int32
  DeviceButtonState* = distinct int32
  DirectionEventData* = object
    id*: DirectionId
    x*: float32
    y*: float32
  DuplicateKey* = object
    index*: int32
    key*: int32
  FocusImpact* = distinct int32
  GameControllerButtonEvent* = object
    button*: int32
    state*: GameControllerButtonState
    allowRemap*: bool
  GameControllerEvent* = object
    kind*: int32
    button*: GameControllerButtonEvent
    stick*: GameControllerStickEvent
    trigger*: GameControllerTriggerEvent
    controllerId*: int32
  GamepadStickTurnData* = object
    active*: bool
    x*: float32
    y*: float32
    controllerId*: int32
  GameControllerStickButtonBinding* = object
    unk0*: int32
    stick*: int32
    name*: string
    flag*: bool
  GameControllerButtonState* = distinct int32
  GameControllerStickEvent* = object
    stick*: int32
    state*: GameControllerStickState
    x*: float32
    y*: float32
  GameControllerStickState* = distinct int32
  GameControllerTriggerEvent* = object
    trigger*: int32
    value*: float32
  GamePlayInputMode* = distinct int32
  InputBindingMode* = distinct int32
  InputEventType* {.pure.} = enum
    Button = 0
    PointerLocation = 1
    TextChar = 2
    CaretLocation = 3
    Direction = 4
    Vector = 5
    RawInput = 6
  InputEvent* = object
    kind*: InputEventType
    focusImpact*: FocusImpact
    button*: ButtonEventData
    pointerMode*: InputMode
    pointerX*: int16
    pointerY*: int16
    pointerFlag*: bool
    textChar*: array[5, char]
    textCharFlag*: bool
    caret*: CaretLocationData
    direction*: DirectionEventData
    vector*: VectorEventData
    raw*: RawInputEventData
    controllerId*: int32
  InputMappingFactory* = ref object of RootObj
  KeyboardKeyBinding* = object
    name*: string
    key*: int32
    focusImpact*: FocusImpact
  MouseButtonBinding* = object
    name*: string
    button*: int32
  GameControllerButtonBinding* = object
    name*: string
    button*: int32
    unk8*: bool
  GameControllerStickBinding* = object
    directionId*: DirectionId
    stick*: int32
    invertX*: bool
    invertY*: bool
  GameControllerTriggerBinding* = object
    name*: string
    trigger*: int32
    threshold*: float32
  GGVectorBinding* = object
    name*: string
    event*: int32
  GGVEventBinding* = object
    name*: string
    event*: int32
  TestAutoInputBinding* = object
    name*: string
    action*: int32
  KeyboardInputMapping* = object
    keyBindings*: seq[KeyboardKeyBinding]
  MCGrammar* = distinct int32
  MinecraftInputMappingFactoryMappingControllerType* = distinct int32
  NameResolutionScope* = distinct int32
  RawInputEventData* = object
    id*: int32
    state*: ButtonState
    rawType*: RawInputType
    allowRemap*: bool
  RawInputType* = distinct int32
  RemappingActionEnum* = distinct int32
  SweepDescription* = object
    position*: Vec2
    unk8*: float32
    direction*: UiCardinalDirection
    control*: UIControl
    wrapped*: bool
    clipCheck*: bool
    minXEdge*: float32
    maxXEdge*: float32
    minYEdge*: float32
    maxYEdge*: float32
    wrapRight*: float32
    wrapLeft*: float32
    wrapDown*: float32
    wrapUp*: float32
  TestAutoInputMapping* = object
    bindings*: seq[TestAutoInputBinding]
  TouchIInventoryPaneCallback* = object
    addItemSlot*: proc (pane: TouchInventoryPane, item: int32): bool {.closure, raises: [].}
    isAllowedSlot*: proc (item: int32): bool {.closure, raises: [].}
    getItemsSlot*: proc (pane: TouchInventoryPane): seq[ItemGroup] {.closure, raises: [].}
  TouchInventoryPaneListener* = ref object of AppPlatformListener
    pane* {.cursor.}: TouchInventoryPane
  TouchState* = distinct int32
  TouchTurnInteractControlState* = distinct int32
  VectorEventData* = object
    id*: int16
    x*: float32
    y*: float32
    z*: float32
  VoiceCommandData* = object
    name*: string
    phrase*: string
    grammar*: MCGrammar
    confidence*: float32
  ClientInputCallbacks* = ref object of RootObj
  ControllerButtonCoordinates* = object
    sx*: int32
    sy*: int32
    w*: int32
    h*: int32
    sw*: int32
    sh*: int32
  DeviceButtonMapper* = ref object of InputDeviceMapper
    buttonBindings*: HashMap[int32, seq[int16]]
  DeviceButtons* = object
  FocusManager* = ref object of RootObj
    size*: Vec2
    controls*: seq[UIControl]
    active*: bool
    focusResetRequested*: bool
    focusPositionCaptured*: bool
    defaultFocusNeeded*: bool
    focusedIndex*: uint32
    focusedControl*: WeakRef[UIControl]
    modalRoot*: WeakRef[UIControl]
  GameController* = ref object of RootObj
    events*: seq[GameControllerEvent]
    connected*: bool
    inUse*: bool
  GameControllerHandler_Android* = object
    deviceIds*: HashMap[int32, int32]
    creteControllers*: HashMap[int32, bool]
    unk38*: seq[float32]
    unk44*: seq[float32]
    unk50*: seq[float32]
    unk5c*: seq[float32]
    leftTrigger*: seq[float32]
    rightTrigger*: seq[float32]
    unk80*: seq[float32]
    unk8c*: seq[float32]
    dpadX*: seq[float32]
    dpadY*: seq[float32]
  GameControllerInputMapping* = object
    buttonBindings*: seq[GameControllerButtonBinding]
    stickBindings*: seq[GameControllerStickBinding]
    triggerBindings*: seq[GameControllerTriggerBinding]
    stickButtonBindings*: seq[GameControllerStickButtonBinding]
    turnStick*: int32
  GameControllerManager* = object
    controllers*: seq[GameController]
    lastActiveControllerId*: int32
    maxButtons*: uint32
  GameControllerMapperTriggerState* = object
    nameId*: int16
    pressed*: bool
    threshold*: float32
  GameControllerMapperDirectionAttributes* = object
    directionId*: DirectionId
    xSign*: int32
    ySign*: int32
    isTurn*: bool
  GameControllerMapper* = ref object of InputDeviceMapper
    buttonBindings*: HashMap[int32, seq[int16]]
    triggerBindings*: HashMap[int32, seq[GameControllerMapperTriggerState]]
    directionBindings*: HashMap[int32, seq[GameControllerMapperDirectionAttributes]]
    stickButtonBindings*: HashMap[int32, seq[int16]]
    remappableNames*: SortedSet[int16]
    lastTime*: float64
    stickTurnData*: seq[GamepadStickTurnData]
  GamePadMapper* = ref object of GameControllerMapper
  RemappingLayout* = ref object of RootObj
    keymappings*: seq[Keymapping]
    defaultKeymappings*: seq[Keymapping]
  GamePadRemappingLayout* = ref object of RemappingLayout
    controllerType*: ControllerType
  GazeGestureVoiceMapper* = ref object of InputDeviceMapper
    unk10*: int16
    unk12*: int16
    unk14*: int16
  InputEventQueue* = object
    events*: seq[InputEvent]
  InputHandlerButtonHandler* = object
    suspendable*: bool
    handler*: proc (focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].}
  InputHandler* = ref object of RootObj
    bindingFactory* {.cursor.}: BindingFactory
    inputModeHandlers*: seq[proc (mode: InputMode, client: ClientInstance) {.closure, raises: [].}]
    buttonDownHandlers*: SortedMap[int16, seq[InputHandlerButtonHandler]]
    buttonUpHandlers*: SortedMap[int16, seq[InputHandlerButtonHandler]]
    textCharHandlers*: seq[proc (text: string, keyboardClosed: bool, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].}]
    caretLocationHandlers*: seq[proc (caretLocation: int32, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].}]
    pointerLocationHandlers*: seq[proc (data: PointerLocationEventData, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].}]
    directionHandlers*: SortedMap[int32, seq[proc (x: float32, y: float32, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].}]]
    vectorHandlers*: seq[proc (id: int16, x: float32, y: float32, z: float32, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].}]
    rawInputHandler*: proc (id: int32, rawType: RawInputType, state: ButtonState, allowRemap: bool, client: ClientInstance) {.closure, raises: [].}
    inputMode*: InputMode
    unk9c*: int32
    unka0*: int32
    suspendInput*: bool
    disableInput*: bool
    nameRegistry*: ref NameRegistry
    eventQueue*: ref InputEventQueue
    chordTracker*: ref ButtonChordTracker
    deviceMappers*: seq[InputDeviceMapper]
    mappingFactory* {.cursor.}: InputMappingFactory
    mappingStack*: seq[string]
    downButtons*: HashSetStd[int16]
  InputMapping* = object
    keyboardMapping*: KeyboardInputMapping
    mouseMapping*: MouseInputMapping
    touchMapping*: TouchInputMapping
    gamePadMapping*: GameControllerInputMapping
    motionControllerMapping*: GameControllerInputMapping
    ggvMapping*: GGVInputMapping
    testAutoMapping*: TestAutoInputMapping
    chordMappings*: seq[ChordButtonMapping]
    deviceButtonMappings*: seq[DeviceButtonMapping]
  InputRenderContext* = ref object of RootObj
  TextInput* = object
    text*: string
    flag*: bool
  KeyboardInput* = object
    state*: int32
    key*: uint8
  Keyboard* = object
  KeyboardKeyButtonDetails* = object
    nameId*: int16
    focusImpact*: int8
  KeyboardMapper* = ref object of InputDeviceMapper
    keyBindings*: HashMap[int32, seq[KeyboardKeyButtonDetails]]
  KeyboardRemappingLayout* = ref object of RemappingLayout
  Keymapping* = object
    action*: string
    keys*: seq[int32]
  MenuGamePad* = object
  MenuPointer* = object
  MinecraftBindingFactory* = ref object of BindingFactory
    inputHandler* {.cursor.}: MinecraftInputHandler
    areas*: array[26, RectangleArea]
    mobEffectsArea*: RectangleArea
    toastArea*: RectangleArea
    creativeInteractPoint*: Vec2
    interactPoint*: Vec2
  MinecraftInputHandler* = ref object of RootObj
    lastGameMode*: string
    lastHoloUIMode*: string
    client* {.cursor.}: ClientInstance
    inputHandler*: InputHandler
    moveInputHandler*: MoveInputHandler
    bindingFactory*: MinecraftBindingFactory
    mappingFactory*: MinecraftInputMappingFactory
    unk20*: bool
    moving*: bool
    sneaking*: bool
    creativeMode*: bool
    interactActive*: bool
    mobEffects*: bool
    jumpButtonVisible*: bool
    sneakButtonVisible*: bool
    mouseMapper* {.cursor.}: MouseMapper
  MinecraftInputMappingFactory* = ref object of InputMappingFactory
    activeMappings*: HashMap[string, ref InputMapping]
    mappings*: HashMap[string, InputMapping]
    invertYAxis*: bool
    sensitivity*: float32
    gamePadLayout*: GamePadRemappingLayout
    motionControllerLayout*: GamePadRemappingLayout
    keyboardLayout*: KeyboardRemappingLayout
  MinecraftInputRenderContextText* = object
    area*: RectangleArea
    color*: Color
    text*: string
  MinecraftInputRenderContext* = ref object of InputRenderContext
    guiComponent*: GuiComponent
    color*: Color
    font*: Font
    texts*: seq[MinecraftInputRenderContextText]
    client*: ClientInstance
  KeyboardManager* = ref object of RootObj
  MinecraftKeyboardManager* = ref object of KeyboardManager
    keyboardActive*: bool
    keyboardEnabled*: bool
    forcedHeight*: float32
  MotionControllerMapper* = ref object of GameControllerMapper
  Mouse* = object
  MouseAction* = object
    x*: int16
    y*: int16
    dx*: int16
    dy*: int16
    action*: char
    data*: char
    pointerId*: int32
    forceMotionless*: bool
  MouseDevice* = object
    index*: int32 = -1
    x*: int16
    y*: int16
    dx*: int16 = -9999
    dy*: int16 = -9999
    oldX*: int16
    oldY*: int16
    buttonStates*: array[5, char]
    inputs*: seq[MouseAction]
    firstMovementType*: int32
  MouseInputMapping* = object
    buttonBindings*: seq[MouseButtonBinding]
    unkc*: seq[string]
    unk18*: seq[string]
    invertY*: bool
  MouseMapper* = ref object of InputDeviceMapper
    scrollSign*: int32
    buttonBindings*: HashMap[int32, seq[int16]]
    scrollUpNames*: seq[int16]
    scrollDownNames*: seq[int16]
  MoveInput* = ref object of RootObj
    strafe*: float32
    forward*: float32
    gazeDirection*: Vec3
    gazeDirectionDelta*: Vec3
    gazePosition*: Vec3
    gazePositionDelta*: Vec3
    unk3c*: bool
    unk3d*: bool
    unk3e*: bool
    unk3f*: bool
    flyDownSlow*: bool
    flyUpSlow*: bool
    unk42*: bool
    jumping*: bool
  MoveInputHandler* = ref object of MoveInput
    unk44*: bool
    ascendDown*: bool
    descendDown*: bool
    inputHandler* {.cursor.}: InputHandler
    unk4c*: bool
    jumpDown*: bool
    sneakDown*: bool
    sprintDown*: bool
    changeFlightHeightDown*: bool
    upDown*: bool
    downDown*: bool
    leftDown*: bool
    rightDown*: bool
    upLeftDown*: bool
    upRightDown*: bool
    moveX*: float32
    moveY*: float32
  Multitouch* = object
  GuiComponent* = ref object of RootObj
  GuiElement* = ref object of GuiComponent
    active*: bool
    visible*: bool
    x*: int32
    y*: int32
    width*: int32
    height*: int32
    backgroundColor*: Color
    backgroundLayer*: NinePatchLayer
    selected*: bool
    focused*: bool
  Button* = ref object of GuiElement
    unk2e*: bool
    color*: Color
    selectedColor*: Color
    disabledColor*: Color
    msg*: string
    id*: int32
    toggle*: bool
    pressed*: bool
    overrideScreenRendering*: bool
  TouchTButton* = ref object of Button
    unk6c*: NinePatchLayer
    unk70*: NinePatchLayer
  TouchHeaderButton* = ref object of TouchTButton
    unk74*: bool
    unk78*: int32
    game* {.cursor.}: MinecraftGame
  ScrollingPane* = ref object of GuiElement
    flags*: int32
    columns*: int32
    rows*: int32
    numItems*: int32
    unk40*: int32
    unk44*: int32
    unk48*: float32
    unk4c*: float32
    guiScale*: float32
    invGuiScale*: float32
    bounds*: IntRectangle
    itemRect*: IntRectangle
    unk78*: IntRectangle
    unk88*: RectangleArea
    unk98*: RectangleArea
    deltas*: seq[float32]
    unkb4*: int32
    unkb8*: array[6, int32]
    unkd0*: int32
    unkd4*: float32
    lastX*: float32
    lastY*: float32
    unke0*: int32
    unke4*: int32
    unke8*: int32
    unkec*: float32
    unkf0*: int32
    unkf4*: int32
    unkf8*: bool
    decelerating*: bool
    unkfa*: bool
    unkfb*: bool
    contentOffset*: Vec3
    snapshot*: Vec3
    lastMoveTime*: int32
    velocityX*: float32
    velocityY*: float32
    unk120*: int32
    unk124*: float32
    unk128*: float32
    unk12c*: float32
    unk130*: float32
    unk134*: float32
    unk138*: float32
    unk13c*: float32
    unk140*: float32
    unk144*: float32
    unk148*: float32
    unk14c*: float32
    trackStartOffset*: Vec3
    trackStartTouch*: Vec3
    trackLastOffset*: Vec3
    unk174*: bool
    firstMove*: bool
    trackLastTime*: float32
    unk17c*: IntRectangle
    unk18c*: int32
    unk190*: bool
    unk191*: bool
    unk194*: int32
    unk198*: int32
    unk19c*: int32
    unk1a0*: int32
    holdTime*: int32
    unk1a8*: int32
    unk1ac*: array[4, int32]
    unk1bc*: bool
    selection*: seq[bool]
    selectedItemId*: int32
    unk1d8*: int32
    verticalScrollBar*: ScrollBar
    horizontalScrollBar*: ScrollBar
    unk284*: int32
    unk288*: int32
    unk28c*: int32
    unk290*: int32
    timer*: Timer
    unk2bc*: bool
    unk2bd*: bool
    unk2c0*: float32
    unk2c4*: float32
    dirty*: bool
    renderSelected*: bool
    scrollT*: float32
  TouchInventoryPane* = ref object of ScrollingPane
    entityShaderManager*: EntityShaderManager
    appPlatformListener*: TouchInventoryPaneListener
    area*: IntRectangle
    unk310*: int32
    callback*: ptr TouchIInventoryPaneCallback
    game* {.cursor.}: MinecraftGame
    unk31c*: int32
    unk320*: int32
    unk324*: int32
    unk328*: int32
    unk32c*: float32
    unk330*: int32
    marginX*: int32
    marginY*: int32
    unk33c*: int32
    unk340*: int32
    unk344*: int32
    renderDecorations*: bool
    terrainMesh*: MceMesh
    itemMesh*: MceMesh
    overlayMesh*: MceMesh
    foilMesh*: MceMesh
    itemsTexture*: MceTexturePtr
    terrainTexture*: MceTexturePtr
    glintTexture*: MceTexturePtr
    unk518*: IntRectangle
    unk528*: bool
    unk529*: bool
    glintStencilMaterial*: MceMaterialPtr
    glintMaterial*: MceMaterialPtr
    unk544*: int32
    unk548*: bool
    cursorRenderer*: ControllerButtonRenderer
    unk550*: bool
  TouchTHeader* = ref object of Button
    unk6c*: int32
  TouchControl* = ref object of RootObj
    areaCallback*: proc (): RectangleArea {.closure, raises: [].}
    windowWidth*: int32
    windowHeight*: int32
    unk1c*: string
  TouchControlSet* = object
    pointResults*: TouchPointResults
    controls*: seq[TouchControl]
    turnInteractControl* {.cursor.}: TouchTurnInteractControl
    windowWidth*: int32
    windowHeight*: int32
  TouchGlyphButtonBinding* = object
    unk0*: string
    unk4*: string
    unk8*: string
    colors*: ButtonColors
    unk2c*: int32
    unk30*: int32
    unk34*: int32
    unk38*: int32
    unk3c*: bool
    unk40*: int32
    unk44*: float32
    unk48*: bool
  TouchGlyphButtonControl* = ref object of TouchControl
    visibleCallback*: proc (): bool {.closure, raises: [].}
    buttonId*: int16
    pressed*: bool
    colors*: ButtonColors
    unk54*: int32
    unk58*: int32
    unk5c*: int32
    unk60*: int32
    unk64*: bool
    unk65*: bool
    unk68*: int32
    unk6c*: int32
    unk70*: bool
    unk74*: string
    unk78*: float32
  TouchGuiPassthroughControl* = ref object of TouchControl
    unk20*: uint8
    buttonId*: int16
  TouchInputMapping* = object
    textButtonBindings*: seq[TouchTextButtonBinding]
    glyphButtonBindings*: seq[TouchGlyphButtonBinding]
    turnInteractBinding*: TouchTurnInteractBinding
    unk2c*: seq[string]
    unk38*: bool
  TouchMapper* = ref object of InputDeviceMapper
    controlSet*: ref TouchControlSet
    unk14*: int32
    unk18*: int32
    unk1c*: bool
    unk20*: int32
    unk24*: seq[(int32, int32)]
  TouchPoint* = object
    id*: int32
    state*: TouchState
    x*: float32
    y*: float32
    unk10*: bool
    unk14*: int32
  TouchPointResults* = object
    points*: seq[TouchPoint]
  TouchTextButtonBinding* = object
    unk0*: string
    unk4*: string
    unk8*: string
    unkc*: string
    colors*: ButtonColors
    unk30*: int32
    unk34*: int32
    unk38*: int32
    unk3c*: int32
    unk40*: bool
    unk44*: int32
  TouchTextButtonControl* = ref object of TouchGlyphButtonControl
    positionCallback*: proc (): Vec2 {.closure, raises: [].}
    textCallback*: proc (): string {.closure, raises: [].}
    unk9c*: float32
    unka0*: float32
    area*: RectangleArea
  TouchTurnInteractBinding* = object
    unk0*: string
    unk4*: string
    unk8*: string
    unkc*: string
    unk10*: float32
  TouchTurnInteractControl* = ref object of TouchControl
    buttonId0*: int16
    buttonId1*: int16
    buttonId2*: int16
    unk28*: float32
    unk2c*: float32
    state*: TouchTurnInteractControlState
    activePointerId*: int32
    stateTime*: float64
    moveDelta*: float32
    unk44*: bool
    unk48*: float32
    unk4c*: float32
  VoiceDevice* = ref object of RootObj
    events*: seq[int16]
    dictation*: string
  VoiceSystem* = ref object of RootObj
    voiceDevice*: VoiceDevice
  Option* = ref object of RootObj
    lock*: OptionLock
    observers*: seq[OptionObserver]
    saveTag*: string
    telemetryProperty*: string
    id*: OptionID
    optionType*: OptionType
    captionId*: string
  BoolOption* = ref object of Option
    value*: bool
    filter*: BoolOptionFilter
  DebugHudOptions* = distinct int32
  InputMode* {.pure.} = enum
    undefined = 0
    mouse = 1
    touch = 2
    gamePad = 3
    motionController = 4
  OptionID* {.pure.} = enum
    username = 0
    difficulty = 1
    playerViewPerspective = 2
    dpadScale = 3
    serverVisible = 4
    xboxLiveVisible = 5
    flatWorldLayers = 6
    limitWorldSize = 7
    language = 8
    skinId = 9
    lastCustomSkinId = 10
    recentSkin1 = 11
    recentSkin2 = 12
    recentSkin3 = 13
    hasEverLoggedIntoXbl = 14
    hasChosenNotToSignInToXbl = 15
    fileStorageLocation = 16
    leftHanded = 17
    splitControls = 18
    swapJumpAndSneak = 19
    viewDistance = 20
    particleViewDistance = 21
    bobView = 22
    fancyGraphics = 23
    transparentLeaves = 24
    smoothLighting = 25
    preferPolyTessellation = 26
    forceUseUnsortedPolys = 27
    fancySkies = 28
    fixedCamera = 29
    hideGui = 30
    hideScreens = 31
    hideItemInHand = 32
    fieldOfView = 33
    msaa = 34
    texelAA = 35
    gamma = 36
    maxFramerate = 37
    fullscreen = 38
    showAdvancedVideoSettings = 39
    unk40 = 40
    guiScale = 41
    safeZone = 42
    uiProfile = 43
    sound = 44
    music = 45
    vrSensitivity = 46
    vrGamma = 47
    vrResetPlayerAlignment = 48
    vrParticleViewDistance = 49
    stutterTurn = 50
    vrHideGui = 51
    stutterTurnSound = 52
    hmdPositionDisplacement = 53
    vrViewDistance = 54
    vrAutoJump = 55
    vrHeadSteering = 56
    stutterConstantTimeMode = 57
    stereoRendering = 58
    unk59 = 59
    vrUsesNormalHitEffect = 60
    vrUsesRedFlashForHitEffect = 61
    vrRightStickPitchAssist = 62
    vrRightStickDeadBand = 63
    vrRightStickGazeAdjust = 64
    vrGazePitchBoost = 65
    vrHudDrifts = 66
    vrLivingRoomCursorCentered = 67
    vrLinearJump = 68
    vrLinearMotion = 69
    vrStickyMining = 70
    vrStickyMiningHandPointer = 71
    vrTapTurn = 72
    vrTapTurningSensitivity = 73
    vrRollTurningSensitivity = 74
    vrRollTurning = 75
    vr180Turning = 76
    vrComfortControls = 77
    vrShowComfortSelectScreen = 78
    vrLivingRoomHintTime = 79
    vrMirrorTexture = 80
    vrHandControlsItem = 81
    vrHandControlsHUD = 82
    vrHandPointer = 83
    vrHandsVisible = 84
    vrMouseUISensitivity = 85
    vrMSAA = 86
    vrLivingRoomMode = 87
    vrJoystickAim = 88
    vrJoystickAimSensitivity = 89
    vrRightStickPitchMaxAngle = 90
    vrRightStickPitchAssistSteppings = 91
    storeHasPurchasedCoins = 92
    devShowChunkMap = 93
    devEnableProfilerOutput = 94
    devBenchmarkModeTime = 95
    devUseLocalServer = 96
    devConnectionQuality = 97
    devRenderBoundingBoxes = 98
    devRenderPaths = 99
    devRenderGoalState = 100
    devRenderCoordinateSystems = 101
    devAutoLoadLevel = 102
    devAchievementsAlwaysEnabled = 103
    devCreateRealmWithoutPurchase = 104
    devUseIPv6Only = 105
    devUseRetailXboxSandbox = 106
    devRealmsEnvironment = 107
    devRealmsEndpoint = 108
    devRealmsEndpointPayment = 109
    devRealmsRelyingParty = 110
    devRealmsRelyingPartyPayment = 111
    devOffersUnlocked = 112
    devStoreOfferQueryRequiresXbl = 113
    devResetClientId = 114
    devLogFlushImmediate = 115
    devLogTimestamp = 116
    devLogTrace = 117
    devLogAppend = 118
    devLogPriorityFilter = 119
    devLogAreaFilter = 120
    devRenderDebug = 121
    devShowBuildInfo = 122
    oldGameVersionMajor = 123
    oldGameVersionMinor = 124
    oldGameVersionPatch = 125
    oldGameVersionBeta = 126
    realmsInviteShowFriendsOption = 127
    numberOfOwnedRealms = 128
    numberOfFriendsRealms = 129
    createRealmUpsellCount = 130
    showRealmsTrialButtonFromPlayScreen = 131
    canUseCellularData = 132
    requireWebsocketEncryption = 133
    chatTextToSpeechEnabled = 134
    sensitivity = 135
    invertYMouse = 136
    autoJump = 137
    destroyVibration = 138
    toggleCrouch = 139
    gameSensitivity = 140
    vrGameSensitivity = 141
    multiPlayerGame = 142
    lastXuid = 143
    debugMenu = 144
    showCoordinates = 145
    autoSprint = 146
  OptionType* {.pure.} = enum
    tBool = 0
    tInputModeBool = 1
    tFloat = 2
    tInputModeFloat = 3
    tString = 4
    tInt = 5
    tEnum = 6
    tVec3 = 7
  PropertyFileProperty* = object
    key*: string
    value*: string
  RealmsEnvironment* = distinct int32
  IntOption* = ref object of Option
    max*: int32
    min*: int32
    value*: int32
    unk34*: bool
    values*: seq[int32]
    saveCallback*: IntOptionSaveCallback
  EnumOption* = ref object of IntOption
    names*: HashMap[int32, string]
  FloatOption* = ref object of Option
    min*: float32
    max*: float32
    value*: float32
    epsilon*: float32
  InputModeBoolOption* = ref object of Option
    values*: array[InputMode, bool]
  InputModeFloatOption* = ref object of Option
    min*: float32
    max*: float32
    values*: array[InputMode, float32]
    epsilon*: float32
  OptionValueInterface* = ref object of RootObj
  MinecraftOptionValue* = ref object of OptionValueInterface
    game* {.cursor.}: MinecraftGame
  OptionCallback* = proc () {.closure, raises: [].}
  OptionInputModeCallback* = proc (mode: InputMode) {.closure, raises: [].}
  OptionLockCondition* = proc (): bool {.closure, raises: [].}
  BoolOptionFilter* = proc (value: bool): bool {.closure, raises: [].}
  StringOptionFilter* = proc (value: string): string {.closure, raises: [].}
  IntOptionSaveCallback* = proc (value: int32): int32 {.closure, raises: [].}
  OptionLock* = ref object
    condition*: OptionLockCondition
    owner*: pointer
  OptionObserver* = object
    owner*: pointer
    callback*: OptionCallback
    inputModeCallback*: OptionInputModeCallback
  Options* = ref object of RootObj
    vrMode*: bool
    primaryUserStatus*: bool
    optionValues*: OptionValueInterface
    defaultViewDistance*: int32
    defaultVRViewDistance*: int32
    renderDistanceLevels*: seq[int32]
    unk1c*: float32
    recentSkinIds*: seq[string]
  StringOption* = ref object of Option
    value*: string
    filter*: StringOptionFilter
  Vec3Option* = ref object of Option
    value*: Vec3
  GGEvent* = object
    event*: GGInputEvent
    id*: uint32
    x*: float32
    y*: float32
    z*: float32
  GGInputEvent* = distinct int32
  HolographicPlatformMCLocation* = distinct int32
  TransformSpace* = distinct int32
  GGDevice* = object
    events*: seq[GGEvent]
  GGVDeviceManager* = object
  GGVInputMapping* = object
    vectorBindings*: seq[GGVectorBinding]
    unkc*: seq[GGVectorBinding]
    eventBindings*: seq[GGVEventBinding]
    deviceButtonMappings*: seq[DeviceButtonMapping]
  HolographicPlatform* = ref object of RootObj
    frameData*: HolographicPlatformHoloFrameOfReferenceSetupData
    hmdPositionSpring*: Vec3
    unk204*: Vec3
    unk210*: int32
    transforms*: HashMap[int32, Matrix]
    cursorWorldParams*: seq[HolographicPlatformHoloCursorWorldParams]
    newFrameOfReferencePending*: bool
    stereoEnabled*: bool
    vrLayeringActive*: bool
    allowMirrorPresent*: bool
    unk240*: Matrix
    unk280*: Vec3
    holoUITimeout*: int32
    unk290*: int32
    unk294*: int16
    unk298*: string
    featureFlags*: uint32
    unk2a0*: Vec3
    unk2ac*: float32
    stickCursorActive*: bool
    unk2b4*: int32
    unk2b8*: float32
    unk2bc*: float32
    unk2c0*: float32
    unk2c4*: float32
    gazeCursor*: Vec2
    unk2d0*: bool
    unk2d1*: bool
    unk2d2*: bool
  HolographicPlatformHoloFrameOfReferenceSetupData* = object
    unk0*: Vec3
    unkc*: float32
    unk10*: float32
    unk14*: float32
    unk18*: float32
    unk1c*: float32
    unk20*: float32
    unk24*: float32
    unk28*: Matrix
    unk68*: float32
    unk6c*: Matrix
    unkac*: Matrix
    unkec*: Matrix
    unk12c*: int32
    unk130*: Matrix
    unk170*: Matrix
    situation*: int32
    unk1b4*: Matrix
  HoloHudDriftDynamics* = object
    overlayPatch*: Matrix
    unk40*: Vec3
    unk4c*: Vec3
    unk58*: Vec3
    unk64*: float32
    unk68*: float32
    unk6c*: float32
    lastTime*: float64
    unk78*: bool
    unk7c*: float32
    unk80*: float32
    client* {.cursor.}: ClientInstance
  VrComfortMove* = object
    unk0*: int32
    enabled*: bool
    tickIndex*: uint32
    unkc*: int32
    unk10*: Vec3
    unk1c*: int32
    unk20*: Vec3
    unk2c*: float32
    unk30*: array[16, Vec3]
    unkf0*: array[16, Vec3]
  FileInterface* = ref object of RootObj
  AndroidPackageFileInterface* = ref object of FileInterface
    platform* {.cursor.}: AppPlatform
  LeveldbEnv* = ref object of RootObj
  LeveldbEnvWrapper* = ref object of LeveldbEnv
    target* {.cursor.}: LeveldbEnv
  BackupProxyEnv* = ref object of LeveldbEnvWrapper
    proxied* {.cursor.}: LeveldbEnv
    unk0c*: bool
    paused*: bool
    unk0e*: bool
  IDataInput* = ref object of RootObj
  BytesDataInput* = ref object of IDataInput
  StringByteInput* = ref object of BytesDataInput
    idx*: int32
    size*: int32
    buffer*: ptr string
  BigEndianStringByteInput* = ref object of StringByteInput
  IDataOutput* = ref object of RootObj
  BytesDataOutput* = ref object of IDataOutput
  StringByteOutput* = ref object of BytesDataOutput
    buffer*: ptr string
  BigEndianStringByteOutput* = ref object of StringByteOutput
  BinaryDataInput* = ref object of IDataInput
    stream* {.cursor.}: ReadOnlyBinaryStream
  BinaryDataOutput* = ref object of IDataOutput
    stream* {.cursor.}: BinaryStream
  ReadOnlyBinaryStream* = ref object of RootObj
    readPos*: uint32
    ownedBuffer*: string
    buffer*: ptr string
  BinaryStream* = ref object of ReadOnlyBinaryStream
    ownedData*: string
    data*: ptr string
  McFileStat* = object
    unk0*: array[16, uint8]
    mode*: uint32
    unk14*: array[24, uint8]
    sizeLow*: uint32
    sizeHigh*: uint32
    unk34*: array[20, uint8]
    mtimeSec*: int32
    unk4c*: array[20, uint8]
  FileActionItem* = object
    path*: ptr string
    stat*: ptr McFileStat
    size*: int64
  FileIterationDetails* = object
    flags*: uint32
    unk4*: uint32
  FilePickerSettingsPickerType* = distinct int32
  ResourceFileSystem* = distinct int32
  SFILE* = object
  ZipUtilsZipCompressionLevel* = distinct int32
  EncryptedStream* = object
    data*: string
    position*: int32
    state*: int32
  EncryptedFileInterface* = ref object of FileInterface
    key*: string
    fileInterface* {.cursor.}: FileInterface
    stream*: EncryptedStream
    path*: string
    mode*: string
  EncryptedProxyEnv* = ref object of LeveldbEnvWrapper
    proxied* {.cursor.}: LeveldbEnv
    contentId*: string
    key*: string
  McFile* = object
  FilePathManager* = object
    rootPath*: string
    packagePath*: string
    dataUrl*: string
    externalFilePath*: string
    temporaryFilePath*: string
    settingsPath*: string
    unk18*: bool
  FilePickerSettingsFileDescription* = object
    extension*: string
    description*: string
  FilePickerSettings* = object
    unk0*: pointer
    onOperationComplete*: proc (success: bool) {.closure, raises: [].}
    onFilePicked*: proc (settings: FilePickerSettings, path: string) {.closure, raises: [].}
    fileDescriptions*: seq[FilePickerSettingsFileDescription]
    defaultFileDescription*: int32
    pickerType*: FilePickerSettingsPickerType
    defaultFileName*: string
    pickerTitle*: string
  GzipUtil* = object
  ImageUtils* = object
  JpegCommentWriter* = object
    game* {.cursor.}: MinecraftGame
    font* {.cursor.}: Font
    texture*: TexturePair
    overlay*: TexturePair
    material*: MceMaterialPtr
  JpegData* = object
  MemoryTracker* = ref object of RootObj
  PoolAllocator* = ref object of MemoryTracker
    blockSize*: int32
    threadId*: uint32
    freeBlocks*: seq[pointer]
    blockCount*: int32
    mutex*: uint32
  PropertyFile* = object
  ReadOnlyFileInterface* = ref object of FileInterface
  RegionFile* = ref object of RootObj
    file*: pointer
    path*: string
    offsets*: array[1024, int32]
    unk100c*: array[1024, int32]
    sectorFree*: SortedMap[int32, bool]
  IFilePicker* = ref object of RootObj
  SystemFilePicker* = ref object of IFilePicker
  ZipFile* = object
    wrapper*: ZlibFileInterfaceWrapper
    handle*: pointer
    mutex*: pointer
  ZipUtils* = object
  ZipUtilsZipFileRestrictions* = object
    forbiddenExtensions*: SortedSet[string]
    restrictedExtensions*: SortedSet[string]
  ZipUtilsUnzipSettings* = object
    restrictions*: ZipUtilsZipFileRestrictions
    unk30*: bool
    unk31*: bool
    fileInterface* {.cursor.}: FileInterface
    password*: string
  ZipUtilsZipProgress* = ref object of RootObj
    total*: uint32
    current*: uint32
  ZipUtilsZipProgressList* = object
    progress*: seq[ZipUtilsZipProgress]
    mutex*: uint32
  ZipUtilsZipSettings* = object
    restrictions*: ZipUtilsZipFileRestrictions
    unk30*: bool
    compressionLevel*: ZipUtilsZipCompressionLevel
    password*: string
  ZlibFileInterfaceWrapper* = object
    zipFunctions*: pointer
    fileInterface* {.cursor.}: FileInterface
  ZlibFileFuncDef* = object
    zopen64File*: pointer
    zreadFile*: pointer
    zwriteFile*: pointer
    ztell64File*: pointer
    zseek64File*: pointer
    zcloseFile*: pointer
    zerrorFile*: pointer
    opaque*: pointer
    unk20*: array[12, uint8]
  Tag* = ref object of RootObj
  ByteArrayTag* = ref object of Tag
    data*: TagMemoryChunk
  ByteTag* = ref object of Tag
    data*: uint8
  NamedTag* = ref object of Tag
    name*: string
  CompoundTag* = ref object of NamedTag
    tags*: SortedMap[string, Tag]
  PrintStream* = object
  TagMemoryChunk* = object
    size*: int32
    data*: string
  TagType* = enum
    tagEnd = 0
    tagByte = 1
    tagShort = 2
    tagInt = 3
    tagInt64 = 4
    tagFloat = 5
    tagDouble = 6
    tagByteArray = 7
    tagString = 8
    tagList = 9
    tagCompound = 10
    tagIntArray = 11
  DoubleTag* = ref object of Tag
    data*: float64
  EndTag* = ref object of Tag
  FloatTag* = ref object of Tag
    data*: float32
  Int64Tag* = ref object of Tag
    data*: int64
  IntArrayTag* = ref object of Tag
    data*: TagMemoryChunk
  IntTag* = ref object of Tag
    data*: int32
  ListTag* = ref object of Tag
    list*: seq[Tag]
    elementType*: TagType
  ListTagFloatAdder* = object
    tag*: ListTag
  ListTagIntAdder* = object
    tag*: ListTag
  NbtIo* = object
  ScopedProfileTag* = object
  ShortTag* = ref object of Tag
    data*: int16
  StringTag* = ref object of Tag
    data*: string
  PackSource* = ref object of RootObj
  CompositePackSource* = ref object of PackSource
    packSources*: seq[PackSource]
  ContentManager* = object
    screenModel*: MinecraftScreenModel
    storeCatalogRepository*: ptr StoreCatalogRepository
    contentCatalogService*: ptr ContentCatalogService
    contentItems*: seq[ref ContentItem]
    sources*: seq[ContentSource]
    views*: seq[ContentView]
    nextContentId*: uint64
    worldResourcePacksFile*: string
    worldBehaviorPacksFile*: string
  ContentSource* = ref object of RootObj
    items*: seq[ptr ContentItem]
    sourceType*: int32
  ContentView* = ref object of RootObj
    contentManager*: ptr ContentManager
    items*: seq[ptr ContentItem]
    filter*: proc (a0: ptr ContentItem): bool {.closure, raises: [].}
    sortFunc*: proc (a0: ptr ContentItem, a1: ptr ContentItem): bool {.closure, raises: [].}
    reloadCallback*: proc () {.closure, raises: [].}
    collections*: seq[ContentViewItemCollection]
    viewSources*: seq[Unowned[ContentView]]
  ContentViewItemCollection* = ref object
    item*: ref ContentItem
    items*: seq[ptr ContentItem]
    filter*: proc (a0: ptr ContentItem): bool {.closure, raises: [].}
  ContentCatalogService* = object
  ContentFlags* = distinct int64
  ContentItem* = object of RootObj
    contentId*: uint64
    name*: string
    description*: string
    size*: uint64
    contentType*: ContentType
    unk20*: int64
    flags*: ContentFlags
    source* {.cursor.}: ContentSource
  ContentType* = distinct int64
  DownloadState* = distinct int32
  Entitlement* = object
  EntitlementManager* = object
  FileInfo* = object
    unk0*: string
    size*: uint64
    unkc*: string
  ImportFailure* = distinct int32
  ImportSuccess* = distinct int32
  KnownPackType* = distinct int32
  ManifestOrigin* = distinct int8
  ManifestType* = distinct int8
  PackCategory* = distinct int32
  PackErrorType* = distinct int32
  PackOrigin* = distinct int32
  PackParseErrorType* = distinct int32
  PackType* = distinct int8
  ResourceInformationResourceType* = distinct int32
  ResourceLoadType* = distinct int32
  ResourcePackMergeStrategy* = ref object of RootObj
  ResourcePackStackType* = distinct int32
  ServiceClient* = object
  SkinPackSkinPackType* = distinct int32
  SkinRepositoryDefaultSkin* {.pure, size: 4.} = enum
    Custom = 0
    CustomSlim = 1
    Alex = 2
    Steve = 3
    Dummy = 4
  SkinSkinType* = distinct int32
  StoreCatalogRepository* = object
  UIPackErrorType* = distinct int32
  UserAuthentication* = object
  ImportContext* = ref object of RootObj
    progress*: ZipUtilsZipProgressList
  DefaultImportContext* = ref object of ImportContext
    unk10*: pointer
    repository* {.cursor.}: ResourcePackRepository
    eventing* {.cursor.}: MinecraftEventing
    toastManager*: ptr ToastManager
    importPath*: string
  PackAccessStrategy* = ref object of RootObj
  DirectoryPackAccessStrategy* = ref object of PackAccessStrategy
    packName*: string
    packLocation*: ResourceLocation
    path*: string
    recurse*: bool
  DirectoryPackSource* = ref object of PackSource
    path*: string
    packType*: PackType
    packOrigin*: PackOrigin
    packs*: seq[PackManifest]
    contentKeys*: HashMap[string, string]
  DirectoryPackWithEncryptionAccessStrategy* = ref object of PackAccessStrategy
    packName*: string
    packLocation*: ResourceLocation
    path*: string
    unk18*: ResourceLocation
    subStrategy*: PackAccessStrategy
    assetSet*: HashSetStd[string]
  DownloadMonitor* = object
    contentCatalogService*: ptr ContentCatalogService
    externalContentManager*: ptr ExternalContentManager
    repository* {.cursor.}: ResourcePackRepository
    resourcePackManager* {.cursor.}: ResourcePackManager
    worldTemplateManager*: ptr WorldTemplateManager
    eventing* {.cursor.}: MinecraftEventing
    toastManager*: ptr ToastManager
    soundEngine* {.cursor.}: SoundEngine
    tempPath*: string
    unk28*: int32
    unk2c*: int32
    unk30*: bool
    unk31*: bool
    unk34*: int32
    unk38*: int32
    unk3c*: bool
    unk3d*: bool
    unk40*: bool
    downloaders*: seq[PackDownloader]
    finishedIds*: seq[string]
    downloadCallbacks*: seq[DownloadMonitorDownloadCallback]
    history*: HashMap[string, DownloadMonitorDownloadHistory]
  DownloadMonitorDownloadHistory* = object
    size*: uint64
    failed*: bool
  DownloadMonitorDownloadCallback* = object
    alive*: ref bool
    callback*: proc (a0: DownloadState) {.closure, raises: [].}
  DownloadMonitorCachedContentDetails* = object
    unk0*: string
    unk4*: string
    unk8*: string
    identities*: seq[PackIdVersion]
    unk18*: bool
  ExternalContentManager* = object
    levelLoader*: ptr LevelLoader
    repository* {.cursor.}: ResourcePackRepository
    manifestFactory*: ptr PackManifestFactory
    skinRepository* {.cursor.}: SkinRepository
    tempPath*: string
    packSource*: PackSource
    loadingContent*: HashSetStd[ExternalContentManagerLoadingContentData]
  ExternalContentManagerLoadingContentData* = object
    packType*: PackType
    location*: ResourceLocation
  FileDataRequest* = ref object of RootObj
    url*: string
    callback*: proc (a0: string) {.closure, raises: [].}
  FileDownloadManager* = ref object of RootObj
    weakAnchor*: WeakAnchor
    fileInfo*: FileInfo
    state*: DownloadState
    filePicker*: IFilePicker
    downloader*: IFileChunkDownloader
    callbacks*: MPMCQueue[proc () {.closure, raises: [].}]
  FileSizeRequest* = ref object of RootObj
    url*: string
    callback*: proc (a0: uint64) {.closure, raises: [].}
    size*: ref uint64
  FileUploadManager* = ref object of RootObj
    weakAnchor*: WeakAnchor
    fileInfo*: FileInfo
    multiPart*: FileUploadManagerMultiPartStreamHelper
    state*: int32
    chunkSize*: int32
    filePicker*: IFilePicker
    uploader*: IFileChunkUploader
    uploadAllAtOnce*: bool
    continueOnReception*: bool
    useStream*: bool
    callbacks*: MPMCQueue[proc () {.closure, raises: [].}]
  FileUploadManagerMultiPartStreamHelper* = object
    unk0*: bool
    unk1*: bool
    head*: string
    tail*: string
    position*: uint64
    fileSize*: uint64
    totalSize*: uint64
  GlobalResourcesCrashRecovery* = object
  IFileChunkDownloader* = ref object of RootObj
  IFileChunkUploader* = ref object of RootObj
  InPackagePackSource* = ref object of PackSource
    packType*: PackType
    packs*: seq[PackManifest]
  InPackagePackSourcePackMetaData* = object
    path*: string
    unk4*: bool
    category*: PackCategory
  InvalidPacksFilterGroup* = object
    filters*: seq[PackType]
  InvalidResourceItem* = ref object of ContentItem
    location*: ResourceLocation
    filterGroup*: InvalidPacksFilterGroup
  InvalidResourceSource* = ref object of ContentSource
    repository* {.cursor.}: ResourcePackRepository
    filterGroup*: InvalidPacksFilterGroup
    invalidPacks*: seq[ResourceLocation]
  LegacyPackIdVersion* = object
    id*: string
    version*: string
  ManifestContentItem* = object of ContentItem
    manifest* {.cursor.}: PackManifest
    iconPath*: string
    zipFolderPath*: string
    iconFileSystem*: string
  PackDownloader* = ref object of FileDownloadManager
    id*: string
    downloadPath*: string
    unk9c*: int32
    unka0*: pointer
  MusicDownloader* = ref object of PackDownloader
  PackContentItem* = ref object of ManifestContentItem
    state*: int32
    report*: PackReport
    originalReport*: PackReport
    lastModified*: string
    order*: uint64
    dependencies*: seq[Unowned[PackContentItem]]
    dependents*: seq[Unowned[PackContentItem]]
  PackDependencyManager* = object
  PackError* = ref object of RootObj
    errorParameters*: seq[string]
    errorValue*: int32
    packErrorType*: PackErrorType
  PackDiscoveryError* = ref object of PackError
  PackErrorFactory* = object
  PackIdVersion* = object
    id*: MceUUID
    version*: SemVersion
  PackLoadError* = ref object of PackError
  PackManagerContentSource* = ref object of ContentSource
    contentType*: ContentType
    flags*: ContentFlags
    resourcePackManager* {.cursor.}: ResourcePackManager
    repository* {.cursor.}: ResourcePackRepository
    manifestFactory*: ptr PackManifestFactory
    entitlementManager*: ptr EntitlementManager
    storeCatalogRepository*: ptr StoreCatalogRepository
    packData*: seq[PackManagerContentSourcePackData]
    packItems*: seq[PackContentItem]
  PackManagerContentSourcePackData* = ref object
    path*: string
    contentType*: ContentType
    source*: PackSource
    items*: seq[Unowned[PackContentItem]]
  PackManifest* = ref object of RootObj
    location*: ResourceLocation
    identity*: PackIdVersion
    name*: string
    description*: string
    packIconLocation*: ResourceLocation
    modules*: seq[ResourceInformation]
    dependentPackIdentities*: seq[PackIdVersion]
    legacyModuleDependencies*: seq[LegacyPackIdVersion]
    metadata*: ResourceMetadata
    packType*: PackType
    packCategory*: PackCategory
    packOrigin*: PackOrigin
    manifestOrigin*: ManifestOrigin
    manifestType*: ManifestType
    hidden*: bool
    packSize*: uint64
    lastModifiedDate*: string
    formatVersion*: int32
    originalFormatVersion*: int32
  PackManifestFactory* = object
    eventing* {.cursor.}: MinecraftEventing
  PackModel* = object
    manifest* {.cursor.}: PackManifest
    unk4*: string
    report*: PackReport
    unk64*: bool
  PackMover* = object
  PackReport* = ref object of RootObj
    location*: ResourceLocation
    upgraded*: bool
    attemptedUpgrade*: bool
    errors*: seq[PackError]
    warnings*: seq[PackError]
    originalName*: string
    originalVersion*: string
    identity*: PackIdVersion
    packType*: PackType
  PacksModelFactory* = object
  PackSourceReport* = object
    reports*: HashMap[PackIdVersion, PackReport]
  Resource* = object
  ResourceHelper* = object
  ResourceInformation* = object
    description*: string
    version*: SemVersion
    uuid*: MceUUID
    resourceType*: ResourceInformationResourceType
    entry*: string
  ResourceLoadManager* = object
    tasks*: seq[ResourceLoadManagerResourceLoadTask]
    taskGroups*: seq[tuple[loadType: ResourceLoadType, group: TaskGroup]]
  ResourceLoadManagerResourceLoadTask* = ref object of RootObj
    manager*: ptr ResourceLoadManager
    loadType*: ResourceLoadType
    loadCallback*: proc () {.closure, raises: [].}
    completeCallback*: proc () {.closure, raises: [].}
    finished*: bool
    running*: bool
    dependentResource*: ResourceLoadType
  ResourceLocation* = object
    path*: string
    fileSystem*: ResourceFileSystem
    unk8*: string
  ResourceLocationPair* = object
    location*: ResourceLocation
    identity*: PackIdVersion
  ResourceMetadata* = object
    authors*: seq[string]
    url*: string
    license*: string
  ResourcePack* = ref object of RootObj
    hidden*: bool
    error*: bool
    accessStrategy*: PackAccessStrategy
    category*: PackCategory
    origin*: PackOrigin
    subPack*: ResourcePack
    manifest*: PackManifest
    iconPath*: string
  ResourcePackInfoData* = object
    identity*: PackIdVersion
    size*: uint64
    contentKey*: string
  ResourcePackManager* = ref object of ResourceLoader
    listeners*: seq[ResourcePackListener]
    stack0*: ResourcePackStack
    stack2*: ResourcePackStack
    stack1*: ResourcePackStack
    stack3*: ResourcePackStack
    stack4*: ResourcePackStack
    fullStack*: ResourcePackStack
    packSourceReport*: ref PackSourceReport
    currentLanguage*: string
    unk50*: bool
    pendingStackChanges*: bool
  ResourcePackRepository* = ref object of RootObj
    filePathManager*: ptr FilePathManager
    allResourcePacks*: seq[ResourcePack]
    packSource*: PackSource
    packLoadingReport*: ref PackSourceReport
    unk18* {.cursor.}: ResourcePack
    unk1c* {.cursor.}: ResourcePack
    unk20* {.cursor.}: ResourcePack
    unk24* {.cursor.}: ResourcePack
    unk28* {.cursor.}: ResourcePack
    unk2c* {.cursor.}: ResourcePack
    invalidPacks0*: seq[ResourceLocation]
    invalidPacks2*: seq[ResourceLocation]
    invalidPacks1*: seq[ResourceLocation]
    invalidPacks3*: seq[ResourceLocation]
    eventing* {.cursor.}: MinecraftEventing
    manifestFactory*: ptr PackManifestFactory
    entitlementManager*: ptr EntitlementManager
    worldPath*: string
    contentKeys*: HashMap[string, string]
    cachedPacksAdded*: bool
  ResourcePackRepositoryKnownPackContainer* = object
    packs*: seq[ResourcePackRepositoryKnownPackInfo]
  ResourcePackRepositoryKnownPackInfo* = object
    fromDisk*: bool
    location*: ResourceLocation
    hashes*: seq[string]
    identity*: PackIdVersion
  ResourcePacksInfoData* = object
    mustAccept*: bool
    unk4*: seq[ResourcePackInfoData]
    unk10*: seq[ResourcePackInfoData]
  ResourcePackStack* = ref object of RootObj
    stack*: seq[PackPair]
    loadingReport*: ref PackSourceReport
  PackPair* = object
    pack* {.cursor.}: ResourcePack
    unk4*: bool
    report*: PackReport
  ResourceUtil* = object
  ServerFileChunkUploader* = ref object of IFileChunkUploader
    packetSender* {.cursor.}: PacketSender
    networkId*: NetworkIdentifier
    initialized*: bool
    packName*: string
    hash*: string
    chunkManager*: UploadChunkManager
  Skin* = object
    skinPack* {.cursor.}: SkinPack
    skinIndex*: int32
    serializable*: string
    name*: string
    geometryName*: string
    capeName*: string
    skinLocation*: ResourceLocation
    skinType*: SkinSkinType
    guiScale*: float32
  SkinAdjustments* = object
    unk0*: int32
  GeometryGroup* = ref object of RootObj
    refs*: HashSetStd[ptr GeometryPtr]
    mutex*: int32
    geometries*: SortedMap[string, Geometry]
    resourcePackManager* {.cursor.}: ResourcePackManager
    resourceLoadManager*: ptr ResourceLoadManager
    unk44*: int32
    finishedLoading*: bool
  SkinGeometryGroup* = ref object of GeometryGroup
  SkinPack* = ref object of RootObj
    skinPackType*: SkinPackSkinPackType
    serializableName*: string
    name*: string
    skins*: seq[Skin]
    entitlement*: ptr Entitlement
    size*: uint64
    id*: MceUUID
    hiddenIfUnowned*: bool
    unk35*: bool
  ImagePickingCallback* = ref object of RootObj
  SkinRepository* = ref object of ImagePickingCallback
    unk4*: pointer
    options*: Options
    textureGroup* {.cursor.}: MceTextureGroup
    seed*: uint64
    geometryGroup*: SkinGeometryGroup
    unk1c*: ptr PackManifestFactory
    storeCatalogRepository*: ptr StoreCatalogRepository
    entitlementManager*: ptr EntitlementManager
    skinPacksByType*: HashMap[int32, seq[Unowned[SkinPack]]]
    skinPacks*: seq[Unowned[SkinPack]]
    ownedSkinPacks*: seq[SkinPack]
    selectedSkin*: ptr Skin
    lastCustomSkin*: ptr Skin
    customSkinLocation*: ResourceLocation
    recentSkins*: seq[ptr Skin]
    pickingImage*: bool
    pickCallback*: proc (a0: SkinRepositoryPickCustomSkinResult) {.closure, raises: [].}
    unk90*: SortedMap[string, SkinSkinType]
  StreamFileDownloader* = ref object of IFileChunkDownloader
    downloadInfo*: ref StreamFileDownloaderDownloadInfo
    callbacks*: MPMCQueue[proc () {.closure, raises: [].}]
  StreamFileDownloaderDownloadInfo* = object
    name*: string
    unk4*: string
    url*: string
    size*: uint64
    received*: uint64
    total*: uint64
    unk24*: bool
    completed*: bool
    unk80*: proc () {.closure, raises: [].}
  UIPackError* = ref object of PackError
  UIResourcePackMergeStrategy* = ref object of ResourcePackMergeStrategy
    name*: string
    json*: ptr JsonValue
    reports*: ptr seq[PackReport]
  UploadChunkInfo* = object
    index*: int32
    startByte*: uint64
    endByte*: uint64
  UploadChunkManager* = object
    fileSize*: uint64
    chunkSize*: uint32
    numChunks*: int32
    missingChunks*: seq[UploadChunkInfo]
  WorldContentItem* = object of ContentItem
    unk34*: string
    iconPath*: string
    date*: string
    lastPlayed*: int32
    gameType*: GameType
  WorldContentSource* = ref object of ContentSource
    levelSource* {.cursor.}: LevelStorageSource
    levels*: seq[LevelSummary]
  WorldFileDownloadManager* = ref object of FileDownloadManager
    tempPath*: string
    levelArchiver*: ptr LevelArchiver
    storageSource* {.cursor.}: LevelStorageSource
    userAuthentication*: ptr UserAuthentication
    unk6c*: bool
    importPending*: bool
    unk70*: string
    unk74*: string
    unk78*: string
  WorldFileUploadManager* = ref object of FileUploadManager
    tempPath*: string
    levelArchiver*: ptr LevelArchiver
    storageSource* {.cursor.}: LevelStorageSource
    userAuthentication*: ptr UserAuthentication
    entitlementManager*: ptr EntitlementManager
  WorldTemplateInfo* = ref object of RootObj
    unk0*: int32
    unk4*: int32
    worldName*: string
    description*: string
    authors*: string
    version*: string
    worldPath*: string
    premiumLocked*: bool
    gameType*: string
    worldIconPath*: string
    packManifest* {.cursor.}: WorldTemplatePackManifest
  WorldTemplateManager* = object
    entitlementManager*: ptr EntitlementManager
    manifestFactory*: ptr PackManifestFactory
    packSource*: PackSource
    worldTemplates*: seq[WorldTemplateInfo]
    foundNewTemplates*: bool
  WorldTemplateManifestCallback* = proc (a0: PackManifest) {.closure, raises: [].}
  WorldTemplatePackManifest* = ref object of PackManifest
    gameType*: GameType
  WorldTemplateSource* = ref object of ContentSource
    worldTemplateManager*: ptr WorldTemplateManager
  WorldTemplateContentItem* = ref object of ManifestContentItem
    unk44*: string
    lastModified*: string
    gameType*: GameType
  ZipPackAccessStrategy* = ref object of PackAccessStrategy
    pendingWrites*: seq[tuple[path: string, data: string]]
    pendingDeletes*: seq[string]
    assetSet*: HashSetStd[string]
    assetSetGenerated*: bool
    unk3c*: int32
    packName*: string
    packLocation*: ResourceLocation
    subPath*: string
    fileInterface*: FileInterface
  AABB* = object
    min*: Vec3
    max*: Vec3
    empty*: bool
  AABBBucket* = object
    bounds*: AABB
    dirtyCounter*: int32
    boxes*: seq[RopeAABB]
    dirty*: bool
    needsFinalizeFlag*: bool
  BackgroundTask* = object
    groupState*: ref TaskGroupState
    task*: proc (): bool {.closure, raises: [].}
    callback*: proc () {.closure, raises: [].}
    priority*: int32
    backDownCount*: int32
  BackgroundTaskCallback* = object
    groupState*: ref TaskGroupState
    callback*: proc () {.closure, raises: [].}
  BackgroundWorker* = ref object of RootObj
    async*: bool
    name*: string
    thread*: uint32
    ownerThread*: uint32
    workerThreadId*: uint32
    currentTask*: BackgroundTask
    state*: BackgroundWorkerState
    suspendMutex*: uint32
    semaphore*: ref Semaphore
    idle*: bool
    taskQueue*: ptr SPSCQueue[BackgroundTask]
    callbackQueue*: ptr SPSCQueue[BackgroundTaskCallback]
    deferred*: seq[BackgroundTask]
    localQueue*: seq[BackgroundTask]
    queueLock*: bool
    coworkers*: seq[Unowned[BackgroundWorker]]
    pendingCallbacks*: seq[BackgroundTaskCallback]
    groupState*: ref TaskGroupState
  BinaryHeap* = object
    heap*: seq[ptr Node]
    count*: int32
  BlockPos* = object
    x*: int32
    y*: int32
    z*: int32
  BlockPosIterator* = object
    min*: BlockPos
    max*: BlockPos
    current*: BlockPos
    done*: bool
  BoundingBox* = object
    x0*: int32
    y0*: int32
    z0*: int32
    x1*: int32
    y1*: int32
    z1*: int32
  Brightness* = object
    value*: uint8
  ChunkBlockPos* = object
    x*: uint8
    z*: uint8
    y*: int16
  ChunkPos* = object
    x*: int32
    z*: int32
  ClassID* = object
  Color* = object
    r*: float32
    g*: float32
    b*: float32
    a*: float32
  ColorFormat* = object
  Common* = object
  Config* = object
    width*: int32
    height*: int32
    guiScale*: float32
    invGuiScale*: float32
    guiWidth*: int32
    guiHeight*: int32
    dpadScale*: PixelCalc
    minecraftGame*: MinecraftGame
    options*: Options
  BackgroundWorkerState* = distinct int32
  EasingType* = distinct int32
  FrustumDataFrustumSide* = distinct int32
  JsonFeatures* = object
    allowComments*: bool
    strictRoot*: bool
  JsonTokenType* = enum
    tokenEndOfStream = 0
    tokenObjectBegin = 1
    tokenObjectEnd = 2
    tokenArrayBegin = 3
    tokenArrayEnd = 4
    tokenString = 5
    tokenNumber = 6
    tokenTrue = 7
    tokenFalse = 8
    tokenNull = 9
    tokenArraySeparator = 10
    tokenMemberSeparator = 11
    tokenComment = 12
    tokenError = 13
  JsonToken* = object
    kind*: JsonTokenType
    start*: int
    stop*: int
  JsonErrorInfo* = object
    token*: JsonToken
    message*: string
    extra*: int
  JsonReaderNode* = object
    value*: ptr JsonValue
    isIndex*: bool
    index*: int
    key*: string
  JsonReader* = object
    nodes*: seq[JsonReaderNode]
    errors*: seq[JsonErrorInfo]
    document*: string
    stop*: int
    current*: int
    lastValueEnd*: int
    lastDepth*: int
    lastNode*: JsonReaderNode
    commentsBefore*: string
    features*: JsonFeatures
    collectComments*: bool
  JsonUtilMessageSeverity* = enum
    jmsDebug = 0
    jmsLog = 1
    jmsWarning = 2
    jmsError = 3
  LoadedResourceData* = object
    packIndex*: int32
    content*: string
  LogSettingsUpdater* = ref object of RootObj
  MCCATEGORY* = distinct int32
  PerfTimerNode* = object
    name*: cstring
    file*: cstring
    line*: int32
    childCount*: uint16
    duration*: float64
    start*: float64
    children*: ptr PerfTimerNode
  ProfilerLiteScope* = distinct int32
  StdUniqueLockMutex* = object
    mutex*: ptr uint32
    owns*: bool
  StdUniqueLockSpinLock* = object
    flag*: ptr bool
    owns*: bool
  StdPairUniqueLocks* = object
    mutexLock*: StdUniqueLockMutex
    spinLock*: StdUniqueLockSpinLock
  SharedMutex* = object
    mut*: uint32
    gate1*: uint32
    gate2*: uint32
    state*: uint32
  TaskGroupState* = enum
    tgsRunning = 0
    tgsPaused = 1
    tgsFlushing = 2
    tgsSync = 3
  TextPacketType* = distinct int32
  HitResultType* = enum
    hrtTile = 0
    hrtEntity = 1
    hrtEntityOutOfRange = 2
    hrtNoHit = 3
  DebugLog* = object
  Direction* = object
  Easing* = object
  EasingFunc* = proc (a, b, t: float32): float32 {.closure, raises: [].}
  Facing* = object
  FacingPlane* = object
  FloatRange* = object
    min*: float32
    max*: float32
  Frustum* = object
    planes*: array[16, array[16, float32]]
  FrustumData* = object
    planes*: array[16, array[16, float32]]
  GameVersion* = object
    major*: uint32
    minor*: uint32
    patch*: uint32
    revision*: uint32
  GlobalScope* = object
  GUIDGenerator* = object
  HitResult* = object
    kind*: HitResultType
    face*: int8
    blockPos*: BlockPos
    pos*: Vec3
    entity* {.cursor.}: Entity
    isHitLiquid*: bool
    liquidFace*: int8
    liquid*: BlockPos
    liquidPos*: Vec3
    indirectHit*: bool
  I18n* = object
  IConfigListener* = ref object of RootObj
  ImprovedNoise* = object
    origin*: Vec3
    perm*: array[512, int32]
  InitOnce* = object
    done*: bool
    action*: proc () {.closure, raises: [].}
  JsonMergeStrategy* = ref object of ResourcePackMergeStrategy
    name*: string
    root*: ptr JsonValue
    preMerge*: proc (a0: var JsonValue, a1: JsonValue): bool {.closure, raises: [].}
  JSONReadVerifier* = object
  JsonUtil* = object
  JsonUtilMessage* = object
    scope*: string
    text*: string
    severity*: JsonUtilMessageSeverity
  JsonUtilParseHandler* = object
    unk0*: int32
    scopes*: seq[string]
    messages*: seq[JsonUtilMessage]
  JsonUtilScopeMarker* = object
    active*: bool
  Localization* = ref object of RootObj
    commaSeparator*: bool
    code*: string
    strings*: SortedMap[string, string]
  Logger* = object
  Math* = object
  Matrix* = object
    m*: array[16, float32]
  MatrixStack* = object
    stack*: seq[Matrix]
    dirty*: bool
  MatrixStackMatrixStackRef* = object
    stack*: ptr MatrixStack
    mat*: ptr Matrix
  MCRESULT* = object
    success*: bool
    category*: uint8
    code*: uint16
  MinecraftApiApi* = ref object of RootObj
    name*: string
    playerInterface*: MinecraftApiPlayerInterface
    networkInterface*: MinecraftApiNetworkInterface
  MinecraftApiNetworkInterface* = ref object of RootObj
  MinecraftApiPlayerInterface* = ref object of RootObj
  NameRegistry* = object
    names*: HashMap[string, int16]
    nextId*: int16
    flag*: bool
  LeveldbLogger* = ref object of RootObj
  NullLogger* = ref object of LeveldbLogger
  ParameterStringify* = object
  PerfTimer* = object
    stack*: seq[ptr PerfTimerNode]
    idleQueues*: array[14, seq[ptr PerfTimerNode]]
    blocks*: seq[ptr PerfTimerNode]
    depth*: int32
    unkc4*: array[244, byte]
    stringIds*: HashMap[uint, int32]
    nextStringId*: int32
    bits*: ptr RakBitStream
    threadId*: uint32
    frameCount*: int32
    threadName*: string
  PerlinNoise* = object
    levels*: int32
    minLevel*: int32
    noises*: seq[ImprovedNoise]
  PerlinSimplexNoise* = object
    levels*: int32
    noises*: seq[SimplexNoise]
  PixelCalc* = object
    pixelsPerMillimeter*: float32
    millimetersPerPixel*: float32
  ProfilerLiteScopeStats* = object
    count*: int32
    total*: float64
    frameTotal*: float64
    max*: float64
  ProfilerLite* = object
    scopes*: array[24, ProfilerLiteScopeStats]
    logPath*: string
    logStream*: ptr SFILE
    unk398*: string
    logStream2*: ptr SFILE
    startTime*: float64
    lastTime*: float64
    nextLogTime*: float64
    unk4a8*: float64
    unk4b0*: float64
    benchmarkModeDone*: bool
    unk4b9*: bool
    unk4bc*: int32
    unk4c0*: float32
    tickAverage*: float32
    beginFrameAverage*: float32
    inputAverage*: float32
    renderAverage*: float32
    endFrameAverage*: float32
    outsideShare*: float32
    unaccountedShare*: float32
  PropertyBag* = object
    json*: JsonValue
    changeVersion*: int32
  Random* = object
    seed*: uint32
    mt*: array[624, uint32]
    mti*: int32
    haveNextNextGaussian*: bool
    nextNextGaussian*: float32
    initedIdx*: int32
  RangeIndices* = object
    start*: int32
    count*: int32
  RectangleArea* = object
    x0*: float32
    x1*: float32
    y0*: float32
    y1*: float32
  RelativeBlockPos* = object
    pos*: BlockPos
    relativeX*: bool
    relativeY*: bool
    relativeZ*: bool
  RotationUtil* = object
  Scheduler* = object
    starvedFrames*: int32
    normalFrames*: int32
    nextCoroutinePool*: uint32
    targetFPS*: uint32
    effectiveTargetFPS*: uint32
    frameTimes*: seq[float32]
    nextStarveCheck*: int64
    lastFrameTime*: int64
    coroutineTimeSum*: float64
    coroutineTimes*: seq[float64]
    pools*: seq[ptr WorkerPool]
  Semaphore* = object
    async*: bool
    mutex*: uint32
    cond*: uint32
    count*: int32
  SemVersion* = object
    major*: uint16
    minor*: uint16
    patch*: uint16
    preRelease*: string
    buildMeta*: string
    fullVersionString*: string
    anyVersion*: bool
    validVersion*: bool
    unk16*: bool
  SharedConstants* = object
  SharedLock* = object
    mutex*: ptr SharedMutex
    owns*: bool
  SimplexNoise* = object
    origin*: Vec3
    perm*: array[512, int32]
  Stopwatch* = ref object of RootObj
    startTime*: float64
    total*: float64
    last*: float64
    max*: float64
    count*: int32
    printCounter*: int32
  StopwatchHandler* = object
    stopwatches*: SortedMap[string, Stopwatch]
    printCounter*: int32
  StopwatchNLast* = ref object of Stopwatch
    n*: int32
    index*: int32
    samples*: seq[float64]
    sum*: float64
    inner*: Stopwatch
  StringHash* = object
    hash*: uint32
  TaskGroup* = ref object of RootObj
    pool*: ptr WorkerPool
    state*: ref TaskGroupState
    name*: string
  Tick* = object
    t*: uint64
  Timer* = object
    ticksPerSecond*: float32
    ticks*: int32
    alpha*: float32
    timeScale*: float32
    passedTime*: float32
    lastTime*: float32
    lastMs*: int32
    lastMsSysTime*: int32
    adjustTime*: float32
    steppingTick*: int32
  UniqueLock* = object
    mutex*: ptr SharedMutex
    owns*: bool
  Util* = object
  UtilLootTableUtils* = object
  FormatArgKind* = enum
    faInt = 0
    faFloat = 1
    faString = 2
  FormatArg* = object
    kind*: FormatArgKind
    i*: int64
    f*: float64
    s*: string
  Vec2* = object
    x*: float32
    y*: float32
  Vec3* = object
    x*: float32
    y*: float32
    z*: float32
  WorkerPool* = object
    scheduler*: ptr Scheduler
    async*: bool
    workers*: seq[BackgroundWorker]
    nextWorker*: uint32
    nextProcess*: uint32
    name*: string
  Control* = ref object of RootObj
  BodyControl* = ref object of Control
    mob* {.cursor.}: Mob
    unk8*: int32
    unkc*: float32
  AgentBodyControl* = ref object of BodyControl
  Goal* = ref object of RootObj
    requiredControlFlags*: int32
  AgentCommandExecutionGoal* = ref object of Goal
    mob* {.cursor.}: Mob
  LookControl* = ref object of Control
    mob* {.cursor.}: Mob
    yMax*: float32
    xMax*: float32
    hasWanted*: bool
    wantedPos*: Vec3
  AgentLookControl* = ref object of LookControl
  AvoidMobGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    maxDist*: float32
    unk10*: float32
    unk14*: float32
    unk18*: float32
    toAvoid*: TempEPtr[Entity]
    path*: Path
  AvoidMobTypeGoal* = ref object of AvoidMobGoal
    avoidTypes*: seq[MobDescriptor]
    debugName*: string
  BegGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    lookDistance*: float32
    lookTime*: int32
    minLookTime*: int32
    maxLookTime*: int32
    player*: TempEPtr[Entity]
    items*: seq[int16]
  DoorInteractGoal* = ref object of Goal
    doorPos*: BlockPos
    doorBlock* {.cursor.}: DoorBlock
    unk18*: bool
    unk19*: bool
    exited*: bool
    unk1c*: float32
    unk20*: float32
    unk24*: DirectionType
    unk25*: DirectionType
    mob* {.cursor.}: Mob
  BreakDoorGoal* = ref object of DoorInteractGoal
    breakTime*: int32
    doorBreakTime*: int32
    unk34*: int32
    breaker* {.cursor.}: Mob
  BreedGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    partner*: TempEPtr[Entity]
    loveTime*: int32
    speed*: float32
  ChargeAttackGoal* = ref object of Goal
    mob* {.cursor.}: Mob
  ControlledByPlayerGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    unkc*: float32
  TargetGoal* = ref object of Goal
    targetTypes*: seq[MobDescriptor]
    within*: float32
    mustSee*: bool
    unk1c*: int32
    mustReach*: bool
    unk24*: int32
    unk28*: int32
    unk2c*: int32
    unk30*: bool
    mob* {.cursor.}: Mob
  DefendVillageTargetGoal* = ref object of TargetGoal
    village*: WeakRef[Village]
    unk40* {.cursor.}: Entity
  DoorInfo* = ref object of RootObj
    bookingCount*: int32
    village* {.cursor.}: Village
    pos*: BlockPos
    insideDx*: int32
    insideDz*: int32
    inside*: BlockPos
    timeStamp*: int32
  DragonChargePlayerGoal* = ref object of Goal
    dragon* {.cursor.}: EnderDragon
    unkc*: int32
  DragonDeathGoal* = ref object of Goal
    dragon* {.cursor.}: EnderDragon
    time*: int32
  DragonFlamingGoal* = ref object of Goal
    dragon* {.cursor.}: EnderDragon
    unkc*: int32
    unk10*: int32
  DragonHoldingPatternGoal* = ref object of Goal
    path*: Path
    unkc*: bool
    dragon* {.cursor.}: EnderDragon
  DragonLandingGoal* = ref object of Goal
    dragon* {.cursor.}: EnderDragon
    path*: Path
    unk10*: bool
  DragonScanningGoal* = ref object of Goal
    dragon* {.cursor.}: EnderDragon
    unkc*: float32
  DragonStrafePlayerGoal* = ref object of Goal
    dragon* {.cursor.}: EnderDragon
    path*: Path
    unk10*: int32
    unk14*: bool
    unk15*: bool
    target* {.cursor.}: Entity
  DragonTakeoffGoal* = ref object of Goal
    unk8*: bool
    path*: Path
    dragon* {.cursor.}: EnderDragon
  JumpControl* = ref object of Control
    mob* {.cursor.}: Mob
    jumping*: bool
  DynamicJumpControl* = ref object of JumpControl
    jumpInfos*: array[4, JumpInfo]
    jumpType*: JumpType
  EatBlockGoal* = ref object of Goal
    eatAnimationTick*: int32
    onEat*: DefinitionTrigger
    mob* {.cursor.}: Mob
  EndermanLeaveBlockGoal* = ref object of Goal
    enderman* {.cursor.}: EnderMan
  EndermanTakeBlockGoal* = ref object of Goal
    enderman* {.cursor.}: EnderMan
  FindMountGoal* = ref object of Goal
    target*: TempEPtr[Entity]
    unk20*: float32
    unk24*: int32
    mob* {.cursor.}: Mob
  FleeSunGoal* = ref object of Goal
    wantedPos*: Vec3
    speed*: float32
    mob* {.cursor.}: Mob
  FloatGoal* = ref object of Goal
    mob* {.cursor.}: Mob
  PathNavigation* = ref object of RootObj
    mob* {.cursor.}: Mob
    path*: Path
    tickCount*: int32
    unk10*: int32
    unk14*: Vec3
    speed*: float32
    hasDest*: bool
    avoidSun*: bool
    passDoors*: bool
    openDoors*: bool
    avoidWater*: bool
    canFloat*: bool
    avoidPortals*: bool
  FloatNavigation* = ref object of PathNavigation
  FloatWanderGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    unkc*: Vec3
    unk18*: int32
    unk1c*: float32
    unk20*: float32
    unk24*: float32
  FollowCaravanGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    parent*: TempEPtr[Entity]
    speed*: float32
    baseSpeed*: float32
    unk2c*: int32
    maxCaravanSize*: int32
    types*: seq[MobDescriptor]
  FollowOwnerGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    owner*: TempEPtr[Entity]
    speed*: float32
    timeToRecalcPath*: int32
    startDist*: float32
    stopDist*: float32
    oldAvoidWater*: bool
    oldAvoidPortals*: bool
  FollowParentGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    parent*: TempEPtr[Entity]
    speed*: float32
    timeToRecalcPath*: int32
  DirectionType* = distinct uint8
  EntityCategory* = distinct int32
  JumpType* = distinct int32
  MobDescriptor* = object
    filter*: DefinitionFilter
    maxDist*: float32
    unk6c*: float32
    unk70*: float32
    unk74*: int32
  SendEventStage* = object
    delay*: int32
    eventName*: string
  SendEventData* = object
    minActivationRange*: float32
    maxActivationRange*: float32
    cooldownTime*: int32
    castDuration*: int32
    weight*: float32
    particleColor*: int32
    filter*: DefinitionFilter
    stages*: seq[SendEventStage]
  GoalSelector* = object
    goals*: seq[GoalSelectorInternalGoal]
  GoalSelectorInternalGoal* = object
    goal*: Goal
    priority*: int32
    used*: bool
    toStart*: bool
  GuardianAttackGoal* = ref object of Goal
    guardian* {.cursor.}: Guardian
    attackTime*: int32
  MoveToBlockGoal* = ref object of Goal
    unk8*: int32
    nextStartTick*: int32
    unk10*: int32
    reachedTarget*: bool
    goalDistSq*: float32
    searchRange*: int32
    speed*: float32
    blockPos*: BlockPos
    mob* {.cursor.}: Mob
  HarvestFarmBlockGoal* = ref object of MoveToBlockGoal
    unk34*: bool
    unk35*: bool
    unk38*: int32
  MoveControl* = ref object of Control
    mob* {.cursor.}: Mob
    wantedPos*: Vec3
    speedModifier*: float32
    wanted*: bool
    maxTurn*: float32
  HopMoveControl* = ref object of MoveControl
    unk20*: int32
  HurtByTargetGoal* = ref object of TargetGoal
  JumpInfo* = object
    speedModifier*: float32
    jumpPower*: float32
    jumpDelay*: int32
    jumpDuration*: int32
  LeapAtTargetGoal* = ref object of Goal
    target*: TempEPtr[Entity]
    yd*: float32
    mustBeOnGround*: bool
    mob* {.cursor.}: Mob
  LookAtEntityGoal* = ref object of Goal
    lookAt*: TempEPtr[Entity]
    lookDistance*: float32
    angleOfViewX*: int32
    angleOfViewY*: int32
    lookTime*: int32
    minLookTime*: int32
    maxLookTime*: int32
    probability*: float32
    filter*: DefinitionFilter
    mob* {.cursor.}: Mob
  LookAtTradingPlayerGoal* = ref object of LookAtEntityGoal
    trader* {.cursor.}: Mob
  MakeLoveGoal* = ref object of Goal
    villager* {.cursor.}: Villager
    loveMakingTime*: int32
    village*: WeakRef[Village]
  MeleeAttackGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    target*: TempEPtr[Entity]
    attackTime*: int32
    speed*: float32
    trackTarget*: bool
    path*: Path
    attackTypes*: EntityCategory
    unk38*: int32
    unk3c*: float32
    unk40*: int32
    unk44*: float32
    unk48*: float32
    unk4c*: float32
  MountPathingGoal* = ref object of Goal
    target*: TempEPtr[Entity]
    speed*: float32
    targetDistSq*: float32
    trackTarget*: bool
    unk2c*: int32
    mob* {.cursor.}: Mob
  MoveIndoorsGoal* = ref object of Goal
    insidePos*: BlockPos
    speed*: float32
    villager* {.cursor.}: Villager
  MoveThroughVillageGoal* = ref object of Goal
    speed*: float32
    path*: Path
    doorInfo* {.cursor.}: DoorInfo
    onlyAtNight*: bool
    visited*: seq[Unowned[DoorInfo]]
    mob* {.cursor.}: Mob
  MoveTowardsRestrictionGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    wantedPos*: Vec3
    speed*: float32
  MoveTowardsTargetGoal* = ref object of Goal
    target*: TempEPtr[Entity]
    wantedPos*: Vec3
    speed*: float32
    within*: float32
    mob* {.cursor.}: Mob
  NearestAttackableTargetGoal* = ref object of TargetGoal
    target* {.cursor.}: Entity
    unk3c*: int32
    unk41*: bool
  Node* = object
    pos*: BlockPos
    heapIdx*: int32
    unk10*: float32
    unk14*: float32
    unk18*: float32
    unk1c*: ptr Node
    closed*: bool
  OcelotAttackGoal* = ref object of Goal
    unk8*: int32
    target* {.cursor.}: Entity
    mob* {.cursor.}: Mob
    unk14*: float32
    unk18*: float32
    unk1c*: float32
  OcelotSitOnBlockGoal* = ref object of MoveToBlockGoal
    ocelot* {.cursor.}: Mob
  OfferFlowerGoal* = ref object of Goal
    villager*: TempEPtr[Entity]
    tickCount*: int32
    golem* {.cursor.}: IronGolem
  OpenDoorGoal* = ref object of DoorInteractGoal
    closeDoor*: bool
    forgetTime*: int32
    opener* {.cursor.}: Mob
  OwnerHurtByTargetGoal* = ref object of TargetGoal
    ownerHurtBy*: TempEPtr[Entity]
    tameMob* {.cursor.}: Mob
  OwnerHurtTargetGoal* = ref object of TargetGoal
    ownerHurt*: TempEPtr[Entity]
    tameMob* {.cursor.}: Mob
    unk54*: int32
  PanicGoal* = ref object of Goal
    speed*: float32
    wantedPos*: Vec3
    unk18*: bool
    mob* {.cursor.}: Mob
  Path* = ref object of RootObj
    nodes*: seq[Node]
    index*: int32
  PathFinder* = object
    region* {.cursor.}: BlockSource
    openSet*: BinaryHeap
    nodes*: HashMap[BlockPos, Node]
    neighbors*: array[32, ptr Node]
    unkb0*: bool
    unkb1*: bool
    unkb2*: bool
    unkb3*: bool
    unkb4*: bool
  PickupItemsGoal* = ref object of Goal
    target*: TempEPtr[Entity]
    unk20*: Vec3
    mob* {.cursor.}: Mob
    unk30*: int32
    speed*: float32
    unk38*: bool
    path*: Path
    unk40*: int32
    goalDistSq*: float32
    unk48*: int32
  PlayerRideTamedGoal* = ref object of Goal
    mob* {.cursor.}: Mob
  PlayGoal* = ref object of Goal
    villager* {.cursor.}: Villager
    friend*: TempEPtr[Entity]
    speed*: float32
    playTime*: int32
  RaidGardenGoal* = ref object of MoveToBlockGoal
    unk34*: int32
    unk38*: int32
    unk3c*: int32
    unk40*: int32
    unk44*: int32
    blocks*: seq[Unowned[Block]]
  RandomLookAroundGoal* = ref object of Goal
    unk8*: float32
    unkc*: float32
    lookTime*: int32
    mob* {.cursor.}: Mob
  RandomPos* = object
  RandomStrollGoal* = ref object of Goal
    wantedPos*: Vec3
    speed*: float32
    xzDist*: int32
    yDist*: int32
    mob* {.cursor.}: Mob
  RangedAttackGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    target*: TempEPtr[Entity]
    unk24*: int32
    speed*: float32
    unk2c*: int32
    attackIntervalMin*: int32
    attackIntervalMax*: int32
    attackRadius*: float32
    attackRadiusSq*: float32
    unk40*: bool
    unk44*: int32
    unk48*: int32
    unk4c*: int32
    unk50*: int32
    unk54*: int32
    unk58*: int32
    unk5c*: int32
  ReceiveLoveGoal* = ref object of Goal
    villager* {.cursor.}: Villager
  RestrictOpenDoorGoal* = ref object of Goal
    mob* {.cursor.}: Mob
  RestrictSunGoal* = ref object of Goal
    mob* {.cursor.}: Mob
  RunAroundLikeCrazyGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    speed*: float32
    wantedPos*: Vec3
  SendEventGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    target*: TempEPtr[Entity]
    spells*: seq[SendEventData]
    delayTicks*: int32
    castTicks*: int32
    currentSpell*: int32
    currentStage*: int32
    cooldownStop*: uint64
  Sensing* = object
    mob* {.cursor.}: Mob
    seen*: HashSetStd[EntityUniqueID]
    unseen*: HashSetStd[EntityUniqueID]
  ShareItemsGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    throwCountdown*: int32
    searchRange*: int32
    speed*: float32
    goalDistSq*: float32
    repathTicks*: int32
    types*: seq[MobDescriptor]
    item*: ItemInstance
    path*: Path
  ShulkerBodyControl* = ref object of BodyControl
  ShulkerPeekGoal* = ref object of Goal
    peekTime*: int32
    mob* {.cursor.}: Mob
  SilverfishMergeWithStoneGoal* = ref object of RandomStrollGoal
    silverfish* {.cursor.}: Silverfish
    unk28*: int32
    unk2c*: bool
  SilverfishWakeUpFriendsGoal* = ref object of Goal
    silverfish* {.cursor.}: Silverfish
    lookForFriends*: int32
  SitGoal* = ref object of Goal
    mob* {.cursor.}: Mob
  SkeletonHorseTrapGoal* = ref object of Goal
    horse* {.cursor.}: Horse
    unkc*: int32
    unk10*: float32
  SlimeAttackGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    unkc*: int32
  SlimeFloatGoal* = ref object of Goal
    mob* {.cursor.}: Mob
  SlimeKeepOnJumpingGoal* = ref object of Goal
    mob* {.cursor.}: Mob
  SlimeMoveControl* = ref object of MoveControl
    unk20*: int32
  SlimeRandomDirectionGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    unkc*: float32
    unk10*: int32
  SquidDiveGoal* = ref object of Goal
    squid* {.cursor.}: Squid
  SquidFleeGoal* = ref object of Goal
    squid* {.cursor.}: Squid
    unkc*: int32
  SquidIdleGoal* = ref object of Goal
    squid* {.cursor.}: Squid
    unkc*: int32
  SquidMoveAwayFromGroundGoal* = ref object of Goal
    squid* {.cursor.}: Squid
  SquidOutOfWaterGoal* = ref object of Goal
    squid* {.cursor.}: Squid
  StompAttackGoal* = ref object of MeleeAttackGoal
  SummonEntityGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    spells*: seq[SummonSpellData]
    delayTicks*: int32
    castTicks*: int32
    currentSpell*: int32
    currentStage*: int32
    summoned*: int32
    cooldownStop*: uint64
    targetPos*: Vec3
    casterPos*: Vec3
  SwellGoal* = ref object of Goal
    creeper* {.cursor.}: Creeper
    startDist*: float32
    stopDist*: float32
    target*: TempEPtr[Entity]
  SwimMoveControl* = ref object of MoveControl
    unk20* {.cursor.}: Mob
  TakeFlowerGoal* = ref object of Goal
    golem*: TempEPtr[Entity]
    pickupTick*: int32
    takeFlower*: bool
    mob* {.cursor.}: Mob
  TemptGoal* = ref object of Goal
    mob* {.cursor.}: Mob
    speed*: float32
    player*: TempEPtr[Entity]
    unk28*: Vec3
    unk34*: float32
    unk38*: float32
    canGetScared*: bool
    calmDown*: int32
    running*: bool
    unk45*: bool
    unk48*: int32
    within*: float32
    items*: seq[int16]
  TradeWithPlayerGoal* = ref object of Goal
    mob* {.cursor.}: Mob
  VexCopyOwnerTargetGoal* = ref object of TargetGoal
  VexMoveControl* = ref object of MoveControl
  VexRandomMoveGoal* = ref object of Goal
    mob* {.cursor.}: Mob
  Village* = ref object of RootObj
    level* {.cursor.}: Level
    doorInfos*: seq[Unowned[DoorInfo]]
    villagers*: HashSetStd[EntityUniqueID]
    accDoorPos*: BlockPos
    center*: BlockPos
    radius*: int32
    stableSince*: int32
    tickCount*: int32
    noBreedTimer*: int32
    standings*: HashMap[EntityUniqueID, int32]
    aggressors*: HashMap[EntityUniqueID, int32]
    unk8c*: int32
    weakAnchor*: WeakAnchor
  SavedData* = ref object of RootObj
    dirty*: bool
    id*: string
  Villages* = ref object of SavedData
    level* {.cursor.}: Level
    doorQueries*: seq[BlockPos]
    villageQueries*: HashSetStd[BlockPos]
    doorInfos*: seq[DoorInfo]
    villages*: HashSetStd[Village]
    doorInfoMap*: HashMap[BlockPos, DoorInfo]
    tickCount*: int32
  WallClimberPathNavigation* = ref object of PathNavigation
    unk2c*: BlockPos
  WaterBoundPathNavigation* = ref object of PathNavigation
    unk54* {.cursor.}: Mob
  WitherDoNothingGoal* = ref object of Goal
    wither* {.cursor.}: WitherBoss
  WitherRandomAttackPosGoal* = ref object of RandomStrollGoal
    unk24*: bool
  WitherTargetHighestDamage* = ref object of TargetGoal
    wither* {.cursor.}: WitherBoss
    target* {.cursor.}: Entity
  BehaviorDefinition* = ref object of RootObj
    name*: string
    treeDefinition*: BehaviorTreeDefinitionPtr
  ActivateToolDefinition* = ref object of BehaviorDefinition
    blockPos*: BlockPos
    blockPosId*: string
  BehaviorNode* = ref object of RootObj
    definition* {.cursor.}: BehaviorDefinition
    treeDefinition*: BehaviorTreeDefinitionPtr
    parent* {.cursor.}: BehaviorNode
    component*: ptr BehaviorComponent
    behaviorData*: ptr BehaviorData
    status*: BehaviorStatus
  ActivateToolNode* = ref object of BehaviorNode
    blockPos*: BlockPos
    blockId*: uint8
    unk2d*: bool
    unk30*: int32
    unk34*: int32
  BehaviorData* = object
    data*: HashMap[string, BehaviorDataDataProxy]
    stack*: seq[BehaviorDataDataProxy]
  BehaviorDataDataProxy* = ref object of RootObj
    name*: string
    kind*: BehaviorDataDataType
  BehaviorDataBlockPosProxy* = ref object of BehaviorDataDataProxy
    value*: BlockPos
  BehaviorDataBoolProxy* = ref object of BehaviorDataDataProxy
    value*: bool
  BehaviorDataIntProxy* = ref object of BehaviorDataDataProxy
    value*: int32
  BehaviorDataStringProxy* = ref object of BehaviorDataDataProxy
    value*: string
  BehaviorDataVec3Proxy* = ref object of BehaviorDataDataProxy
    value*: Vec3
  BehaviorFactory* = ref object
    nodes*: HashMap[string, (proc (): BehaviorDefinition {.closure, raises: [].}, proc (): BehaviorNode {.closure, raises: [].})]
  BehaviorTreeDefinition* = ref object
    name*: string
    stringInput*: string
    root*: BehaviorDefinition
  BehaviorTreeDefinitionPtr* = object
    group*: ptr BehaviorTreeGroup
    def* {.cursor.}: BehaviorTreeDefinition
  BehaviorTreeGroup* = object
    resourcePackManager* {.cursor.}: ResourcePackManager
    factory* {.cursor.}: BehaviorFactory
    definitions*: HashMap[string, BehaviorTreeDefinition]
    refs*: HashSetStd[ptr BehaviorTreeDefinitionPtr]
  BreakBlockDefinition* = ref object of BehaviorDefinition
    blockPos*: BlockPos
    blockPosId*: string
  BreakBlockNode* = ref object of BehaviorNode
    blockPos*: BlockPos
    blockId*: uint8
  CompositeDefinition* = ref object of BehaviorDefinition
    children*: seq[BehaviorDefinition]
  DecoratorDefinition* = ref object of BehaviorDefinition
    child*: BehaviorDefinition
  FindBlockDefinition* = ref object of BehaviorDefinition
    blockName*: string
    blockNameId*: string
  FindBlockNode* = ref object of BehaviorNode
    blockId*: uint8
  FlyDefinition* = ref object of BehaviorDefinition
    shouldBeFlying*: bool
    shouldBeFlyingId*: string
    shouldThrowEventIfNoStateChangeNecessary*: bool
    shouldThrowEventIfNoStateChangeNecessaryId*: string
  FlyNode* = ref object of BehaviorNode
    unk20*: bool
    unk21*: bool
    unk22*: bool
    unk23*: bool
    unk24*: bool
  BehaviorDataDataType* = distinct int32
  BehaviorStatus* = distinct int32
  GetInteractionPositionForBlockDefinition* = ref object of BehaviorDefinition
    targetBlockPos*: BlockPos
    targetBlockPosId*: string
    anchorBlockPos*: BlockPos
    anchorBlockPosId*: string
    facingString*: string
    facingStringId*: string
    maxSearchDistance*: int32
    maxSearchDistanceId*: string
  GetInteractionPositionForBlockNode* = ref object of BehaviorNode
    targetBlockPos*: BlockPos
    anchorBlockPos*: BlockPos
    facing*: uint8
    maxSearchDistance*: int32
  InverterDefinition* = ref object of DecoratorDefinition
  InverterNode* = ref object of BehaviorNode
    activeChild*: BehaviorNode
  LookAtBlockDefinition* = ref object of BehaviorDefinition
    blockPos*: BlockPos
    blockPosId*: string
  LookAtBlockNode* = ref object of BehaviorNode
    blockPos*: BlockPos
    unk2c*: int32
    unk30*: int32
  MoveDefinition* = ref object of BehaviorDefinition
    direction*: string
    directionId*: string
    secondDirection*: string
    secondDirectionId*: string
    numberOfTicks*: int32
    numberOfTicksId*: string
  MoveNode* = ref object of BehaviorNode
    direction*: uint8
    secondDirection*: uint8
    numberOfTicks*: int32
    ticksMoved*: int32
  MoveToDefinition* = ref object of BehaviorDefinition
    blockPos*: Vec3
    blockPosId*: string
  MoveToNode* = ref object of BehaviorNode
    pos*: Vec3
  PlaceBlockDefinition* = ref object of BehaviorDefinition
    blockPos*: BlockPos
    blockPosId*: string
  PlaceBlockNode* = ref object of BehaviorNode
    blockPos*: BlockPos
    unk2c*: bool
  RepeatUntilFailureDefinition* = ref object of DecoratorDefinition
  RepeatUntilFailureNode* = ref object of BehaviorNode
    activeChild*: BehaviorNode
  RepeatUntilSuccessDefinition* = ref object of DecoratorDefinition
    maxNumberOfAttempts*: int32
    maxNumberOfAttemptsId*: string
  RepeatUntilSuccessNode* = ref object of BehaviorNode
    activeChild*: BehaviorNode
    maxNumberOfAttempts*: int32
    attempt*: int32
  SelectorBehaviorNode* = ref object of BehaviorNode
    activeChild*: BehaviorNode
    index*: uint32
  SelectorDefinition* = ref object of CompositeDefinition
  SequenceBehaviorNode* = ref object of BehaviorNode
    activeChild*: BehaviorNode
    index*: uint32
  SequenceDefinition* = ref object of CompositeDefinition
  SubtreeDefinition* = ref object of BehaviorDefinition
    subtreeId*: string
    dataItems*: seq[(string, string)]
  SubtreeNode* = ref object of BehaviorNode
    subtree*: BehaviorTreeDefinitionPtr
    root*: BehaviorNode
    data*: BehaviorData
  BeaconBeamSection* = object
    height*: int32
    color*: Color
  BlockEntity* = ref object of RootObj
    tickCount*: int32
    blk* {.cursor.}: Block
    destroyTimer*: float32
    destroyDirX*: float32
    destroyDirY*: float32
    destroyDirZ*: float32
    destroyProgress*: float32
    position*: BlockPos
    bb*: AABB
    data*: int32
    `type`*: BlockEntityType
    runningId*: int32
    clientSideOnly*: bool
    movable*: bool
    saveCustomName*: bool
    rendererId*: BlockEntityRendererId
    customName*: string
    unk60*: bool
    changed*: bool
  BeaconBlockEntity* = ref object of BlockEntity
    container*: Container
    beamSections*: seq[BeaconBeamSection]
    unkb8*: int32
    numLevels*: int32
    prevNumLevels*: int32
    tickDelay*: int32
    primaryEffect*: int32
    secondaryEffect*: int32
    primaryTier*: int32
    secondaryTier*: int32
  BedBlockEntity* = ref object of BlockEntity
    color*: int32
  BlockEntityFactory* = object
  BrewingStandBlockEntity* = ref object of BlockEntity
    container*: Container
    brewTime*: int32
    finished*: bool
    ingredient* {.cursor.}: Item
    items*: array[4, ItemInstance]
  CauldronBlockEntity* = ref object of BlockEntity
    container*: Container
    potionId*: int32
    potionType*: int32
    unkb4*: bool
    unkb8*: int32
    items*: array[10, ItemInstance]
  ChalkboardBlockEntity* = ref object of BlockEntity
    text*: string
    basePos*: BlockPos
    size*: ChalkboardSize
    onGround*: bool
  ChestBlockEntity* = ref object of BlockEntity
    container*: FillingContainer
    speed*: float32
    isGlobalChest*: bool
    unkcd*: bool
    unkd0*: float32
    openness*: float32
    oldOpenness*: float32
    isOpen*: bool
    tickInterval*: int32
    pairFlags*: uint8
    pairX*: int32
    pairZ*: int32
    largeChestPaired* {.cursor.}: ChestBlockEntity
    pairedChestPosition*: BlockPos
    unk100*: bool
    openedBy*: HashSetStd[EntityUniqueID]
  CommandBlockEntity* = ref object of BlockEntity
    baseCommandBlock*: BaseCommandBlock
    powered*: bool
    conditionMet*: bool
    redstoneMode*: bool
    lastPerformedConditionalMode*: bool
    lastPerformedRedstoneMode*: bool
    lastPerformedCBMode*: CommandBlockMode
  ComparatorBlockEntity* = ref object of BlockEntity
    outputSignal*: int32
  DaylightDetectorBlockEntity* = ref object of BlockEntity
  DispenserBlockEntity* = ref object of BlockEntity
    container*: Container
    unkac*: string
    items*: array[9, ItemInstance]
    random*: Random
  DropperBlockEntity* = ref object of DispenserBlockEntity
  EnchantingTableEntity* = ref object of BlockEntity
    bookSpread*: float32
    bookSpreadPrev*: float32
    bookRot*: float32
    bookRotPrev*: float32
    tRot*: float32
    pageFlip*: float32
    pageFlipPrev*: float32
    flipT*: float32
    flipA*: float32
    time*: int32
    name*: string
  EnderChestBlockEntity* = ref object of ChestBlockEntity
  EndGatewayBlockEntity* = ref object of BlockEntity
    age*: int32
    teleportCooldown*: int32
    exitPortal*: BlockPos
    exactTeleport*: bool
  EndPortalBlockEntity* = ref object of BlockEntity
  FlowerPotBlockEntity* = ref object of BlockEntity
    plantItem* {.cursor.}: Block
    itemData*: int32
  FurnaceBlockEntity* = ref object of BlockEntity
    container*: Container
    litTime*: int32
    litDuration*: int32
    cookTicks*: int32
    items*: array[3, ItemInstance]
    slotsDirty*: array[3, bool]
    lastFuelSource*: ItemInstance
    unk16c*: bool
    unk16d*: bool
  BlockEntityRendererId* = distinct int32
  BlockEntityType* {.size: 4.} = enum
    betNone = 0
    betFurnace = 1
    betChest = 2
    betNetherReactor = 3
    betSign = 4
    betMobSpawner = 5
    betSkull = 6
    betFlowerPot = 7
    betBrewingStand = 8
    betEnchantTable = 9
    betDaylightDetector = 10
    betMusic = 11
    betComparator = 12
    betDispenser = 13
    betDropper = 14
    betHopper = 15
    betCauldron = 16
    betItemFrame = 17
    betPistonArm = 18
    betMovingBlock = 19
    betChalkboard = 20
    betBeacon = 21
    betEndPortal = 22
    betEnderChest = 23
    betEndGateway = 24
    betShulkerBox = 25
    betCommandBlock = 26
    betBed = 27
    betStructureBlock = 32
  ChalkboardSize* = distinct int32
  CommandBlockMode* = distinct int32
  ContainerContentChangeListener* = object
    containerContentChanged*: proc(slot: int32) {.closure, raises: [].}
  StructureBlockEntityStructureType* = distinct int32
  Container* = ref object of RootObj
    containerType*: ContainerType
    contentChangeListeners*: HashSetStd[ptr ContainerContentChangeListener]
    sizeChangeListeners*: HashSetStd[ptr ContainerSizeChangeListener]
    name*: string
    customName*: bool
  BlockEntityContainer* = ref object of Container
    owner* {.cursor.}: BlockEntity
  FillingContainer* = ref object of Container
    items*: seq[ItemInstance]
    player* {.cursor.}: Player
    linkedSlots*: seq[int32]
  BlockEntityFillingContainer* = ref object of FillingContainer
    owner* {.cursor.}: BlockEntity
  HopperBlockEntity* = ref object of BlockEntity
    container*: Container
    hopper*: Hopper
    items*: array[5, ItemInstance]
    lastTick*: Tick
  ItemFrameBlockEntity* = ref object of BlockEntity
    clockSpriteCalc*: ClockItemSpriteCalculator
    compassSpriteCalc*: CompassItemSpriteCalculator
    item*: ItemInstance
    dropChance*: float32
    rotation*: int8
  MobSpawnerBlockEntity* = ref object of BlockEntity
    spawner*: BaseMobSpawner
  MovingBlockEntity* = ref object of BlockEntity
    movingBlock*: FullBlock
    pistonPos*: BlockPos
    blockEntity*: BlockEntity
  MusicBlockEntity* = ref object of BlockEntity
    note*: uint8
    powered*: bool
  NetherReactorBlockEntity* = ref object of BlockEntity
    unk62*: bool
    unk63*: bool
    unk64*: int32
  PistonBlockEntity* = ref object of BlockEntity
    sticky*: bool
    progress*: float32
    lastProgress*: float32
    unk6c*: bool
    unk6d*: bool
    lastState*: int8
    state*: int8
    newState*: int8
    unk71*: bool
    attachedBlocks*: seq[BlockPos]
    breakBlocks*: seq[BlockPos]
  ShulkerBoxBlockEntity* = ref object of ChestBlockEntity
    facing*: int8
    facingChanged*: bool
  SignBlockEntity* = ref object of BlockEntity
    messages*: array[4, string]
    selectedLine*: int32
    editable*: bool
  SkullBlockEntity* = ref object of BlockEntity
    skullType*: int32
    rotation*: int32
    mouthMoving*: bool
    mouthTickCount*: int32
  StructureBlockEntity* = ref object of BlockEntity
    structureData*: StructureEditorData
    tempData*: StructureEditorData
    showBoundingBox*: bool
    powered*: bool
    structureCustomName*: string
  Block* = ref object of RootObj
    blockId*: BlockID
    descriptionId*: string
    name*: string
    fancy*: bool
    canBuildOver*: bool
    renderLayer*: BlockRenderLayer
    properties*: BlockProperty
    blockEntityType*: BlockEntityType
    unk20*: bool
    unk24*: float32
    thickness*: float32
    canSlide*: bool
    canInstatick*: bool
    gravity*: float32
    material* {.cursor.}: Material
    mapColor*: Color
    friction*: float32
    heavy*: bool
    particleQuantityScalar*: float32
    destroyTime*: float32
    explosionResistance*: float32
    creativeCategory*: CreativeItemCategory
    allowsRunes*: bool
    unk61*: bool
    visualShape*: AABB
    bitsUsed*: uint32
    blockStates*: array[42, BlockState]
  BaseRailBlock* = ref object of Block
    usesDataBit*: bool
  ActivatorRailBlock* = ref object of BaseRailBlock
  AirBlock* = ref object of Block
  HeavyBlock* = ref object of Block
  AnvilBlock* = ref object of HeavyBlock
  BasePressurePlateBlock* = ref object of Block
    unk27c*: string
  BaseRailBlockRail* = object
    region* {.cursor.}: BlockSource
    pos*: BlockPos
    usesDataBit*: bool
    connections*: seq[BlockPos]
  EntityBlock* = ref object of Block
  BeaconBlock* = ref object of EntityBlock
  BedBlock* = ref object of Block
  BedrockBlock* = ref object of Block
  BushBlock* = ref object of Block
  CropBlock* = ref object of BushBlock
  BeetrootBlock* = ref object of CropBlock
  BookshelfBlock* = ref object of Block
  BrewingStandBlock* = ref object of EntityBlock
  ButtonBlock* = ref object of Block
    sensitive*: bool
  CactusBlock* = ref object of Block
  CakeBlock* = ref object of Block
  CarrotBlock* = ref object of CropBlock
  CauldronBlock* = ref object of EntityBlock
  ChestBlock* = ref object of EntityBlock
    chestType*: ChestBlockChestType
  ChorusFlowerBlock* = ref object of Block
  ChorusPlantBlock* = ref object of Block
  ClayBlock* = ref object of Block
  ClothBlock* = ref object of Block
  CocoaBlock* = ref object of Block
  ColoredBlock* = ref object of Block
  CommandBlock* = ref object of EntityBlock
    mode*: CommandBlockMode
  ComparatorBlock* = ref object of EntityBlock
    on*: bool
  ConcreteBlock* = ref object of Block
  ConcretePowderBlock* = ref object of HeavyBlock
  DaylightDetectorBlock* = ref object of EntityBlock
    isInverted*: bool
  DeadBush* = ref object of BushBlock
  DetectorRailBlock* = ref object of BaseRailBlock
  DiodeBlock* = ref object of Block
    on*: bool
  DirtBlock* = ref object of Block
  DispenserBlock* = ref object of EntityBlock
  DoorBlock* = ref object of Block
    doorType*: DoorBlockDoorType
  DoublePlantBlock* = ref object of BushBlock
    unk27c*: AABB
  DragonEggBlock* = ref object of HeavyBlock
  DropperBlock* = ref object of DispenserBlock
  EnchantingTableBlock* = ref object of EntityBlock
  EnderChestBlock* = ref object of ChestBlock
  EndGatewayBlock* = ref object of EntityBlock
  EndPortalBlock* = ref object of EntityBlock
  EndPortalFrameBlock* = ref object of Block
  EndRodBlock* = ref object of Block
  FaceDirectionalBlock* = ref object of Block
  FarmBlock* = ref object of Block
  FenceBlock* = ref object of Block
  FenceGateBlock* = ref object of Block
  FireBlock* = ref object of Block
    aabb*: AABB
    flameOdds*: array[256, int32]
    burnOdds*: array[256, int32]
  FlowerBlock* = ref object of BushBlock
    flowerType*: FlowerBlockType
  FlowerPotBlock* = ref object of EntityBlock
  FrostedIceBlock* = ref object of Block
  FurnaceBlock* = ref object of EntityBlock
    lit*: bool
  BlockProperty* = distinct int32
  BlockStateBlockStates* = distinct int32
  BlockSupportType* = distinct int32
  ChestBlockChestType* {.pure.} = enum
    default = 0
    trapped = 1
    ender = 2
  DoorBlockDoorType* {.pure.} = enum
    oak = 0
    spruce = 1
    birch = 2
    jungle = 3
    acacia = 4
    darkOak = 5
    iron = 6
  FlowerBlockType* {.pure.} = enum
    yellow = 0
    red = 1
  HugeMushroomBlockType* {.pure.} = enum
    brown = 0
    red = 1
  PistonBlockType* {.pure.} = enum
    normal = 0
    sticky = 1
  PressurePlateBlockSensitivity* {.pure.} = enum
    wood = 0
    stone = 1
  WoodBlockType* {.pure.} = enum
    oak = 0
    spruce = 1
    birch = 2
    jungle = 3
    acacia = 4
    darkOak = 5
  HalfTransparentBlock* = ref object of Block
    unk27c*: bool
  GlassBlock* = ref object of HalfTransparentBlock
  GlazedTerracottaBlock* = ref object of FaceDirectionalBlock
  GrassBlock* = ref object of Block
    sideColors*: seq[Color]
  GrassPathBlock* = ref object of Block
  GravelBlock* = ref object of HeavyBlock
  RotatedPillarBlock* = ref object of Block
  HayBlockBlock* = ref object of RotatedPillarBlock
  HopperBlock* = ref object of EntityBlock
  HugeMushroomBlock* = ref object of Block
    mushroomType*: HugeMushroomBlockType
  IceBlock* = ref object of Block
  InvisibleBlock* = ref object of Block
  ItemFrameBlock* = ref object of EntityBlock
  LadderBlock* = ref object of Block
  TransparentBlock* = ref object of Block
    unk27c*: bool
  LeafBlock* = ref object of TransparentBlock
    unk27d*: bool
  LeverBlock* = ref object of Block
  LightGemBlock* = ref object of Block
  LiquidBlock* = ref object of Block
  LiquidBlockDynamic* = ref object of LiquidBlock
  LiquidBlockStatic* = ref object of LiquidBlock
    dynamicId*: BlockID
  LogBlock* = ref object of RotatedPillarBlock
  MagmaBlock* = ref object of Block
  MelonBlock* = ref object of Block
  MetalBlock* = ref object of Block
  MobSpawnerBlock* = ref object of EntityBlock
  MonsterEggBlock* = ref object of Block
  MovingBlock* = ref object of EntityBlock
  MultiTextureBlock* = ref object of Block
  MushroomBlock* = ref object of BushBlock
  MyceliumBlock* = ref object of Block
  NetherReactorBlock* = ref object of EntityBlock
  NetherWartBlock* = ref object of BushBlock
  NewLeafBlock* = ref object of LeafBlock
  NewLogBlock* = ref object of LogBlock
  NoteBlock* = ref object of EntityBlock
  ObserverBlock* = ref object of FaceDirectionalBlock
  ObsidianBlock* = ref object of Block
    glowing*: bool
  OldLeafBlock* = ref object of LeafBlock
  OldLogBlock* = ref object of LogBlock
  OreBlock* = ref object of Block
  PistonArmBlock* = ref object of Block
    unk27c*: array[3, int32]
  PistonBlock* = ref object of EntityBlock
    pistonType*: PistonBlockType
  PodzolBlock* = ref object of Block
  PortalBlock* = ref object of HalfTransparentBlock
  PotatoBlock* = ref object of CropBlock
  PoweredRailBlock* = ref object of BaseRailBlock
  PressurePlateBlock* = ref object of BasePressurePlateBlock
    sensitivity*: PressurePlateBlockSensitivity
  PrismarineBlock* = ref object of Block
  PumpkinBlock* = ref object of Block
    lit*: bool
  QuartzBlockBlock* = ref object of RotatedPillarBlock
  RailBlock* = ref object of BaseRailBlock
  RedstoneBlock* = ref object of Block
  RedstoneLampBlock* = ref object of Block
    lit*: bool
  RedStoneOreBlock* = ref object of Block
    lit*: bool
  TorchBlock* = ref object of Block
  RedstoneTorchBlock* = ref object of TorchBlock
    on*: bool
  RedStoneWireBlock* = ref object of Block
  ReedBlock* = ref object of Block
  RepeaterBlock* = ref object of DiodeBlock
  SandBlock* = ref object of HeavyBlock
  SandStoneBlock* = ref object of MultiTextureBlock
  Sapling* = ref object of BushBlock
  SeaLanternBlock* = ref object of Block
  ShulkerBoxBlock* = ref object of ChestBlock
  SignBlock* = ref object of EntityBlock
    unk27c*: bool
  SkullBlock* = ref object of EntityBlock
  SlabBlock* = ref object of Block
    unk27c*: int32
    fullSize*: bool
  SlimeBlock* = ref object of HalfTransparentBlock
  SnowBlock* = ref object of Block
  SoulSandBlock* = ref object of Block
  SpongeBlock* = ref object of Block
  StairBlock* = ref object of Block
    base* {.cursor.}: Block
  StemBlock* = ref object of BushBlock
    fruit* {.cursor.}: Block
  StoneBlock* = ref object of Block
  StoneButtonBlock* = ref object of ButtonBlock
  StonecutterBlock* = ref object of Block
  StoneSlabBlock* = ref object of SlabBlock
  StoneSlabBlock2* = ref object of SlabBlock
  TallGrass* = ref object of BushBlock
  ThinFenceBlock* = ref object of Block
    unk27c*: bool
  TntBlock* = ref object of Block
  TopSnowBlock* = ref object of HeavyBlock
  TrapDoorBlock* = ref object of Block
  TripWireBlock* = ref object of Block
  TripWireHookBlock* = ref object of Block
  VineBlock* = ref object of Block
  WallBlock* = ref object of Block
  WaterlilyBlock* = ref object of BushBlock
  WebBlock* = ref object of Block
  WeightedPressurePlateBlock* = ref object of BasePressurePlateBlock
    maxWeight*: int32
  WoodBlock* = ref object of Block
  WoodButtonBlock* = ref object of ButtonBlock
  WoodSlabBlock* = ref object of SlabBlock
  Item* = ref object of RootObj
    maxStackSize*: uint8
    textureAtlasFile*: string
    frameCount*: int32
    animatesInToolbar*: bool
    id*: int16
    descriptionId*: string
    name*: string
    mirroredArt*: bool
    maxDamage*: int16
    glint*: bool
    handEquipped*: bool
    stackedByData*: bool
    requiresWorldBuilder*: bool
    maxUseDuration*: int32
    explodable*: bool
    shouldDespawn*: bool
    offhandAllowed*: bool
    unk2b*: bool
    blockId*: BlockID
    useAnimation*: UseAnimation
    category*: CreativeItemCategory
    unk34*: int32
    hoverTextColorFormat*: ptr string
    icon*: ptr TextureUVCoordinateSet
    atlasItem*: ptr TextureAtlasItem
    unk44*: bool
    unk48*: float32
    unk4c*: float32
    unk50*: float32
    unk54*: float32
    unk58*: float32
    unk5c*: float32
    unk60*: float32
    foodComponent*: ref FoodItemComponent
    seedComponent*: ref SeedItemComponent
    cameraComponent*: CameraItemComponent
  BlockItem* = ref object of Item
  AuxDataBlockItem* = ref object of BlockItem
    parentBlock* {.cursor.}: Block
  WoodSlabBlockItem* = ref object of AuxDataBlockItem
  WoolCarpetBlock* = ref object of Block
  WorkbenchBlock* = ref object of Block
  AgentCommandsCommand* = ref object of RootObj
    entity* {.cursor.}: Entity
    player* {.cursor.}: Player
    name*: string
    unk10*: bool
    unk11*: bool
  AgentCommandsAttackCommand* = ref object of AgentCommandsCommand
    direction*: AgentCommandsDirection
  AgentCommandsCollectCommand* = ref object of AgentCommandsCommand
    unk14*: int32
    specification*: AgentCommandsCollectCommandCollectionSpecification
    done*: bool
  AgentCommandsDestroyCommand* = ref object of AgentCommandsCommand
    direction*: AgentCommandsDirection
  AgentCommandsDetectCommand* = ref object of AgentCommandsCommand
    direction*: AgentCommandsDirection
  AgentCommandsDetectRedstoneCommand* = ref object of AgentCommandsCommand
    direction*: AgentCommandsDirection
  AgentCommandsDropAllCommand* = ref object of AgentCommandsCommand
    direction*: AgentCommandsDirection
  AgentCommandsDropCommand* = ref object of AgentCommandsCommand
    direction*: AgentCommandsDirection
    slot*: int32
    quantity*: int32
  AgentCommandsGetItemCountCommand* = ref object of AgentCommandsCommand
    itemCount*: int32
  AgentCommandsGetItemDetailsCommand* = ref object of AgentCommandsCommand
    item*: ItemInstance
  AgentCommandsGetItemSpaceCommand* = ref object of AgentCommandsCommand
    unk14*: int32
    unk18*: int32
  AgentCommandsInspectCommand* = ref object of AgentCommandsCommand
    direction*: AgentCommandsDirection
    blockName*: string
  AgentCommandsInspectDataCommand* = ref object of AgentCommandsCommand
    direction*: AgentCommandsDirection
    data*: uint8
  AgentCommandsMoveCommand* = ref object of AgentCommandsCommand
    direction*: AgentCommandsDirection
    destination*: Vec3
    unk20*: bool
    unk24*: Vec3
    unk30*: Vec3
  AgentCommandsPlaceCommand* = ref object of AgentCommandsCommand
    item*: ItemInstance
    slot*: int32
    direction*: AgentCommandsDirection
  AgentCommandsTillCommand* = ref object of AgentCommandsCommand
    item*: ItemInstance
    direction*: AgentCommandsDirection
  AgentCommandsTransferToCommand* = ref object of AgentCommandsCommand
    unk14*: int32
    unk18*: int32
    unk1c*: int32
  AgentCommandsTurnCommand* = ref object of AgentCommandsCommand
    direction*: AgentCommandsDirection
    unk14*: float32
    unk18*: float32
  AgentServerCommands* = object
  Automation* = object
  AutomationQueuedCommand* = object
    origin*: CommandOrigin
    json*: JsonValue
  AutomationAutomationClient* = ref object of UriListener
    ws*: RakWebSocketClient
    app* {.cursor.}: IMinecraftApp
    queue*: MPMCQueue[AutomationQueuedCommand]
    maxQueueSize*: uint32
    subscribedEvents*: SortedSet[string]
    lastUri*: string
    serverClosed*: bool
    maxRetries*: int32
    retryCount*: int32
    retryTimer*: float32
    connecting*: bool
    session*: CryptoSymmetricSymmetric
    keyExchangeId*: string
    requireEncryption*: bool
    serverRetryTime*: float32
  AutomationMessageHeader* = object
    requestId*: string
    purpose*: AutomationMessagePurpose
    version*: int32
  AutomationResponse* = object
    message*: string
  CommandOrigin* = ref object of RootObj
    sourceId*: NetworkIdentifier
  PlayerCommandOrigin* = ref object of CommandOrigin
    playerId*: EntityUniqueID
    level* {.cursor.}: Level
  AutomationPlayerCommandOrigin* = ref object of PlayerCommandOrigin
    requestId*: string
    permissionsLevel*: CommandPermissionLevel
  BaseCommandBlock* = object
    successCount*: int32
    trackOutput*: bool
    lastOutput*: string
    command*: string
    customName*: string
    commandJson*: JsonValue
  BlockCommandOrigin* = ref object of CommandOrigin
    region* {.cursor.}: BlockSource
    pos*: BlockPos
  ClientAutomationCommandOrigin* = ref object of CommandOrigin
    requestId*: string
  CommandOutputSender* = ref object of RootObj
    automationClient*: AutomationAutomationClient
  ClientCommandOutputSender* = ref object of CommandOutputSender
    guiData* {.cursor.}: GuiData
  ClientCommands* = object
  Command* = ref object of RootObj
    name*: string
    version*: uint8
    permissionLevel*: CommandPermissionLevel
    commandType*: CommandType
    description*: string
    usage*: string
    unk14*: bool
    unk15*: array[4, uint8]
    unk19*: bool
    overloads*: seq[CommandOverload]
  CommandBlockComponent* = ref object of RootObj
    entity* {.cursor.}: Entity
    baseCommandBlock*: BaseCommandBlock
    currentTickCount*: int32
    unk2c*: int32
    shouldTick*: bool
  CommandContext* = ref object of RootObj
    commandName*: string
    overloadName*: string
    version*: uint8
    step*: uint8
    isDone*: bool
    kind*: CommandContextType
    sourceId*: NetworkIdentifier
    unk9c*: NetworkIdentifier
    origin*: CommandOrigin
    input*: CommandPropertyBag
    output*: CommandPropertyBag
  CommandCoordinator* = object
    minecraft* {.cursor.}: Minecraft
  CommandFormatString* = object
    format*: string
    color*: string
    paramsToUse*: seq[string]
    conditions*: seq[proc (a0: CommandPropertyBag): bool {.closure, raises: [].}]
  CommandOriginData* = object
    kind*: CommandOriginType
    requestId*: string
    origin*: ref CommandOriginData
    outputReceiver*: ref CommandOriginData
    entityId*: EntityUniqueID
    unk18*: int32
  CommandOverload* = ref object of RootObj
    name*: string
    unk4*: string
    tokenString*: string
    inputParameters*: seq[CommandParameter]
    outputParameters*: seq[CommandParameter]
    callbacks*: seq[CommandCallback]
    formatter*: CommandStringResultFormatter
    requiredParameterCount*: uint8
    usage*: string
    outputToSpeech*: bool
  CommandParameter* = object
    kind*: CommandParameterType
    name*: string
    optional*: bool
    targetData*: TargetParamData
    unkc*: string
  CommandParser* = ref object of RootObj
    stringEnums*: HashMap[string, proc (a0: CommandOrigin): seq[string] {.closure, raises: [].}]
    commands*: HashMap[string, seq[Command]]
    aliases*: HashMap[string, string]
    minecraft* {.cursor.}: Minecraft
  CommandParserCommandExtraction* = object
    tokens*: seq[string]
    kind*: CommandParameterType
    unk10*: string
  CommandParserIntellisenseAutoCompleteInformation* = object
    valid*: bool
    unk1*: bool
    options*: seq[CommandParserIntellisenseAutoCompleteOption]
    parameter*: ref CommandParameter
  CommandParserIntellisenseInformation* = object
    text*: string
    start*: uint32
    length*: uint32
  CommandParserIntellisenseInformationSet* = object
    valid*: bool
    items*: seq[CommandParserIntellisenseInformation]
  CommandParserIntellisenseAutoCompleteOption* = object
    unk0*: string
    unk4*: string
    unk8*: string
    unkc*: uint32
    unk10*: uint32
    unk14*: uint32
  CommandParserIntellisenseCommandOverload* = object
    version*: int32
    name*: string
    unk8*: string
    unkc*: string
    parameters*: seq[CommandParameter]
    unk1c*: string
    unk20*: seq[uint32]
    requiredCount*: uint32
  CommandPayloadParser* = object
  CommandPropertyBag* = ref object of RootObj
    bag*: PropertyBag
  CommandResultFormatter* = ref object of RootObj
    overload* {.cursor.}: CommandOverload
  CommandSenderIdentity* = object
  CommandStringErrorFormatter* = ref object of CommandResultFormatter
  CommandStringResultFormatter* = ref object of CommandResultFormatter
    formatStrings*: seq[CommandFormatString]
  CommandTarget* = object
    origin*: CommandOrigin
    selectType*: TargetSelectType
    filters*: seq[proc (a0: Entity): bool {.closure, raises: [].}]
    matches*: seq[Entity]
    expanded*: bool
    includeDeadPlayers*: bool
    deadPlayers*: ref bool
  CommandTargetIterator* = object
    target*: ptr CommandTarget
    index*: int32
  CommandUtils* = object
  DedicatedServerCommandOrigin* = ref object of CommandOrigin
    minecraft* {.cursor.}: Minecraft
    requestId*: string
  DefaultCommandStringResultFormatter* = ref object of CommandResultFormatter
  DevConsoleCommandOrigin* = ref object of CommandOrigin
    playerId*: EntityUniqueID
    level* {.cursor.}: Level
  DevConsoleLogger* = object
    filePathManager*: ptr FilePathManager
    unk4*: array[244, byte]
    unkf8*: array[188, byte]
    unk1b4*: string
  EntityCommandOrigin* = ref object of CommandOrigin
    entityId*: EntityUniqueID
    level* {.cursor.}: Level
  ExprToken* = ref object of RootObj
    value*: JsonValue
    expression*: seq[ExprToken]
    unk1c*: bool
    operatorType*: int32
    literalType*: int32
    tokenType*: int32
  ActiveDirectoryIdentity* = object
    tenantId*: string
  AgentCommandsCollectCommandCollectionSpecification* = distinct int32
  AgentCommandsDirection* = distinct int32
  AutomationMessagePurpose* = enum
    ampInvalid = 0
    ampCommandRequest = 1
    ampSubscribe = 2
    ampUnsubscribe = 3
    ampCommandResponse = 4
    ampError = 5
    ampEvent = 6
  BiomeBiomeType* = distinct int32
  CommandCallback* = proc (a0: CommandOrigin, a1: CommandPropertyBag, a2: CommandPropertyBag): MCRESULT {.closure, raises: [].}
  CommandContextType* = distinct uint8
  CommandOriginType* = enum
    cotPlayer = 0
    cotBlock = 1
    cotMinecartBlock = 2
    cotDevConsole = 3
    cotAutomationPlayer = 4
    cotClientAutomation = 5
    cotDedicatedServer = 6
    cotEntity = 7
    cotVirtual = 8
    cotGameArgument = 9
    cotInternal = 10
  CommandParameterType* = enum
    cptFloat = 0
    cptInt = 1
    cptString = 2
    cptStringEnum = 3
    cptRawText = 4
    cptBlockPos = 5
    cptTarget = 6
    cptBool = 7
    cptRotation = 8
    cptResultList = 9
    cptVec3 = 10
    cptComponents = 11
    cptUnknown = 12
  CommandParserCommandMatch* = object
    length*: uint32
    commands*: seq[string]
  CommandParserCommandTestResults* = object
    state*: int32
    extractions*: seq[CommandParserCommandExtraction]
    overload*: ptr CommandParserIntellisenseCommandOverload
    unk14*: string
  CommandPermissionLevel* = distinct int32
  CommandType* = distinct uint8
  EnvironmentCondition* = distinct int32
  EnvironmentFilterOperation* = distinct int32
  IntellisenseHandlerAutoCompleteMessage* = object
    text*: string
    item*: ItemInstance
  ItemDefinition* = object
    id*: int32
    aux*: int32
  RelativeRotation* = object
    rotation*: float32
    relative*: bool
  TargetParamData* = object
    unk0*: uint8
    unk1*: uint8
    unk2*: uint8
  TargetSelectType* = distinct int32
  TokenType* = enum
    tokText = 0
    tokNumber = 1
    tokBool = 2
  GameArgumentCommandOrigin* = ref object of CommandOrigin
    unk94*: string
  IntellisenseHandler* = object
    intellisenseMessages*: seq[string]
    unkc*: string
    lastTabCompleteIndex*: int32
    unk14*: bool
    needsLayoutUpdate*: bool
    autoCompleteGridSize*: int32
    autoCompleteMessages*: seq[IntellisenseHandlerAutoCompleteMessage]
  InternalCommandOrigin* = ref object of CommandOrigin
  MinecartBlockCommandOrigin* = ref object of BlockCommandOrigin
    minecartId*: EntityUniqueID
  MinecraftCommands* = object
    coordinator*: ref CommandCoordinator
    outputSender*: CommandOutputSender
    parser*: CommandParser
    chatPermissionsCallback*: proc (): bool {.closure, raises: [].}
    taskGroup*: TaskGroup
    maxQueueSize*: int32
    pendingCount*: int32
  MinecraftObjectLayer* = object
  OpsList* = object
    unk0*: bool
    ops*: seq[string]
  ParserInterface* = ref object of RootObj
  Parser* = ref object of ParserInterface
  PermissionsHandler* = object
    commandPermissions*: CommandPermissionLevel
  ServerCommands* = object
  Token* = object
    text*: string
    value*: int32
    kind*: TokenType
    isDefault*: bool
  VariantParameter* = object
    classId*: int64
    value*: RootRef
  VariantParameterList* = object
    parameters*: HashMap[string, VariantParameter]
  VirtualCommandOrigin* = ref object of CommandOrigin
    pos*: BlockPos
    origin*: CommandOrigin
    outputReceiver*: CommandOrigin
  WhitelistEntry* = object
    name*: string
    uuid*: MceUUID
    unk14*: string
    ignoresPlayerLimit*: bool
  Whitelist* = object
    entries*: seq[WhitelistEntry]
  AddRiderComponent* = object
    entity* {.cursor.}: Entity
    entityType*: EntityDefinitionIdentifier
  Description* = ref object of RootObj
  ComponentDescription* = ref object of Description
  AddRiderDescription* = ref object of ComponentDescription
    entityType*: EntityDefinitionIdentifier
  AgeableComponent* = object
    entity* {.cursor.}: Entity
    age*: int32
  AgeableDescription* = ref object of ComponentDescription
    duration*: float32
    feedItems*: seq[EntityDefinitionFeedItem]
    growUp*: DefinitionTrigger
  AgentCommandComponent* = ref object of RootObj
    entity* {.cursor.}: Entity
    currentCommand*: AgentCommandsCommand
    unk8*: int32
  PropertyDescription* = ref object of Description
  AmbientSoundIntervalDescription* = ref object of PropertyDescription
    value*: float32
  AngryComponent* = object
    duration*: int32
    mob* {.cursor.}: Mob
    broadcastAnger*: bool
    broadcastRange*: int32
    angerStarted*: bool
  AngryDescription* = ref object of ComponentDescription
    duration*: int32
    broadcastAnger*: bool
    broadcastRange*: int32
    calmEvent*: DefinitionTrigger
  OnHitSubcomponent* = ref object of RootObj
  MobEffectSubcomponent* = ref object of OnHitSubcomponent
    effect*: string
    durationEasy*: int32
    durationNormal*: int32
    durationHard*: int32
    amplifier*: int32
  ArrowEffectSubcomponent* = ref object of MobEffectSubcomponent
  AttributeDescription* = ref object of Description
  AttackDescription* = ref object of AttributeDescription
    damage*: FloatRange
    effectName*: string
    effectDuration*: float32
  BehaviorComponent* = object
    entity* {.cursor.}: Entity
    treeDefinition*: BehaviorTreeDefinitionPtr
    root*: BehaviorNode
    behaviorData*: BehaviorData
  BehaviorTreeDescription* = ref object of ComponentDescription
    unk4*: string
  BoostableComponent* = object
    mob* {.cursor.}: Mob
    isBoosting*: bool
    unk8*: int32
    boostDuration*: int32
    speedMultiplier*: float32
  BoostableDescription* = ref object of ComponentDescription
    boostItems*: seq[BoostItem]
    duration*: float32
    speedMultiplier*: float32
    unk18*: float32
  BossComponent* = object
    mob* {.cursor.}: Mob
    healthBarVisible*: bool
    healthPercent*: float32
    shouldDarkenSky*: bool
    createWorldFog*: bool
    color*: BossBarColor
    overlay*: BossBarOverlay
    unk18*: bool
    unk1c*: int32
    unk20*: int32
    rangeSqr*: int32
    unk28*: int64
    playerParty*: HashMap[MceUUID, int32]
  BreathableComponent* = ref object
    suffocateTime*: int32
    breathesAir*: bool
    breathesWater*: bool
    breathesLava*: bool
    breathesSolids*: bool
    generatesBubbles*: bool
    breatheBlocks*: SortedSet[Unowned[Block]]
    nonBreatheBlocks*: SortedSet[Unowned[Block]]
    mob* {.cursor.}: Mob
  BreatheableDescription* = ref object of ComponentDescription
    totalSupply*: int32
    suffocateTime*: int32
    breathesAir*: bool
    breathesWater*: bool
    breathesLava*: bool
    breathesSolids*: bool
    generatesBubbles*: bool
    breatheBlocks*: SortedSet[Unowned[Block]]
    nonBreatheBlocks*: SortedSet[Unowned[Block]]
  BreedableComponent* = ref object
    description* {.cursor.}: BreedableDescription
    mob* {.cursor.}: Mob
    loveTicks*: int32
    breedCooldown*: int32
    breedCooldownTime*: int32
    inheritTamed*: bool
    loveCause*: EntityUniqueID
  BreedableDescription* = ref object of ComponentDescription
    requireTame*: bool
    extraBabyChance*: float32
    breedCooldown*: float32
    inheritTamed*: bool
    allowSitting*: bool
    breedItems*: SortedSet[Unowned[Item]]
    breedsWith*: seq[BreedableType]
    mutationVariant*: float32
    mutationExtraVariant*: float32
    mutationColor*: float32
  BreedableType* = object
    mateType*: string
    babyType*: string
    breedEvent*: DefinitionTrigger
  CatchFireSubcomponent* = ref object of OnHitSubcomponent
    onFireTime*: float32
    fireAffectedByGriefing*: bool
  CollisionBoxDescription* = ref object of PropertyDescription
    width*: float32
    height*: float32
  ColorDescription* = ref object of PropertyDescription
    value*: uint8
  CommandBlockDescription* = ref object of ComponentDescription
    currentTickCount*: int32
    ticksPerCommand*: int32
    ticking*: bool
  ContainerComponent* = ref object of RootObj
    listener*: ContainerContentChangeListener
    container*: FillingContainer
    entity* {.cursor.}: Entity
    canBeSiphonedFrom*: bool
    private*: bool
    restrictToOwner*: bool
  ContainerDescription* = ref object of ComponentDescription
    inventorySize*: int32
    linkedSlotsSize*: int32
    canBeSiphonedFrom*: bool
    private*: bool
    restrictToOwner*: bool
    additionalSlotsPerStrength*: int32
    containerType*: ContainerType
  DamageSensorComponent* = object
    entity* {.cursor.}: Entity
    unk4*: int32
    fatal*: bool
    cause*: EntityDamageCause
  DamageSensorDescription* = ref object of ComponentDescription
    triggers*: seq[DamageSensorTrigger]
  DefaultLookAngleDescription* = ref object of PropertyDescription
    value*: float32
  DefinitionEvent* = object
    probability*: float32
    filter*: DefinitionFilter
    trigger*: string
    unk70*: int32
    modifier*: DefinitionModifier
    children*: seq[DefinitionEvent]
  DefinitionEventLoader* = object
  DefinitionFilter* = object
    target*: string
    predicate*: pointer
    kind*: DefinitionFilterKind
    values*: seq[string]
    environment*: EnvironmentFilter
    intValue*: int32
    boolValue*: bool
    children*: seq[DefinitionFilter]
  DefinitionModifier* = object
    addGroups*: seq[string]
    removeGroups*: seq[string]
  DefinitionTrigger* = object
    event*: string
    target*: string
    filter*: DefinitionFilter
  DouseFireSubcomponent* = ref object of OnHitSubcomponent
  DyeableDescription* = ref object of PropertyDescription
    interactText*: string
  EntityDefinition* = ref object of RootObj
    descriptor*: EntityDefinitionDescriptor
    identifier*: IdentifierDescription
    goals*: seq[GoalDefinition]
    attributes*: seq[EntityDefinitionAttribute]
    events*: HashMap[string, DefinitionEvent]
    attack*: AttackDescription
    spellEffects*: MobEffectChangeDescription
    ambientSoundInterval*: AmbientSoundIntervalDescription
    burnsInDaylight*: PropertyDescription
    canClimb*: PropertyDescription
    canFly*: PropertyDescription
    canPowerJump*: PropertyDescription
    collisionBox*: CollisionBoxDescription
    color*: ColorDescription
    defaultLookAngle*: DefaultLookAngleDescription
    dyeable*: DyeableDescription
    equipment*: EquipmentTableDescription
    fireImmune*: PropertyDescription
    typeFamily*: FamilyTypeDescription
    floatsInLiquid*: PropertyDescription
    flyingSpeed*: FlyingSpeedDescription
    footSize*: FootSizeDescription
    frictionModifier*: FrictionModifierDescription
    hurtWhenWet*: PropertyDescription
    groundOffset*: GroundOffsetDescription
    isBaby*: PropertyDescription
    isCharged*: PropertyDescription
    isChested*: PropertyDescription
    isIgnited*: PropertyDescription
    isSaddled*: PropertyDescription
    isShaking*: PropertyDescription
    isSheared*: PropertyDescription
    isStackable*: PropertyDescription
    isTamed*: PropertyDescription
    itemControllable*: ItemControlDescription
    loot*: LootTableDescription
    pushThrough*: PushThroughDescription
    scale*: ScaleDescription
    soundVolume*: SoundVolumeDescription
    walkAnimationSpeed*: WalkAnimationSpeedDescription
    wantsJockey*: PropertyDescription
    inputGroundControlled*: PropertyDescription
    onDeath*: TriggerDescription
    onFriendlyAnger*: TriggerDescription
    onHurt*: TriggerDescription
    onHurtByPlayer*: TriggerDescription
    onIgnite*: TriggerDescription
    onStartLanding*: TriggerDescription
    onStartTakeoff*: TriggerDescription
    onTargetAcquired*: TriggerDescription
    onTargetEscape*: TriggerDescription
    addRider*: AddRiderDescription
    ageable*: AgeableDescription
    angry*: AngryDescription
    boostable*: BoostableDescription
    breathable*: BreatheableDescription
    strength*: StrengthDescription
    breedable*: BreedableDescription
    commandBlock*: CommandBlockDescription
    inventory*: ContainerDescription
    damageSensor*: DamageSensorDescription
    environmentSensor*: EnvironmentSensorDescription
    equippable*: EquippableDescription
    explode*: ExplodableDescription
    navigationFloat*: NavigationDescription
    healable*: HealableDescription
    interact*: InteractDescription
    leashable*: LeashableDescription
    lookAt*: LookAtDescription
    tameMount*: MountTameableDescription
    movementSway*: MoveControlDescription
    movementSkip*: MoveControlDescription
    nameable*: NameableDescription
    navigationWalk*: NavigationDescription
    peek*: PeekDescription
    projectile*: ProjectileDescription
    railSensor*: RailActivatorDescription
    railMovement*: RailMovementDescription
    rideable*: RideableDescription
    scaleByAge*: ScaleByAgeDescription
    sittable*: SittableDescription
    movementJump*: SlimeMoveControlDescription
    movementBasic*: MoveControlDescription
    spawnEntity*: SpawnEntityDescription
    shareables*: ShareableDescription
    shooter*: ShooterDescription
    tameable*: TameableDescription
    targetNearbySensor*: TargetNearbyDescription
    teleport*: TeleportDescription
    timer*: TimerDescription
    tradeTable*: TradeableDescription
    transformation*: TransformationDescription
    variant*: VariantDescription
    markVariant*: MarkVariantDescription
    movementFly*: MoveControlDescription
    navigationClimb*: NavigationDescription
    navigationSwim*: NavigationDescription
    behaviorTree*: BehaviorTreeDescription
    agentCommand*: ComponentDescription
    caster*: ComponentDescription
    jumpDynamic*: ComponentDescription
    itemHopper*: ComponentDescription
    jumpStatic*: ComponentDescription
    npc*: ComponentDescription
    unk1468*: ComponentDescription
  EntityDefinitionDescriptor* = object
    componentNames*: HashSetStd[string]
    identifier*: IdentifierDescription
    goals*: seq[GoalDefinition]
    attributes*: seq[EntityDefinitionAttribute]
    events*: HashMap[string, DefinitionEvent]
    attack* {.cursor.}: AttackDescription
    spellEffects* {.cursor.}: MobEffectChangeDescription
    ambientSoundInterval* {.cursor.}: AmbientSoundIntervalDescription
    burnsInDaylight* {.cursor.}: PropertyDescription
    canClimb* {.cursor.}: PropertyDescription
    canFly* {.cursor.}: PropertyDescription
    canPowerJump* {.cursor.}: PropertyDescription
    collisionBox* {.cursor.}: CollisionBoxDescription
    color* {.cursor.}: ColorDescription
    defaultLookAngle* {.cursor.}: DefaultLookAngleDescription
    dyeable* {.cursor.}: DyeableDescription
    equipment* {.cursor.}: EquipmentTableDescription
    fireImmune* {.cursor.}: PropertyDescription
    typeFamily* {.cursor.}: FamilyTypeDescription
    floatsInLiquid* {.cursor.}: PropertyDescription
    flyingSpeed* {.cursor.}: FlyingSpeedDescription
    footSize* {.cursor.}: FootSizeDescription
    frictionModifier* {.cursor.}: FrictionModifierDescription
    hurtWhenWet* {.cursor.}: PropertyDescription
    groundOffset* {.cursor.}: GroundOffsetDescription
    isBaby* {.cursor.}: PropertyDescription
    isCharged* {.cursor.}: PropertyDescription
    isChested* {.cursor.}: PropertyDescription
    isIgnited* {.cursor.}: PropertyDescription
    isSaddled* {.cursor.}: PropertyDescription
    isShaking* {.cursor.}: PropertyDescription
    isSheared* {.cursor.}: PropertyDescription
    isStackable* {.cursor.}: PropertyDescription
    isTamed* {.cursor.}: PropertyDescription
    itemControllable* {.cursor.}: ItemControlDescription
    loot* {.cursor.}: LootTableDescription
    pushThrough* {.cursor.}: PushThroughDescription
    scale* {.cursor.}: ScaleDescription
    soundVolume* {.cursor.}: SoundVolumeDescription
    walkAnimationSpeed* {.cursor.}: WalkAnimationSpeedDescription
    wantsJockey* {.cursor.}: PropertyDescription
    inputGroundControlled* {.cursor.}: PropertyDescription
    onDeath* {.cursor.}: TriggerDescription
    onFriendlyAnger* {.cursor.}: TriggerDescription
    onHurt* {.cursor.}: TriggerDescription
    onHurtByPlayer* {.cursor.}: TriggerDescription
    onIgnite* {.cursor.}: TriggerDescription
    onStartLanding* {.cursor.}: TriggerDescription
    onStartTakeoff* {.cursor.}: TriggerDescription
    onTargetAcquired* {.cursor.}: TriggerDescription
    onTargetEscape* {.cursor.}: TriggerDescription
    addRider* {.cursor.}: AddRiderDescription
    ageable* {.cursor.}: AgeableDescription
    angry* {.cursor.}: AngryDescription
    boostable* {.cursor.}: BoostableDescription
    breathable* {.cursor.}: BreatheableDescription
    strength* {.cursor.}: StrengthDescription
    breedable* {.cursor.}: BreedableDescription
    commandBlock* {.cursor.}: CommandBlockDescription
    inventory* {.cursor.}: ContainerDescription
    damageSensor* {.cursor.}: DamageSensorDescription
    environmentSensor* {.cursor.}: EnvironmentSensorDescription
    equippable* {.cursor.}: EquippableDescription
    explode* {.cursor.}: ExplodableDescription
    navigationFloat* {.cursor.}: NavigationDescription
    healable* {.cursor.}: HealableDescription
    interact* {.cursor.}: InteractDescription
    leashable* {.cursor.}: LeashableDescription
    lookAt* {.cursor.}: LookAtDescription
    tameMount* {.cursor.}: MountTameableDescription
    movementSway* {.cursor.}: MoveControlDescription
    movementSkip* {.cursor.}: MoveControlDescription
    nameable* {.cursor.}: NameableDescription
    navigationWalk* {.cursor.}: NavigationDescription
    peek* {.cursor.}: PeekDescription
    projectile* {.cursor.}: ProjectileDescription
    railSensor* {.cursor.}: RailActivatorDescription
    railMovement* {.cursor.}: RailMovementDescription
    rideable* {.cursor.}: RideableDescription
    scaleByAge* {.cursor.}: ScaleByAgeDescription
    sittable* {.cursor.}: SittableDescription
    movementJump* {.cursor.}: SlimeMoveControlDescription
    movementBasic* {.cursor.}: MoveControlDescription
    spawnEntity* {.cursor.}: SpawnEntityDescription
    shareables* {.cursor.}: ShareableDescription
    shooter* {.cursor.}: ShooterDescription
    tameable* {.cursor.}: TameableDescription
    targetNearbySensor* {.cursor.}: TargetNearbyDescription
    teleport* {.cursor.}: TeleportDescription
    timer* {.cursor.}: TimerDescription
    tradeTable* {.cursor.}: TradeableDescription
    transformation* {.cursor.}: TransformationDescription
    variant* {.cursor.}: VariantDescription
    markVariant* {.cursor.}: MarkVariantDescription
    movementFly* {.cursor.}: MoveControlDescription
    navigationClimb* {.cursor.}: NavigationDescription
    navigationSwim* {.cursor.}: NavigationDescription
    behaviorTree* {.cursor.}: BehaviorTreeDescription
    agentCommand* {.cursor.}: ComponentDescription
    caster* {.cursor.}: ComponentDescription
    jumpDynamic* {.cursor.}: ComponentDescription
    itemHopper* {.cursor.}: ComponentDescription
    jumpStatic* {.cursor.}: ComponentDescription
    npc* {.cursor.}: ComponentDescription
    unk1e4* {.cursor.}: ComponentDescription
  EntityDefinitionDiffList* = object
    group* {.cursor.}: EntityDefinitionGroup
    definitionStack*: seq[(bool, EntityDefinitionPtr)]
    changedDescription*: ref EntityDefinitionDescriptor
    changed*: bool
  EntityDefinitionEventSubcomponent* = ref object of OnHitSubcomponent
    affectShooter*: bool
    affectProjectile*: bool
    affectTarget*: bool
    affectSplashArea*: bool
    splashArea*: float32
    eventTrigger*: DefinitionTrigger
  EntityDefinitionGroup* = ref object of RootObj
    refs*: HashSetStd[ptr EntityDefinitionPtr]
    definitions*: HashMap[string, EntityDefinition]
    templates*: HashMap[string, EntityDefinitionGroupEDLWrapper]
    resourcePackManager* {.cursor.}: ResourcePackManager
    mutex*: uint32
  EntityDefinitionIdentifier* = object
    namespace*: string
    identifier*: string
    initEvent*: string
  EntityDefinitionPtr* = object
    group* {.cursor.}: EntityDefinitionGroup
    def* {.cursor.}: EntityDefinition
  EntityInteraction* = object
    interactText*: string
    interaction*: proc () {.closure, raises: [].}
    noCapture*: bool
  EnvironmentFilterParams* = object
    unk0*: float32
    unk4*: float32
    unk8*: int32
    biomes*: seq[string]
  EnvironmentFilter* = object
    everyMask*: uint32
    anyMask*: uint32
    every*: EnvironmentFilterParams
    any*: EnvironmentFilterParams
    hasEvery*: bool
    hasAny*: bool
  EnvironmentSensorComponent* = object
    entity* {.cursor.}: Entity
  EnvironmentSensorDescription* = ref object of ComponentDescription
    triggers*: seq[DefinitionTrigger]
  EquipmentTableDescription* = ref object of PropertyDescription
    table*: string
  EquippableComponent* = ref object
    entity* {.cursor.}: Entity
    slots*: seq[SlotDescriptor]
  EquippableDescription* = ref object of ComponentDescription
    slots*: seq[SlotDescriptor]
  ExplodableDescription* = ref object of ComponentDescription
    fuseLength*: FloatRange
    power*: float32
    maxResistance*: float32
    fuseLit*: bool
    causesFire*: bool
    breaksBlocks*: bool
    fireAffectedByGriefing*: bool
    destroyAffectedByGriefing*: bool
  ExplodeComponent* = object
    entity* {.cursor.}: Entity
    fuse*: int32
    maxFuse*: int32
    power*: float32
    maxResistance*: float32
    primed*: bool
    causesFire*: bool
    breaksBlocks*: bool
    fireAffectedByGriefing*: bool
    destroyAffectedByGriefing*: bool
  FamilyTypeDescription* = ref object of PropertyDescription
    family*: seq[string]
  FlyingSpeedDescription* = ref object of PropertyDescription
    value*: float32
  FootSizeDescription* = ref object of PropertyDescription
    value*: float32
  FrictionModifierDescription* = ref object of PropertyDescription
    value*: float32
  BossBarColor* = distinct int32
  BossBarOverlay* = distinct int32
  DocumentationComponent* = object
  JsonValueType* = enum
    jvNull = 0
    jvInt = 1
    jvUInt = 2
    jvReal = 3
    jvString = 4
    jvBool = 5
    jvArray = 6
    jvObject = 7
  JsonCommentPlacement* = enum
    jcBefore = 0
    jcAfterOnSameLine = 1
    jcAfter = 2
  JsonComments* = object
    has*: array[JsonCommentPlacement, bool]
    text*: array[JsonCommentPlacement, string]
  JsonValue* = object
    comments*: ref JsonComments
    case kind*: JsonValueType
    of jvNull: absent*: bool
    of jvInt: intVal*: int64
    of jvUInt: uintVal*: uint64
    of jvReal: realVal*: float64
    of jvString:
      strVal*: string
      strNull*: bool
    of jvBool: boolVal*: bool
    of jvArray: elems*: seq[JsonValue]
    of jvObject:
      keys*: seq[string]
      vals*: seq[JsonValue]
  ProjectileAnchor* = distinct int32
  ProjectileComponentEAxis* = distinct int32
  EntityDefinitionFeedItem* = object
    item* {.cursor.}: Item
    growth*: float32
  FeedItem* = object
    item* {.cursor.}: Item
    value*: float32
  BoostItem* = object
    item*: Item
    replaceItem*: Item
    damage*: int32
  DamageSensorTrigger* = object
    onDamage*: DefinitionTrigger
    dealsDamage*: bool
    cause*: EntityDamageCause
  DefinitionFilterKind* = enum
    dfkLeaf = 0
    dfkAllOf = 1
    dfkAnyOf = 2
  EntityDefinitionAttribute* = object
    name*: string
    min*: float32
    max*: float32
    value*: FloatRange
  SummonSpellStage* = object
    shape*: int32
    target*: int32
    size*: float32
    baseDelay*: int32
    delayPerSummon*: int32
    summonCap*: int32
    summonCapRadius*: float32
    entityType*: int32
    entityId*: EntityDefinitionIdentifier
    entityLifespan*: int32
    numEntitiesSpawned*: int32
  EntityTypeMapEntry* = object
    id*: int32
    ns*: string
    name*: string
    altName*: string
  EntityDefinitionGroupEDLWrapper* = object
    definitions*: HashMap[string, EntityDefinition]
  TradeTable* = ref object
    name*: string
    tiers*: seq[seq[Trade]]
  Shareable* = object
    itemId*: int32
    itemAux*: int32
    wantAmount*: int32
    surplusAmount*: int32
    craftIntoId*: int32
    craftIntoAux*: int32
  GoalDefinition* = object
    name*: string
    priority*: int32
    controlFlags*: int32
    withinDefault*: float32
    maxDist*: float32
    walkSpeedMultiplier*: float32
    sprintSpeedMultiplier*: float32
    probabilityPerStrength*: float32
    sneakSpeedMultiplier*: float32
    entityType*: int32
    entityTypes*: seq[MobDescriptor]
    startDistance*: float32
    stopDistance*: float32
    yd*: float32
    lookDistance*: float32
    angleOfViewVertical*: int32
    angleOfViewHorizontal*: int32
    probability*: float32
    filter*: DefinitionFilter
    lookTime*: array[2, int32]
    lookAroundTime*: array[2, int32]
    attackTypes*: int32
    randomStopInterval*: int32
    reachMultiplier*: float32
    onEat*: DefinitionTrigger
    targetDist*: float32
    speedMultiplier*: float32
    searchRange*: int32
    goalRadius*: float32
    withinRadius*: float32
    force*: bool
    entityCount*: int32
    xzDist*: int32
    yDist*: int32
    yOffset*: float32
    attackIntervalMin*: int32
    attackIntervalMax*: int32
    attackRadius*: float32
    chargeChargedTrigger*: float32
    chargeShootTrigger*: float32
    burstShots*: int32
    burstInterval*: float32
    flags*: uint16
    hurtOwner*: bool
    mustSeeForgetDuration*: int32
    items*: seq[int16]
    maxToEat*: int32
    eatDelay*: int32
    fullDelay*: int32
    blocks*: SortedSet[Unowned[Block]]
    floatOffset*: float32
    duration*: float32
    summonChoices*: seq[SummonSpellData]
    sendEvents*: seq[SendEventData]
  GrantXPSubcomponent* = ref object of OnHitSubcomponent
    minXP*: int32
    maxXP*: int32
  GroundOffsetDescription* = ref object of PropertyDescription
    value*: float32
  HealableComponent* = object
    mob* {.cursor.}: Mob
  HealableDescription* = ref object of ComponentDescription
    items*: seq[FeedItem]
  HopperComponent* = object
    hopper*: Hopper
    entity* {.cursor.}: Entity
    lastPos*: BlockPos
  HurtOwnerSubcomponent* = ref object of OnHitSubcomponent
    ownerDamage*: float32
    knockBack*: bool
    ignite*: bool
  IdentifierDescription* = ref object of Description
    id*: string
  IgniteSubcomponent* = ref object of OnHitSubcomponent
  ImpactDamageSubcomponent* = ref object of OnHitSubcomponent
    catchFire*: bool
    damage*: FloatRange
    knockback*: bool
    filter*: EntityType
    semiRandomDiffDamage*: bool
    destroyOnHit*: bool
  InteractComponent* = object
    entity* {.cursor.}: Entity
    cooldown*: int16
  InteractDescription* = ref object of ComponentDescription
    interactions*: seq[Interaction]
  Interaction* = object
    cooldown*: int32
    swing*: bool
    useItem*: bool
    hurtItem*: int32
    transformToItem*: ItemDefinition
    interactText*: string
    addItemsTable*: string
    spawnItemsTable*: string
    playSounds*: seq[LevelSoundEvent]
    spawnEntities*: seq[EntityDefinitionIdentifier]
    onInteract*: DefinitionTrigger
  ItemControlDescription* = ref object of PropertyDescription
    controlItems*: SortedSet[Unowned[Item]]
  LeashableComponent* = ref object
    mob* {.cursor.}: Mob
  LeashableDescription* = ref object of ComponentDescription
    softDistance*: float32
    hardDistance*: float32
    maxDistance*: float32
    onLeash*: DefinitionTrigger
    onUnleash*: DefinitionTrigger
  LookAtComponent* = object
    mob* {.cursor.}: Mob
    setTarget*: bool
    searchRadius*: float32
    allowInvulnerable*: bool
    cooldown*: int32
  LookAtDescription* = ref object of ComponentDescription
    setTarget*: bool
    searchRadius*: float32
    allowInvulnerable*: bool
    lookCooldown*: FloatRange
    filter*: DefinitionFilter
    lookEvent*: DefinitionTrigger
  LootTableDescription* = ref object of PropertyDescription
    table*: string
  MarkVariantDescription* = ref object of PropertyDescription
    value*: int32
  MobEffectChangeDescription* = ref object of AttributeDescription
    addEffects*: seq[MobEffectInstance]
    removeEffects*: seq[string]
  MountTameableDescription* = ref object of ComponentDescription
    minTemper*: int32
    maxTemper*: int32
    attemptTemperMod*: int32
    feedItems*: seq[FeedItem]
    autoRejectItems*: seq[Unowned[Item]]
    feedText*: string
    rideText*: string
    tameEvent*: DefinitionTrigger
  MountTamingComponent* = object
    entity* {.cursor.}: Entity
    temper*: int32
    unk8*: int32
    unkc*: int32
    unk10*: int32
  MoveControlDescription* = ref object of ComponentDescription
    maxTurn*: float32
  NameableComponent* = ref object
    entity* {.cursor.}: Entity
    allowNameTagRenaming*: bool
  NameableDescription* = ref object of Description
    nameActions*: seq[NameAction]
    defaultTrigger*: DefinitionTrigger
    alwaysShow*: bool
    allowNameTagRenaming*: bool
  NavigationDescription* = ref object of ComponentDescription
    unk4*: string
    avoidSun*: bool
    canPassDoors*: bool
    canOpenDoors*: bool
    avoidWater*: bool
    canFloat*: bool
    avoidPortals*: bool
  NpcComponent* = object
    entity* {.cursor.}: Entity
  ParticleOnHitSubcomponent* = ref object of OnHitSubcomponent
    particleType*: ParticleType
    onEntityHit*: bool
    onOtherHit*: bool
    numParticles*: int32
  PeekComponent* = object
    unk0*: int32
    unk4*: bool
    entity* {.cursor.}: Entity
  PeekDescription* = ref object of ComponentDescription
    onClose*: DefinitionTrigger
    onOpen*: DefinitionTrigger
    onTargetOpen*: DefinitionTrigger
  ProjectileComponent* = ref object
    inGround*: bool
    ownerId*: EntityUniqueID
    entity* {.cursor.}: Entity
    thrownPos*: Vec3
    apexPos*: Vec3
    unk28*: bool
    shakeTime*: int32
    unk30*: int32
    flightTime*: int32
    unk38*: BlockPos
    blockStuckTo*: BlockPos
    stuckPos*: Vec3
    unk64*: int32
    hitResult*: HitResult
    unkac*: uint8
    throwPower*: float32
    unkb4*: float32
    offset*: Vec3
    particleType*: ParticleType
    gravity*: float32
    throwUpAngleOffset*: float32
    unkd0*: int32
    onHit*: seq[Unowned[OnHitSubcomponent]]
    unke0*: DefinitionTrigger
    uncertaintyBase*: float32
    uncertaintyMultiplier*: float32
    filter*: EntityType
    onFireTime*: float32
    potionEffect*: int32
    splashRange*: float32
    knockback*: bool
    knockbackForce*: float32
    catchFire*: bool
    splashPotion*: bool
    inertia*: float32
    liquidInertia*: float32
    semiRandomDiffDamage*: bool
    anchor*: ProjectileAnchor
    hitSound*: LevelSoundEvent
    shootSound*: LevelSoundEvent
    isDangerous*: bool
    shootTarget*: bool
    unk188*: bool
    reflectOnHurt*: bool
    destroyOnHurt*: bool
    critParticleOnHurt*: bool
    unk18c*: bool
    targetId*: EntityUniqueID
    homingTarget* {.cursor.}: Entity
    unk1a0*: EntityUniqueID
    homingVelocity*: Vec3
    homingTimer*: int32
    homingAxis*: int32
    shouldBounce*: bool
    unk1c0*: int32
    unk1c4*: bool
    unk1c8*: HitResult
  ProjectileDescription* = ref object of ComponentDescription
    offset*: Vec3
    power*: float32
    knockback*: bool
    unk15*: bool
    gravity*: float32
    angleOffset*: float32
    particle*: ParticleType
    uncertaintyBase*: float32
    uncertaintyMultiplier*: float32
    onFireTime*: float32
    potionEffect*: int32
    splashRange*: float32
    filter*: EntityType
    catchFire*: bool
    splashPotion*: bool
    inertia*: float32
    liquidInertia*: float32
    semiRandomDiffDamage*: bool
    hitSound*: string
    shootSound*: string
    anchor*: ProjectileAnchor
    onHit*: seq[OnHitSubcomponent]
    unk64*: DefinitionTrigger
    isDangerous*: bool
    reflectOnHurt*: bool
    destroyOnHurt*: bool
    critParticleOnHurt*: bool
    shootTarget*: bool
    homing*: bool
    shouldBounce*: bool
    fireAffectedByGriefing*: bool
  ProjectileFactory* = object
    level* {.cursor.}: Level
  PushThroughDescription* = ref object of PropertyDescription
    value*: float32
  RailActivatorComponent* = object
    entity* {.cursor.}: Entity
  RailActivatorDescription* = ref object of ComponentDescription
    onActivate*: DefinitionTrigger
    onDeactivate*: DefinitionTrigger
    checkBlockTypes*: bool
    tickCommandBlockOnActivate*: bool
    tickCommandBlockOnDeactivate*: bool
    ejectOnActivate*: bool
    ejectOnDeactivate*: bool
  RailMovementComponent* = object
    entity* {.cursor.}: Entity
    maxSpeed*: float32
  RailMovementDescription* = ref object of ComponentDescription
    maxSpeed*: float32
  RemoveOnHitSubcomponent* = ref object of OnHitSubcomponent
  RideableComponent* = object
    entity* {.cursor.}: Entity
  RideableDescription* = ref object of ComponentDescription
    seatCount*: int32
    controllingSeat*: int32
    crouchingSkipInteract*: bool
    seats*: seq[SeatDescription]
    familyTypes*: SortedSet[string]
    interactText*: string
  ScaleByAgeComponent* = object
    entity* {.cursor.}: Entity
    startScale*: float32
    endScale*: float32
  ScaleByAgeDescription* = ref object of ComponentDescription
    startScale*: float32
    endScale*: float32
  ScaleDescription* = ref object of PropertyDescription
    value*: float32
  ShareableComponent* = object
    entity* {.cursor.}: Entity
  ShareableDescription* = ref object of ComponentDescription
    items*: seq[Shareable]
  ShooterComponent* = ref object
    entity* {.cursor.}: Entity
    def*: string
    auxValue*: int32
  ShooterDescription* = ref object of ComponentDescription
    def*: string
    auxVal*: int32
  SitComponent* = ref object
    entity* {.cursor.}: Entity
  SittableDescription* = ref object of ComponentDescription
    sitEvent*: DefinitionTrigger
    standEvent*: DefinitionTrigger
  SlimeMoveControlDescription* = ref object of MoveControlDescription
    jumpDelay*: FloatRange
  SlotDescriptor* = object
    slot*: int32
    acceptedItems*: seq[ItemInstance]
    item* {.cursor.}: Item
    interactText*: string
    onEquip*: DefinitionTrigger
    onUnequip*: DefinitionTrigger
  SoundVolumeDescription* = ref object of PropertyDescription
    value*: float32
  SpawnAoECloudSubcomponent* = ref object of OnHitSubcomponent
    potion*: int32
    duration*: int32
    particle*: ParticleType
    reapplicationDelay*: int32
    radius*: float32
    radiusOnUse*: float32
    color*: Color
    affectOwner*: bool
  SpawnChanceSubcomponent* = ref object of OnHitSubcomponent
    firstSpawnChance*: float32
    secondSpawnChance*: float32
    firstSpawnCount*: int32
    secondSpawnCount*: int32
    spawnDefinition*: string
    spawnBaby*: bool
  SpawnEntityComponent* = ref object
    entity* {.cursor.}: Entity
    spawnsItem*: bool
    minWaitTime*: int32
    maxWaitTime*: int32
    spawnTimer*: int32
    spawnSound*: LevelSoundEvent
    spawnItem* {.cursor.}: Item
    spawnEntity*: string
    spawnMethod*: string
    spawnEvent*: string
  SpawnEntityDescription* = ref object of ComponentDescription
    shouldSpawnEntity*: bool
    minWaitTime*: int32
    maxWaitTime*: int32
    unk10*: int32
    spawnSound*: string
    spawnItem* {.cursor.}: Item
    spawnEntity*: string
    spawnMethod*: string
    spawnEvent*: string
  SplashPotionEffectSubcomponent* = ref object of OnHitSubcomponent
    effect*: int32
  StickInGroundSubcomponent* = ref object of OnHitSubcomponent
  StrengthDescription* = ref object of AttributeDescription
    unk4*: bool
    value*: int32
    max*: int32
  SummonSpellData* = object
    minActivationRange*: float32
    maxActivationRange*: float32
    cooldownTime*: int32
    weight*: float32
    filter*: DefinitionFilter
    castDuration*: float32
    particleColor*: int32
    stages*: seq[SummonSpellStage]
  TameableComponent* = ref object
    entity* {.cursor.}: Entity
    probability*: float32
    tameItems*: SortedSet[Unowned[Item]]
  TameableDescription* = ref object of ComponentDescription
    probability*: float32
    tameItems*: SortedSet[Unowned[Item]]
    tameEvent*: DefinitionTrigger
  TargetNearbyComponent* = object
    entity* {.cursor.}: Entity
    unk4*: float32
    inside*: bool
    outside*: bool
  TargetNearbyDescription* = ref object of ComponentDescription
    insideRange*: float32
    outsideRange*: float32
    onInsideRange*: DefinitionTrigger
    onOutsideRange*: DefinitionTrigger
  TeleportComponent* = object
    mob* {.cursor.}: Mob
    randomTeleports*: bool
    minTime*: int32
    maxTime*: int32
    countdown*: int32
    cube*: Vec3
    targetDistance*: float32
    targetTeleportChance*: float32
    lightTeleportChance*: float32
    darkTeleportChance*: float32
  TeleportDescription* = ref object of ComponentDescription
    randomTeleports*: bool
    minRandomTeleportTime*: float32
    maxRandomTeleportTime*: float32
    randomTeleportCube*: Vec3
    targetDistance*: float32
    targetTeleportChance*: float32
    lightTeleportChance*: float32
    darkTeleportChance*: float32
  TeleportToSubcomponent* = ref object of OnHitSubcomponent
  ThrownPotionEffectSubcomponent* = ref object of SplashPotionEffectSubcomponent
  TimerComponent* = object
    entity* {.cursor.}: Entity
    looping*: bool
    hasExecuted*: bool
    randomInterval*: bool
    countTime*: int32
    fixedTime*: int32
    minTime*: int32
    maxTime*: int32
  TimerDescription* = ref object of ComponentDescription
    looping*: bool
    randomInterval*: bool
    time*: FloatRange
    timeDownEvent*: DefinitionTrigger
  TradeableComponent* = ref object
    tradeTier*: int32
    recipeChance*: float32
    tradingPlayer* {.cursor.}: Entity
    updateTimer*: int32
    needsUpdate*: bool
    willing*: bool
    riches*: int32
    entity* {.cursor.}: Entity
    offers*: MerchantRecipeList
    displayName*: string
    deprecatedRecipes*: seq[int32]
  TradeableDescription* = ref object of ComponentDescription
    displayName*: string
    table*: string
  TransformationComponent* = object
    entity* {.cursor.}: Entity
    unk4*: int32
  TransformationDescription* = ref object of ComponentDescription
    into*: string
    delayTicks*: int32
    beginTransformSound*: seq[LevelSoundEvent]
    transformationSound*: seq[LevelSoundEvent]
    blockAssistChance*: float32
    blockRadius*: int32
    blockMax*: int32
    blockChance*: float32
    blockTypes*: seq[string]
    componentGroups*: seq[string]
  TriggerDescription* = ref object of Description
    trigger*: DefinitionTrigger
  TripodCameraComponent* = object
    entity* {.cursor.}: Entity
  VariantDescription* = ref object of PropertyDescription
    value*: int32
  WalkAnimationSpeedDescription* = ref object of PropertyDescription
    value*: float32
  MobEffect* = ref object of RootObj
    id*: int32
    harmful*: bool
    color*: Color
    descriptionId*: string
    icon*: int32
    durationModifier*: float32
    disabled*: bool
    resourceName*: string
    componentName*: string
    valueAmplifier*: Amplifier
    durationAmplifier*: Amplifier
    attributeBuffs*: seq[tuple[attribute: ptr Attribute, buff: AttributeBuff]]
    attributeModifiers*: seq[tuple[attribute: ptr Attribute, modifier: AttributeModifier]]
  AbsorptionMobEffect* = ref object of MobEffect
  ActionQueue* = object
    events*: seq[ActionEvent]
  Amplifier* = ref object of RootObj
  Animal* = ref object of Mob
  AreaEffectCloud* = ref object of Entity
    ownerId*: EntityUniqueID
    unkcec*: bool
    affectOwner*: bool
    duration*: int32
    waitTime*: int32
    reapplicationDelay*: int32
    durationOnUse*: int32
    radiusOnUse*: float32
    radiusPerTick*: float32
    mobEffects*: seq[MobEffectInstance]
    victims*: HashMap[EntityUniqueID, int32]
  Arrow* = ref object of Entity
    unkce4*: array[3, int32]
    unkcf0*: bool
    unkcf4*: int32
    playerOwned*: bool
    enchantFlame*: int32
    enchantInfinity*: int32
    mobEffects*: seq[MobEffectInstance]
    interpolator*: MovementInterpolator
  AttackDamageMobEffect* = ref object of MobEffect
  Attribute* = object
    redefinitionMode*: RedefinitionMode
    syncable*: bool
    name*: string
  AttributeBuff* = ref object of RootObj
    amount*: float32
    info*: AttributeBuffInfo
    valueAmplifier*: Amplifier
    durationAmplifier*: Amplifier
    scale*: float32
    amplification*: int32
    id*: uint32
    operand*: int32
  AttributeBuffInfo* = object
    kind*: AttributeBuffType
    source*: EntityUniqueID
  AttributeCollection* = object
    attributes*: HashMap[string, ptr Attribute]
  AttributeInstance* = ref object of RootObj
    map*: ptr BaseAttributeMap
    attribute*: ptr Attribute
    modifiers*: seq[AttributeModifier]
    temporalBuffs*: seq[TemporalAttributeBuff]
    listeners*: seq[AttributeInstanceHandle]
    delegate*: AttributeInstanceDelegate
    defaultValues*: array[3, float32]
    currentValues*: array[3, float32]
  AttributeInstanceDelegate* = ref object of RootObj
    handle*: AttributeInstanceHandle
  AttributeInstanceHandle* = object
    name*: string
    map*: ptr BaseAttributeMap
  AttributeModifier* = ref object of RootObj
    amount*: float32
    operation*: int32
    operand*: int32
    name*: string
    id*: MceUUID
    serialize*: bool
  BaseAttributeMap* = object
    instances*: HashMap[string, AttributeInstance]
    dirtyAttributes*: seq[AttributeInstanceHandle]
  DataItemType* {.pure, size: 1.} = enum
    Byte = 0
    Short = 1
    Int = 2
    Float = 3
    String = 4
    Slot = 5
    Pos = 6
    Int64 = 7
    Vec3 = 8
  DataItem* = ref object of RootObj
    kind*: DataItemType
    id*: uint16
    dirty*: bool
  DataItemInt8* = ref object of DataItem
    data*: int8
  DataItemShort* = ref object of DataItem
    data*: int16
  DataItemInt* = ref object of DataItem
    data*: int32
  DataItemFloat* = ref object of DataItem
    data*: float32
  DataItemString* = ref object of DataItem
    data*: string
  DataItemSlot* = ref object of DataItem
    data*: ItemInstance
  DataItemPos* = ref object of DataItem
    data*: BlockPos
  DataItemInt64* = ref object of DataItem
    data*: int64
  DataItemVec3* = ref object of DataItem
    data*: Vec3
  EffectDisplayInfo* = object
    unk0*: float32
    area*: RectangleArea
    iconArea*: RectangleArea
  EntityBlockRenderer* = object
    chest*: ChestBlockEntity
    enderChest*: EnderChestBlockEntity
    shulkerBox*: ShulkerBoxBlockEntity
    trappedChest*: ChestBlockEntity
  EntityClassTree* = object
  EntityDamageSource* = ref object of RootObj
    cause*: EntityDamageCause
  EntityDamageByBlockSource* = ref object of EntityDamageSource
    fullBlock*: FullBlock
  EntityDamageByEntitySource* = ref object of EntityDamageSource
    entity* {.cursor.}: Entity
  EntityDamageByChildEntitySource* = ref object of EntityDamageByEntitySource
    damagingEntity* {.cursor.}: Entity
  EntityFactory* = object
  EntityMapping* = object
    namespace*: string
    primaryName*: string
    alternateName*: string
  ExhaustionAttributeDelegate* = ref object of AttributeInstanceDelegate
  ExperienceOrb* = ref object of Entity
    followingPlayer*: EntityUniqueID
    unkcec*: int32
    unkcf0*: int32
    health*: int32
  FallingBlock* = ref object of Entity
    creative*: bool
    state*: int32
    unkcec*: int32
    time*: int32
    unkcf4*: bool
    hurtEntities*: bool
    fallDamageMax*: int32
    fallDamageAmount*: float32
  Fireball* = ref object of Entity
    unkce4*: int32
    unkce8*: int32
    unkcec*: array[3, int32]
    unkcf8*: int32
    unkcfc*: bool
    interpolator*: MovementInterpolator
  AABBContactPoint* = object
    axis*: int32
    depth*: float32
    normal*: Vec3
  ActionEvent* = object
    unk0*: array[2, int32]
    unk8*: int16
  ArmorSlot* = distinct int32
  AttributeBuffType* = distinct int32
  CooldownType* = distinct int32
  EntityDamageCause* = distinct int32
  EntityFlags* = distinct int32
  EntityLink* = object
    kind*: uint8
    a*: EntityUniqueID
    b*: EntityUniqueID
    immediate*: bool
  EntityLocation* = distinct int32
  EntityPos* = object
    pos*: Vec3
    rot*: Vec2
    hasRot*: bool
    hasPos*: bool
  EntityTypeNamespaceRules* = distinct int32
  EquipmentSlot* = distinct int32
  ExperienceOrbDropType* = distinct int32
  IContainerManager* = ref object of RootObj
  BaseContainerMenuManager* = ref object of IContainerManager
    menu* {.cursor.}: BaseContainerMenu
  MobSpawnMethod* = distinct int32
  MobTravelType* = distinct int32
  PlayerListener* = ref object of RootObj
  PlayerPositionMode* = distinct int32
  RedefinitionMode* = distinct int32
  RopeNode* = object
    pos*: Vec3
    prevPos*: Vec3
    frictionAxis*: uint8
  RopeWave* = object
    force*: Vec3
    speed*: float32
    damping*: float32
    node*: uint32
    distance*: float32
    direction*: int32
  SeatDescription* = object
    position*: Vec3
    minRiderCount*: int32
    maxRiderCount*: int32
    rotateRiderBy*: float32
    lockRiderRotation*: bool
    lockRiderRotationDegrees*: float32
  ServerPlayerQueuedChunk* = object
    dimension*: DimensionId
    pos*: ChunkPos
    sent*: bool
  HangingEntity* = ref object of Entity
    dir*: int32
    unkce8*: int32
    blockPos*: BlockPos
  HealthAttributeDelegate* = ref object of AttributeInstanceDelegate
    unkc*: int32
    mob* {.cursor.}: Mob
  Monster* = ref object of Mob
    unkf98*: EntityUniqueID
  HumanoidMonster* = ref object of Monster
  HungerAttributeDelegate* = ref object of AttributeInstanceDelegate
    unkc*: int32
    unk10*: int32
    lastFood*: float32
    player* {.cursor.}: Player
  InstantaneousAttributeBuff* = ref object of AttributeBuff
  InstantaneousMobEffect* = ref object of MobEffect
  ItemEntity* = ref object of Entity
    item*: ItemInstance
    unkd10*: int32
    unkd14*: int32
    throwTime*: int32
    bobOffs*: float32
    health*: int32
    lifeTime*: int32
    fromFishing*: bool
  LeashFenceKnotEntity* = ref object of HangingEntity
  LightningBolt* = ref object of Entity
    unkce4*: int32
    unkce8*: int32
    unkcec*: int32
    unkcf0*: bool
  MobEffectInstance* = object
    id*: int32
    duration*: int32
    amplifier*: int32
    ambient*: bool
    noCounter*: bool
    effectVisible*: bool
  MobEffectsLayout* = object
    game* {.cursor.}: MinecraftGame
    touchArea*: RectangleArea
    displayInfo*: seq[EffectDisplayInfo]
    effectCount*: int32
    unk24*: int32
    unk28*: int32
    unk2c*: int32
    offsetToStartingPositionY*: int32
    offsetToStartingPositionX*: int32
    width*: int32
    height*: int32
  MobEffectsOverlay* = ref object of RootObj
    client* {.cursor.}: ClientInstance
    displayInfo*: seq[EffectDisplayInfo]
    texture*: MceTexturePtr
  MovementInterpolator* = object
    pos*: Vec3
    rot*: Vec2
    steps*: int32
  MultiplyValueAmplifier* = ref object of Amplifier
    factor*: float32
  NameAction* = object
    names*: seq[string]
    unkc*: string
    unk10*: string
    filter*: DefinitionFilter
  Painting* = ref object of HangingEntity
    motive*: ptr Motive
  PlayerListInfo* = object
    unk0*: string
    unk4*: string
    unk8*: string
    unkc*: bool
    unkd*: bool
  PrimedTnt* = ref object of Entity
    sourceId*: EntityUniqueID
    ownerEntityType*: int32
  RailMovement* = object
  RemovedEntityDamageByType* = ref object of EntityDamageSource
    entityType*: EntityType
  RopeAABB* = object
    box*: AABB
    blocked*: bool
  RopeParams* = object
    unk0*: array[8, float32]
    startPin*: Vec3
    endPin*: Vec3
    unk38*: int32
    unk3c*: int32
    unk40*: int32
    unk44*: float32
  RopePoint* = object
    pos*: Vec3
    delta*: Vec3
  RopePoints* = object
    count*: uint32
    points*: seq[RopePoint]
  RopePointsRef* = object
    points*: ptr RopePoints
    mutex*: pointer
  RopeSystem* = ref object of RootObj
    unk0*: bool
    points*: RopePoints
    nodes*: seq[RopeNode]
    buckets*: seq[AABBBucket]
    waves*: seq[RopeWave]
    params*: RopeParams
    blacklist*: seq[AABB]
    prevStartPin*: Vec3
    prevEndPin*: Vec3
    cutNode*: uint32
    unkb4*: uint32
    unkb8*: uint32
    unkbc*: uint32
    endPinEntity*: EntityUniqueID
    ticking*: bool
    mutex*: int32
    unkd0*: bool
    tickStartPin*: Vec3
    tickEndPin*: Vec3
    toCutNode*: uint32
    weakAnchor*: WeakAnchor
  ServerPlayer* = ref object of Player
    networkHandler* {.cursor.}: NetworkHandler
    onPlayerLoadedCallback*: proc (a0: ServerPlayer) {.closure, raises: [].}
    containerCounter*: int8
    loading*: bool
    unk1228*: int32
    inventoryMenu*: InventoryMenu
    teacher*: bool
    unk1250*: int32
    clientViewSource*: PlayerChunkSource
    unk1258*: int32
    structureFeature*: int8
    queuedChunks*: seq[ServerPlayerQueuedChunk]
    trackedEntities*: HashMap[EntityUniqueID, Unowned[Entity]]
    knownEntities*: HashSetStd[EntityUniqueID]
  SharedAmplifiers* = object
  SharedAttributes* = object
  SharedBuffs* = object
  SharedModifiers* = object
  ShiftedDurationAmplifier* = ref object of Amplifier
    interval*: int32
  ShiftedValueAmplifier* = ref object of Amplifier
    base*: int32
    factor*: float32
  SynchedEntityData* = object
    items*: seq[DataItem]
    minDirty*: uint16
    maxDirty*: uint16
  TemporalAttributeBuff* = ref object of AttributeBuff
    duration*: int32
    lifeTimer*: int32
    baseAmount*: float32
    serializable*: bool
  Throwable* = ref object of Entity
    unkce4*: bool
    ownerId*: EntityUniqueID
    unkcf0*: int32
    unkcf4*: int32
    unkcf8*: array[3, int32]
    unkd04*: int32
    interpolator*: MovementInterpolator
  TitleMessage* = object
    title*: string
    subtitle*: string
    fadeInTime*: int32
    stayTime*: int32
    fadeOutTime*: int32
    actionBarMessage*: string
  BaseContainerMenu* = ref object of RootObj
    containerManager*: IContainerManager
    player* {.cursor.}: Player
    lastSlots*: seq[ItemInstance]
    containerId*: ContainerID
    containerType*: ContainerType
  ContainerFactory* = ref object of RootObj
  ContainerItemStack* = object
    item*: ItemInstance
  CraftingContainer* = ref object of Container
    items*: seq[ItemInstance]
    width*: int32
  EnderChestContainer* = ref object of FillingContainer
    activeChest* {.cursor.}: ChestBlockEntity
  FixedInventoryContainer* = ref object of FillingContainer
  ContainerSizeChangeListener* = object
    containerSizeChanged*: proc(size: int32) {.closure, raises: [].}
  ContainerType* {.size: 1.} = enum
    ctFixedInventory = -9
    ctInventory = -1
    ctContainer = 0
    ctWorkbench = 1
    ctFurnace = 2
    ctEnchantment = 3
    ctBrewingStand = 4
    ctAnvil = 5
    ctDispenser = 6
    ctDropper = 7
    ctHopper = 8
    ctCauldron = 9
    ctMinecartChest = 10
    ctMinecartHopper = 11
    ctHorse = 12
    ctBeacon = 13
    ctStructureEditor = 14
    ctTrade = 15
    ctMinecartCommandBlock = 16
  Hopper* = object
    cooldownTime*: int32
    unk04*: bool
    isEntity*: bool
    moveItemSpeed*: int32
  Inventory* = ref object of FillingContainer
  UICustomRenderer* = ref object of RootObj
  InventoryItemRenderer* = ref object of UICustomRenderer
    shaderManager*: EntityShaderManager
    customId*: int32
    unk30*: int32
    unk34*: int32
    unk38*: int32
    unk3c*: bool
    unk40*: int32
    glint*: bool
    posX*: float32
    posY*: float32
    textureName*: string
    materialName*: string
    uv*: TextureUVCoordinateSet
  InventoryMenu* = ref object of BaseContainerMenu
    container* {.cursor.}: Container
  PlayerInventorySlot* = object
    containerId*: ContainerID
    slot*: int32
  PlayerInventoryProxy* = ref object of RootObj
    sizeListener*: ContainerSizeChangeListener
    contentListener*: ContainerContentChangeListener
    selectedSlot*: int32
    unk0c*: ItemInstance
    selectedContainerId*: ContainerID
    inventory*: Inventory
    complexItems*: seq[ItemInstance]
    hudContainerManagerModel*: WeakRef[HudContainerManagerModel]
  ArmorItem* = ref object of Item
    slot*: ArmorSlot
    defense*: int32
    modelIndex*: int32
    material*: ptr ArmorItemArmorMaterial
  ArmorItemArmorMaterial* = object
    durabilityMultiplier*: int32
    slotDefense*: array[4, int32]
    enchantValue*: int32
  ArmorRecipes* = object
  ArrowItem* = ref object of Item
    tippedIcons*: array[25, TextureUVCoordinateSet]
  AutoPlaceItem* = object
    name*: string
    unk4*: bool
  AutoPlaceResult* = object
    name*: string
    unk4*: int32
  BedItem* = ref object of Item
    uvItem*: TextureAtlasItem
  BlockListSerializer* = object
  BlockPlanterItem* = ref object of Item
    plantBlockId*: BlockID
    unk71*: uint8
  BoatItem* = ref object of Item
    uvItem*: TextureAtlasItem
  BottleItem* = ref object of Item
  Enchant* = ref object of RootObj
    enchantType*: int32
    frequency*: int32
    primarySlots*: int32
    secondarySlots*: int32
    compatibility*: int32
    description*: string
    stringId*: string
  BowEnchant* = ref object of Enchant
  BowItem* = ref object of Item
    pullingIcons*: array[3, TextureUVCoordinateSet]
  BucketItem* = ref object of Item
    icons*: array[4, TextureUVCoordinateSet]
  CameraItemComponent* = ref object of RootObj
    blackBarsDuration*: float32
    blackBarsScreenRatio*: float32
    unk0c*: float32
    shutterDuration*: float32
    pictureDuration*: float32
    slideAwayDuration*: float32
    placed*: bool
    callbacks* {.cursor.}: CameraItemComponentCallbacks
  CameraItemComponentCallbacks* = ref object

    takePicture*: proc (player: Player, a: Entity, b: Entity) {.closure, raises: [].}
    startUsing*: proc (player: Player) {.closure, raises: [].}
    stopUsing*: proc (player: Player) {.closure, raises: [].}
  CarrotOnAStickItem* = ref object of Item
    mirrored*: bool
  ChorusFruit* = ref object of Item
  CItemReqItem* = object
    item*: ItemInstance
    count*: int32
  CItem* = ref object of RootObj
    inst*: ItemInstance
    recipe* {.cursor.}: Recipe
    text*: string
    sortText*: string
    unk38*: int32
    unk3c*: int32
    reqItems*: seq[CItemReqItem]
    unk4c*: bool
  ClockItem* = ref object of Item
    frameWidth*: int32
    frameHeight*: int32
    frames*: array[64, TextureUVCoordinateSet]
  ClockItemSpriteCalculator* = object
    frame*: int32
    rot*: float32
    rotA*: float32
  ClothBlockItem* = ref object of BlockItem
  ClothDyeRecipes* = object
  CoalItem* = ref object of Item
    charcoalIcon*: TextureUVCoordinateSet
  CompassItem* = ref object of Item
    frameWidth*: int32
    frameHeight*: int32
    frames*: array[32, TextureUVCoordinateSet]
  CompassItemSpriteCalculator* = object
    frame*: int32
    rot*: float32
    rotA*: float32
  ComplexItem* = ref object of Item
  CraftingDataEntry* = object
    recipe*: Recipe
    itemId*: int32
    itemAux*: int32
    result*: ItemInstance
    entryType*: int32
  DiggerItem* = ref object of Item
    speed*: float32
    tier*: ptr ItemTier
    attackDamage*: int32
    blocks*: seq[Unowned[Block]]
    blockSet*: array[256, bool]
  DiggingEnchant* = ref object of Enchant
  DoorItem* = ref object of Item
    doorType*: DoorBlockDoorType
  DyePowderItem* = ref object of Item
    uvItem*: TextureAtlasItem
  EggItem* = ref object of Item
  EmptyMapItem* = ref object of ComplexItem
  EnchantedBookItem* = ref object of Item
  EnchantmentInstance* = object
    enchantType*: int32
    level*: int32
  EnchantUtils* = object
  EndCrystalItem* = ref object of Item
  EnderEyeItem* = ref object of Item
  EnderpearlItem* = ref object of Item
  ExperiencePotionItem* = ref object of Item
  FireChargeItem* = ref object of Item
  FishingEnchant* = ref object of Enchant
  FishingRodItem* = ref object of Item
    icons*: array[2, TextureUVCoordinateSet]
  FlintAndSteelItem* = ref object of Item
  FoodConstants* = object
  FoodItemComponent* = object
    item* {.cursor.}: Item
    nutrition*: int32
    saturationModifier*: float32
    isMeat*: bool
    eatSound*: string
    usingConvertsTo*: string
    effects*: seq[FoodItemComponentEffect]
  FoodRecipes* = object
  FrostWalkerEnchant* = ref object of Enchant
  FurnaceRecipes* = object
    recipes*: SortedMap[int32, ItemInstance]
    auxRecipes*: SortedMap[int32, ItemInstance]
  CreativeItemCategory* = distinct int32
  EquipmentFilter* = distinct int32
  FoodItemComponentEffect* = object
    descriptionId*: string
    id*: int32
    duration*: int32
    amplifier*: int32
    chance*: float32
  HorseArmorItemHorseArmorTier* = distinct int32
  MapSample* = object
    color*: Color
    blockId*: uint8
    blockData*: uint8
    height*: uint16
  MinecartType* = distinct int32
  PotionPotionType* = distinct int32
  RecipesType* = object
    item* {.cursor.}: Item
    blockObj* {.cursor.}: Block
    inst*: ItemInstance
    c*: char
  UseAnimation* = distinct int32
  HangingEntityItem* = ref object of Item
    entityType*: EntityType
  HatchetItem* = ref object of DiggerItem
  HoeItem* = ref object of Item
    tier*: ItemTier
  HorseArmorItem* = ref object of Item
    unk70*: int32
    unk74*: int32
    tier*: HorseArmorItemHorseArmorTier
  ItemTier* = object
    level*: int32
    uses*: int32
    speed*: float32
    damage*: int32
    enchantmentValue*: int32
  EnchantCheck* = object
    kind*: uint8
    index*: int32
    level*: int32
  ItemEnchants* = object
    slot*: int32
    enchants*: array[3, seq[EnchantmentInstance]]
  ItemGroup* = object
    item*: ItemInstance
    count*: int32
  ItemIndexPair* = object
    inst*: ItemInstance
    index*: int32
  ItemInstance* = object
    count*: uint8
    aux*: int16
    valid*: bool
    userData*: CompoundTag
    item* {.cursor.}: Item
    blockObj* {.cursor.}: Block
    canPlaceOnBlocks*: seq[Unowned[Block]]
    canDestroyBlocks*: seq[Unowned[Block]]
  ItemListSerializer* = object
  ItemPack* = object
    items*: HashMap[ItemPackIdAux, int32]
  ItemPackIdAux* = object
    id*: int32
    aux*: int32
  LeadItem* = ref object of Item
  LeafBlockItem* = ref object of BlockItem
    parentBlock* {.cursor.}: Block
  PotionItem* = ref object of Item
    icons*: array[25, TextureUVCoordinateSet]
  LingeringPotionItem* = ref object of PotionItem
    lingeringIcons*: array[25, TextureUVCoordinateSet]
  LootEnchant* = ref object of Enchant
  Recipe* = ref object of RootObj
    itemPack*: ItemPack
    id*: MceUUID
  MultiRecipe* = ref object of Recipe
  MapCloningRecipe* = ref object of MultiRecipe
    results*: seq[ItemInstance]
  MapExtendingRecipe* = ref object of MultiRecipe
    results*: seq[ItemInstance]
  MapItem* = ref object of ComplexItem
    uvItem*: TextureAtlasItem
  MapUpgradingRecipe* = ref object of MultiRecipe
    results*: seq[ItemInstance]
  MeleeWeaponEnchant* = ref object of Enchant
  MendingEnchant* = ref object of Enchant
  MerchantRecipe* = object
    buyA*: ItemInstance
    buyB*: ItemInstance
    sell*: ItemInstance
    uses*: int32
    maxUses*: int32
    rewardExp*: bool
  MerchantRecipeList* = ref object of RootObj
    recipes*: seq[MerchantRecipe]
  MinecartItem* = ref object of Item
    minecartType*: MinecartType
  MonsterPlacerItem* = ref object of Item
    icons*: array[43, TextureUVCoordinateSet]
    unk67c*: seq[int32]
  Motive* = object
    name*: string
    width*: int32
    height*: int32
    uo*: int32
    vo*: int32
    publicFlag*: bool
  OreRecipes* = object
  PickaxeItem* = ref object of DiggerItem
  Potion* = object
    id*: int32
    prefix*: string
    descriptionId*: string
    effect*: MobEffectInstance
  PotionBrewing* = object
  PotionBrewingIngredient* = object
    itemId*: int32
    data*: int32
  PotionBrewingPotionMix* = object
    source*: ref Potion
    ingredient*: PotionBrewingIngredient
    output*: ref Potion
  PotionBrewingContainerMix* = object
    source* {.cursor.}: Item
    ingredient*: PotionBrewingIngredient
    output* {.cursor.}: Item
  ProtectionEnchant* = ref object of Enchant
  Recipes* = ref object of RootObj
    recipes*: seq[Recipe]
  RedStoneDustItem* = ref object of Item
  RepairItemRecipe* = ref object of MultiRecipe
    results*: seq[ItemInstance]
  SaplingBlockItem* = ref object of BlockItem
  SeedItemComponent* = object
    item* {.cursor.}: Item
    cropResult*: BlockID
    plantAt*: BlockID
  ShapedRecipe* = ref object of Recipe
    width*: int32
    height*: int32
    ingredients*: seq[ItemInstance]
    results*: seq[ItemInstance]
  ShapelessRecipe* = ref object of Recipe
    width*: int32
    height*: int32
    ingredients*: seq[ItemInstance]
    results*: seq[ItemInstance]
  ShearsItem* = ref object of Item
  ShovelItem* = ref object of DiggerItem
  ShulkerBoxBlockItem* = ref object of AuxDataBlockItem
  ShulkerBoxRecipe* = ref object of ShapelessRecipe
    shulkerResults*: seq[ItemInstance]
  SignItem* = ref object of Item
  SkullItem* = ref object of Item
  SnowballItem* = ref object of Item
  SplashPotionItem* = ref object of PotionItem
    splashIcons*: array[25, TextureUVCoordinateSet]
  StoneSlabBlockItem* = ref object of BlockItem
  SwimEnchant* = ref object of Enchant
  ToolRecipes* = object
  TopSnowBlockItem* = ref object of BlockItem
  WaterLilyBlockItem* = ref object of BlockItem
  WeaponItem* = ref object of Item
    damage*: int32
    tier*: ptr ItemTier
  WeaponRecipes* = object
  LootPoolEntry* = ref object of RootObj
    weight*: int32
    quality*: int32
    conditions*: seq[LootItemCondition]
    subTable*: LootPoolEntry
  EmptyLootItem* = ref object of LootPoolEntry
  LootItemFunction* = ref object of RootObj
    conditions*: seq[LootItemCondition]
  EnchantBookForTradingFunction* = ref object of LootItemFunction
    unk10*: int32
    unk14*: int32
    unk18*: int32
    unk1c*: int32
  EnchantRandomEquipmentFunction* = ref object of LootItemFunction
    chance*: float32
  EnchantRandomlyFunction* = ref object of LootItemFunction
    enchantments*: seq[pointer]
    treasure*: bool
  EnchantWithLevelsFunction* = ref object of LootItemFunction
    levels*: RandomValueBounds
    treasure*: bool
  ExplorationMapFunction* = ref object of LootItemFunction
    destination*: string
  EntityTarget* {.size: 4.} = enum
    etThis = 0
    etKiller = 1
    etKillerPlayer = 2
  LootingEnchantFunction* = ref object of LootItemFunction
    count*: RandomValueBounds
  LootItem* = ref object of LootPoolEntry
    item* {.cursor.}: Item
    functions*: seq[LootItemFunction]
  LootItemCondition* = ref object of RootObj
  LootItemConditions* = object
  LootItemFunctions* = object
  LootItemKilledByPlayerCondition* = ref object of LootItemCondition
  LootItemRandomChanceCondition* = ref object of LootItemCondition
    chance*: float32
  LootItemRandomChanceWithLootingCondition* = ref object of LootItemCondition
    chance*: float32
    lootingMultiplier*: float32
  LootItemRandomChanceWithSpecialModifierCondition* = ref object of LootItemCondition
    chance*: float32
  LootItemRandomDifficultyChanceCondition* = ref object of LootItemCondition
    chances*: seq[float32]
  LootPool* = ref object of RootObj
    entries*: seq[LootPoolEntry]
    conditions*: seq[LootItemCondition]
    tiers*: ref LootPoolTiers
    rolls*: RandomValueBounds
    bonusRolls*: RandomValueBounds
  LootPoolTiers* = object
    initialRange*: int32
    bonusRolls*: int32
    bonusChance*: float32
  LootTable* = ref object of RootObj
    dir*: string
    pools*: seq[LootPool]
  LootTableContext* = object
    luck*: float32
    level* {.cursor.}: Level
    thisEntity* {.cursor.}: Entity
    killerPlayer* {.cursor.}: Player
    deathSource* {.cursor.}: EntityDamageSource
    visitedTables*: HashSetStd[pointer]
  LootTableContextBuilder* = object
    level* {.cursor.}: Level
    luck*: float32
    thisEntity* {.cursor.}: Entity
    killerPlayer* {.cursor.}: Player
    deathSource* {.cursor.}: EntityDamageSource
  LootTableEntry* = ref object of LootPoolEntry
    table*: LootTable
  LootTableReference* = ref object of LootPoolEntry
    name*: string
  LootTables* = object
    tables*: HashMap[string, LootTable]
    mutex*: int32
  RandomAuxValueFunction* = ref object of LootItemFunction
    values*: RandomValueBounds
  RandomValueBounds* = object
    min*: float32
    max*: float32
  SetDataFromColorIndexFunction* = ref object of LootItemFunction
  SetItemCountFunction* = ref object of LootItemFunction
    count*: RandomValueBounds
  SetItemDamageFunction* = ref object of LootItemFunction
    damage*: RandomValueBounds
  SetItemDataFunction* = ref object of LootItemFunction
    data*: RandomValueBounds
  SmeltItemFunction* = ref object of LootItemFunction
  TradeItem* = object
    id*: int32
    aux*: int32
    minCount*: int32
    maxCount*: int32
    functions*: seq[LootItemFunction]
  Trade* = object
    maxUses*: int32
    rewardExp*: bool
    wants*: seq[TradeItem]
    gives*: seq[TradeItem]
  TradeTables* = object
    tables*: HashMap[string, TradeTable]
  Agent* = ref object of Mob
    moveDirection*: Vec3
    swingAnimationTick*: int32
    swingAnimationDuration*: int32
    selectedSlot*: int32
    carriedItem*: ItemInstance
    createEventFired*: bool
    hovering*: bool
    renderData*: AgentRenderData
  Bat* = ref object of Mob
    unkf98*: bool
    unkf9c*: array[3, int32]
  Blaze* = ref object of Monster
    allowedHeightOffset*: float32
    nextHeightOffsetChangeTick*: int32
  BoatPaddle* = object
    unk0*: int32
    lastTick*: int32
    unk8*: float32
    rowingTime*: float32
    force*: float32
  Boat* = ref object of Entity
    unkce4*: bool
    customName*: string
    interpolator*: MovementInterpolator
    paddles*: array[2, BoatPaddle]
    outOfControlTicks*: int32
    unkd30*: float32
    unkd34*: float32
    bobTime*: float64
  Spider* = ref object of Monster
  CaveSpider* = ref object of Spider
  Chicken* = ref object of Animal
    flap*: float32
    oFlap*: float32
    flapSpeed*: float32
    oFlapSpeed*: float32
    flapping*: float32
  Cow* = ref object of Animal
    unkf98*: int32
  Creeper* = ref object of Monster
  DragonFireball* = ref object of Fireball
  EnderCrystal* = ref object of Entity
    time*: int32
  EnderDragon* = ref object of Monster
    oFlapTime*: float32
    flapTime*: float32
    path*: Path
    positions*: array[64, array[3, float32]]
    posPointer*: int32
    parts*: array[8, ptr AABB]
    inWall*: bool
    growlTime*: int32
    sittingDamageReceived*: int32
    turnSpeed*: float32
    targetPos*: Vec3
    flameCount*: int32
    dying*: bool
    nodes*: seq[Node]
    nodeAdjacency*: seq[int32]
    openSet*: BinaryHeap
    nearestCrystal*: EntityUniqueID
    dragonFight*: ptr EndDragonFight
  EnderMan* = ref object of Monster
    unkfa0*: bool
  Endermite* = ref object of Monster
    lifetime*: int32
  EvocationFang* = ref object of Entity
    unkce4*: bool
  EvocationIllager* = ref object of HumanoidMonster
  ExperiencePotion* = ref object of Throwable
  EyeOfEnder* = ref object of Entity
    unkce4*: array[3, float32]
    unkcf0*: bool
    unkcf4*: int32
    unkcf8*: array[3, float32]
  FishingHook* = ref object of Entity
    unkce4*: float32
    unkce8*: float32
    unkcec*: int32
    unkcf0*: bool
    unkcf1*: bool
    unkcf2*: bool
    unkcf4*: int32
    unkcf8*: int32
    unkcfc*: int32
    unkd00*: float32
    unkd04*: int32
    unkd08*: int32
    unkd0c*: int32
    unkd10*: int32
    unkd14*: int32
    fishSpeed*: int32
    lerpSteps*: int32
    lerpPos*: Vec3
    lerpMotion*: Vec3
    lerpRot*: Vec2
    unkd40*: float64
  EntityEvent* = distinct int32
  EntityInitializationMethod* = distinct int32
  HorseFlags* = distinct int32
  Profession* = distinct int32
  Side* {.pure.} = enum
    Left = 0
    Right = 1
  SkeletonSkeletonType* {.pure.} = enum
    Normal = 0
    Wither = 1
    Stray = 2
  ZombieZombieType* {.pure.} = enum
    Normal = 0
    Villager = 1
    Husk = 2
    Pigman = 3
  Ghast* = ref object of Mob
    target*: TempEPtr[Player]
    unkfb0*: Vec3
    unkfbc*: int32
    unkfc0*: int32
    unkfc4*: int32
    explosionPower*: int32
  Guardian* = ref object of Monster
    attackSound*: string
    unkfa4*: float32
    unkfa8*: int32
    unkfac*: int32
    unkfb0*: int32
    unkfb4*: array[3, int32]
    tailAnim*: float32
    tailAnimO*: float32
    unkfc8*: float32
    spikesAnim*: float32
    spikesAnimO*: float32
    unkfd4*: int32
    guardianAttackTime*: int32
    touchedGround*: bool
    unkfe0*: EntityUniqueID
    elderGhost*: bool
    attackLoopSound*: uint64
    eyeTarget*: EntityUniqueID
  Horse* = ref object of Animal
    unkf98*: string
    unkf9c*: string
    unkfa0*: string
    unkfa4*: string
    hasReproduced*: bool
    eatAnim*: float32
    eatAnimO*: float32
    standAnim*: float32
    standAnimO*: float32
    mouthAnim*: float32
    mouthAnimO*: float32
    unkfc4*: int32
    mouthCounter*: int32
    standCounter*: int32
    unkfd0*: int32
    unkfd4*: int32
    tailCounter*: int32
  IronGolem* = ref object of Mob
    villageUpdateInterval*: int32
    golemVillage*: WeakRef[Village]
    attackAnimationTick*: int32
    offerFlowerTick*: int32
  LargeFireball* = ref object of Fireball
    explosionPower*: int32
  Slime* = ref object of Monster
    targetSquish*: float32
    unkfa4*: int32
    squish*: float32
    oldSquish*: float32
  LavaSlime* = ref object of Slime
  Llama* = ref object of Animal
  LlamaSpit* = ref object of Entity
    unkce4*: int32
    unkce8*: int32
    interpolator*: MovementInterpolator
  Minecart* = ref object of Entity
    flipped*: bool
    customName*: string
    interpolator*: MovementInterpolator
    unkd04*: int32
    baseLoopingSound*: uint64
    ridingLoopingSound*: uint64
    unkd18*: float32
  MinecartChest* = ref object of Minecart
  MinecartCommandBlock* = ref object of Minecart
  MinecartHopper* = ref object of Minecart
    unkd1c*: BlockPos
  MinecartRideable* = ref object of Minecart
  MinecartTNT* = ref object of Minecart
  MushroomCow* = ref object of Cow
  Npc* = ref object of Mob
    unkf98*: bool
  Ocelot* = ref object of Animal
  Pig* = ref object of Animal
  Zombie* = ref object of HumanoidMonster
  PigZombie* = ref object of Zombie
    angerTime*: int32
    playAngrySoundIn*: int32
    stunnedTime*: int32
  PolarBear* = ref object of Animal
    standAnimO*: float32
    standAnim*: float32
  Rabbit* = ref object of Animal
    moreCarrotTicks*: int32
    carrotsEaten*: int32
  Sheep* = ref object of Animal
    eatAnimationTick*: int32
  Shulker* = ref object of Mob
    unkf98*: int32
    oldPeekAmount*: float32
    peekAmount*: float32
    oldAttachPosition*: BlockPos
    unkfb0*: bool
    unkfb1*: bool
    clientSideTeleportInterpolation*: int32
  ShulkerBullet* = ref object of Entity
  Silverfish* = ref object of Monster
  Skeleton* = ref object of HumanoidMonster
    witherParent* {.cursor.}: WitherBoss
  SmallFireball* = ref object of Fireball
  Snowball* = ref object of Throwable
  SnowGolem* = ref object of Mob
  Squid* = ref object of Mob
    unkf98*: float32
    squidSpeed*: float32
    unkfa0*: float32
    xBodyRot*: float32
    xBodyRotO*: float32
    zBodyRot*: float32
    zBodyRotO*: float32
    tx*: float32
    ty*: float32
    tz*: float32
    unkfc0*: float32
    unkfc4*: float32
    tentacleAngle*: float32
    oldTentacleAngle*: float32
  ThrownEgg* = ref object of Throwable
  ThrownEnderpearl* = ref object of Throwable
  ThrownPotion* = ref object of Throwable
  TripodCamera* = ref object of Mob
    owner*: TempEPtr[Player]
    activated*: bool
    countdown*: int32
  Vex* = ref object of Monster
  Villager* = ref object of Mob
    unkf98*: float32
    villageUpdateInterval*: int32
    chasing*: bool
    willingToBreed*: bool
    rewardPlayersInVillage*: bool
  VindicationIllager* = ref object of HumanoidMonster
  Witch* = ref object of HumanoidMonster
    usingTime*: int32
  WitherBoss* = ref object of Monster
    unkfa0*: int32
    unkfa4*: array[3, int32]
    headRots*: array[3, Vec2]
    oldHeadRots*: array[3, Vec2]
    unkfe0*: array[6, int32]
    unkff8*: int32
    unkffc*: int32
    phase*: int32
    unk1004*: bool
    unk1005*: bool
    unk1008*: float32
    unk100c*: float32
    unk1010*: float32
    unk1014*: int32
    unk1018*: int32
    unk101c*: int32
    unk1020*: int32
    unk1024*: int32
    unk1028*: int32
    unk102c*: int32
    unk1030*: float32
    overlayAlpha*: float32
    unk1038*: int32
    unk103c*: int32
    wantsMove*: bool
    isPathing*: bool
    unk1044*: int32
    skeletonCount*: int32
    unk104c*: int32
    deathTicks*: int32
    unk1054*: int32
    unk1058*: int32
    unk105c*: int32
    shotDelay*: int32
    unk1064*: int32
    unk1068*: float32
    unk106c*: bool
    swell*: float32
    oldSwell*: float32
    unk1078*: int32
    deathSource*: EntityDamageSource
  WitherSkull* = ref object of Fireball
    unkd18*: int32
  Wolf* = ref object of Animal
    shakeAnim*: float32
    shakeAnimO*: float32
    interestedAngle*: float32
    interestedAngleO*: float32
    wet*: bool
    shaking*: bool
  ZombieVillager* = ref object of Zombie
    unkfa0*: int32
    spawnedFromVillage*: bool
  BaseCircuitComponent* = ref object of RootObj
    sources*: CircuitComponentList
    isFirstTime*: bool
    needsUpdate*: bool
    chunkPos*: BlockPos
    shouldEvaluate*: bool
    strength*: int32
    direction*: int8
    unk29*: bool
  BaseRailTransporter* = ref object of BaseCircuitComponent
    railType*: int32
  ProducerComponent* = ref object of BaseCircuitComponent
    attachedAllowed*: bool
    nextStrength*: int32
    stopPower*: bool
  CapacitorComponent* = ref object of ProducerComponent
  CircuitSceneGraph* = object
    allComponents*: HashMap[BlockPos, BaseCircuitComponent]
    activeComponents*: CircuitComponentList
    activeComponentsPerChunk*: HashMap[BlockPos, CircuitComponentList]
    powerAssociationMap*: HashMap[BlockPos, CircuitComponentList]
    pendingAdds*: HashMap[BlockPos, CircuitSceneGraphPendingEntry]
    pendingUpdates*: HashMap[BlockPos, CircuitSceneGraphPendingEntry]
    pendingRemoves*: seq[CircuitSceneGraphPendingEntry]
  CircuitSceneGraphPendingEntry* = object
    rawComponentPtr* {.cursor.}: BaseCircuitComponent
    component*: BaseCircuitComponent
    pos*: BlockPos
  CircuitSystem* = object
    lockGraph*: bool
    sceneGraph*: CircuitSceneGraph
    unka8*: seq[pointer]
    hasBeenEvaluated*: bool
  ComparatorCapacitor* = ref object of CapacitorComponent
    rearAnalogStrength*: int32
    sideAnalogStrengthRight*: int32
    sideAnalogStrengthLeft*: int32
    oldStrength*: int32
    mode*: ComparatorCapacitorMode
    rearStrength*: int32
    sideStrengths*: int32
    sideComponents*: CircuitComponentList
  ConsumerComponent* = ref object of BaseCircuitComponent
    secondaryPowered*: bool
    propagatePower*: bool
    promotedToProducer*: bool
    acceptHalfPulse*: bool
  CircuitComponentListItem* = object
    component* {.cursor.}: BaseCircuitComponent
    dampening*: int32
    pos*: BlockPos
    direction*: int8
    directlyPowered*: bool
    data*: int32
  CircuitComponentList* = object
    components*: seq[CircuitComponentListItem]
  CircuitTrackingInfoEntry* = object
    component*: BaseCircuitComponent
    pos*: BlockPos
    direction*: int8
    typeId*: uint64
  CircuitTrackingInfo* = object
    current*: CircuitTrackingInfoEntry
    power*: CircuitTrackingInfoEntry
    nearest*: CircuitTrackingInfoEntry
    secondNearest*: CircuitTrackingInfoEntry
    dampening*: int32
    directlyPowered*: bool
    data*: int32
  ComparatorCapacitorMode* {.size: 4.} = enum
    ccmCompare = 0
    ccmSubtract = 1
  RepeaterCapacitorStates* {.size: 4.} = enum
    rcsOff = 0
    rcsOn = 1
    rcsOffLocked = 2
    rcsOnLocked = 3
  PistonConsumer* = ref object of ConsumerComponent
    blockedFace*: int8
  PoweredBlockComponent* = ref object of BaseCircuitComponent
    promotedToProducer*: bool
    allowAsPowerSource*: bool
  PulseCapacitor* = ref object of CapacitorComponent
    powered*: bool
    newPowered*: bool
  Redstone* = object
  RedstoneTorchCapacitor* = ref object of CapacitorComponent
    nextOrder* {.cursor.}: RedstoneTorchCapacitor
    selfPowerCount*: int32
    on*: bool
    halfFrame*: bool
    changed*: bool
    nextOn*: bool
    nextHalfFrame*: bool
    nextChanged*: bool
  RepeaterCapacitor* = ref object of CapacitorComponent
    onStates*: array[5, RepeaterCapacitorStates]
    insertDelay*: int32
    powered*: bool
    nextPower*: bool
    locked*: bool
    pulseCount*: int32
    pulse*: bool
    nextPulse*: bool
    sideComponents*: CircuitComponentList
  TransporterComponent* = ref object of BaseCircuitComponent
    nextStrength*: int32
  DBStorageOptions* = ref object
    options*: LeveldbOptions
    read*: LeveldbReadOptions
    write*: LeveldbWriteOptions
  DBStorageAppListener* = ref object of AppPlatformListener
    owner* {.cursor.}: DBStorage
  LevelStorage* = ref object of RootObj
  DBStorage* = ref object of LevelStorage
    platformListener*: AppPlatformListener
    env*: BackupProxyEnv
    encryptedEnv*: EncryptedProxyEnv
    cache*: LeveldbCache
    filterPolicy*: LeveldbFilterPolicy
    compressor*: LeveldbCompressor
    options*: DBStorageOptions
    db*: LeveldbDB
    state*: LevelStorageState
    levelId*: string
    fullPath*: string
    readBuffer*: string
    dbPath*: string
    unk40*: bool
    pendingPlayerWrites*: Table[string, ref string]
  EntityLegacySaveConverter* = object
  ExternalFileLevelStorage* = object
  LevelStorageSource* = ref object of RootObj
  ExternalFileLevelStorageSource* = ref object of LevelStorageSource
    filePathManager*: ptr FilePathManager
  ExternalServer* = object
    ipFuture*: StdFutureState[string]
    id*: int32
    port*: int32
    protocol*: int32
    players*: int32
    maxPlayers*: int32
    name*: string
    title*: string
    version*: string
    address*: string
  ExternalServerFile* = object
    servers*: HashMap[int32, ref ExternalServer]
    path*: string
  HydrateResponse* = object
  KeyValueEntry* = object
    key*: string
    start*: int32
    stop*: int32
  KeyValueInput* = object
    entries*: seq[KeyValueEntry]
    buffer*: string
  LevelDbStatus* = object
    failed*: bool
    code*: int8
    text*: string
  LevelStorageState* = object
    code*: int32
    message*: string
  ExternalServerInfo* = object
    port*: int32
    address*: string
    name*: string
  ThirdPartyInfo* = object
    unk0*: string
    creatorId*: string
    whitelistUrl*: string
    xblRequired*: bool
  ProgressListener* = object
  SearchResponse* = object
  WorldInfoStatus* = distinct int32
  WorldInfoType* = distinct int32
  WorldInfo* {.pure, inheritable.} = object
    worldType*: WorldInfoType
    status*: WorldInfoStatus
  LocalWorldInfo* = object of WorldInfo
    screenshotTexture*: string
    filesize*: string
    worldName*: string
    date*: string
    gameType*: string
    localStorage*: bool
    cloudStorage*: bool
    dirty*: bool
    levelSummary*: LevelSummary
  NetworkWorldInfo* = object of WorldInfo
    playerCount*: string
    ownerName*: string
    worldName*: string
    gameType*: string
    version*: string
    externalServer*: ExternalServer
    remoteServer*: PingedCompatibleServer
    friendGame*: array[0x40, uint8]
    thirdPartyInfo*: ThirdPartyInfo
  ThirdPartyServer* = object
    productId*: string
    creatorId*: string
    titles*: HashMap[string, string]
    descriptions*: HashMap[string, string]
    url*: string
    port*: uint16
    whitelistUrl*: string
    xblRequired*: bool
    isReady*: bool
    imagePath*: string
  ThirdPartyServerRepository* = object
    unk0*: array[12, uint8]
    registered*: SortedMap[string, ThirdPartyInfo]
    fetched*: bool
    unk28*: pointer
    unk2c*: pointer
    servers*: seq[ThirdPartyServer]
  BlockPatternBuilder* = ref object
    region*: BlockSource
    pattern*: seq[string]
    entries*: SortedMap[int8, PatternEntry]
    readyForMatch*: bool
    numRows*: int32
    numCols*: int32
  StructurePiece* = ref object of RootObj
    boundingBox*: BoundingBox
    orientation*: int32
    genDepth*: int32
  VillagePiece* = ref object of StructurePiece
    horizPos*: int32
    villagerCount*: int32
    isDesert*: bool
    isSavannah*: bool
    isTaiga*: bool
    isAbandoned*: bool
    selector* {.cursor.}: BlockSelector
  BookHouse* = ref object of VillagePiece
  ScatteredFeaturePiece* = ref object of StructurePiece
    width*: int32
    height*: int32
    depth*: int32
    heightPosition*: int32
  DesertPyramidPiece* = ref object of ScatteredFeaturePiece
    hasPlacedChest*: array[4, bool]
  DoubleFarmland* = ref object of VillagePiece
    cropA*: BlockID
    cropB*: BlockID
    cropC*: BlockID
    cropD*: BlockID
  LargeFeature* = ref object of RootObj
    radius*: int32
  StructureFeature* = ref object of LargeFeature
    cachedStructures*: HashMap[ChunkPos, StructureStart]
    cacheMutex*: uint32
  EndCityFeature* = ref object of StructureFeature
    levelSource* {.cursor.}: TheEndRandomLevelSource
  EndCityPieces* = object
  TemplateStructurePiece* = ref object of StructurePiece
    tmpl* {.cursor.}: StructureTemplate
    settings*: StructureSettings
    templatePosition*: BlockPos
  EndCityPiecesEndCityPiece* = ref object of TemplateStructurePiece
    manager*: ptr StructureManager
    templateName*: string
    rotation*: Rotation
    overwrite*: bool
    sentries*: seq[BlockPos]
  EndCityPiecesSectionGenerator* = ref object of RootObj
  EndCityPiecesFatTowerGenerator* = ref object of EndCityPiecesSectionGenerator
  EndCityPiecesHouseTowerGenerator* = ref object of EndCityPiecesSectionGenerator
  EndCityPiecesTowerBridgeGenerator* = ref object of EndCityPiecesSectionGenerator
    shipCreated*: bool
  EndCityPiecesTowerGenerator* = ref object of EndCityPiecesSectionGenerator
  StructureStart* = ref object of RootObj
    boundingBox*: BoundingBox
    chunkX*: int32
    chunkZ*: int32
    pieces*: seq[StructurePiece]
  EndCityStart* = ref object of StructureStart
    valid*: bool
  EndDragonFight* = object
    region*: BlockSource
    gateways*: seq[int32]
    exitPortalPattern*: BlockPatternBuilder
    crystalsAlive*: int32
    unk18*: int32
    unk1c*: int32
    ticksSincePlayerScan*: int32
    dragonKilled*: bool
    previouslyKilled*: bool
    unk26*: bool
    dragonUUID*: EntityUniqueID
    portalLocation*: BlockPos
    unk3c*: BlockPos
    respawnStage*: RespawnAnimation
    respawnTime*: int32
    respawnCrystals*: seq[EntityUniqueID]
  EndPortalShape* = object
    region*: BlockSource
    rightDir*: int32
    unk08*: int32
    leftDir*: int32
    bottomLeft*: BlockPos
    origin*: BlockPos
    frameDirection*: int32
  Farmland* = ref object of VillagePiece
    cropA*: BlockID
    cropB*: BlockID
  MonumentRoomFitter* = ref object of RootObj
  FitDoubleXRoom* = ref object of MonumentRoomFitter
  FitDoubleXYRoom* = ref object of MonumentRoomFitter
  FitDoubleYRoom* = ref object of MonumentRoomFitter
  FitDoubleYZRoom* = ref object of MonumentRoomFitter
  FitDoubleZRoom* = ref object of MonumentRoomFitter
  FitSimpleRoom* = ref object of MonumentRoomFitter
  FitSimpleTopRoom* = ref object of MonumentRoomFitter
  BuildMatch* = object
    matched*: bool
    forward*: int8
    up*: int8
    numRows*: int32
    numCols*: int32
    row*: int32
    col*: int32
    pos*: BlockPos
    center*: Vec3
  EndCityPiecesSectionType* = distinct int32
  GridPos* = object
    x*: int32
    z*: int32
  Mirror* {.size: 4.} = enum
    mirrorNone = 0
    mirrorZ = 1
    mirrorX = 2
  PieceWeight* = object
    name*: string
    weight*: int32
    placeCount*: int32
    maxPlaceCount*: int32
    minDepth*: int32
    allowInRow*: bool
  RespawnAnimation* = distinct int32
  Rotation* {.size: 2.} = enum
    rotNone = 0
    rot90 = 1
    rot180 = 2
    rot270 = 3
  StrongholdFeatureStrongholdResult* = object
    found*: bool
    pos*: ChunkPos
  StrongholdPieceSmallDoorType* = distinct int32
  StructurePieceType* {.size: 4.} = enum
    sptNone = 0x0
    sptDesertPyramidPiece = 0x44535254
    sptEndCityPiecesEndCityPiece = 0x45435450
    sptIgloo = 0x49474c4f
    sptJunglePyramidPiece = 0x4a4e474c
    sptMineshaftCorridor = 0x4d53434f
    sptMineshaftCrossing = 0x4d534352
    sptMineshaftRoom = 0x4d53524d
    sptMineshaftStairs = 0x4d535354
    sptNBBridgeCrossing = 0x4e424352
    sptNBBridgeEndFiller = 0x4e424546
    sptNBMonsterThrone = 0x4e424d54
    sptNBRoomCrossing = 0x4e425243
    sptNBStartPiece = 0x4e425350
    sptNBStairsRoom = 0x4e425352
    sptNBBridgeStraight = 0x4e425354
    sptNBCastleCorridorTBalconyPiece = 0x4e434241
    sptNBCastleSmallCorridorCrossingPiece = 0x4e434343
    sptNBCastleEntrance = 0x4e43454e
    sptNBCastleSmallCorridorLeftTurnPiece = 0x4e434c54
    sptNBCastleSmallCorridorRightTurnPiece = 0x4e435254
    sptNBCastleSmallCorridorPiece = 0x4e435343
    sptNBCastleStalkRoom = 0x4e435352
    sptNBCastleCorridorStairsPiece = 0x4e435354
    sptOceanMonumentDoubleXRoom = 0x4f4d3258
    sptOceanMonumentDoubleYRoom = 0x4f4d3259
    sptOceanMonumentDoubleZRoom = 0x4f4d325a
    sptMonumentBuilding = 0x4f4d4255
    sptOceanMonumentCoreRoom = 0x4f4d4352
    sptOceanMonumentEntryRoom = 0x4f4d4552
    sptOceanMonumentPenthouse = 0x4f4d5048
    sptOceanMonumentSimpleRoom = 0x4f4d5352
    sptOceanMonumentSimpleTopRoom = 0x4f4d5452
    sptOceanMonumentWingRoom = 0x4f4d5752
    sptOceanMonumentDoubleXYRoom = 0x4f4d5859
    sptOceanMonumentDoubleYZRoom = 0x4f4d595a
    sptSHFiveCrossing = 0x53483543
    sptSHChestCorridor = 0x53484348
    sptSHFillerCorridor = 0x53484649
    sptSHLibrary = 0x53484c49
    sptSHLeftTurn = 0x53484c54
    sptSHPrisonHall = 0x53485048
    sptSHPortalRoom = 0x53485052
    sptSHRoomCrossing = 0x53485243
    sptSHRightTurn = 0x53485254
    sptSHStairsDown = 0x53485344
    sptSHStraight = 0x53485354
    sptTwoRoomHouse = 0x56493252
    sptBookHouse = 0x56494248
    sptDoubleFarmland = 0x56494446
    sptFarmland = 0x5649464c
    sptSmallHut = 0x56494854
    sptLightPost = 0x56494c50
    sptPigHouse = 0x56495047
    sptSimpleHouse = 0x56495348
    sptSmithy = 0x5649534d
    sptStartPiece = 0x56495350
    sptStraightRoad = 0x56495352
    sptSmallTemple = 0x56495354
    sptWell = 0x56495745
    sptWoodlandMansionPiecesWoodlandMansionPiece = 0x574c4d50
    sptSwamplandHut = 0x57544348
  WoodlandMansionPiecesPlacementData* = object
    rotation*: Rotation
    position*: BlockPos
    wallType*: string
  Igloo* = ref object of ScatteredFeaturePiece
    settings*: StructureSettings
    labPos*: BlockPos
    villagerPos*: Vec3
    zombieVillagerPos*: Vec3
  JunglePyramidPiece* = ref object of ScatteredFeaturePiece
    placedFlags*: array[4, bool]
  LightPost* = ref object of VillagePiece
  MineshaftPiece* = ref object of StructurePiece
    data*: MineshaftData
  MineshaftCorridor* = ref object of MineshaftPiece
    hasRails*: bool
    spiderCorridor*: bool
    hasPlacedSpider*: bool
    numSections*: int32
  MineshaftCrossing* = ref object of MineshaftPiece
    direction*: int32
    isTwoFloored*: bool
  MineshaftData* = object
    plankId*: BlockID
    plankData*: uint8
    fenceId*: BlockID
    fenceData*: uint8
    unk04*: float32
  MineshaftFeature* = ref object of StructureFeature
  MineshaftRoom* = ref object of MineshaftPiece
    childEntranceBoxes*: seq[BoundingBox]
  MineshaftStairs* = ref object of MineshaftPiece
  MineshaftStart* = ref object of StructureStart
  OceanMonumentPiece* = ref object of StructurePiece
    unk24*: bool
    roomDefinition*: RoomDefinition
  MonumentBuilding* = ref object of OceanMonumentPiece
    childPieces*: seq[OceanMonumentPiece]
    grid*: seq[RoomDefinition]
    sourceRoom*: RoomDefinition
    coreRoom*: RoomDefinition
  NetherBridgePiece* = ref object of StructurePiece
  NBBridgeCrossing* = ref object of NetherBridgePiece
  NBBridgeEndFiller* = ref object of NetherBridgePiece
    selfSeed*: int32
  NBBridgeStraight* = ref object of NetherBridgePiece
  NBCastleCorridorStairsPiece* = ref object of NetherBridgePiece
  NBCastleCorridorTBalconyPiece* = ref object of NetherBridgePiece
  NBCastleEntrance* = ref object of NetherBridgePiece
  NBCastleSmallCorridorCrossingPiece* = ref object of NetherBridgePiece
  NBCastleSmallCorridorLeftTurnPiece* = ref object of NetherBridgePiece
    isNeedingChest*: bool
  NBCastleSmallCorridorPiece* = ref object of NetherBridgePiece
  NBCastleSmallCorridorRightTurnPiece* = ref object of NetherBridgePiece
    isNeedingChest*: bool
  NBCastleStalkRoom* = ref object of NetherBridgePiece
  NBMonsterThrone* = ref object of NetherBridgePiece
    hasPlacedMobSpawner*: bool
  NBRoomCrossing* = ref object of NetherBridgePiece
  NBStairsRoom* = ref object of NetherBridgePiece
  NBStartPiece* = ref object of NBBridgeCrossing
    lastPlaced*: string
    bridgeWeights*: seq[PieceWeight]
    castleWeights*: seq[PieceWeight]
    pendingChildren*: seq[Unowned[StructurePiece]]
  NetherBridgeFeature* = ref object of StructureFeature
    mutex*: uint32
    bridgeEnemies*: seq[MobSpawnerData]
  NetherBridgeStart* = ref object of StructureStart
  OceanMonumentCoreRoom* = ref object of OceanMonumentPiece
  OceanMonumentDoubleXRoom* = ref object of OceanMonumentPiece
  OceanMonumentDoubleXYRoom* = ref object of OceanMonumentPiece
  OceanMonumentDoubleYRoom* = ref object of OceanMonumentPiece
  OceanMonumentDoubleYZRoom* = ref object of OceanMonumentPiece
  OceanMonumentDoubleZRoom* = ref object of OceanMonumentPiece
  OceanMonumentEntryRoom* = ref object of OceanMonumentPiece
  OceanMonumentFeature* = ref object of StructureFeature
    spacing*: int32
    minSeparation*: int32
    oceanBiomes*: seq[int32]
    deepBiomes*: seq[int32]
    monumentEnemies*: seq[MobSpawnerData]
  OceanMonumentPenthouse* = ref object of OceanMonumentPiece
    unk30*: bool
  OceanMonumentSimpleRoom* = ref object of OceanMonumentPiece
    mainDesign*: int32
  OceanMonumentSimpleTopRoom* = ref object of OceanMonumentPiece
  OceanMonumentStart* = ref object of StructureStart
    isCreated*: bool
  OceanMonumentWingRoom* = ref object of OceanMonumentPiece
    mainDesign*: int32
    unk34*: bool
    isRightWing*: bool
  PatternEntry* = object
    blockId*: BlockID
    predicate*: proc (a0: BlockSource, a1: BlockPos, a2: BlockID): bool {.closure, raises: [].}
  PigHouse* = ref object of VillagePiece
  PortalForcer* = ref object of SavedData
    level* {.cursor.}: Level
    random*: Random
    portalRecords*: array[3, HashSetStd[PortalRecord]]
  PortalRecord* = object
    pos*: BlockPos
    span*: int8
    xa*: int8
    za*: int8
  PortalShape* = object
    region*: BlockSource
    axis*: int32
    rightDir*: int32
    leftDir*: int32
    numPortalBlocks*: int32
    bottomLeft*: BlockPos
    hasBottomLeft*: bool
    height*: int32
    width*: int32
  RandomScatteredLargeFeature* = ref object of StructureFeature
    allowedBiomes*: seq[int32]
    spacing*: int32
    minSeparation*: int32
    enemies*: seq[MobSpawnerData]
    swampHutEnemies*: seq[MobSpawnerData]
  RoomDefinition* = ref object of RootObj
    unk0*: int32
    unk4*: int32
    index*: int32
    connections*: seq[RoomDefinition]
    hasOpening*: seq[bool]
    unk2c*: bool
    unk2d*: bool
    unk30*: int32
  ScatteredFeatureStart* = ref object of StructureStart
  StrongholdPiece* = ref object of StructurePiece
    entryDoor*: StrongholdPieceSmallDoorType
  SHChestCorridor* = ref object of StrongholdPiece
    hasPlacedChest*: bool
  SHFillerCorridor* = ref object of StrongholdPiece
    steps*: int32
  SHFiveCrossing* = ref object of StrongholdPiece
    leftHigh*: bool
    leftLow*: bool
    rightHigh*: bool
    rightLow*: bool
  SHLeftTurn* = ref object of StrongholdPiece
  SHLibrary* = ref object of StrongholdPiece
    isTall*: bool
  SHPortalRoom* = ref object of StrongholdPiece
    hasPlacedMobSpawner*: bool
  SHPrisonHall* = ref object of StrongholdPiece
  SHRightTurn* = ref object of StrongholdPiece
  SHRoomCrossing* = ref object of StrongholdPiece
    roomType*: int32
  SHStairsDown* = ref object of StrongholdPiece
    isSource*: bool
  SHStartPiece* = ref object of SHStairsDown
    pendingChildren*: seq[Unowned[StructurePiece]]
    portalRoom* {.cursor.}: SHPortalRoom
    imposedPiece*: string
    lastPlaced*: string
    pieceWeights*: seq[PieceWeight]
  SHStraight* = ref object of StrongholdPiece
    leftChild*: bool
    rightChild*: bool
  SHStraightStairsDown* = ref object of StrongholdPiece
  SimpleHouse* = ref object of VillagePiece
    hasTerrace*: bool
  SmallHut* = ref object of VillagePiece
    isTall*: bool
    tablePosition*: int32
  SmallTemple* = ref object of VillagePiece
  Smithy* = ref object of VillagePiece
    hasMadeChest*: bool
  Well* = ref object of VillagePiece
  StartPiece* = ref object of Well
    lastPlaced*: string
    pendingHouses*: seq[Unowned[StructurePiece]]
    pendingRoads*: seq[Unowned[StructurePiece]]
    size*: int32
    pieceWeights*: seq[PieceWeight]
    biomeSource* {.cursor.}: BiomeSource
  StraightRoad* = ref object of VillagePiece
    length*: int32
  StrongholdFeature* = ref object of StructureFeature
    positionsGenerated*: bool
    strongholdPos*: array[3, ChunkPos]
    villageFeature* {.cursor.}: VillageFeature
    mutex*: uint32
    strongholdCount*: int32
    gridSize*: int32
    ringSpread*: int32
    minDistance*: int32
    unk5c*: float32
    unk60*: int32
  StrongholdStart* = ref object of StructureStart
    valid*: bool
  StructureBlockInfo* = object
    pos*: BlockPos
    tag*: CompoundTag
    blk*: FullBlock
  StructureEntityInfo* = object
    pos*: Vec3
    blockPos*: BlockPos
    tag*: CompoundTag
  StructureManager* = object
    mutex*: SharedMutex
    templates*: HashMap[string, StructureTemplate]
  StructurePieceFactory* = object
  StructureRecipes* = object
  StructureSettings* = object
    integrity*: float32
    seed*: uint32
    mirror*: Mirror
    rotation*: Rotation
    ignoreEntities*: bool
    ignoreStructureBlocks*: bool
    ignoreBlock* {.cursor.}: Block
    chunkPos*: ChunkPos
    boundingBox*: BoundingBox
  StructureTemplate* = ref object of RootObj
    author*: string
    size*: BlockPos
    palette*: BlockPalette
    blocks*: seq[StructureBlockInfo]
    entities*: seq[StructureEntityInfo]
  SwamplandHut* = ref object of ScatteredFeaturePiece
    spawnedWitch*: bool
  TwoRoomHouse* = ref object of VillagePiece
    unk34*: bool
  VillageFeature* = ref object of StructureFeature
    allowedBiomes*: seq[int32]
    spacing*: int32
    minSeparation*: int32
  VillageStart* = ref object of StructureStart
    valid*: bool
  WoodlandMansionFeature* = ref object of StructureFeature
    spacing*: int32
    separation*: int32
    allowedBiomes*: seq[int32]
    levelSource* {.cursor.}: RandomLevelSource
  WoodlandMansionPieces* = object
  WoodlandMansionPiecesFloorRoomCollection* = ref object of RootObj
  WoodlandMansionPiecesFirstFloorRoomCollection* = ref object of WoodlandMansionPiecesFloorRoomCollection
  WoodlandMansionPiecesMansionGrid* = object
    baseGrid*: WoodlandMansionPiecesSimpleGrid
    thirdFloorGrid*: WoodlandMansionPiecesSimpleGrid
    floorRooms*: seq[WoodlandMansionPiecesSimpleGrid]
    entranceX*: int32
    entranceY*: int32
    random*: ptr Random
  WoodlandMansionPiecesMansionPiecePlacer* = object
    manager*: ptr StructureManager
    random*: ptr Random
    startX*: int32
    startY*: int32
  WoodlandMansionPiecesSecondFloorRoomCollection* = ref object of WoodlandMansionPiecesFloorRoomCollection
  WoodlandMansionPiecesSimpleGrid* = ref object of RootObj
    data*: seq[seq[int32]]
    width*: int32
    height*: int32
    valueIfOutside*: int32
  WoodlandMansionPiecesThirdFloorRoomCollection* = ref object of WoodlandMansionPiecesSecondFloorRoomCollection
  WoodlandMansionPiecesWoodlandMansionPiece* = ref object of TemplateStructurePiece
    manager*: ptr StructureManager
    templateName*: string
    rotation*: Rotation
    mirror*: Mirror
    position*: BlockPos
    warriors*: seq[BlockPos]
    mages*: seq[BlockPos]
  WoodlandMansionStart* = ref object of StructureStart
    valid*: bool
    rotation*: Rotation
    position*: BlockPos
  Abilities* = object
    permissions*: ptr PermissionsHandler
    abilities*: HashMap[string, Ability]
  AbilityType* {.pure, size: 1.} = enum
    Invalid = 0
    Bool = 1
    Float = 2
  AbilityValue* {.union.} = object
    boolVal*: bool
    floatVal*: float32
  Ability* = object
    kind*: AbilityType
    value*: AbilityValue
    options*: AbilityOptions
  AdventureSettings* = object
    noPvM*: bool
    noMvP*: bool
    immutableWorld*: bool
    showNameTags*: bool
    autoJump*: bool
  BaseMobSpawner* = ref object of RootObj
    spawnDelay*: int32
    spin*: float32
    oSpin*: float32
    entityTypeId*: EntityType
    spawnPotentials*: seq[SpawnData]
    nextSpawnData*: SpawnData
    minSpawnDelay*: int32
    maxSpawnDelay*: int32
    spawnCount*: int32
    displayEntity*: Entity
    maxNearbyEntities*: int32
    requiredPlayerRange*: int32
    spawnRange*: int32
    displayEntityWidth*: float32
    displayEntityHeight*: float32
    displayEntityScale*: float32
  BlockID* = object
    value*: uint8
  BlockPalette* = object
    blocks*: HashMap[int32, FullBlock]
  BlockPlacementProcessor* = object
    chance*: float32
    random*: Random
  BlockQueue* = object
    positions*: array[4096, BlockPos]
    size*: int32
    indexCount*: int32
  BlockQueueIterator* = object
    index*: int32
    queue*: ptr BlockQueue
  BlockSource* = ref object of RootObj
    ownerThread*: uint32
    allowUnpopulatedChunks*: bool
    publicSource*: bool
    level* {.cursor.}: Level
    chunkSource* {.cursor.}: ChunkSource
    dimension* {.cursor.}: Dimension
    maxHeight*: int16
    placeChunkPos*: BlockPos
    listeners*: seq[Unowned[BlockSourceListener]]
    lastChunk* {.cursor.}: LevelChunk
    tickQueue*: ptr BlockTickingQueue
    defaultBrightness*: BrightnessPair
    tempEntityList*: seq[Unowned[Entity]]
    tempCubeList*: seq[AABB]
  BlockSourceListener* = ref object of RootObj
  BlockState* = object
    endBit*: uint32
    numBits*: uint32
    initialized*: bool
  BlockTickingQueue* = object
    owningChunk* {.cursor.}: LevelChunk
    currentTick*: Tick
    nextTickQueue*: BlockTickingQueueTickDataSet
    activeTickQueue*: BlockTickingQueueTickDataSet
    instaTick*: bool
    random*: Random
  BlockTickingQueueBlockTick* = object
    isRemoved*: bool
    data*: TickNextTickData
  ChunkRefCount* = object
    refCount*: int32
    chunk*: LevelChunk
  ChunkSource* = ref object of RootObj
    chunkSide*: int32
    level* {.cursor.}: Level
    dimension* {.cursor.}: Dimension
    parent* {.cursor.}: ChunkSource
    ownedParent*: ChunkSource
  ChunkGridArea* = object
    destroy*: proc (chunk: var LevelChunk) {.closure, raises: [].}
    generate*: proc (pos: Pos): LevelChunk {.closure, raises: [].}
    add*: proc (chunk: var LevelChunk) {.closure, raises: [].}
    bounds*: Bounds
    chunks*: seq[LevelChunk]
    newChunks*: seq[LevelChunk]
    circle*: bool
  ChunkViewSource* = ref object of ChunkSource
    loadMode*: ChunkSourceLoadMode
    area*: ChunkGridArea
  DBChunkStorageAppListener* = ref object of AppPlatformListener
    owner* {.cursor.}: DBChunkStorage
  DBChunkStorageMemoryTracker* = ref object of MemoryTracker
    owner* {.cursor.}: DBChunkStorage
  DBChunkStorage* = ref object of ChunkSource
    platformListener*: AppPlatformListener
    memoryTracker*: MemoryTracker
    storage* {.cursor.}: DBStorage
    bufferPool*: seq[ref LeveldbWriteBatch]
    pendingWrites*: seq[LevelChunk]
    liveChunksBeingSaved*: HashSetStd[ChunkPos]
    discardedWhileSaving*: HashMap[ChunkPos, LevelChunk]
    batch*: bool
    unk7c*: int32
  DefaultMobSpawner* = ref object of BaseMobSpawner
    owner* {.cursor.}: MobSpawnerBlockEntity
  DimensionSavedData* = ref object of SavedData
    owner* {.cursor.}: Dimension
  LevelListener* = ref object of BlockSourceListener
  Dimension* = ref object of LevelListener
    savedData*: DimensionSavedData
    level* {.cursor.}: Level
    seaLevel*: int16
    biomes*: ThreadLocal_BiomeSource
    blockSource*: BlockSource
    surfacePopCap*: array[5, float32]
    undergroundPopCap*: array[5, float32]
    defaultBrightness*: BrightnessPair
    id*: DimensionId
    ultraWarm*: bool
    ceiling*: bool
    hasSkylight*: bool
    skyDarken*: uint8
    height*: int16
    brightnessRamp*: array[16, float32]
    taskGroup*: TaskGroup
    chunkSource*: ChunkSource
    weather*: Weather
    seasons*: ptr Seasons
    circuitSystem*: ptr CircuitSystem
    circuitTickRate*: int32
    circuitTickCount*: int32
    entityIdMap*: HashMap[EntityUniqueID, Unowned[Entity]]
    limboEntities*: HashMap[ChunkPos, seq[CompoundTag]]
    withers*: SortedSet[EntityUniqueID]
    lightingManager*: ptr RuntimeLightingManager
  DirtyTicksCounter* = object
    totalTime*: int32
    lastChange*: int32
  EmptyChunkSource* = ref object of ChunkSource
  EndGatewayChunkSource* = ref object of ChunkViewSource
    entryPos*: BlockPos
    exitOrigin*: BlockPos
    radius*: int32
  Explosion* = object
    pos*: Vec3
    radius*: float32
    toBlow*: HashSetStd[BlockPos]
    fire*: bool
    breaking*: bool
    source*: Entity
    region*: BlockSource
    maxResistance*: float32
    random*: Random
    unka10*: bool
  FishReward* = ref object of RootObj
    weight*: int32
    item*: ItemInstance
    damage*: float32
    enchanted*: bool
  FishRewardMgr* = object
    trash*: seq[FishReward]
    treasure*: seq[FishReward]
    fish*: seq[FishReward]
  FullBlock* = object
    id*: BlockID
    data*: uint8
  AbilityOptions* = distinct uint8
  BlockTickingQueueTickDataSet* = object
    c*: seq[BlockTickingQueueBlockTick]
  BossEventListener* = object
    onBossEvent*: proc (updateType: BossEventUpdateType, mob: Mob) {.closure, raises: [].}
  Pos* = object
    x*: int32
    y*: int32
    z*: int32
  Bounds* = object
    min*: Pos
    max*: Pos
    dim*: Pos
    area*: int32
    volume*: int32
    side*: int32
  GridArea_LevelChunk* = object
    destroy*: proc (a0: var LevelChunk) {.closure, raises: [].}
    generate*: proc (a0: var LevelChunk) {.closure, raises: [].}
    add*: proc (a0: var LevelChunk) {.closure, raises: [].}
    bounds*: Bounds
    chunks*: seq[LevelChunk]
    newChunks*: seq[LevelChunk]
    circle*: bool
  Boxed_RenderChunk* = object
    value*: RenderChunk
  Buffer_span_NibblePair* = object
    data*: ptr uint8
    dataEnd*: ptr uint8
  Buffer_span_unsigned_int* = object
    data*: ptr UncheckedArray[uint32]
    dataEnd*: ptr uint32
  ChangeDimensionRequest* = object
    state*: int32
    serverData*: pointer
    fromDimension*: DimensionId
    toDimension*: DimensionId
    position*: Vec3
    usePortal*: bool
    respawn*: bool
  ChunkKey* = object
    pos*: ChunkPos
    id*: DimensionId
  ChunkSourceLoadMode* = distinct int32
  CreateLevelResult* = object
    code*: int32
    message*: string
    level*: Level
  ChunkState* = distinct int32
  ChunkTerrainDataState* = distinct int32
  Difficulty* = distinct int32
  DimensionId* {.pure, size: 4.} = enum
    Overworld = 0
    Nether = 1
    TheEnd = 2
    Undefined = 3
  EntityType* = distinct int32
  EntityUniqueID* = object
    id*: int64
  GameRuleType* {.pure, size: 1.} = enum
    Invalid = 0
    Bool = 1
    Int = 2
    Float = 3
  GameRuleValue* {.union.} = object
    boolVal*: bool
    intVal*: int32
    floatVal*: float32
  GameType* = distinct int32
  GeneratorType* = distinct int32
  ImportLevelData* = object
    context*: ImportContext
    path*: string
    unkc*: bool
    unkd*: bool
  LevelArchiverExportType* = distinct int32
  LevelArchiverResult* = object
    code*: int32
    path*: string
  LevelArchiverFuture* = StdFutureState[LevelArchiverResult]
  LevelChunkFinalization* = distinct int32
  LevelEvent* = distinct int32
  FrustumAndOrigin* = object
    frustum*: FrustumData
    origin*: Vec3
  LevelRenderPreRenderUpdateParameters* = object
    frustum*: ptr FrustumAndOrigin
    cullFrustum*: ptr FrustumAndOrigin
    cameraPos*: Vec3
    cameraTargetPos*: Vec3
    viewRadius*: int32
    unk24*: int32
    region*: BlockSource
    entityCenter*: ptr Vec3
    unk30*: int32
    unk34*: int32
    sunIntensity*: float32
    renderDistanceScale*: float32
  LevelRenderSettings* = object
    unk0*: float32
    skyAlpha*: float32
    unk8*: bool
    fog*: bool
    particles*: bool
    shadows*: bool
    entityEffects*: bool
    holographicCursor*: bool
    vrHitFlash*: bool
    weather*: bool
    nameTags*: bool
    forceUnsorted*: bool
    insideCubes*: bool
    sky*: bool
  MapDecorationType* = distinct int32
  MapItemSavedDataChunkBounds* = object
    minX*: int32
    minY*: int32
    maxX*: int32
    maxY*: int32
  MaterialSettings* = distinct int32
  MaterialType* = distinct int32
  RandomLevelSourceThreadData* = object
  RenderChunkRenderParameters* = object
    queue*: ptr seq[Unowned[RenderChunk]]
    layer*: TerrainLayer
    fog*: bool
    forceUnsorted*: bool
    lit*: bool
  ScreenshotOptions* = object
    unk0*: bool
    unk4*: int32
    unk8*: int32
    unkc*: bool
    unk10*: string
    unk14*: bool
    unk15*: bool
    unk16*: bool
  StorageVersion* = distinct int32
  StructureFeatureType* {.pure, size: 1.} = enum
    None = 0
    EndCity = 1
    Fortress = 2
    Mineshaft = 3
    Monument = 4
    Stronghold = 5
    Temple = 6
    Village = 7
    Mansion = 8
  SubChunkBlockPos* = object
    x*: uint8
    y*: uint8
    z*: uint8
  SubChunkLightPair* = object
    value*: uint8
  TickPtr* = object
    entity*: RootRef
    id*: EntityUniqueID
    level*: Level
    locked*: bool
  WeatherRendererPrecipitationType* = distinct int32
  GameMode* = ref object of RootObj
    packetSender* {.cursor.}: PacketSender
    level* {.cursor.}: Level
    destroyBlockPos*: BlockPos
    oldDestroyProgress*: float32
    destroyProgress*: float32
    unk20*: float64
    longPickRange*: bool
    nextBuildTime*: int64
    unk34*: int64
    unk3c*: int64
    unk44*: int64
    buildDelay*: int64
    unk54*: int64
  GameRule* = object
    syncToClients*: bool
    save*: bool
    kind*: GameRuleType
    value*: GameRuleValue
  GameRules* = object
    rules*: HashMap[string, GameRule]
  GameTypeConv* = object
  HellDimension* = ref object of Dimension
  LegacyChunkStorage* = ref object of ChunkSource
    done*: bool
    noise*: PerlinSimplexNoise
    levelPath*: string
    importedChunksPath*: string
    regionFile*: RegionFile
    entitiesFile*: pointer
    storageVersion*: StorageVersion
    pendingEntities*: HashMap[ChunkPos, string]
    pendingBlockEntities*: HashMap[ChunkPos, string]
    regionMutex*: int32
    importedMutex*: int32
  LevelChunkQueuedSavingElement* = object
    priority*: int32
    pos*: ChunkPos
    dimensionId*: DimensionId
  PlayerSuspension* = object
    uuid*: MceUUID
    state*: int32
  LevelAppListener* = ref object of AppPlatformListener
    level* {.cursor.}: Level
  TickCounts* = object
    chunks*, players*, monsters*, animals*, villagers*, other*: int32
  Level* = ref object of BlockSourceListener
    tickCounts*, lastTickCounts*: TickCounts
    appPlatformListener*: AppPlatformListener
    users*: seq[Player]
    activePlayers*: seq[Unowned[Player]]
    suspendedPlayers*: seq[Unowned[Player]]
    playerSuspensions*: seq[PlayerSuspension]
    soundPlayer* {.cursor.}: SoundPlayer
    unk40*: bool
    unk41*: bool
    lastUniqueID*: int64
    lastRuntimeID*: int64
    runtimeIdMap*: HashMap[EntityRuntimeID, EntityUniqueID]
    listeners*: seq[Unowned[LevelListener]]
    levelStorage*: LevelStorage
    savedDataStorage*: SavedDataStorage
    levelData*: LevelData
    regions*: HashSetStd[Unowned[BlockSource]]
    entityDefinitions*: EntityDefinitionGroup
    spawner*: ref Spawner
    projectileFactory*: ref ProjectileFactory
    behaviorFactory*: BehaviorFactory
    behaviorTreeGroup*: ref BehaviorTreeGroup
    dimensions*: HashMap[DimensionId, Dimension]
    portalForcer*: PortalForcer
    bossEventListeners*: seq[ptr BossEventListener]
    changeDimensionRequests*: HashMap[Unowned[Player], ref ChangeDimensionRequest]
    playerList*: HashMap[MceUUID, PlayerListEntry]
    packetSender* {.cursor.}: PacketSender
    hitResult*: HitResult
    random*: Random
    animateRandom*: Random
    netEventCallback* {.cursor.}: NetEventCallback
    entitiesQueuedForRemoval*: seq[Entity]
    unk15f8*: bool
    globalEntities*: seq[Unowned[Entity]]
    autonomousEntities*: seq[Unowned[Entity]]
    autonomousLoadedEntities*: seq[Entity]
    villages*: Villages
    clientSide*: bool
    exporting*: bool
    lastSaveTime*: float64
    delayedRemovals*: seq[(Unowned[Entity], int32)]
    lastTimeSyncTick*: uint64
    savingChunk*: bool
    simPaused*: bool
    taskGroup*: TaskGroup
    levelId*: string
    chunkSaveQueue*: seq[LevelChunkQueuedSavingElement]
    temporaryPointers*: HashSetStd[ptr TickPtr]
    mapData*: HashMap[EntityUniqueID, MapItemSavedData]
    tearingDown*: bool
    eventing* {.cursor.}: MinecraftEventing
    structureManager*: ptr StructureManager
    unk16a4*: int64
    mobSpawnTick*: int32
    finishedInitializing*: bool
    lootTables*: LootTables
    unk16d0*: pointer
  LevelArchiver* = object
    unk0*: array[8, uint8]
    zipProgress*: ZipUtilsZipProgress
    resultPromise*: StdPromise[LevelArchiverResult]
    currentState*: int32
    filePathManager*: ptr FilePathManager
    messageCallback*: proc (a0: string) {.closure, raises: [].}
    resourcePackRepository* {.cursor.}: ResourcePackRepository
    entitlementManager*: ref EntitlementManager
  BiomeChunkState* = object
    snowLevel*: uint8
  LevelChunk* = ref object of RootObj
    level* {.cursor.}: Level
    dimension* {.cursor.}: Dimension
    min*: BlockPos
    max*: BlockPos
    position*: ChunkPos
    readOnly*: bool
    generator* {.cursor.}: ChunkSource
    loadedFormat*: int8
    pendingEntities*: string
    state*: ChunkState
    terrainDataState*: ChunkTerrainDataState
    unk3a*: uint8
    cachedDataState*: uint8
    cachedDataLock*: bool
    lastTick*: Tick
    tickQueue*: ptr BlockTickingQueue
    subChunks*: array[16, ptr SubChunk]
    subChunkCount*: uint32
    biomes*: array[256, uint8]
    grassColors*: array[256, uint32]
    heightmap*: array[256, int16]
    biomeStates*: HashMap[uint8, BiomeChunkState]
    borderBlocks*: array[256, bool]
    finalized*: LevelChunkFinalization
    onLoadedDone*: bool
    terrainDirty*: DirtyTicksCounter
    blockEntitiesDirty*: DirtyTicksCounter
    unk8c4*: DirtyTicksCounter
    entitiesDirty*: DirtyTicksCounter
    tickQueueDirty*: DirtyTicksCounter
    dirtyCounters*: array[21, ptr DirtyTicksCounter]
    dirtyCounterCount*: uint32
    unk934*: array[256, int16]
    entities*: seq[Entity]
    blockEntities*: HashMap[ChunkBlockPos, BlockEntity]
    blockExtraData*: HashMap[int32, uint16]
    defaultBrightness*: BrightnessPair
  LevelData* = ref object of RootObj
    adventureSettings*: AdventureSettings
    gameRules*: GameRules
    levelName*: string
    storageVersion*: StorageVersion
    networkVersion*: int32
    currentTick*: Tick
    seed*: uint32
    spawn*: BlockPos
    limitedWorldOrigin*: BlockPos
    time*: int32
    lastPlayed*: int32
    loadedPlayerTag*: CompoundTag
    loadedFixedInventory*: CompoundTag
    fixedInventory*: FixedInventoryContainer
    rainLevel*: float32
    rainTime*: int32
    lightningLevel*: float32
    lightningTime*: int32
    gameVersion*: GameVersion
    gameType*: GameType
    difficulty*: Difficulty
    forceGameType*: bool
    spawnMobs*: bool
    generator*: GeneratorType
    worldStartCount*: int32
    achievementsDisabled*: bool
    eduLevel*: bool
    multiplayerGame*: bool
    lanBroadcast*: bool
    xblBroadcast*: bool
    commandsEnabled*: bool
    texturePacksRequired*: bool
    premiumTemplatePackId*: string
  LevelLoader* = object
    game*: MinecraftGame
    pendingImports*: seq[ImportLevelData]
    pendingLevel*: ref LevelSummary
    unk14*: bool
  LevelSettings* = object
    seed*: uint32
    gameType*: GameType
    difficulty*: Difficulty
    forceGameType*: bool
    generator*: GeneratorType
    achievementsDisabled*: bool
    dimension*: DimensionId
    time*: int32
    eduWorld*: bool
    rainLevel*: float32
    lightningLevel*: float32
    multiplayerGame*: bool
    lanBroadcast*: bool
    xblBroadcast*: bool
    commandsEnabled*: bool
    texturepacksRequired*: bool
    overrideSavedSettings*: bool
    generateDocs*: bool
    defaultSpawn*: BlockPos
    newWorldBehaviorPackIdentities*: seq[PackIdVersion]
    newWorldResourcePackIdentities*: seq[PackIdVersion]
    gameRules*: GameRules
  LevelSummary* = object
    id*: string
    name*: string
    lastPlayed*: int32
    gameType*: GameType
    difficulty*: Difficulty
    seed*: int32
    networkVersion*: int32
    sizeOnDisk*: uint64
    unk24*: bool
    unk25*: bool
    unk26*: bool
    unk27*: bool
    eduLevel*: bool
    storageVersion*: StorageVersion
    iconPath*: string
    unk34*: string
  LightTextureData* = object
    unk0*: array[3, float32]
    unkc*: float32
    unk10*: int32
    unk14*: float32
    unk18*: float32
    unk1c*: float32
    unk20*: bool
    unk24*: float32
    unk28*: int32
    unk2c*: ptr array[16, float32]
  MainChunkSource* = ref object of ChunkSource
    chunkMap*: HashMap[ChunkPos, ChunkRefCount]
  MapConstants* = object
  MapDecoration* = object
    label*: string
    img*: int8
    x*: int8
    y*: int8
    rot*: int8
    color*: Color
  MapItemSavedDataTrackedMapEntityUniqueId* = object
    kind*: int32
    entityId*: EntityUniqueID
    blockPos*: BlockPos
  MapItemSavedDataTrackedMapEntity* = ref object
    uniqueId*: MapItemSavedDataTrackedMapEntityUniqueId
    unk18*: int32
    dirty*: bool
    minDirtyX*: int32
    minDirtyY*: int32
    maxDirtyX*: int32
    maxDirtyY*: int32
    unk30*: int32
    unk34*: float32
    decorationType*: uint8
    dimensionId*: DimensionId
    chunkViewSource*: ChunkViewSource
  MapItemSavedData* = ref object of SavedData
    origin*: BlockPos
    unk18*: int32
    scale*: int8
    pixels*: seq[uint32]
    trackedEntities*: seq[MapItemSavedDataTrackedMapEntity]
    unk38*: bool
    decorations*: seq[(MapItemSavedDataTrackedMapEntityUniqueId, ref MapDecoration)]
    mapId*: EntityUniqueID
    parentMapId*: EntityUniqueID
    fullyExplored*: bool
    unk59*: bool
  Material* = ref object of RootObj
    materialType*: MaterialType
    flammable*: bool
    neverBuildable*: bool
    alwaysDestroyable*: bool
    replaceable*: bool
    liquid*: bool
    translucency*: float32
    blocksMotion*: bool
    solid*: bool
    superHot*: bool
    color*: Color
  Minecraft* = ref object of RootObj
    gameCallbacks* {.cursor.}: GameCallbacks
    skinInfoFactory*: ptr SkinInfoFactory
    soundPlayer* {.cursor.}: SoundPlayer
    api* {.cursor.}: MinecraftApiApi
    eventing* {.cursor.}: MinecraftEventing
    resourceLoader*: ResourcePackManager
    structureManager*: ptr StructureManager
    whitelist*: ptr Whitelist
    opsList*: ptr OpsList
    networkHandler*: NetworkHandler
    networkStatistics*: NetworkStatistics
    packetSender*: LoopbackPacketSender
    privateKeyManager*: PrivateKeyManager
    levelSource*: LevelStorageSource
    unk38*: string
    filePathManager*: ptr FilePathManager
    leaveGame*: bool
    lastFrameDuration*: float64
    lastUpdateTime*: float64
    maxPlayerIdleTime*: int64
    commands*: ptr MinecraftCommands
    gameSession*: ptr GameSession
    simTimer*: ptr Timer
    realTimer*: ptr Timer
    app* {.cursor.}: IMinecraftApp
  MobSpawnerData* = object
    weight*: int32
    identifier*: EntityDefinitionIdentifier
    entityType*: EntityType
    minCount*: int32
    maxCount*: int32
    unk1c*: bool
    onSpawnHerd*: proc (a0: var seq[Mob], a1: var Random) {.closure, raises: [].}
    onSelectEntity*: proc (a0: var Random): EntityDefinitionIdentifier {.closure, raises: [].}
  MobSpawnInfo* = object
  MobSpawnUtils* = object
  MultiPlayerLevel* = ref object of Level
    ownedEntities*: seq[Entity]
  NetworkChunkSource* = ref object of ChunkSource
    appPlatformListener*: AppPlatformListener
    incomingChunks*: HashMap[ChunkPos, LevelChunk]
    chunkMap*: HashMap[ChunkPos, ChunkRefCount]
  NormalDimension* = ref object of Dimension
  PlayerChunkSource* = ref object of ChunkViewSource
    player* {.cursor.}: Player
    radius*: int32
    suspended*: bool
    lastCenter*: Vec3
    chunkCallback*: proc (a0: LevelChunk) {.closure, raises: [].}
  RuntimeLightingSubchunkList* = object
    lists*: array[16, seq[SubChunkBlockPos]]
  RuntimeLightingElement* = object
    distance*: float32
    pos*: ChunkPos
    subIndex*: uint32
    list*: ptr seq[SubChunkBlockPos]
  RuntimeLightingManager* = object
    chunks*: HashMap[ChunkPos, RuntimeLightingSubchunkList]
    elements*: seq[RuntimeLightingElement]
    processed*: seq[BlockPos]
    brightnessChanged*: seq[BlockPos]
    dimension* {.cursor.}: Dimension
    taskQueued*: bool
  SavedDataStorage* = ref object of RootObj
    levelStorage* {.cursor.}: LevelStorage
    savedData*: HashMap[string, Unowned[SavedData]]
  Seasons* = object
    dimension* {.cursor.}: Dimension
    snowNoise*: PerlinSimplexNoise
  SeasonsRenderer* = object
    textures* {.cursor.}: MceTextureGroup
    tickCount*: int32
    pair*: ptr TexturePair
  ServerInstance* = object
    whitelist*: ptr Whitelist
    api* {.cursor.}: MinecraftApiApi
    app* {.cursor.}: IMinecraftApp
    minecraft*: Minecraft
    levelStorage* {.cursor.}: LevelStorage
  ServerLevel* = ref object of Level
    allPlayersAreSleeping*: bool
    serverResourcePackManager* {.cursor.}: ResourcePackManager
    clientResourcePackManager* {.cursor.}: ResourcePackManager
    commands*: ptr MinecraftCommands
    tradeTables*: TradeTables
  SpawnData* = ref object of RootObj
    weight*: int32
    entityType*: int32
    tag*: CompoundTag
  Spawner* = object
    level* {.cursor.}: Level
    spawnEnemies*: bool
    baseTypeCount*: array[10, int32]
    spawnOffsets*: seq[BlockPos]
    typeCounts*: SortedMap[EntityType, int32]
  SubChunk* = object
    blocks*: array[4096, uint8]
    data*: array[2048, uint8]
    light*: array[4096, uint8]
    dirtyTicksCounter*: DirtyTicksCounter
  SubChunkRelighter* = object
    subChunks*: array[3, array[4, array[4, ptr SubChunk]]]
    subChunkPresent*: array[48, bool]
    subChunkTouched*: array[48, bool]
    chunkPos*: ChunkPos
    subChunkIndex*: uint32
    source* {.cursor.}: BlockSource
    queue*: seq[uint32]
    checkBounds*: bool
    defaultLight*: uint8
    airId*: uint8
    coordMasks*: array[17, uint32]
  SurvivalMode* = ref object of GameMode
    trialMode*: bool
    unk5d*: bool
    unk5e*: bool
    unk60*: int32
    upsellScreenCallback*: proc (a0: bool) {.closure, raises: [].}
  TheEndDimension* = ref object of Dimension
    dragonFight*: ptr EndDragonFight
    gatewayChunkSources*: HashMap[BlockPos, EndGatewayChunkSource]
  TickNextTickData* = object
    pos*: BlockPos
    blockId*: BlockID
    tick*: Tick
    priorityOffset*: int32
  Weather* = ref object of LevelListener
    noise*: PerlinSimplexNoise
    tick*: int32
    oRainLevel*: float32
    rainLevel*: float32
    targetRainLevel*: float32
    oLightningLevel*: float32
    lightningLevel*: float32
    targetLightningLevel*: float32
    fogLevel*: float32
    skyFlashTime*: int32
    dimension* {.cursor.}: Dimension
  WorldLimitChunkSource* = ref object of ChunkSource
    borrowedChunks*: seq[Unowned[LevelChunk]]
    invisibleWallChunk*: LevelChunk
    limitArea*: Bounds
  Layer* = ref object of RootObj
    weakThis*: array[2, pointer]
    seed*: int64
    rval*: int64
    seedMixup*: int64
    parent*: Layer
  AddDeepOceanLayer* = ref object of Layer
  AddEdgeLayer* = ref object of Layer
    mode*: AddEdgeLayerMode
  AddIslandLayer* = ref object of Layer
  AddMushroomIslandLayer* = ref object of Layer
  AddSnowLayer* = ref object of Layer
  Biome* = ref object of RootObj
    decorator*: BiomeDecorator
    monsters*: seq[MobSpawnerData]
    creatures*: seq[MobSpawnerData]
    waterCreatures*: seq[MobSpawnerData]
    ambientCreatures*: seq[MobSpawnerData]
    name*: string
    color*: int32
    oddColor*: int32
    topBlock*: FullBlock
    fillerBlock*: FullBlock
    leafColor*: int32
    temperature*: float32
    downfall*: float32
    snowAccumulation*: float32
    foliageSnow*: float32
    minSnowLevel*: float32
    maxSnowLevel*: float32
    depth*: float32
    scale*: float32
    waterColor*: Color
    underwaterColor*: Color
    rain*: bool
    biomeType*: BiomeBiomeType
    id*: int32
    surfaceNoise*: ref PerlinSimplexNoise
  BeachBiome* = ref object of Biome
  BiomeBiomeHeight* = object
    depth*: float32
    scale*: float32
  BiomeDecorator* = ref object of RootObj
    clayFeature*: Feature
    sandFeature*: Feature
    gravelFeature*: Feature
    ore10*: Feature
    ore14*: Feature
    ore18*: Feature
    ore1c*: Feature
    ore20*: Feature
    ore24*: Feature
    ore28*: Feature
    ore2c*: Feature
    ore30*: Feature
    ore34*: Feature
    ore38*: Feature
    flower3c*: Feature
    flower40*: Feature
    flower44*: Feature
    hugeMushroomFeature*: Feature
    unk4c*: Feature
    unk50*: Feature
    unk54*: Feature
    unk58*: Feature
    spring5c*: Feature
    spring60*: Feature
    unk64*: Feature
    unk68*: Feature
    unk6c*: Feature
    oakFeature*: Feature
    spruceFeature*: Feature
    birchFeature*: Feature
    roofTreeFeature*: Feature
    unk80*: Feature
    pineFeature*: Feature
    megaPineFeature*: Feature
    megaSpruceFeature*: Feature
    tallGrassFeature*: Feature
    fernFeature*: Feature
    fancyTreeFeature*: Feature
    blockBlobFeature*: Feature
    swampTreeFeature*: Feature
    unka4*: Feature
    icePatchFeature*: Feature
    groundBushFeature*: Feature
    jungleTreeFeature*: Feature
    megaJungleTreeFeature*: Feature
    unkb8*: Feature
    unkbc*: Feature
    savannaTreeFeature*: Feature
    superBirchFeature*: Feature
    unkc8*: int32
    waterlilyCount*: int32
    treeCount*: float32
    flowerCount*: int32
    grassCount*: int32
    deadBushCount*: int32
    mushroomCount*: int32
    reedsCount*: int32
    cactusCount*: int32
    gravelCount*: int32
    sandCount*: int32
    clayCount*: int32
    hugeMushroomCount*: int32
    unkfc*: bool
  BiomeEdgeLayer* = ref object of Layer
    unk2c*: bool
  BiomeInitLayer* = ref object of Layer
    warmBiomes*: array[6, Unowned[Biome]]
    unk44*: seq[Unowned[Biome]]
    coldBiomes*: array[4, Unowned[Biome]]
    iceBiomes*: array[4, Unowned[Biome]]
  BiomeSource* = ref object of RootObj
    rawLayer*: Layer
    zoomedLayer*: Layer
    spawnBiomes*: array[7, int32]
    seed*: uint32
  BiomeSourceBiomeArea* = object
    scale*: uint32
    width*: uint32
    box*: BoundingBox
    biomes*: seq[Biome]
  Feature* = ref object of RootObj
    placer* {.cursor.}: Entity
  TreeFeature* = ref object of Feature
    trunkType*: int32
    leafType*: int32
    jungleFeatures*: bool
  BirchFeature* = ref object of TreeFeature
    superBirch*: bool
  BlockBlobFeature* = ref object of Feature
    blockId*: BlockID
    blockData*: uint8
    radius*: int32
  BlockSelector* = ref object of RootObj
    next*: FullBlock
  CactusFeature* = ref object of Feature
  ClayFeature* = ref object of Feature
    radius*: int32
  DeadBushFeature* = ref object of Feature
  DesertBiome* = ref object of Biome
  DesertWellFeature* = ref object of Feature
  DoublePlantFeature* = ref object of Feature
  EndGatewayFeature* = ref object of Feature
  EndIslandFeature* = ref object of Feature
  EndPodiumFeature* = ref object of Feature
    active*: bool
  ExtremeHillsBiome* = ref object of Biome
    hillsType*: int32
    silverfishFeature*: Feature
  FancyTreeFeature* = ref object of TreeFeature
    heightLimit*: int32
    heightAttenuation*: float32
    branchSlope*: float32
    scaleWidth*: float32
    leafDensity*: float32
    trunkWidth*: int32
    foliageHeight*: int32
    unk30*: int32
  FancyTreeFeatureFoliageCoords* = object
    pos*: BlockPos
    branchBase*: int32
  FixedBiomeSource* = ref object of BiomeSource
    biomeId*: int32
  FlatLevelSource* = ref object of ChunkSource
    prototype*: seq[BlockID]
    noise*: PerlinSimplexNoise
  FlowerFeature* = ref object of Feature
    blockId*: BlockID
    blockData*: uint8
  FoliageColor* = object
  ForestBiome* = ref object of Biome
    forestType*: int32
  FossilFeature* = ref object of Feature
  ZoomLayer* = ref object of Layer
  FuzzyZoomLayer* = ref object of ZoomLayer
  AddEdgeLayerMode* = distinct int32
  BlockVolume* = object
    blocks*: ptr uint8
    blocksEnd*: ptr uint8
    data*: ptr uint8
    dataEnd*: ptr uint8
    depth*: int32
    height*: int32
    width*: int32
  Buffer_span_BlockID* = object
    data*: ptr uint8
    dataEnd*: ptr uint8
  ThreadLocal_BiomeSource* = ThreadLocal[BiomeSource]
  GlowStoneFeature* = ref object of Feature
  GroundBushFeature* = ref object of TreeFeature
  HellBiome* = ref object of Biome
  HellFireFeature* = ref object of Feature
  HellRandomLevelSourceLocal* = object
    random*: Random
    caveFeature*: LargeHellCaveFeature
    blocks*: array[0x8000, uint8]
    data*: array[0x4000, uint8]
  HellRandomLevelSource* = ref object of ChunkSource
    lperlinNoise1*: ref PerlinNoise
    lperlinNoise2*: ref PerlinNoise
    perlinNoise1*: ref PerlinNoise
    perlinNoise2*: ref PerlinNoise
    perlinNoise3*: ref PerlinNoise
    scaleNoise*: ref PerlinNoise
    depthNoise*: ref PerlinNoise
    threadData*: ThreadLocal[ref HellRandomLevelSourceLocal]
    netherBridgeFeature*: NetherBridgeFeature
  HellSpringFeature* = ref object of Feature
    blockId*: BlockID
    insideRock*: bool
  HugeMushroomFeature* = ref object of Feature
    forcedType*: int32
  IceBiome* = ref object of Biome
    spikes*: bool
  IcePatchFeature* = ref object of Feature
    blockId*: BlockID
    blockData*: uint8
    radius*: int32
  IceSpikeFeature* = ref object of Feature
  IslandLayer* = ref object of Layer
  JungleBiome* = ref object of Biome
    isEdge*: bool
  JungleTreeFeature* = ref object of TreeFeature
  LakeFeature* = ref object of Feature
    blockId*: BlockID
    emptyBlockId*: BlockID
  LargeCaveFeature* = object
  LargeHellCaveFeature* = object
  LayerData* = object
    front*: ptr int32
    back*: ptr int32
  MegaTreeFeature* = ref object of TreeFeature
    baseHeight*: int32
    heightInterval*: int32
    megaTrunkType*: int32
    megaLeafType*: int32
  MegaJungleTreeFeature* = ref object of MegaTreeFeature
  MegaPineTreeFeature* = ref object of MegaTreeFeature
    isSpruce*: bool
  MelonFeature* = ref object of Feature
  MesaBiome* = ref object of Biome
    brycePillars*: bool
    hasForest*: bool
    clayBands*: array[64, uint8]
    pillarNoise*: PerlinSimplexNoise
    pillarRoofNoise*: PerlinSimplexNoise
    clayBandsOffsetNoise*: PerlinSimplexNoise
  MesaBiomeDecorator* = ref object of BiomeDecorator
  MonsterRoomFeature* = ref object of Feature
  MossStoneSelector* = ref object of BlockSelector
  MossyStoneSelector* = ref object of BlockSelector
  MushroomIslandBiome* = ref object of Biome
  MutatedBiome* = ref object of Biome
    base* {.cursor.}: Biome
  MutatedBirchForest* = ref object of MutatedBiome
  MutatedSavannaBiome* = ref object of MutatedBiome
  OakFeature* = ref object of TreeFeature
  OceanBiome* = ref object of Biome
  OreFeature* = ref object of Feature
    blockId*: BlockID
    blockData*: uint8
    count*: int32
    countF*: float32
    countInv*: float32
  PineFeature* = ref object of TreeFeature
  PlainsBiome* = ref object of Biome
    sunflowers*: bool
  PumpkinFeature* = ref object of Feature
  RandomLevelSourceLocal* = object
    unk0*: array[0x1000, uint8]
    surface*: array[256, float32]
    unk1400*: array[0x400, uint8]
    blocks*: array[0x8000, uint8]
    data*: array[0x4000, uint8]
    unkd800*: array[8, uint8]
    random*: Random
    caveFeature*: LargeCaveFeature
  RandomLevelSource* = ref object of ChunkSource
    legacyDevice*: bool
    minLimitPerlinNoise*: ref PerlinNoise
    maxLimitPerlinNoise*: ref PerlinNoise
    mainPerlinNoise*: ref PerlinNoise
    surfaceNoise*: ref PerlinSimplexNoise
    scaleNoise*: ref PerlinNoise
    depthNoise*: ref PerlinNoise
    forestNoise*: ref PerlinNoise
    biomeWeights*: array[25, float32]
    threadData*: ThreadLocal[ref RandomLevelSourceLocal]
    villageFeature*: VillageFeature
    strongholdFeature*: StrongholdFeature
    scatteredFeature*: RandomScatteredLargeFeature
    mineshaftFeature*: MineshaftFeature
    monsterRoomFeature*: MonsterRoomFeature
    oceanMonumentFeature*: OceanMonumentFeature
    woodlandMansionFeature*: WoodlandMansionFeature
  RareBiomeSpotLayer* = ref object of Layer
  ReedsFeature* = ref object of Feature
  RegionHillsLayer* = ref object of Layer
    riverLayer*: Layer
  RemoveTooMuchOceanLayer* = ref object of Layer
  RiverBiome* = ref object of Biome
  RiverInitLayer* = ref object of Layer
  RiverLayer* = ref object of Layer
  RiverMixerLayer* = ref object of Layer
    biomes*: Layer
    rivers*: Layer
  RoofTreeFeature* = ref object of TreeFeature
  SandFeature* = ref object of Feature
    blockId*: BlockID
    blockData*: uint8
    radius*: int32
  SavannaBiome* = ref object of Biome
  SavannaTreeFeature* = ref object of TreeFeature
  ShoreLayer* = ref object of Layer
  SmoothLayer* = ref object of Layer
  SmoothStoneSelector* = ref object of BlockSelector
  SpikeFeature* = ref object of Feature
    spike*: ptr SpikeFeatureEndSpike
    crystalBeamTarget*: BlockPos
    crystalInvulnerable*: bool
  SpikeFeatureEndSpike* = object
    centerX*: int32
    centerZ*: int32
    radius*: int32
    height*: int32
    guarded*: bool
    topBoundingBox*: AABB
  SpringFeature* = ref object of Feature
    blockId*: BlockID
  SpruceFeature* = ref object of TreeFeature
  StoneBeachBiome* = ref object of Biome
  SwampBiome* = ref object of Biome
  SwampTreeFeature* = ref object of TreeFeature
  TaigaBiome* = ref object of Biome
    taigaType*: int32
  TallGrassFeature* = ref object of Feature
    blockId*: BlockID
    blockData*: uint8
  TheEndBiome* = ref object of Biome
  TheEndBiomeDecorator* = ref object of BiomeDecorator
  TheEndRandomLevelSourceLocal* = object
    blocks*: array[0x8000, uint8]
  TheEndRandomLevelSource* = ref object of ChunkSource
    lPerlinNoise1*: ref PerlinNoise
    lPerlinNoise2*: ref PerlinNoise
    perlinNoise1*: ref PerlinNoise
    islandNoise*: ref SimplexNoise
    threadData*: ThreadLocal[ref TheEndRandomLevelSourceLocal]
    endCityFeature*: EndCityFeature
  VinesFeature* = ref object of Feature
  VoronoiZoom* = ref object of Layer
  WaterlilyFeature* = ref object of Feature
  AgentRenderData* = object
    hover*: float32
    lastTimeMs*: int32
  EntityShaderManager* = ref object of RootObj
    entityMaterial*: MceMaterialPtr
    transparentEntityMaterial*: MceMaterialPtr
    staticMaterial*: MceMaterialPtr
  BaseEntityRenderer* = ref object of EntityShaderManager
    nameTagMat*: MceMaterialPtr
    depthTestedNameTagMat*: MceMaterialPtr
    depthTestedNameTextMat*: MceMaterialPtr
  EntityRenderer* = ref object of BaseEntityRenderer
    dispatcher* {.cursor.}: EntityRenderDispatcher
    waterHole*: bool
    unk54*: float32
    unk58*: MceMaterialPtr
    unk64*: MceMaterialPtr
    unk70*: MceTexturePtr
    textureGroup* {.cursor.}: MceTextureGroup
  MobRenderer* = ref object of EntityRenderer
    unk88*: bool
    model*: Model
    skin*: MceTexturePtr
    leadMat*: MceMaterialPtr
    unkb0*: float32
    unkb4*: float32
    unkb8*: float32
    unkbc*: float32
    unkc0*: float32
    unkc4*: float32
    unkc8*: float32
    armor* {.cursor.}: Model
    comfortMove*: VrComfortMove
  AgentRenderer* = ref object of MobRenderer
  ArrowRenderer* = ref object of EntityRenderer
    listener*: AppPlatformListener
    texture*: MceTexturePtr
    mesh*: MceMesh
  BatRenderer* = ref object of MobRenderer
  BlockEntityRenderer* = ref object of BaseEntityRenderer
  BeaconRenderer* = ref object of BlockEntityRenderer
    beamTexture*: MceTexturePtr
    beamMaterial*: MceMaterialPtr
    beamAlphaMaterial*: MceMaterialPtr
  BedRenderer* = ref object of BlockEntityRenderer
    unk4c*: MceTexturePtr
    model*: BedModel
    textures*: array[16, MceTexturePtr]
  BlazeRenderer* = ref object of MobRenderer
  BlockEntityRenderDispatcher* = object
    font* {.cursor.}: Font
    minecraftGame* {.cursor.}: MinecraftGame
    clientInstance* {.cursor.}: ClientInstance
    renderers*: SortedMap[int32, BlockEntityRenderer]
  BoatRenderer* = ref object of EntityRenderer
    listener*: AppPlatformListener
    model*: BoatModel
    waterHoleMaterial*: MceMaterialPtr
    textures*: array[6, MceTexturePtr]
    waterHoleMesh*: MceMesh
  ChalkboardRenderer* = ref object of BlockEntityRenderer
    font* {.cursor.}: Font
    textMaterial*: MceMaterialPtr
    models*: array[3, ChalkboardModel]
    textures*: array[3, MceTexturePtr]
  ChestRenderer* = ref object of BlockEntityRenderer
    textures*: array[5, MceTexturePtr]
    model*: ChestModel
    largeModel*: ChestModel
  ChickenRenderer* = ref object of MobRenderer
  CommandBlockRenderer* = ref object of BlockEntityRenderer
    dispatcher*: ptr BlockEntityRenderDispatcher
  CreeperRenderer* = ref object of MobRenderer
    armorModel*: CreeperModel
    armorTexture*: MceTexturePtr
  DebugRenderer* = object
  EmptyRenderer* = ref object of EntityRenderer
  EnchantingTableRenderer* = ref object of BlockEntityRenderer
    bookTexture*: MceTexturePtr
    bookModel*: EnchantingBookModel
  EnderCrystalRenderer* = ref object of EntityRenderer
    listener*: AppPlatformListener
    model*: EnderCrystalModel
    texture*: MceTexturePtr
    beamTexture*: MceTexturePtr
  EnderDragonRenderer* = ref object of MobRenderer
    textures*: array[3, MceTexturePtr]
    materials*: array[2, MceMaterialPtr]
  EnderManRenderer* = ref object of MobRenderer
    blockTessellator* {.cursor.}: BlockTessellator
  EndermiteRenderer* = ref object of MobRenderer
  EndGatewayRenderer* = ref object of BlockEntityRenderer
    beamHeight*: int16
    texture*: MceTexturePtr
    material*: MceMaterialPtr
    alphaMaterial*: MceMaterialPtr
  EntityRenderDispatcher* = ref object of AppPlatformListener
    minecraftGame* {.cursor.}: MinecraftGame
    clientInstance* {.cursor.}: ClientInstance
    blockTessellator*: BlockTessellator
    itemInHandRenderer*: ItemInHandRenderer
    level* {.cursor.}: Level
    cameraRot*: Vec2
    options* {.cursor.}: Options
    font* {.cursor.}: Font
    renderers*: array[78, EntityRenderer]
  EvocationFangRenderer* = ref object of EntityRenderer
    texture*: MceTexturePtr
    model*: EvocationFangModel
  EvocationIllagerRenderer* = ref object of MobRenderer
    texture*: MceTexturePtr
  ExperienceOrbRenderer* = ref object of EntityRenderer
    listener*: AppPlatformListener
    unk90*: float32
    texture*: MceTexturePtr
  FallingBlockRenderer* = ref object of EntityRenderer
    blockTessellator* {.cursor.}: BlockTessellator
    material*: MceMaterialPtr
  FireballRenderer* = ref object of EntityRenderer
    texture*: MceTexturePtr
    scale*: float32
  FishHookRenderer* = ref object of EntityRenderer
    listener*: AppPlatformListener
    hookMesh*: MceMesh
    lineMesh*: MceMesh
    texture*: MceTexturePtr
  FullScreenEffectRenderer* = ref object of AppPlatformListener
    cubes*: HashMap[uint16, MceMesh]
    faceMesh*: MceMesh
    textures*: array[2, MceTexturePtr]
    materials*: array[2, MceMaterialPtr]
  GameRenderer* = ref object of RootObj
    clientInstance* {.cursor.}: ClientInstance
    level* {.cursor.}: Level
    uiRenderContext*: MinecraftUIRenderContext
    renderGraph*: MceRenderGraph
    clock*: MceClock
    tickingTextureStage* {.cursor.}: TickingTextureStage
    lastTime*: float32
    ticks*: int32
    pointerX*: int16
    pointerY*: int16
    lightTexture*: ref LightTexture
    hudDrift*: HoloHudDriftDynamics
    holoUIStage* {.cursor.}: MceRenderStage
    holoUITexture*: WeakRef[ref MceTexture]
    holoLevelStage* {.cursor.}: MceRenderStage
    holoLevelTexture*: WeakRef[ref MceTexture]
    insideCubeRenderer*: InsideCubeRenderer
    unk108*: float32
    unk10c*: float32
    headTransform*: Matrix
    unk150*: Matrix
    unk190*: Matrix
    hudDriftPatch*: Matrix
    transitionScreenMat*: Matrix
    unk250*: float32
    unk254*: float32
    vrRotation*: float32
    unk25c*: float32
    unk260*: float32
    unk264*: float32
    unk268*: float32
    unk26c*: float32
    sleepHeadsetDir*: float32
    unk274*: bool
    unk275*: bool
    unk276*: bool
    unk277*: bool
    uiToPoseSource*: int32
  BlitParams* = object
    x*: int32
    y*: int32
    u*: int32
    v*: int32
    width*: int32
    height*: int32
    uWidth*: int32
    vHeight*: int32
  EntityRendererId* {.size: 4.} = enum
    eriUnk0, eriUnk1, eriTnt, eriUnk3, eriItem, eriChicken, eriUnk6, eriMushroomCow
    eriPig, eriSheep, eriBat, eriWolf, eriEnderDragon, eriPolarBear, eriVillager, eriUnk15
    eriUnk16, eriUnk17, eriLavaSlime, eriGhast, eriBlaze, eriUnk21, eriSpider, eriSilverfish
    eriCreeper, eriSlime, eriEnderMan, eriArrow, eriShulkerBullet, eriFishHook, eriPlayer, eriItemSprite31
    eriItemSprite32, eriItemSprite33, eriThrownPotion34, eriThrownPotion35, eriPainting, eriFallingBlock, eriMinecart, eriBoat
    eriSquid, eriUnk41, eriUnk42, eriUnk43, eriLlamaSpit, eriVillagerZombie, eriExperienceOrb, eriLightningBolt
    eriIronGolem, eriOcelot, eriSnowGolem, eriShulker, eriItemSprite52, eriRabbit, eriUnk54, eriHorse
    eriLlama, eriTripodCamera, eriUnk58, eriMap, eriLeashKnot, eriEmpty, eriGuardian, eriNpc
    eriAgent, eriWitherBoss, eriWitherSkull, eriUnk67, eriUnk68, eriUnk69, eriUnk70, eriItemSprite71
    eriEnderCrystal, eriEndermite, eriEvocationIllager, eriEvocationFang, eriVex, eriUnk77
  HolographicPlatformHoloCursorWorldParams* = object
    hit*: HitResult
    unk40*: int32
    unk44*: float32
    unk48*: Vec3
    unk54*: Vec3
    unk60*: Vec3
    unk6c*: Vec3
    unk78*: float32
    unk7c*: float32
    unk80*: bool
    unk81*: bool
    unk82*: bool
  HolosceneRendererInWorldCursorMode* = distinct int32
  IconBlitGlint* = distinct int32
  ItemRenderChunkType* = distinct int32
  RenderCall* = object
    unk0*: int32
    mesh*: MceMesh
    unk68*: float32
    texture*: MceTexturePtr
    unk80*: bool
    unk81*: bool
    unk82*: bool
    unk83*: bool
  ScreenRendererScreenMaterial* = distinct int32
  SkullBlockEntitySkullType* = distinct int32
  Vec4* = object
    x*: float32
    y*: float32
    z*: float32
    w*: float32
  GhastRenderer* = ref object of MobRenderer
    shootingTexture*: MceTexturePtr
  GuardianRenderer* = ref object of MobRenderer
    unk280*: int32
    unk284*: bool
    unk288*: array[0x1a8, uint8]
    textures*: array[2, MceTexturePtr]
    ghostModel*: GuardianModel
  HolosceneRenderer* = ref object of AppPlatformListener
    unk8*: float32
    meshes*: array[13, MceMesh]
    textures*: array[5, MceTexturePtr]
    materials*: array[7, MceMaterialPtr]
    clientInstance* {.cursor.}: ClientInstance
    hintColor*: Color
    hintText*: string
    hintCycles*: int32
    unk5f4*: float32
  HorseRenderer* = ref object of MobRenderer
    textures*: array[22, MceTexturePtr]
  HumanoidMobRenderer* = ref object of MobRenderer
    babyModel*: HumanoidModel
    armorModel1*: HumanoidModel
    armorModel2*: HumanoidModel
    elytraModel*: ElytraModel
    armorTextures*: seq[MceTexturePtr]
  InsideCubeRenderer* = ref object of AppPlatformListener
    clientInstance* {.cursor.}: ClientInstance
    plane*: Vec4
    planePoint*: Vec3
    cubeMesh*: MceMesh
    material*: MceMaterialPtr
    unk98*: bool
  IronGolemRenderer* = ref object of MobRenderer
    blockTessellator* {.cursor.}: BlockTessellator
  ItemFrameRenderer* = ref object of BlockEntityRenderer
    listener*: AppPlatformListener
    meshes*: array[4, MceMesh]
    material*: MceMaterialPtr
    frameUV*: TextureUVCoordinateSet
  ItemFrameRendererFaceUV* = object
    face*: int8
    u0*: float32
    v0*: float32
    u1*: float32
    v1*: float32
  ItemInHandRenderer* = ref object of EntityShaderManager
    listener*: AppPlatformListener
    textureTessellator*: TextureTessellator
    item*: ItemInstance
    minecraftGame* {.cursor.}: MinecraftGame
    clientInstance* {.cursor.}: ClientInstance
    height*: float32
    oldHeight*: float32
    blockTessellator* {.cursor.}: BlockTessellator
    materials*: array[8, MceMaterialPtr]
    unkd4*: MceTexturePtr
    renderCalls*: HashMap[uint64, RenderCall]
    unk104*: array[16, float32]
  ItemRenderer* = ref object of EntityRenderer
    blockTessellator*: BlockTessellator
    randomOffsets*: array[16, float32]
    graphicsLoaded*: bool
    materials*: array[7, MceMaterialPtr]
    unk124*: MceTexturePtr
  ItemSpriteRenderer* = ref object of EntityRenderer
    listener*: AppPlatformListener
    item* {.cursor.}: Item
    mesh*: MceMesh
    glint*: bool
  LavaSlimeRenderer* = ref object of MobRenderer
  LeashKnotRenderer* = ref object of EntityRenderer
    model*: Model
    texture*: MceTexturePtr
  LightningBoltRenderer* = ref object of EntityRenderer
    material*: MceMaterialPtr
  LlamaRenderer* = ref object of MobRenderer
    textures*: array[21, MceTexturePtr]
  LlamaSpitRenderer* = ref object of EntityRenderer
    model*: Model
    texture*: MceTexturePtr
  MapRenderer* = ref object of EntityRenderer
    listener*: AppPlatformListener
    mapTextureGroup* {.cursor.}: MceTextureGroup
    instances*: HashMap[string, MapRendererMapInstance]
    textures*: array[2, MceTexturePtr]
    material* {.cursor.}: MceMaterialPtr
    backgroundMesh*: MceMesh
    foregroundMesh*: MceMesh
    decorationMeshes*: array[16, MceMesh]
    font* {.cursor.}: Font
  MapRendererMapInstance* = ref object
    data*: MapItemSavedData
    textureGroup*: MceTextureGroup
    dirty*: bool
    texture*: MceTexturePtr
    icons* {.cursor.}: MceTexturePtr
    material* {.cursor.}: MceMaterialPtr
    markerMaterial*: MceMaterialPtr
    labelMaterial*: MceMaterialPtr
    mesh*: ptr MceMesh
    font*: Font
  MinecartRenderer* = ref object of EntityRenderer
    model*: MinecartModel
    texture*: MceTexturePtr
    blockTessellator* {.cursor.}: BlockTessellator
  MobSpawnerRenderer* = ref object of BlockEntityRenderer
  MovingBlockEntityRenderer* = ref object of BlockEntityRenderer
    blockTessellator* {.cursor.}: BlockTessellator
    texture*: MceTexturePtr
    materials*: array[10, MceMaterialPtr]
  MushroomCowRenderer* = ref object of MobRenderer
    blockTessellator* {.cursor.}: BlockTessellator
  NpcRenderer* = ref object of HumanoidMobRenderer
    skinTextureGroup* {.cursor.}: MceTextureGroup
    guiModel*: NPCModel
  OcelotRenderer* = ref object of MobRenderer
    textures*: seq[MceTexturePtr]
  PaintingRenderer* = ref object of EntityRenderer
    listener*: AppPlatformListener
    meshes*: HashMap[uint, MceMesh]
    texture*: MceTexturePtr
  PigRenderer* = ref object of MobRenderer
    saddleTexture*: MceTexturePtr
  PistonBlockEntityRenderer* = ref object of BlockEntityRenderer
    textures*: array[2, MceTexturePtr]
    armModel*: PistonArmModel
  PlayerRenderer* = ref object of HumanoidMobRenderer
    skinTextureGroup* {.cursor.}: MceTextureGroup
    geometryGroup* {.cursor.}: GeometryGroup
  PolarBearRenderer* = ref object of MobRenderer
  RabbitRenderer* = ref object of MobRenderer
    textures*: array[7, MceTexturePtr]
  ScreenRenderer* = object
  SheepRenderer* = ref object of MobRenderer
    furModel*: Model
  ShulkerBoxRenderer* = ref object of BlockEntityRenderer
    textures*: array[16, MceTexturePtr]
    model*: ShulkerBoxModel
  ShulkerBulletRenderer* = ref object of EntityRenderer
    model*: Model
    texture*: MceTexturePtr
  ShulkerRenderer* = ref object of MobRenderer
    textures*: array[16, MceTexturePtr]
  SignRenderer* = ref object of BlockEntityRenderer
    font* {.cursor.}: Font
    model*: SignModel
    textMaterial*: MceMaterialPtr
    texture*: MceTexturePtr
  SilverfishRenderer* = ref object of MobRenderer
  SkeletonRenderer* = ref object of HumanoidMobRenderer
    texture*: MceTexturePtr
  SkullBlockRenderer* = ref object of BlockEntityRenderer
    headModel*: SkeletonHeadModel
    humanoidHeadModel*: SkeletonHeadModel
    dragonHeadModel*: DragonHeadModel
    textures*: array[6, MceTexturePtr]
  SlimeRenderer* = ref object of MobRenderer
    outerModel*: SlimeModel
    outerMaterial*: MceMaterialPtr
  SnowGolemRenderer* = ref object of MobRenderer
    listener*: AppPlatformListener
    blockTessellator* {.cursor.}: BlockTessellator
    pumpkinMesh*: MceMesh
  SpiderRenderer* = ref object of MobRenderer
    eyesTexture*: MceTexturePtr
  SquidRenderer* = ref object of MobRenderer
  StrayRenderer* = ref object of SkeletonRenderer
    overlayTexture*: MceTexturePtr
    overlayModel*: HumanoidModel
  StructureBlockRendererVertex* = object
    a*: Vec3
    b*: Vec3
    color*: int32
  StructureBlockRenderer* = ref object of BlockEntityRenderer
    blockTessellator* {.cursor.}: BlockTessellator
    texture*: MceTexturePtr
    material*: MceMaterialPtr
    vertices*: seq[StructureBlockRendererVertex]
    dispatcher*: ptr BlockEntityRenderDispatcher
  ThrownPotionRenderer* = ref object of ItemSpriteRenderer
    meshes*: array[25, MceMesh]
  TntRenderer* = ref object of EntityRenderer
    blockTessellator* {.cursor.}: BlockTessellator
  TripodCameraRenderer* = ref object of MobRenderer
  VexRenderer* = ref object of HumanoidMobRenderer
    texture*: MceTexturePtr
    chargingTexture*: MceTexturePtr
  VillagerRenderer* = ref object of MobRenderer
    textures*: seq[MceTexturePtr]
  VillagerZombieRenderer* = ref object of HumanoidMobRenderer
    textures*: seq[MceTexturePtr]
  VindicationIllagerRenderer* = ref object of HumanoidMobRenderer
    textures*: seq[MceTexturePtr]
  WitchRenderer* = ref object of MobRenderer
  WitherBossRenderer* = ref object of MobRenderer
    armorModel*: WitherBossModel
    textures*: array[3, MceTexturePtr]
  WitherSkullRenderer* = ref object of EntityRenderer
    model*: SkeletonHeadModel
    textures*: array[2, MceTexturePtr]
  WolfRenderer* = ref object of MobRenderer
    textures*: array[2, MceTexturePtr]
  AmbientOcclusionCalculator* = object
    tintSides*: bool
    seasons*: bool
    touchEdge*: bool
    faceShading*: array[6, float32]
    cache*: ptr BlockTessellatorCache
    pos*: BlockPos
    blk* {.cursor.}: Block
    baseColor*: Color
    outLightTexturePositions*: ptr BrightnessPair
    outColors*: ptr Color
  BlockGraphics* = ref object of RootObj
    blockId*: uint8
    blk* {.cursor.}: Block
    isotropicFaces*: uint32
    renderLayer*: int32
    blockShape*: BlockShape
    unk18*: bool
    brightnessGamma*: float32
    mapColor*: Color
    fancy*: bool
    soundType*: BlockSoundType
    visualShape*: AABB
    textureItems*: array[6, TextureAtlasItem]
    carriedTextureItems*: array[6, TextureAtlasItem]
    textureNames*: array[6, string]
    carriedTextureNames*: array[6, string]
  BlockOccluder* = object
    mask*: uint32
    cache*: ptr BlockTessellatorCache
  BlockTessellatorBlockInWorld* = object
    fullBlock*: FullBlock
    layer*: BlockRenderLayer
    pos*: BlockPos
    owner*: pointer
  BlockTessellator* = ref object of RootObj
    renderingExtra*: bool
    unk1*: bool
    region* {.cursor.}: BlockSource
    fixedTexture*: TextureUVCoordinateSet
    useFixedTexture*: bool
    unk2d*: bool
    unk2e*: bool
    unk2f*: bool
    renderLayer*: int32
    useForcedData*: bool
    forcedData*: uint8
    unk36*: bool
    unk37*: bool
    unk38*: array[8, Color]
    unkb8*: array[4, BrightnessPair]
    flipFace*: array[6, int32]
    unkd8*: array[0x1f4, uint8]
    guiMaterial*: MceMaterialPtr
    tessellator* {.cursor.}: Tessellator
    currentShape*: AABB
    blockMeshes*: HashMap[uint32, MceMesh]
    inWorldMeshes*: HashMap[(uint16, int32, int32, int32, int32, int), MceMesh]
    cache*: BlockTessellatorCache
    forceOpaque*: bool
  BlockTessellatorCache* = object
    origin*: BlockPos
    region* {.cursor.}: BlockSource
    lightColors*: array[8000, BrightnessPair]
    blocks*: array[8000, Unowned[Block]]
    data*: array[8000, uint8]
  BlockTextureTessellator* = object
  Rect2D* = object
    x*: int32
    y*: int32
    width*: int32
    height*: int32
    unk10*: int32
    unk14*: int32
  ChunkVisibilityCache* = object
    elements*: seq[ChunkVisibilityCacheElement]
    mask*: uint32
    shiftZ*: uint8
    shiftY*: uint8
  ChunkVisibilityCacheElement* = object
    matrix*: array[6, uint8]
    flags*: uint8
    frameCounter*: uint8
  AnvilPart* = distinct int32
  BlockRenderLayer* = distinct int32
  BlockShape* {.size: 4.} = enum
    bsInvisible = -1
    bsBlock = 0
    bsCrossTexture = 1
    bsTorch = 2
    bsFire = 3
    bsWater = 4
    bsRedDust = 5
    bsRows = 6
    bsDoor = 7
    bsLadder = 8
    bsRail = 9
    bsStairs = 10
    bsFence = 11
    bsLever = 12
    bsCactus = 13
    bsBed = 14
    bsDiode = 15
    bsIronFence = 0x12
    bsStem = 0x13
    bsVine = 0x14
    bsFenceGate = 0x15
    bsChest = 0x16
    bsLilypad = 0x17
    bsBrewingStand = 0x19
    bsPortalFrame = 0x1a
    bsCocoa = 0x1c
    bsTree = 0x1f
    bsWall = 0x20
    bsDoublePlant = 0x28
    bsFlowerPot = 0x2a
    bsAnvil = 0x2b
    bsDragonEgg = 0x2c
    bsStructureVoid = 0x30
    bsCrossTexturePoly = 0x41
    bsDoublePlantPoly = 0x42
    bsBlockHalf = 0x43
    bsTopSnow = 0x44
    bsTripwire = 0x45
    bsTripwireHook = 0x46
    bsCauldron = 0x47
    bsRepeater = 0x48
    bsComparator = 0x49
    bsHopper = 0x4a
    bsSlimeBlock = 0x4b
    bsPiston = 0x4c
    bsBeacon = 0x4d
    bsChorusPlant = 0x4e
    bsChorusFlower = 0x4f
    bsEndPortal = 0x50
    bsEndRod = 0x51
    bsEndGateway = 0x52
    bsFacingBlock = 0x54
    bsCommandBlock = 0x55
    bsTerracotta = 0x56
  BrightnessPair* = object
    sky*: Brightness
    blk*: Brightness
  ByteMask* = object
    bits*: uint8
  MemoryTrackerStats* = object
    bytes*: int32
    count*: int32
  RenderChunkBuildState* = distinct int32
  RenderChunkSortState* = distinct int32
  TerrainLayer* = distinct int32
  CullingStepFast* = object
    pos*: ChunkPos
    steps*: int16
    y*: int8
    fromFace*: int8
    cameFrom*: ByteMask
  LevelBuilder* = ref object of LevelListener
    totalRebuilds*: int64
    maxCullingSteps*: int32
    rebuildsThisFrame*: int32
    rebuildsLastFrame*: int32
    builderCount*: int32
    unk14*: bool
    useCullFrustum*: bool
    frustum*: FrustumData
    frustumOrigin*: Vec3
    cullFrustum*: FrustumData
    cullFrustumOrigin*: Vec3
    visibilityCache*: ref ChunkVisibilityCache
    cacheSide*: int32
    lastCameraChunk*: ChunkPos
    cacheDimension*: int32
    cullingQueue*: seq[CullingStepFast]
    frameCounter*: uint8
    chunkBuilders*: seq[RenderChunkBuilder]
    mainBuilder*: RenderChunkBuilder
    layerQueues*: array[13, seq[pointer]]
    levelRenderer* {.cursor.}: LevelRenderer
    camera* {.cursor.}: LevelRendererCamera
  LevelRendererAppListener* = ref object of AppPlatformListener
    owner* {.cursor.}: LevelRenderer
  LevelRenderer* = ref object of LevelListener
    appPlatformListener*: AppPlatformListener
    textures* {.cursor.}: MceTextureGroup
    meshes*: array[14, MceMesh]
    texturePtrs*: array[5, MceTexturePtr]
    destroyTextures*: seq[MceTexturePtr]
    debugRenderer*: DebugRenderer
    ticks*: int64
    blockTessellator*: BlockTessellator
    particleEngine*: ref ParticleEngine
    seasonsRenderer*: ref SeasonsRenderer
    levelRendererPlayer*: LevelRendererPlayer
    level* {.cursor.}: Level
    options* {.cursor.}: Options
    font* {.cursor.}: Font
    client* {.cursor.}: ClientInstance
    gameRenderer* {.cursor.}: GameRenderer
    localPlayer* {.cursor.}: LocalPlayer
    holographicPlatform* {.cursor.}: HolographicPlatform
    taskGroup*: TaskGroup
  LevelRendererCamera* = ref object of PlayerListener
    levelListener*: LevelListener
    renderQueues*: array[13, seq[Unowned[RenderChunk]]]
    entityQueue*: SortedMultiMap[int32, Unowned[Entity]]
    entities*: seq[Unowned[Entity]]
    blockEntities*: seq[Unowned[BlockEntity]]
    blockEntitiesAlpha*: seq[Unowned[BlockEntity]]
    shadowBlockEntities*: seq[Unowned[BlockEntity]]
    materials*: array[11, MceMaterialPtr]
    fogColor*: Color
    fogControl*: array[2, float32]
    brightnessO*: float32
    brightness*: float32
    fogEndDistance*: float32
    fogStartDistance*: float32
    fogDistance*: float32
    fogStartScale*: float32
    fogEndScale*: float32
    rainPos*: Vec3
    rainSoundCount*: int32
    unk1b4*: int32
    rainCount*: int32
    skyDarken*: float32
    averageBrightness*: float32
    frame*: uint32
    viewRadius*: int32
    unk1cc*: float32
    renderDistance*: float32
    sorterCount*: int32
    viewDestroy*: proc (chunk: var Boxed_RenderChunk) {.closure, raises: [].}
    viewBounds*: Bounds
    viewChunks*: seq[Boxed_RenderChunk]
    viewNewChunks*: seq[Boxed_RenderChunk]
    viewCircle*: bool
    lastSortPos*: BlockPos
    lastCameraPos*: Vec3
    unk26c*: array[3, int32]
    cameraPos*: Vec3
    cameraTargetPos*: Vec3
    mesh*: MceMesh
    tessellator*: Tessellator
    textureTessellator*: TextureTessellator
    cloudPos*: Vec3
    cloudsFromAbove*: bool
    cloudBuildPending*: bool
    sorterPool*: seq[RenderChunkSorter]
    waterHoleEntities*: seq[Unowned[Entity]]
    weatherRenderer*: WeatherRenderer
    underWater*: bool
    underLiquid*: bool
    underLava*: bool
    liquidChanged*: bool
    unk32c*: bool
    unk32d*: bool
    level* {.cursor.}: Level
    region* {.cursor.}: BlockSource
    dimension* {.cursor.}: Dimension
    levelRenderer* {.cursor.}: LevelRenderer
    levelBuilder*: LevelBuilder
  BlockDestructInfo* = object
    rate*: float32
    progress*: float32
  LevelRendererPlayerListener* = ref object of LevelListener
    owner* {.cursor.}: LevelRendererPlayer
  LevelRendererPlayer* = ref object of LevelRendererCamera
    cameraForward*: Vec3
    comfortRenderAdj*: Vec3
    vrComfortMove*: VrComfortMove
    destroyingBlocks*: HashMap[BlockPos, BlockDestructInfo]
    lastDestroyTime*: float64
    fovModifier*: float32
    fovModifierO*: float32
    fovOffset*: float32
    fovOffsetO*: float32
    cameraDistTarget*: float32
    cameraDistTargetO*: float32
    fixedYaw*: float32
    fixedYawO*: float32
    fixedPitch*: float32
    fixedPitchO*: float32
    roll*: float32
    rollO*: float32
    cameraDist*: float32
    overlayMaterials*: array[6, MceMaterialPtr]
    soundMapping* {.cursor.}: SoundMapping
    deferredSounds*: seq[DeferredSound]
    destroyTexture*: TextureAtlasItem
    client* {.cursor.}: ClientInstance
    localPlayer* {.cursor.}: LocalPlayer
    playerLevelRenderer* {.cursor.}: LevelRenderer
    soundPlayer* {.cursor.}: SoundPlayer
    playerLevel* {.cursor.}: Level
    holographicPlatform* {.cursor.}: HolographicPlatform
    easing*: EasingFunc
  MinimumCoveringRectangles* = object
  PrefabMeshGenerator* = object
  RenderChunk* = ref object of RootObj
    columnAboveEmpty*: bool
    sortDir*: array[3, int32]
    distanceFromPlayerSq*: float32
    position*: BlockPos
    center*: BlockPos
    dataBounds*: Bounds
    boundingBox*: AABB
    mesh*: MceMesh
    builder*: RenderChunkBuilder
    sorter*: RenderChunkSorter
    ready*: bool
    buildState*: RenderChunkBuildState
    sortState*: RenderChunkSortState
    immediateChange*: bool
    visibility*: VisibilityNode
    visibilityChanged*: bool
    faceCenters*: array[6, Vec3]
    visible*: bool
    visibleFrame*: uint32
    skyLit*: bool
    averageBrightness*: float32
    allDark*: bool
    buildTime*: float64
    dirtyTick*: Tick
    firstDirtyTick*: Tick
    indexSize*: uint32
    quadCount*: uint32
    sortRanges*: array[10, RangeIndices]
    facingQuads*: array[7, seq[uint32]]
    layerRanges*: array[13, RangeIndices]
    sortedLayerRanges*: array[13, RangeIndices]
    renderLayerRanges*: array[10, RangeIndices]
    refCount*: int32
  RenderChunkBuilder* = ref object of RootObj
    source*: ChunkViewSource
    blockTessellator*: BlockTessellator
    useVisibility*: bool
    allDark*: bool
    hasLight*: bool
    averageBrightness*: float32
    visibility*: VisibilityNode
    layerRanges*: array[13, RangeIndices]
    renderLayerRanges*: array[10, RangeIndices]
    queues* {.cursor.}: ref array[10, BlockQueue]
    tessellator*: Tessellator
    sorter*: RenderChunkSorter
    guiRendering*: bool
    buildBoundingBox*: AABB
  RenderChunkSorter* = ref object of RootObj
    indices16*: seq[uint16]
    indices32*: seq[uint32]
  TessellatorCurrentVertexPointers* = object
    pos*: ptr uint8
    color*: ptr uint8
    normal*: ptr uint8
    uv0*: ptr uint8
    uv1*: ptr uint8
    uv2*: ptr uint8
    format*: ptr MceVertexFormat
  TessellatorInterceptFn* = proc (tess: Tessellator, material: MceMaterialPtr, texture: MceTexturePtr) {.closure, raises: [].}
  Tessellator* = ref object of MemoryTracker
    current*: TessellatorCurrentVertexPointers
    indices*: seq[uint8]
    hasIndices*: bool
    indexSize*: int32
    indexCount*: int32
    vertexFormat*: MceVertexFormat
    reservedVertices*: int32
    offset*: Vec3
    scale3*: Vec3
    scale2*: Vec2
    unk68*: float32
    uvs*: array[3, Vec2]
    color*: uint32
    normal*: array[4, int8]
    quadFacing*: int8
    unk90*: seq[uint8]
    unk9c*: int32
    unka0*: int32
    tilted*: bool
    tiltMatrix*: array[16, float32]
    noColor*: bool
    voidBeginEnd*: bool
    forceIntercept*: bool
    intercept*: TessellatorInterceptFn
    vertexCount*: int32
    unk100*: int32
    tessellating*: bool
    primitiveMode*: uint8
  TessellatorProxy* = object
    tessellator* {.cursor.}: Tessellator
  TextureTessellator* = ref object of MemoryTracker
    lightDir*: Vec3
    color*: Color
    mask*: seq[bool]
    tessellator* {.cursor.}: Tessellator
  VisibilityExtimator* = ref object of RootObj
    timer*: array[0x2c, uint8]
    origin*: BlockPos
    emptyCount*: int32
    blocks*: array[4096, uint8]
    queue*: seq[ChunkBlockPos]
  VisibilityNode* = object
    faces*: array[6, uint8]
  WeatherParticleState* = object
    unk0*: float32
    unk4*: float32
    velocity*: Vec3
    pos*: Vec3
    offset*: Vec3
    noisePos*: Vec3
  WeatherParticle* = object
    prev*: WeatherParticleState
    cur*: WeatherParticleState
  WeatherRenderer* = ref object of AppPlatformListener
    player* {.cursor.}: LocalPlayer
    options* {.cursor.}: Options
    textures* {.cursor.}: MceTextureGroup
    levelRenderer* {.cursor.}: LevelRenderer
    mesh*: MceMesh
    particleCount*: int32
    vertexCount*: int32
    indexCount*: int32
    params*: array[4, array[5, float32]]
    rain*: float32
    rainTarget*: float32
    snow*: float32
    snowTarget*: float32
    boxSize*: float32
    time*: float32
    lastOcclusionTime*: float32
    lastOcclusionPos*: BlockPos
    noiseA*: PerlinSimplexNoise
    noiseB*: PerlinSimplexNoise
    particles*: array[4, array[10, WeatherParticle]]
    cameraTargetPos*: Vec3
    forward*: Vec3
    boxOrigin*: Vec3
    precipitationO*: array[4, float32]
    precipitation*: array[4, float32]
    intensity*: float32
    fogLevel*: float32
    materialRain*: MceMaterialPtr
    materialSnow*: MceMaterialPtr
  DynamicTexture* {.size: 4.} = enum
    dynBrightness = 0
    dynWeather = 1
    dynSeasonFoliage = 2
  EyeRenderingModeBit* = distinct int32
  MceBindFlagsBit* = distinct int32
  MceBufferType* {.size: 1.} = enum
    bufVertex = 0
    bufIndex = 1
    bufNone = 3
  MceFrameBufferAttachmentIdentifier* = distinct int32
  MceFrameBufferAttachmentType* {.size: 4.} = enum
    fbatNone = 0
    fbatColor = 1
    fbatDepth = 2
    fbatStencil = 3
    fbatDepthStencil = 4
  MceIndexBufferUsageMode* = distinct int32
  MceMapType* = distinct int32
  McePrimitiveMode* {.size: 1.} = enum
    primNone = 0
    primQuadList = 1
    primTriangleList = 2
    primTriangleStrip = 3
    primLineList = 4
    primLineStrip = 5
  MceRS* = distinct int32
  MceRenderFeature* = distinct int32
  MceShaderPrimitiveTypes* {.size: 1.} = enum
    sptUnknown = 0
    sptFloat1 = 1
    sptFloat2 = 2
    sptFloat3 = 3
    sptFloat4 = 4
    sptInt1 = 5
    sptInt2 = 6
    sptInt3 = 7
    sptInt4 = 8
    sptMatrix2x2 = 9
    sptMatrix3x3 = 10
    sptMatrix4x4 = 11
    sptSampler1d = 12
    sptSampler2d = 13
    sptSampler3d = 14
  MceShaderType* = distinct int32
  MceSwapChainBase* {.inheritable, pure.} = object
    description*: MceSwapChainDescription
  MceSwapChain* = object of MceSwapChainBase
  MceSwapChainDescription* = object
    unk0*: uint32
    unk4*: uint32
    format*: MceTextureFormat
    sampleDescription*: MceSampleDescription
    unk14*: uint32
    unk18*: uint8
    unk19*: uint8
  MceTextureFiltering* = distinct int32
  MceTextureFormat* = distinct int32
  MceTextureWrapping* = distinct int32
  MceVertexField* = distinct int32
  MceRenderStage* = ref object of RootObj
    screens*: seq[AbstractScreen]
    eyeRenderingModeBits*: EyeRenderingModeBit
    wasUsed*: bool
    unk15*: bool
    unk16*: bool
    unk18*: int32
  MceRenderStageWithFrameBufferObject* = ref object of MceRenderStage
    frameBuffer*: MceFrameBufferObject
    unk68*: WeakRef[ref MceTexture]
  MceMultisampledRenderStageWithFrameBufferObject* = ref object of MceRenderStageWithFrameBufferObject
    resolveSource* {.cursor.}: MceRenderStageWithFrameBufferObject
  Mce* = object
  MceAdapterDescription* = object
    unk0*: string
    unk4*: uint32
    unk8*: uint32
    unkc*: uint32
    unk10*: uint32
    unk14*: uint32
    unk18*: uint32
    unk1c*: uint32
    unk20*: uint32
    unk24*: uint32
  MceAlignmentHelper* = object
  MceAttribute* = object
    vertexField*: uint8
    location*: uint32
    unk8*: uint32
  MceBlendStateBase* {.inheritable, pure.} = object
    description*: MceBlendStateDescription
  MceBlendStateOGL* = object of MceBlendStateBase
    blendEnabled*: bool
    colorMask*: array[4, bool]
    glBlendSource*: uint32
    glBlendDestination*: uint32
    glAlphaSource*: uint32
    glAlphaDestination*: uint32
  MceBlendState* = object of MceBlendStateOGL
  MceBlendStateDescription* = object
    blendSource*: uint8
    blendDestination*: uint8
    alphaSource*: uint8
    alphaDestination*: uint8
    colorWriteMask*: uint8
    blendEnabled*: bool
    alphaToCoverage*: bool
  MceBufferBase* {.inheritable, pure.} = object
    bufferType*: MceBufferType
    stride*: uint32
    count*: uint32
    bufferSize*: uint32
    bufferOffset*: uint32
  MceBufferOGL* = object of MceBufferBase
    glBuffer*: uint32
    glTarget*: uint32
    glUsage*: uint32
  MceBuffer* = object of MceBufferOGL
  MceCamera* = object
    viewMatrixStack*: MatrixStack
    worldMatrixStack*: MatrixStack
    projectionMatrixStack*: MatrixStack
    worldRight*: Vec3
    worldUp*: Vec3
    worldForward*: Vec3
    worldPosition*: Vec3
  MceClock* = object
    accumulatedTime*: float32
    lastDeltaTime*: float32
    lastDeltaTimeSq*: float32
    currentTime*: float32
    timeScale*: float32
    paused*: bool
  MceConstantBufferConstantsBase* = ref object of RootObj
    container*: ptr MceConstantBufferContainer
  MceConstantBufferContainerBase* {.inheritable, pure.} = object
    unspecializedConstants*: seq[MceShaderConstantBase]
    constants*: seq[MceShaderConstantBase]
    buffer*: seq[uint8]
    name*: string
    unk28*: bool
  MceConstantBufferContainerOGL* = object of MceConstantBufferContainerBase
  MceConstantBufferContainer* = object of MceConstantBufferContainerOGL
  MceConstantBufferMetaData* = object
    name*: string
    uniforms*: seq[MceUniformMetaData]
  MceConstantBufferMetaDataManager* = object
    constantBuffers*: seq[MceConstantBufferMetaData]
    unkc*: SortedSet[string]
  MceDepthStencilStateBase* {.inheritable, pure.} = object
    description*: MceDepthStencilStateDescription
  MceDepthStencilStateOGL* = object of MceDepthStencilStateBase
    glDepthFunc*: uint32
    glFrontFunc*: uint32
    glFrontOps*: array[3, uint32]
    glBackFunc*: uint32
    glBackOps*: array[3, uint32]
    unk3c*: uint32
    unk40*: uint32
    unk44*: bool
  MceDepthStencilState* = object of MceDepthStencilStateOGL
  MceDepthStencilStateDescription* = object
    depthTestEnabled*: bool
    stencilTestEnabled*: bool
    depthFunc*: uint8
    frontFace*: MceStencilFaceDescription
    backFace*: MceStencilFaceDescription
    depthWriteMask*: uint8
    stencilReadMask*: uint32
    stencilWriteMask*: uint32
    stencilRef*: uint8
    stencilRefOverride*: uint8
    useStencilRefOverride*: bool
  MceDeviceInformationBase* {.inheritable, pure.} = object
    chipsetInfo*: pointer
    adapterDescription*: MceAdapterDescription
    chipsetVendorName*: string
    graphicsVersion*: string
    graphicsExtensions*: string
    tearingSupport*: bool
    nativeScreenWidth*: int32
    nativeScreenHeight*: int32
  MceDeviceInformationOGL* = object of MceDeviceInformationBase
  MceDeviceInformation* = object of MceDeviceInformationOGL
  MceChipsetInfo* = object
    name*: cstring
    unk4*: int32
  MceEnableScissorTest* = object
    enabled*: bool
    unk1*: bool
  MceEntityConstants* = ref object of MceConstantBufferConstantsBase
    overlayColor* {.cursor.}: MceShaderConstantFloat4
    tileLightColor* {.cursor.}: MceShaderConstantFloat4
    changeColor* {.cursor.}: MceShaderConstantFloat4
    glintColor* {.cursor.}: MceShaderConstantFloat4
    uvAnim* {.cursor.}: MceShaderConstantFloat4
    uvOffset* {.cursor.}: MceShaderConstantFloat2
    uvRotation* {.cursor.}: MceShaderConstantFloat2
    glintUVScale* {.cursor.}: MceShaderConstantFloat2
  MceFeatureSupportOGL* = object
    unk0*: uint32
    unk4*: uint32
    unk8*: uint16
    unka*: uint8
    vendor*: string
    renderer*: string
    unk14*: string
    unk18*: string
    features*: array[9, bool]
  MceFlipbookTextureConstants* = ref object of MceConstantBufferConstantsBase
    vOffset* {.cursor.}: MceShaderConstantFloat1
    vBlendOffset* {.cursor.}: MceShaderConstantFloat1
  MceFrameBufferAttachmentBase* = ref object of RootObj
    texture*: ref MceTexture
    arrayIndex*: uint8
    frameBuffer*: ptr MceFrameBufferObject
    description*: MceFrameBufferAttachmentDescription
    created*: bool
  MceFrameBufferAttachmentOGL* = ref object of MceFrameBufferAttachmentBase
    glRenderBuffer*: uint32
    clearMask*: uint32
    glAttachment*: uint32
  MceFrameBufferAttachment* = ref object of MceFrameBufferAttachmentOGL
  MceImageDescription* {.inheritable, pure.} = object
    width*: uint32
    height*: uint32
    format*: MceTextureFormat
    arraySize*: uint32
    isCubemap*: bool
  MceTextureDescription* {.inheritable, pure.} = object of MceImageDescription
    mipCount*: uint32
    sampleDescription*: MceSampleDescription
    bindFlags*: MceBindFlagsBit
    unk24*: bool
  MceFrameBufferAttachmentDescription* = object of MceTextureDescription
    unk28*: float32
    clearStencil*: float32
    unk30*: float32
    unk34*: float32
    attachmentType*: MceFrameBufferAttachmentType
    useTexture*: bool
    unk3d*: bool
  MceFrameBufferDescription* = object
    sampleDescription*: MceSampleDescription
    width*: uint32
    height*: uint32
  MceFrameBufferObjectBase* {.inheritable, pure.} = object
    description*: MceFrameBufferDescription
    attachments*: seq[MceFrameBufferAttachment]
    colorAttachment* {.cursor.}: MceFrameBufferAttachment
    depthStencilAttachment* {.cursor.}: MceFrameBufferAttachment
    colorAttachmentCount*: int32
    finalized*: bool
    created*: bool
  MceFrameBufferObjectOGL* = object of MceFrameBufferObjectBase
    glFrameBuffer*: uint32
    clearMask*: uint32
    drawBuffers*: seq[uint32]
    freeColorIndices*: seq[uint32]
  MceFrameBufferObject* = object of MceFrameBufferObjectOGL
  MceGlobalConstantBufferManager* = object
    containers*: seq[MceConstantBufferContainer]
    stereoEnabled*: bool
    holographic*: bool
    leftPass*: bool
  MceGlobalConstantBuffers* = object
    renderChunkConstants*: MceRenderChunkConstants
    worldConstants*: MceWorldConstants
    worldConstantsHolographic*: MceWorldConstantsHolographic
    perFrameConstants*: McePerFrameConstants
    entityConstants*: MceEntityConstants
    shaderConstants*: MceShaderConstants
    weatherConstants*: MceWeatherConstants
    flipbookTextureConstants*: MceFlipbookTextureConstants
    textConstants*: MceTextConstants
  MceImageBuffer* = object
    storage*: seq[uint8]
    subimageSize*: uint32
    arraySize*: uint32
    description*: MceImageDescription
  MceImmediateBufferOGL* = object of MceBufferOGL
  MceImmediateBuffer* = object of MceImmediateBufferOGL
  MceMaskHelperOGL* = object
  MceMaterialPtr* = ref object
    group* {.cursor.}: MceRenderMaterialGroup
    material* {.cursor.}: MceRenderMaterial
    name*: string
  MceMathUtility* = object
  MceMesh* = object
    vertexBuffer*: MceBuffer
    indexBuffer*: MceBuffer
    vertexFormat*: MceVertexFormat
    rawData*: pointer
    indexCount*: uint32
    vertexCount*: uint32
    indexSize*: uint32
    primitiveMode*: McePrimitiveMode
    indexBufferUsageMode*: MceIndexBufferUsageMode
  McePerFrameConstants* = ref object of MceConstantBufferConstantsBase
    time* {.cursor.}: MceShaderConstantFloat1
    viewPos* {.cursor.}: MceShaderConstantFloat3
    fogColor* {.cursor.}: MceShaderConstantFloat4
    fogControl* {.cursor.}: MceShaderConstantFloat2
    renderDistance* {.cursor.}: MceShaderConstantFloat1
    farChunksDistance* {.cursor.}: MceShaderConstantFloat1
  McePlatformOGL* = object
  MceQuadIndexBuffer* = ref object of AppPlatformListener
    buffer*: MceBuffer
    capacity*: uint32
    indexSize*: uint8
  MceRasterizerStateBase* {.inheritable, pure.} = object
    description*: MceRasterizerStateDescription
  MceRasterizerStateOGL* = object of MceRasterizerStateBase
    glCullFace*: uint32
    scissorEnabled*: bool
    cullEnabled*: bool
    depthBias*: float32
    slopeScaledDepthBias*: float32
  MceRasterizerState* = object of MceRasterizerStateOGL
  MceRasterizerStateDescription* = object
    depthBias*: float32
    slopeScaledDepthBias*: float32
    cullMode*: uint8
    unk9*: uint8
    scissorEnabled*: bool
  MceRenderChunkConstants* = ref object of MceConstantBufferConstantsBase
    chunkOriginAndScale* {.cursor.}: MceShaderConstantFloat4
  MceRenderContextStateBase* {.inheritable, pure.} = object
    blendState*: MceBlendStateDescription
    depthStencilState*: MceDepthStencilStateDescription
    rasterizerState*: MceRasterizerStateDescription
    samplerStates*: array[8, MceSamplerStateDescription]
    unk6c*: uint32
    unk70*: uint32
    blendStateSet*: bool
    depthStencilStateSet*: bool
    rasterizerStateSet*: bool
    unk77*: bool
    unk78*: uint32
    unk7c*: uint16
    unk7e*: uint8
    boundTextures*: array[8, ptr MceTextureBase]
    unka0*: uint8
  MceRenderContextBase* = object of MceRenderContextStateBase
    lastVertexFormat*: MceVertexFormat
    unkb4*: pointer
    unkb8*: pointer
    unkbc*: pointer
    immediateBuffer*: MceImmediateBuffer
    unke0*: uint8
    unke1*: bool
    currentFrameBuffer*: ptr MceFrameBufferObject
    swapChain*: MceSwapChain
    device*: ptr MceRenderDevice
    stencilReference*: uint8
  MceRenderContextOGL* = object of MceRenderContextBase
    activeTexture*: uint32
    lastProgram*: uint32
    boundBuffers*: array[2, uint32]
    samplerCache*: array[8, tuple[unk0: uint32, unk4: bool, dirty: bool, filtering: uint8, wrapping: uint8]]
    lockBuffer*: seq[uint8]
    defaultFrameBuffer*: uint32
    indexStride*: uint32
    unk170*: uint32
    depthRangeNear*: float32
    depthRangeFar*: float32
  MceRenderContext* = object of MceRenderContextOGL
    withinFrame*: bool
  MceRenderContextImmediate* = object
  MceRenderDeviceBase* = object of MceDeviceInformation
    attributeLists*: seq[seq[MceAttribute]]
    renderContext*: ref MceRenderContext
    deviceLost*: bool
  MceRenderDeviceOGL* = object of MceRenderDeviceBase
    featureSupport*: MceFeatureSupportOGL
  MceRenderDevice* = object of MceRenderDeviceOGL
  MceRenderGraph* = object
    stages*: seq[MceRenderStage]
    usedStages*: HashSetStd[pointer]
  MceRenderMaterial* = ref object of RootObj
    unk0*: uint32
    defines*: SortedSet[string]
    stateMask*: uint32
    unk1c*: string
    unk20*: string
    unk24*: string
    depthBias*: float32
    slopeScaledDepthBias*: float32
    shader* {.cursor.}: MceShader
    blendState*: MceBlendState
    blendStateDescription*: MceBlendStateDescription
    depthStencilState*: MceDepthStencilState
    depthStencilStateDescription*: MceDepthStencilStateDescription
    samplerStates*: array[8, MceSamplerState]
    samplerStateDescriptions*: array[8, MceSamplerStateDescription]
    rasterizerState*: MceRasterizerState
    rasterizerStateDescription*: MceRasterizerStateDescription
  MceRenderMaterialGroup* = ref object of AppPlatformListener
    materials*: HashMap[string, MceRenderMaterial]
    materialPtrs*: HashSetStd[pointer]
    listLocation*: ResourceLocation
    mutex*: uint32
    suspended*: bool
    resourcePackManager* {.cursor.}: ResourcePackManager
    resourceLoadManager*: ptr ResourceLoadManager
  MceRenderStageWithDefaultBackBuffer* = ref object of MceRenderStage
  MceRendererSettings* = object
    unk0*: int32
    format*: MceTextureFormat
    unk8*: bool
    sampleDescription*: MceSampleDescription
    unk14*: float32
    unk18*: float32
    unk1c*: uint32
    unk20*: uint32
    unk24*: float32
    unk28*: float32
    unk2c*: float32
    unk30*: bool
    unk31*: bool
    unk34*: int32
  MceSampleDescription* = object
    count*: int32
    quality*: int32
  MceSamplerStateBase* {.inheritable, pure.} = object
    description*: MceSamplerStateDescription
    textureUnit*: uint16
  MceSamplerStateOGL* = object of MceSamplerStateBase
  MceSamplerState* = object of MceSamplerStateOGL
  MceSamplerStateDescription* = object
    filtering*: uint8
    wrapping*: uint8
    unk4*: int32
  MceShaderBase* = ref object of RootObj
    unk0*: uint32
    vertexProgram* {.cursor.}: MceShaderProgram
    fragmentProgram* {.cursor.}: MceShaderProgram
    geometryProgram* {.cursor.}: MceShaderProgram
    unk10*: uint8
  MceShaderOGL* = ref object of MceShaderBase
    glProgram*: uint32
    uniforms*: seq[MceShaderUniformOGL]
    unk24*: seq[tuple[location: int32, count: int32, primitiveType: MceShaderPrimitiveTypes, used: bool, name: string]]
    unk30*: uint32
    vertexFieldFormats*: array[6, tuple[glType: uint32, count: uint32, normalized: bool]]
  MceShader* = ref object of MceShaderOGL
  MceShaderConstantBase* = ref object of RootObj
    name*: string
    count*: uint32
    offset*: uint32
    primitiveType*: MceShaderPrimitiveTypes
    dirty*: bool
  MceShaderConstantOGL* = ref object of MceShaderConstantBase
  MceShaderConstantFloat1* = ref object of MceShaderConstantOGL
    data*: pointer
  MceShaderConstantFloat2* = ref object of MceShaderConstantOGL
    data*: pointer
  MceShaderConstantFloat3* = ref object of MceShaderConstantOGL
    data*: pointer
  MceShaderConstantFloat4* = ref object of MceShaderConstantOGL
    data*: pointer
  MceShaderConstantInt1* = ref object of MceShaderConstantOGL
    data*: pointer
  MceShaderConstantInt2* = ref object of MceShaderConstantOGL
    data*: pointer
  MceShaderConstantInt3* = ref object of MceShaderConstantOGL
    data*: pointer
  MceShaderConstantInt4* = ref object of MceShaderConstantOGL
    data*: pointer
  MceShaderConstantMatrix2x2* = ref object of MceShaderConstantOGL
    data*: pointer
  MceShaderConstantMatrix3x3* = ref object of MceShaderConstantOGL
    data*: pointer
  MceShaderConstantMatrix4x4* = ref object of MceShaderConstantOGL
    data*: pointer
  MceShaderConstants* = ref object of MceConstantBufferConstantsBase
    currentColor* {.cursor.}: MceShaderConstantFloat4
    darken* {.cursor.}: MceShaderConstantFloat4
    textureDimensions* {.cursor.}: MceShaderConstantFloat3
    uvTransform* {.cursor.}: MceShaderConstantBase
  MceShaderGroup* = ref object of AppPlatformListener
    shaders*: seq[MceShader]
    programs*: HashMap[string, MceShaderProgram]
  MceShaderPrimitiveTypeHelper* = object
  MceShaderProgramBase* = ref object of RootObj
    unk0*: string
    unk4*: string
    shaderType*: uint8
    valid*: bool
  MceShaderProgramOGL* = ref object of MceShaderProgramBase
    glShader*: uint32
    uniformNames*: SortedSet[string]
  MceShaderProgram* = ref object of MceShaderProgramOGL
  MceShaderUniformOGL* = object
    location*: int32
    unk4*: int32
    primitiveType*: MceShaderPrimitiveTypes
    name*: string
    constant* {.cursor.}: MceShaderConstantBase
    container*: ptr MceConstantBufferContainer
  MceStencilFaceDescription* = object
    stencilFunc*: uint8
    unk1*: uint8
    unk2*: uint8
    unk3*: uint8
  MceTextConstants* = ref object of MceConstantBufferConstantsBase
    glyphSmoothRadius* {.cursor.}: MceShaderConstantFloat1
    glyphCutoff* {.cursor.}: MceShaderConstantFloat1
    outlineCutoff* {.cursor.}: MceShaderConstantFloat1
    outlineColor* {.cursor.}: MceShaderConstantFloat4
    shadowSmoothRadius* {.cursor.}: MceShaderConstantFloat1
    shadowColor* {.cursor.}: MceShaderConstantFloat4
    shadowOffset* {.cursor.}: MceShaderConstantFloat2
  MceTextureBase* {.inheritable, pure, byref.} = object
    description*: MceTextureDescription
    created*: bool
    ownsResource*: bool
    weakAnchor*: WeakAnchor
  MceTextureOGL* = object of MceTextureBase
    glTexture*: uint32
    unk30*: uint32
    unk34*: uint32
    unk38*: uint32
    unk3c*: uint32
  MceTexture* = object of MceTextureOGL
  MceTextureContainer* = object
    images*: seq[MceImageBuffer]
    rawImage*: string
    description*: MceTextureDescription
  MceTextureGroup* = ref object of RootObj
    textures*: SortedMap[ResourceLocation, ref TexturePair]
    loadedResources*: seq[ResourceLocationPair]
    texturePtrs*: HashSetStd[pointer]
    tickingTextures*: seq[TickingTexture]
    manualTextures*: seq[ptr TexturePair]
    resourceLoadManager*: ptr ResourceLoadManager
  MceTextureHelper* = object
  MceTextureHelperOGL* = object
  MceTexturePtr* = ref object
    group* {.cursor.}: MceTextureGroup
    texture*: ptr MceTexture
    resourceLocation*: ResourceLocation
  MceUUID* = object
    hi*: uint64
    lo*: uint64
  MceUniformMetaData* = object
    count*: uint32
    offset*: uint32
    primitiveType*: MceShaderPrimitiveTypes
    unkc*: ptr MceConstantBufferMetaData
    name*: string
  MceVertexFormat* = object
    fieldMask*: uint8
    fieldOffsets*: array[6, uint8]
    vertexSize*: uint8
    halfFloats*: bool
  MceWeatherConstants* = ref object of MceConstantBufferConstantsBase
    positionOffset* {.cursor.}: MceShaderConstantFloat4
    velocity* {.cursor.}: MceShaderConstantFloat4
    alpha* {.cursor.}: MceShaderConstantFloat4
    viewPosition* {.cursor.}: MceShaderConstantFloat4
    sizeScale* {.cursor.}: MceShaderConstantFloat4
    forward* {.cursor.}: MceShaderConstantFloat4
    uvInfo* {.cursor.}: MceShaderConstantFloat4
    particleBox* {.cursor.}: MceShaderConstantFloat4
  MceWorldConstants* = ref object of MceConstantBufferConstantsBase
    worldViewProj* {.cursor.}: MceShaderConstantBase
    world* {.cursor.}: MceShaderConstantBase
    worldView* {.cursor.}: MceShaderConstantBase
    proj* {.cursor.}: MceShaderConstantBase
  MceWorldConstantsHolographic* = ref object of MceConstantBufferConstantsBase
    worldViewProj* {.cursor.}: MceShaderConstantBase
    world* {.cursor.}: MceShaderConstantBase
    worldView* {.cursor.}: MceShaderConstantBase
    proj* {.cursor.}: MceShaderConstantBase
    unk18*: bool
    viewProjOverride*: bool
    unk1c*: Matrix
    unk5c*: Matrix
    unk9c*: Matrix
    unkdc*: Matrix
    leftShiftMat*: Matrix
    rightShiftMat*: Matrix
    matrixPatch*: Matrix
    renderTextureStereo*: bool
    matrixPatchDirty*: bool
  Model* = ref object of AppPlatformListener
    leashOffset*: Vec3
    attackTime*: float32
    young*: bool
    riding*: bool
    activeMaterial*: ptr MceMaterialPtr
    activeTexture*: ptr MceTexturePtr
    parts*: seq[ptr ModelPart]
  AgentModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    head*: ModelPart
    body*: ModelPart
    leftArm*: ModelPart
    rightArm*: ModelPart
    leftLeg*: ModelPart
    rightLeg*: ModelPart
    hovering*: bool
  AnimationController* = object
    fixedCallbacks*: seq[AnimationControllerAnimationUIControlFunctionCallback]
    renderCallbacks*: seq[AnimationControllerAnimationUIControlFunctionCallback]
  BatModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    head*: ModelPart
    body*: ModelPart
    rightWing*: ModelPart
    leftWing*: ModelPart
    rightWingTip*: ModelPart
    leftWingTip*: ModelPart
    rightEar*: ModelPart
    leftEar*: ModelPart
  BedModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
  BlazeModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    blazeBodyMaterial*: MceMaterialPtr
    unk48*: ModelPart
    unk124*: ModelPart
    unk200*: ModelPart
    unk2dc*: ModelPart
    unk3b8*: ModelPart
    unk494*: ModelPart
    unk570*: ModelPart
    unk64c*: ModelPart
    unk728*: ModelPart
    unk804*: ModelPart
    unk8e0*: ModelPart
    unk9bc*: ModelPart
    head*: ModelPart
  BoatModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
    unk1f4*: ModelPart
    unk2d0*: ModelPart
    unk3ac*: ModelPart
    unk488*: ModelPart
    unk564*: ModelPart
  ChalkboardModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    body*: ModelPart
    leftLeg*: ModelPart
    rightLeg*: ModelPart
  ChestModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
    unk1f4*: ModelPart
    unk2d0*: bool
  ChickenModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    chickenLegsMaterial*: MceMaterialPtr
    head*: ModelPart
    unk124*: ModelPart
    body*: ModelPart
    leg0*: ModelPart
    leg1*: ModelPart
    wing0*: ModelPart
    wing1*: ModelPart
    beak*: ModelPart
    comb*: ModelPart
  QuadrupedModel* = ref object of Model
    head*: ModelPart
    unk10c*: ModelPart
    body*: ModelPart
    leg0*: ModelPart
    leg1*: ModelPart
    leg2*: ModelPart
    leg3*: ModelPart
    yHeadOffs*: float32
    zHeadOffs*: float32
  CowModel* = ref object of QuadrupedModel
    defaultMaterial*: MceMaterialPtr
    mooshroomMushroomsMaterial*: MceMaterialPtr
  CreeperModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    head*: ModelPart
    body*: ModelPart
    leg0*: ModelPart
    leg1*: ModelPart
    leg2*: ModelPart
    leg3*: ModelPart
  Cube* = object
    quads*: seq[PolygonQuad]
    vertices*: array[8, VertexPT]
  DragonHeadModel* = ref object of Model
    animTime*: float32
    defaultMaterial*: MceMaterialPtr
    unk40*: ModelPart
    unk11c*: ModelPart
  ElytraModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
  EnchantingBookModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
    unk1f4*: ModelPart
    unk2d0*: ModelPart
    unk3ac*: ModelPart
    unk488*: ModelPart
    unk564*: ModelPart
  EnderCrystalModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
    unk1f4*: ModelPart
  EnderDragonModel* = ref object of Model
    unk30*: float32
    defaultMaterial*: MceMaterialPtr
    head*: ModelPart
    neck*: ModelPart
    jaw*: ModelPart
    body*: ModelPart
    rearleg*: ModelPart
    rearleg1*: ModelPart
    frontleg*: ModelPart
    frontleg1*: ModelPart
    rearlegtip*: ModelPart
    rearlegtip1*: ModelPart
    frontlegtip*: ModelPart
    frontlegtip1*: ModelPart
    rearfoot*: ModelPart
    rearfoot1*: ModelPart
    frontfoot*: ModelPart
    frontfoot1*: ModelPart
    wing*: ModelPart
    wing1*: ModelPart
    wingtip*: ModelPart
    wingtip1*: ModelPart
  HumanoidModel* = ref object of Model
    armorMaterial*: MceMaterialPtr
    armorLeatherMaterial*: MceMaterialPtr
    armorEnchantedMaterial*: MceMaterialPtr
    armorLeatherEnchantedMaterial*: MceMaterialPtr
    head*: ModelPart
    hat*: ModelPart
    body*: ModelPart
    rightArm*: ModelPart
    leftArm*: ModelPart
    rightLeg*: ModelPart
    leftLeg*: ModelPart
    rightItem*: ModelPart
    leftItem*: ModelPart
    waist*: ModelPart
    bodyArmorOffset*: ModelPart
    helmetArmorOffset*: ModelPart
    rightArmArmorOffset*: ModelPart
    leftArmArmorOffset*: ModelPart
    rightBootArmorOffset*: ModelPart
    leftBootArmorOffset*: ModelPart
    waistArmorOffset*: ModelPart
    rightLegArmorOffset*: ModelPart
    leftLegArmorOffset*: ModelPart
    sneaking*: bool
    bowAndArrow*: bool
    gliding*: bool
    glidingSpeedScale*: float32
    useItemStartupProgress*: float32
    useItemIntervalProgress*: float32
    skinAdjustments*: SkinAdjustments
    geometrySkinAdjustments*: SkinAdjustments
    unk10cc*: float32
    unk10d0*: float32
  EnderManModel* = ref object of HumanoidModel
    unk10d4*: bool
    unk10d5*: bool
    defaultMaterial*: MceMaterialPtr
    endermanHeadMaterial*: MceMaterialPtr
    endermanScaryFaceMaterial*: MceMaterialPtr
    hat10fc*: ModelPart
  EndermiteModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    bodyParts*: array[4, ptr ModelPart]
    unk58*: ModelPart
    unk134*: ModelPart
    unk210*: ModelPart
    unk2ec*: ModelPart
    unk3c8*: ModelPart
    unk4a4*: ModelPart
    unk580*: ModelPart
    unk65c*: ModelPart
    unk738*: ModelPart
    unk814*: ModelPart
    placement*: array[4, float32]
  EvocationFangModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
    unk1f4*: ModelPart
  VillagerModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    head*: ModelPart
    body*: ModelPart
    arms*: ModelPart
    leg0*: ModelPart
    leg1*: ModelPart
    nose*: ModelPart
  IllagerModel* = ref object of VillagerModel
    leftarm*: ModelPart
    rightarm*: ModelPart
  EvocationIllagerModel* = ref object of IllagerModel
    evokerMaterial*: MceMaterialPtr
  GeometryBox* = object
    mirror*: bool
    origin*: Vec3
    size*: Vec3
    uv*: TextureOffset
    inflate*: float32
  GeometryNode* = object
    mirror*: bool
    neverRender*: bool
    pivot*: Vec3
    rotation*: Vec3
    inflate*: float32
    boxes*: seq[GeometryBox]
  Geometry* = ref object of RootObj
    skinAdjustments*: SkinAdjustments
    texWidth*: float32
    texHeight*: float32
    name*: string
    nodes*: SortedMap[string, GeometryNode]
  GeometryGroupModelParent* = object
    name*: string
    parent*: string
  GeometryPtr* = object
    group* {.cursor.}: GeometryGroup
    geometry* {.cursor.}: Geometry
  AnimationControllerAnimationUIControlFunctionCallback* = object
    control*: WeakRef[UIControl]
    callback*: proc (step: MceTimeStep): int32 {.closure, raises: [].}
  DlcDependency* = object
  InheritanceTreeNodeGeometryGroupModelParent* = ref object
    name*: string
    parent*: string
    json*: JsonValue
    children*: seq[Unowned[InheritanceTreeNodeGeometryGroupModelParent]]
  InheritanceTree_GeometryGroup_ModelParent* = object
    nodes*: HashMap[string, InheritanceTreeNodeGeometryGroupModelParent]
  MinecoinModel* = object
  MinecoinPurchaseDetails* = object
  MinecoinTransactionContext* = object
  PatchNotesModel* = object
  Purchase* = object
  QueryResult* = distinct int32
  RealmsAPICompatibility* = distinct int32
  RealmsAPIGenericStatus* = distinct int32
  RealmsAPIInviteAction* = distinct int32
  RealmsAPIJoinStatus* = distinct int32
  RealmsCreateParams* = object
  RealmsInvite* = distinct int32
  RealmsInviteId* = distinct int32
  RealmsInvitedPlayer* = distinct int32
  RealmsOfferPeriod* = distinct int32
  RealmsOfferTier* = distinct int32
  RealmsOfferType* = distinct int32
  RealmsPurchaseDetails* = object
  RealmsRealmsConfigInfo* = distinct int32
  RealmsSubscriptionInfo* = distinct int32
  RealmsTransactionContext* = object
  RealmsWorld* = object
  RealmsWorldId* = distinct int32
  StoreCatalogItemModel* = object
  TextureOffset* = object
    x*: int32
    y*: int32
  TransactionContext* = object
  TransactionStatus* = distinct int32
  VertexPT* = object
    pos*: Vec3
    u*: float32
    v*: float32
  WorldType* = distinct int32
  GhastModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    body*: ModelPart
    unk118*: ModelPart
    unk1f4*: ModelPart
    unk2d0*: ModelPart
    unk3ac*: ModelPart
    unk488*: ModelPart
    unk564*: ModelPart
    unk640*: ModelPart
    unk71c*: ModelPart
    unk7f8*: ModelPart
  GuardianModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    head*: ModelPart
    eye*: ModelPart
    tailpart0*: ModelPart
    tailpart1*: ModelPart
    tailpart2*: ModelPart
    spikepart0*: ModelPart
    spikepart1*: ModelPart
    spikepart2*: ModelPart
    spikepart3*: ModelPart
    spikepart4*: ModelPart
    spikepart5*: ModelPart
    spikepart6*: ModelPart
    spikepart7*: ModelPart
    spikepart8*: ModelPart
    spikepart9*: ModelPart
    spikepart10*: ModelPart
    spikepart11*: ModelPart
  HorseModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    horseLeatherArmorMaterial*: MceMaterialPtr
    horseSaddleMaterial*: MceMaterialPtr
    horseHairMaterial*: MceMaterialPtr
    head*: ModelPart
    uMouth*: ModelPart
    lMouth*: ModelPart
    ear1*: ModelPart
    ear2*: ModelPart
    muleEarL*: ModelPart
    muleEarR*: ModelPart
    neck*: ModelPart
    headSaddle*: ModelPart
    mane*: ModelPart
    body*: ModelPart
    tailA*: ModelPart
    tailB*: ModelPart
    tailC*: ModelPart
    leg1A*: ModelPart
    leg1B*: ModelPart
    leg1C*: ModelPart
    leg2A*: ModelPart
    leg2B*: ModelPart
    leg2C*: ModelPart
    leg3A*: ModelPart
    leg3B*: ModelPart
    leg3C*: ModelPart
    leg4A*: ModelPart
    leg4B*: ModelPart
    leg4C*: ModelPart
    bag1*: ModelPart
    bag2*: ModelPart
    saddle*: ModelPart
    saddleB*: ModelPart
    saddleC*: ModelPart
    saddleL*: ModelPart
    saddleL2*: ModelPart
    saddleR*: ModelPart
    saddleR2*: ModelPart
    saddleMouthL*: ModelPart
    saddleMouthR*: ModelPart
    saddleMouthLine*: ModelPart
    saddleMouthLineR*: ModelPart
  ZombieModel* = ref object of HumanoidModel
    defaultMaterial*: MceMaterialPtr
  HuskModel* = ref object of ZombieModel
    huskMaterial*: MceMaterialPtr
    huskClothesMaterial*: MceMaterialPtr
    hat10f8*: ModelPart
    leftSleeve*: ModelPart
    rightSleeve*: ModelPart
  IronGolemModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    head*: ModelPart
    body*: ModelPart
    arm0*: ModelPart
    arm1*: ModelPart
    leg0*: ModelPart
    leg1*: ModelPart
  LavaSlimeModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
    unk1f4*: ModelPart
    unk2d0*: ModelPart
    unk3ac*: ModelPart
    unk488*: ModelPart
    unk564*: ModelPart
    unk640*: ModelPart
    insideCube*: ModelPart
  LeashKnotModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
  LlamaModel* = ref object of QuadrupedModel
    defaultMaterial*: MceMaterialPtr
    chest1*: ModelPart
    chest2*: ModelPart
  LlamaSpitModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    body*: ModelPart
  MinecartModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
    unk1f4*: ModelPart
    unk2d0*: ModelPart
    unk3ac*: ModelPart
  ModelPart* = object
    pos*: Vec3
    unk0c*: Vec3
    offset*: Vec3
    rot*: Vec3
    scale*: float32
    mirror*: bool
    visible*: bool
    cubes*: seq[Cube]
    children*: seq[ptr ModelPart]
    texWidth*: float32
    texHeight*: float32
    material*: ptr MceMaterialPtr
    texOffset*: TextureOffset
    neverRender*: bool
    mesh*: MceMesh
    compiledScale*: float32
    origin*: Vec3
  NPCModel* = ref object of HumanoidModel
    defaultMaterial*: MceMaterialPtr
    arms*: ModelPart
    leg0*: ModelPart
    leg1*: ModelPart
    nose*: ModelPart
  ObjModel* = object
    name*: string
    positions*: seq[Vec3]
    unk10*: seq[Vec3]
    uvs*: seq[Vec2]
    colors*: seq[uint32]
    unk34*: seq[int32]
  OcelotModel* = ref object of Model
    state*: int32
    defaultMaterial*: MceMaterialPtr
    head*: ModelPart
    body*: ModelPart
    tail1*: ModelPart
    tail2*: ModelPart
    backLegL*: ModelPart
    backLegR*: ModelPart
    frontLegL*: ModelPart
    frontLegR*: ModelPart
  PigModel* = ref object of QuadrupedModel
    defaultMaterial*: MceMaterialPtr
  PistonArmModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
    unk1f4*: ModelPart
  PlayerModel* = ref object of HumanoidModel
    defaultMaterial*: MceMaterialPtr
    playerAlphatestMaterial*: MceMaterialPtr
    rightSleeve*: ModelPart
    leftSleeve*: ModelPart
    leftPants*: ModelPart
    leftLegging*: ModelPart
    leftSock*: ModelPart
    leftBoot*: ModelPart
    rightPants*: ModelPart
    rightLegging*: ModelPart
    rightSock*: ModelPart
    rightBoot*: ModelPart
    jacket*: ModelPart
    belt*: ModelPart
    cape*: ModelPart
    helmet*: ModelPart
    bodyArmor*: ModelPart
    leftArmArmor*: ModelPart
    rightArmArmor*: ModelPart
  PolarBearModel* = ref object of QuadrupedModel
    unk63c*: float32
    unk640*: float32
    defaultMaterial*: MceMaterialPtr
  PolygonQuad* = object
    flipped*: bool
    vertices*: array[4, VertexPT]
  RabbitModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    rearFootLeft*: ModelPart
    rearFootRight*: ModelPart
    haunchLeft*: ModelPart
    haunchRight*: ModelPart
    body*: ModelPart
    frontLegLeft*: ModelPart
    frontLegRight*: ModelPart
    head*: ModelPart
    earRight*: ModelPart
    earLeft*: ModelPart
    tail*: ModelPart
    nose*: ModelPart
    jumpFactor*: float32
  SheepModel* = ref object of QuadrupedModel
    defaultMaterial*: MceMaterialPtr
    headXRot*: float32
  ShulkerBoxModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
    unk1f4*: float32
  ShulkerBulletModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
  ShulkerModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    head*: ModelPart
    lid*: ModelPart
    base*: ModelPart
    peekAmount*: float32
    peekAngle*: float32
  SignModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
  SilverfishModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    silverfishLayersMaterial*: MceMaterialPtr
    bodyParts*: array[7, ptr ModelPart]
    bodyLayers*: array[3, ptr ModelPart]
    unk70*: ModelPart
    unk14c*: ModelPart
    unk228*: ModelPart
    unk304*: ModelPart
    unk3e0*: ModelPart
    unk4bc*: ModelPart
    unk598*: ModelPart
    unk674*: ModelPart
    unk750*: ModelPart
    unk82c*: ModelPart
  SkeletonHeadModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
  SkeletonModel* = ref object of ZombieModel
    skeletonMaterial*: MceMaterialPtr
  SkinModel* = object
    skin*: ptr Skin
    repository* {.cursor.}: SkinRepository
    userManager*: pointer
  SlimeModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    cube*: ModelPart
    eye0*: ModelPart
    eye1*: ModelPart
    mouth*: ModelPart
  SnowGolemModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    snowGolemPumpkinMaterial*: MceMaterialPtr
    piece1*: ModelPart
    piece2*: ModelPart
    head*: ModelPart
    arm1*: ModelPart
    arm2*: ModelPart
  SpiderModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    head*: ModelPart
    body0*: ModelPart
    body1*: ModelPart
    leg0*: ModelPart
    leg1*: ModelPart
    leg2*: ModelPart
    leg3*: ModelPart
    leg4*: ModelPart
    leg5*: ModelPart
    leg6*: ModelPart
    leg7*: ModelPart
  SquidModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    body*: ModelPart
    tentacle1*: ModelPart
    tentacle2*: ModelPart
    tentacle3*: ModelPart
    tentacle4*: ModelPart
    tentacle5*: ModelPart
    tentacle6*: ModelPart
    tentacle7*: ModelPart
    tentacle8*: ModelPart
  StrayModel* = ref object of SkeletonModel
    material10ec*: MceMaterialPtr
  TripodCameraModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    unk3c*: ModelPart
    unk118*: ModelPart
    unk1f4*: ModelPart
    unk2d0*: ModelPart
    unk3ac*: ModelPart
    renderer* {.cursor.}: TripodCameraRenderer
  VexModel* = ref object of HumanoidModel
    defaultMaterial*: MceMaterialPtr
    leftwing*: ModelPart
    rightwing*: ModelPart
  VillagerZombieModel* = ref object of HumanoidModel
    defaultMaterial*: MceMaterialPtr
  VindicationIllagerModel* = ref object of HumanoidModel
    defaultMaterial*: MceMaterialPtr
    arms*: ModelPart
    nose*: ModelPart
  WitchModel* = ref object of VillagerModel
    unk564*: bool
    witchMaterial*: MceMaterialPtr
    hat*: ModelPart
    hat2*: ModelPart
    hat3*: ModelPart
    hat4*: ModelPart
  WitherBossModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    upperBodyPart1*: ModelPart
    upperBodyPart2*: ModelPart
    upperBodyPart3*: ModelPart
    head1*: ModelPart
    head2*: ModelPart
    head3*: ModelPart
  WolfModel* = ref object of Model
    defaultMaterial*: MceMaterialPtr
    head*: ModelPart
    upperBody*: ModelPart
    body*: ModelPart
    leg0*: ModelPart
    leg1*: ModelPart
    leg2*: ModelPart
    leg3*: ModelPart
    tail*: ModelPart
  Particle* = ref object of RootObj
    unk4*: float32
    lifetime*: int32
    uv*: TextureUVCoordinateSet
    uOffset*: float32
    vOffset*: float32
    age*: int32
    vertexAge*: int32
    size*: float32
    gravity*: float32
    color*: Color
    lightColor*: Color
    kind*: ParticleType
    layer*: int32
    unk70*: bool
    roll*: float32
    oldRoll*: float32
    vertexData*: array[5, float32]
    region* {.cursor.}: BlockSource
    velocity*: Vec3
    pos*: Vec3
    oldPos*: Vec3
    noPhysics*: bool
    onGround*: bool
    aabb*: AABB
  HeartParticle* = ref object of Particle
    baseSize*: float32
  AngryVillagerParticle* = ref object of HeartParticle
  BlockForceFieldParticle* = ref object of Particle
    fadeout*: bool
  BreakingItemParticle* = ref object of Particle
    item* {.cursor.}: Item
  BubbleParticle* = ref object of Particle
  CritParticle* = ref object of Particle
    visible*: bool
    baseSize*: float32
  CustomParticle* = ref object of RootObj
  DragonBreathParticle* = ref object of Particle
    baseSize*: float32
    landed*: bool
  DripParticle* = ref object of Particle
    hangTime*: int32
  EnchantingTableParticle* = ref object of Particle
    baseSize*: float32
    startPos*: Vec3
  EndRodParticle* = ref object of Particle
    fadeColor*: Color
    baseTex*: int32
  ExplodeParticle* = ref object of Particle
  FallingDustParticle* = ref object of Particle
    baseSize*: float32
    unkdc*: int32
    rollSpeed*: float32
    unke4*: bool
  FlameParticle* = ref object of Particle
    baseSize*: float32
  ParticleType* {.size: 4.} = enum

    ptNone = 0
    ptBubble = 1
    ptCrit = 2
    ptUnk3 = 3
    ptSmoke = 4
    ptExplode = 5
    ptEvaporation = 6
    ptFlame = 7
    ptLava = 8
    ptLargeSmoke = 9
    ptRedDust = 10
    ptUnk11 = 11
    ptIconCrack = 12
    ptSnowballPoof = 13
    ptLargeExplode = 14
    ptHugeExplosion = 15
    ptMobFlame = 16
    ptHeart = 17
    ptTerrain = 18
    ptTownAura = 19
    ptPortal = 20
    ptWaterSplash = 21
    ptWaterWake = 22
    ptDripWater = 23
    ptDripLava = 24
    ptFallingDust = 25
    ptMobSpell = 26
    ptMobSpellAmbient = 27
    ptMobSpellInstantaneous = 28
    ptInk = 29
    ptSlime = 30
    ptRainSplash = 31
    ptVillagerAngry = 32
    ptVillagerHappy = 33
    ptEnchantingTable = 34
    ptTrackingEmitter = 35
    ptNote = 36
    ptWitchSpell = 37
    ptCarrotBoost = 38
    ptUnk39 = 39
    ptUnk40 = 40
    ptDragonBreath = 41
    ptSpit = 42
    ptTotem = 43
    ptFood = 44
  SuspendedTownParticle* = ref object of Particle
  HappyVillagerParticle* = ref object of SuspendedTownParticle
  HugeExplosionParticle* = ref object of Particle
    baseTex*: int32
  HugeExplosionSeedParticle* = ref object of Particle
  InkParticle* = ref object of Particle
    startSize*: float32
    endSize*: float32
  LavaParticle* = ref object of Particle
    baseSize*: float32
  MiningFatigueParticle* = ref object of CustomParticle
    unk4*: int32
    removed*: bool
  MobFlameParticle* = ref object of Particle
    baseSize*: float32
    entityId*: EntityUniqueID
    offset*: Vec3
    rise*: float32
  NoteParticle* = ref object of Particle
    baseSize*: float32
  ParticleEngine* = object
    pools*: array[45, seq[Particle]]
    level* {.cursor.}: Level
    layers*: array[4, HashMap[ptr MceTexture, seq[Particle]]]
    customParticles*: seq[CustomParticle]
    seasonsRenderer*: ptr SeasonsRenderer
    random*: Random
    materials*: array[3, MceMaterialPtr]
    maxParticles*: array[45, int32]
    counts*: array[45, int32]
  PortalParticle* = ref object of Particle
    baseSize*: float32
    startPos*: Vec3
  WaterDropParticle* = ref object of Particle
  RainSplashParticle* = ref object of WaterDropParticle
  RedDustParticle* = ref object of Particle
    baseSize*: float32
  RisingRedDustParticle* = ref object of Particle
    baseSize*: float32
    rise*: float32
    unke0*: float32
    unke4*: int32
  SmokeParticle* = ref object of Particle
    baseSize*: float32
  SpellParticle* = ref object of Particle
    baseTex*: int32
  SplashParticle* = ref object of WaterDropParticle
  TakeAnimationParticle* = ref object of CustomParticle
    level* {.cursor.}: Level
    item*: ItemEntity
    targetId*: EntityUniqueID
    offset*: Vec3
    age*: int32
    lifetime*: int32
  TerrainParticle* = ref object of Particle
    graphics* {.cursor.}: BlockGraphics
    tex*: TextureUVCoordinateSet
    fullBlock*: FullBlock
  TotemParticle* = ref object of Particle
    baseTex*: int32
  TrackingEmitter* = ref object of Particle
    entityId*: EntityUniqueID
    emitKind*: ParticleType
  WaterWakeParticle* = ref object of Particle
  AbstractScreenSetupCleanupStrategy* = ref object of RootObj
  BatchKey* {.inheritable, pure.} = object
    batchType*: UIBatchType
    unk4*: int32
    unk8*: int32
    unkc*: float32
    color*: Color
    clippingState*: BatchClippingState
    unk34*: string
    textures*: array[2, ResourceLocation]
  ComponentRenderBatch* = object of BatchKey
    unk50*: bool
    unk51*: bool
    unk54*: uint32
    customRenderInstances*: seq[Unowned[CustomRenderComponent]]
    spriteInstances*: seq[Unowned[SpriteComponent]]
    textInstances*: seq[Unowned[TextComponent]]
  DefaultGameRendererCompositorStage* = ref object of MceRenderStageWithDefaultBackBuffer
    client* {.cursor.}: ClientInstance
  DefaultLevelDrawSetupCleanupStrategy* = ref object of AbstractScreenSetupCleanupStrategy
    client* {.cursor.}: ClientInstance
  DefaultUIScreenSetupCleanupStrategy* = ref object of AbstractScreenSetupCleanupStrategy
    client* {.cursor.}: ClientInstance
  DefaultMonoscopicScreenSetupCleanupStrategy* = ref object of DefaultUIScreenSetupCleanupStrategy
  DefaultUIRendererCompositorStage* = ref object of MceRenderStage
    unk1c*: bool
    client* {.cursor.}: ClientInstance
  DeferredSound* = object
    name*: string
    position*: Vec3
    unk10*: float32
    unk14*: float32
  TickingTexture* = ref object of RootObj
    uv*: TextureUVCoordinateSet
    replicationCount*: int32
  FlipbookTexture* = ref object of TickingTexture
    frames*: seq[int32]
    textureGroup* {.cursor.}: MceTextureGroup
    texture*: MceTexturePtr
    material*: MceMaterialPtr
    mesh*: MceMesh
    location*: ResourceLocation
    frameTime*: float32
    unkd0*: int32
    frameCount*: int32
    ticksPerFrame*: int32
    unkdc*: int32
    unke0*: int32
    unke4*: int32
  Font* = ref object of AppPlatformListener
    unk8*: int32
    unkc*: bool
    unkd*: bool
    unke*: bool
    unkf*: bool
    currentColor*: Color
    caretColor*: Color
    formatFlags*: uint32
    unk34*: bool
    material*: MceMaterialPtr
    materialSmooth*: MceMaterialPtr
    materialMsdf*: MceMaterialPtr
    colorTable*: array[32, Color]
    unk25c*: int32
    unk260*: int32
    fontName*: string
    unicodeFontName*: string
    textureGroup* {.cursor.}: MceTextureGroup
    isMsdf*: bool
    glyphWidths*: array[256, float32]
    unicodeWidths*: HashMap[int32, float32]
    unicodeOffsets*: HashMap[int32, float32]
    random*: Random
    textCache*: SortedMap[FontTextKey, seq[FontTextObject]]
    obfuscatedTextIndex*: int32
    obfuscatedTime*: float32
  FontGlyphQuad* = object
    x*: float32
    y*: float32
    unk8*: float32
    unkc*: float32
    u*: float32
    v*: float32
    unk18*: int32
    color*: Color
  FontTextObjectPage* = object
    mesh*: MceMesh
    texture*: MceTexturePtr
  FontTextObject* = object
    pages*: seq[FontTextObjectPage]
    color*: Color
    isUnicode*: bool
    unk1d*: bool
  FontTextKey* = object
    text*: string
    color*: Color
  BatchClippingState* = object
    unk0*: float32
    unk4*: float32
    unk8*: float32
    unkc*: float32
    enabled*: bool
    unk11*: bool
  BatchVisualState* = object
    alpha*: float32
    propagatedAlpha*: float32
  PaletteColor* {.size: 1.} = enum
    pcWhite = 0
    pcOrange = 1
    pcMagenta = 2
    pcLightBlue = 3
    pcYellow = 4
    pcLightGreen = 5
    pcPink = 6
    pcGray = 7
    pcSilver = 8
    pcCyan = 9
    pcPurple = 10
    pcBlue = 11
    pcBrown = 12
    pcGreen = 13
    pcRed = 14
    pcBlack = 15
  ParsedAtlasNode* = object
    name*: string
    quad*: bool
    elements*: seq[seq[ParsedAtlasNodeElement]]
  UIBatchType* = distinct int32
  Gl* = object
  GlVersion* = object
    major*: int32
    minor*: int32
    unk8*: uint16
    unka*: bool
  HoloUIScreenSetupCleanupStrategy* = ref object of AbstractScreenSetupCleanupStrategy
    client* {.cursor.}: ClientInstance
    savedMatrixPatch*: Matrix
  HoloHUDScreenSetupCleanupStrategy* = ref object of HoloUIScreenSetupCleanupStrategy
  HoloIngameUIScreenSetupCleanupStrategy* = ref object of AbstractScreenSetupCleanupStrategy
    client* {.cursor.}: ClientInstance
    savedMatrixPatch*: Matrix
  HoloPlayspaceSetupCleanupStrategy* = ref object of AbstractScreenSetupCleanupStrategy
    client* {.cursor.}: ClientInstance
    savedMatrixPatch*: Matrix
  HoloRealitySetupCleanupStrategy* = ref object of AbstractScreenSetupCleanupStrategy
    client* {.cursor.}: ClientInstance
    savedMatrixPatch*: Matrix
  HoloScreenSetupCleanupStrategy* = ref object of AbstractScreenSetupCleanupStrategy
    savedMatrixPatch*: Matrix
  HoloViewerSetupCleanupStrategy* = ref object of AbstractScreenSetupCleanupStrategy
    client* {.cursor.}: ClientInstance
    savedMatrixPatch*: Matrix
  LightTexture* = object
    lastData*: LightTextureData
    texturePair*: ptr TexturePair
  MultisampledGameRenderStageWithFrameBufferObject* = ref object of MceMultisampledRenderStageWithFrameBufferObject
    client* {.cursor.}: ClientInstance
  NinePatchDescription* = object
    u*: array[4, float32]
    v*: array[4, float32]
    unk20*: array[4, float32]
    imageWidth*: int32
    imageHeight*: int32
  NinePatchFactory* = object
    textureGroup* {.cursor.}: MceTextureGroup
    location*: ResourceLocation
    width*: int32
    height*: int32
  Palette* = object
  ParsedAtlasNodeElement* = object
    location*: ResourceLocation
    unkc*: Color
    uv*: TextureUVCoordinateSet
    unk40*: float32
    unk44*: Color
    unk54*: Color
    unk64*: float32
  PostprocessingManager* = object
    mutex*: uint32
    lockedChunks*: HashSetStd[ChunkPos]
    multithreaded*: bool
  PostprocessingManagerOwns* = object
    pos*: ChunkPos
  RenderGraphContext* {.inheritable, pure.} = object
    uiScreenContext*: UIScreenContext
    renderContext*: ptr MceRenderContext
    camera*: ptr MceCamera
    clock*: ptr MceClock
    globalConstantBuffers*: ptr MceGlobalConstantBuffers
    globalConstantBufferManager*: ptr MceGlobalConstantBufferManager
  ScreenContext* = object of RenderGraphContext
    unk24*: uint16
  ScreenContextHelper* = object
  ScreenCuller* = object
    frustum*: FrustumData
  RenderControlMetadata* = object
    control*: UIControl
    clippingState*: BatchClippingState
    visualState*: BatchVisualState
  ScreenRenderBatch* = object
    renderControls*: seq[RenderControlMetadata]
    batches*: seq[ComponentRenderBatch]
    textureStates*: HashMap[uint32, tuple[texture: MceTexturePtr, used: bool]]
  ScreenSetupCleanupHelper* = object
  ShaderColor* = object
    color*: Color
    dirty*: bool
  TextureAtlas* = ref object of AppPlatformListener
    textureGroup* {.cursor.}: MceTextureGroup
    resourcePackManager* {.cursor.}: ResourcePackManager
    items*: HashMap[string, TextureAtlasItem]
    location*: ResourceLocation
    defaultItem*: TextureAtlasItem
    tiles*: seq[TextureAtlasTile]
    parsedNodes*: seq[ParsedAtlasNode]
    atlasTextureName*: string
    description*: MceTextureDescription
    unk90*: int32
    padSize*: int32
    atlasFaceSize*: Vec2
  TextureAtlasItem* = object
    name*: string
    parsedNodeIndex*: int32
    uvs*: seq[seq[TextureUVCoordinateSet]]
  TextureAtlasTile* = object
    location*: ResourceLocation
    unkc*: Color
    uvs*: seq[ptr TextureUVCoordinateSet]
    textureData*: ptr MceTextureContainer
    unk2c*: bool
    unk30*: float32
    unk34*: Color
    unk44*: Color
  TexturePair* = object of MceTexture
    textureData*: MceTextureContainer
    unk78*: bool
  TextureUVCoordinateSet* = object
    weight*: float32
    u0*: float32
    v0*: float32
    u1*: float32
    v1*: float32
    texWidth*: uint16
    texHeight*: uint16
    sourceFile*: ResourceLocation
  TickingTextureFactory* = object
  TickingTextureStage* = ref object of MceRenderStageWithFrameBufferObject
    created*: bool
    client* {.cursor.}: ClientInstance
    texture*: MceTexturePtr
  LeveldbArena* = object
    allocPtr*: LeveldbBuf
    allocBytesRemaining*: uint32
    blocks*: seq[LeveldbBuf]
    memoryUsage*: uint32
  LeveldbBlock* = object
    data*: LeveldbBuf
    size*: uint32
    restartOffset*: uint32
    owned*: bool
  LeveldbIterator* = ref object of RootObj
    cleanup*: LeveldbIteratorCleanup
  LeveldbBlockIter* = ref object of LeveldbIterator
    comparator* {.cursor.}: LeveldbComparator
    data*: LeveldbBuf
    restarts*: uint32
    numRestarts*: uint32
    current*: uint32
    restartIndex*: uint32
    keyStr*: string
    valueSlice*: LeveldbSlice
    statusVal*: LevelDbStatus
  LeveldbBlockBuilder* = object
    options*: ptr LeveldbOptions
    buffer*: string
    restarts*: seq[uint32]
    counter*: int32
    finished*: bool
    lastKey*: string
  LeveldbBlockHandle* = object
    offset*: uint64
    size*: uint64
  LeveldbFilterPolicy* = ref object of RootObj
  LeveldbBloomFilterPolicy* = ref object of LeveldbFilterPolicy
    bitsPerKey*: uint32
    k*: uint32
  LeveldbComparator* = ref object of RootObj
  LeveldbBytewiseComparatorImpl* = ref object of LeveldbComparator
  LeveldbCacheDeleter* = proc (key: LeveldbSlice, value: pointer) {.nimcall, raises: [].}
  LeveldbCache* = ref object of RootObj
    rep*: pointer
  LeveldbCompaction* = object
    level*: int32
    maxOutputFileSize*: uint64
    inputVersion*: ptr LeveldbVersion
    edit*: LeveldbVersionEdit
    inputs*: array[2, seq[ptr LeveldbFileMetaData]]
    grandparents*: seq[ptr LeveldbFileMetaData]
    grandparentIndex*: uint32
    seenKey*: bool
    overlappedBytes*: int64
    levelPtrs*: array[7, uint32]
  LeveldbCompressor* = ref object of RootObj
    inputBytes*: uint64
    compressedBytes*: uint64
    uniqueCompressionID*: int8
  LeveldbDB* = ref object of RootObj
  LeveldbDBImpl* = ref object of LeveldbDB
    env*: LeveldbEnv
    internalComparator*: LeveldbInternalKeyComparator
    internalFilterPolicy*: LeveldbInternalFilterPolicy
    options*: LeveldbOptions
    ownsInfoLog*: bool
    ownsCache*: bool
    dbname*: string
    tableCache*: ptr LeveldbTableCache
    dbLock*: LeveldbFileLock
    mutex*: LeveldbPortMutex
    shuttingDown*: pointer
    bgCv*: LeveldbPortCondVar
    mem*: ptr LeveldbMemTable
    imm*: ptr LeveldbMemTable
    hasImm*: pointer
    logfile*: LeveldbWritableFile
    logfileNumber*: uint64
    log*: ptr LeveldbLogWriter
    seed*: uint32
    writers*: seq[ptr LeveldbDBImplWriter]
    tmpBatch*: ptr LeveldbWriteBatch
    snapshots*: LeveldbSnapshotImpl
    pendingOutputs*: SortedSet[uint64]
    bgCompactionScheduled*: bool
    suspendingCompaction*: pointer
    manualCompaction*: ptr LeveldbDBImplManualCompaction
    versions*: ptr LeveldbVersionSet
    bgError*: LevelDbStatus
    stats*: array[7, LeveldbDBImplCompactionStats]
  LeveldbDBImplCompactionStateOutput* = object
    number*: uint64
    fileSize*: uint64
    smallest*: LeveldbInternalKey
    largest*: LeveldbInternalKey
  LeveldbDBImplManualCompaction* = object
    level*: int32
    done*: bool
    begin*: ptr LeveldbInternalKey
    `end`*: ptr LeveldbInternalKey
    tmpStorage*: LeveldbInternalKey
  LeveldbDBImplCompactionStats* = object
    micros*: int64
    bytesRead*: int64
    bytesWritten*: int64
  LeveldbLogReaderReporter* = ref object of RootObj
  LeveldbDBImplLogReporter* = ref object of LeveldbLogReaderReporter
    env* {.cursor.}: LeveldbEnv
    infoLog* {.cursor.}: LeveldbLogger
    fname*: string
    status*: ptr LevelDbStatus
  LeveldbDBImplIterState* = object
    mu*: ptr LeveldbPortMutex
    version*: ptr LeveldbVersion
    mem*: ptr LeveldbMemTable
    imm*: ptr LeveldbMemTable
  LeveldbDBIter* = ref object of LeveldbIterator
    db* {.cursor.}: LeveldbDBImpl
    userComparator* {.cursor.}: LeveldbComparator
    iter*: LeveldbIterator
    sequence*: uint64
    statusField*: LevelDbStatus
    savedKey*: string
    savedValue*: string
    direction*: int32
    validField*: bool
    rnd*: uint32
    bytesCounter*: int32
  LeveldbEmptyIterator* = ref object of LeveldbIterator
    statusVal*: LevelDbStatus
  LeveldbEnvFunction* = proc (arg: pointer) {.nimcall, raises: [].}
  LeveldbStartThreadState* = object
    userFunction*: LeveldbEnvFunction
    arg*: pointer
  LeveldbFileLock* = ref object of RootObj
  LeveldbFilterBlockBuilder* = object
    policy* {.cursor.}: LeveldbFilterPolicy
    keys*: string
    start*: seq[uint32]
    result*: string
    tmpKeys*: seq[LeveldbSlice]
    filterOffsets*: seq[uint32]
  LeveldbFilterBlockReader* = object
    policy*: LeveldbFilterPolicy
    data*: LeveldbBuf
    offset*: LeveldbBuf
    num*: uint32
    baseLg*: uint32
  LeveldbFooter* = object
    metaindexHandle*: LeveldbBlockHandle
    indexHandle*: LeveldbBlockHandle
  LeveldbInternalFilterPolicy* = ref object of LeveldbFilterPolicy
    userPolicy* {.cursor.}: LeveldbFilterPolicy
  LeveldbInternalKey* = object
    rep*: string
  LeveldbInternalKeyComparator* = ref object of LeveldbComparator
    userComparator* {.cursor.}: LeveldbComparator
  LeveldbCleanupFunction* = proc (arg1: pointer, arg2: pointer) {.nimcall, raises: [].}
  LeveldbIteratorCleanup* = object
    fn*: LeveldbCleanupFunction
    arg1*: pointer
    arg2*: pointer
    next*: ptr LeveldbIteratorCleanup
  LeveldbLogReader* = object
    file* {.cursor.}: LeveldbSequentialFile
    reporter*: LeveldbLogReaderReporter
    checksum*: bool
    backingStore*: ptr char
    buffer*: LeveldbSlice
    eof*: bool
    lastRecordOffsetField*: uint64
    endOfBufferOffset*: uint64
    initialOffset*: uint64
    resyncing*: bool
  LeveldbLogWriter* = object
    dest* {.cursor.}: LeveldbWritableFile
    blockOffset*: int32
    typeCrc*: array[5, uint32]
  LeveldbLookupKey* = object
    start*: LeveldbBuf
    kstart*: LeveldbBuf
    endPtr*: LeveldbBuf
    space*: array[200, byte]
  LeveldbMemTableKeyComparator* = object
    comparator*: LeveldbInternalKeyComparator
  LeveldbMemTable* = object
    comparator*: LeveldbMemTableKeyComparator
    refs*: int32
    arena*: LeveldbArena
    table*: LeveldbSkipList[cstring, LeveldbMemTableKeyComparator]
  LeveldbWriteBatchHandler* = ref object of RootObj
  LeveldbMemTableInserter* = ref object of LeveldbWriteBatchHandler
    sequence*: uint64
    mem*: ptr LeveldbMemTable
  LeveldbMemTableIterator* = ref object of LeveldbIterator
    iter*: LeveldbSkipListIterator[cstring, LeveldbMemTableKeyComparator]
    tmp*: string
  LeveldbIteratorWrapper* = object
    iter*: LeveldbIterator
    valid*: bool
    keyVal*: LeveldbSlice
  LeveldbMergingIterator* = ref object of LeveldbIterator
    comparator*: LeveldbComparator
    children*: seq[LeveldbIteratorWrapper]
    n*: int32
    current*: ptr LeveldbIteratorWrapper
    direction*: int32
  LeveldbOptions* = object
    comparator* {.cursor.}: LeveldbComparator
    createIfMissing*: bool
    errorIfExists*: bool
    paranoidChecks*: bool
    env* {.cursor.}: LeveldbEnv
    infoLog*: LeveldbLogger
    writeBufferSize*: uint32
    maxOpenFiles*: int32
    blockCache*: LeveldbCache
    blockSize*: uint32
    blockRestartInterval*: int32
    compressors*: array[256, Unowned[LeveldbCompressor]]
    reuseLogs*: bool
    filterPolicy* {.cursor.}: LeveldbFilterPolicy
  LeveldbParsedInternalKey* = object
    userKey*: LeveldbSlice
    sequence*: uint64
    kind*: LeveldbValueType
  LeveldbPortCondVar* = object
    cv*: pointer
    mu*: ptr LeveldbPortMutex
  LeveldbPortMutex* = object
    mu*: pointer
  LeveldbPosixEnvBGItem* = object
    arg*: pointer
    function*: LeveldbEnvFunction
  LeveldbPosixEnv* = ref object of LeveldbEnv
    mu*: pointer
    bgsignal*: pointer
    bgthread*: uint32
    startedBgthread*: bool
    queue*: seq[LeveldbPosixEnvBGItem]
    locksMu*: LeveldbPortMutex
    lockedFiles*: SortedSet[string]
    mmapLimitMu*: LeveldbPortMutex
    mmapLimitAllowed*: int32
  LeveldbPosixFileLock* = ref object of LeveldbFileLock
    fd*: int32
    name*: string
  LeveldbPosixLogger* = ref object of LeveldbLogger
    file*: ptr SFILE
    gettid*: proc (): uint64 {.nimcall, raises: [].}
  LeveldbRandomAccessFile* = ref object of RootObj
  LeveldbPosixMmapReadableFile* = ref object of LeveldbRandomAccessFile
    filename*: string
    mmappedRegion*: pointer
    length*: uint32
    limiter* {.cursor.}: LeveldbPosixEnv
  LeveldbPosixRandomAccessFile* = ref object of LeveldbRandomAccessFile
    filename*: string
    fd*: int32
  LeveldbSequentialFile* = ref object of RootObj
  LeveldbPosixSequentialFile* = ref object of LeveldbSequentialFile
    filename*: string
    file*: ptr SFILE
  LeveldbWritableFile* = ref object of RootObj
  LeveldbPosixWritableFile* = ref object of LeveldbWritableFile
    filename*: string
    file*: ptr SFILE
  LeveldbRandomAccessFileEncrypted* = ref object of LeveldbRandomAccessFile
    filename*: string
    data*: string
  LeveldbRepairerTableInfo* = object
    meta*: LeveldbFileMetaData
    maxSequence*: uint64
  LeveldbRepairer* = object
    dbname*: string
    env*: LeveldbEnv
    icmp*: LeveldbInternalKeyComparator
    ipolicy*: LeveldbInternalFilterPolicy
    options*: LeveldbOptions
    ownsInfoLog*: bool
    ownsCache*: bool
    tableCache*: ptr LeveldbTableCache
    edit*: LeveldbVersionEdit
    manifests*: seq[string]
    tableNumbers*: seq[uint64]
    logs*: seq[uint64]
    tables*: seq[LeveldbRepairerTableInfo]
    nextFileNumber*: uint64
  LeveldbRepairerLogReporter* = ref object of LeveldbLogReaderReporter
    env* {.cursor.}: LeveldbEnv
    infoLog* {.cursor.}: LeveldbLogger
    lognum*: uint64
  LeveldbSequentialFileEncrypted* = ref object of LeveldbSequentialFile
    file*: LeveldbSequentialFile
    cipher*: CryptoSymmetricSymmetric
  LeveldbLRUHandle* = object
    value*: pointer
    deleter*: LeveldbCacheDeleter
    nextHash*: ptr LeveldbLRUHandle
    next*: ptr LeveldbLRUHandle
    prev*: ptr LeveldbLRUHandle
    charge*: uint32
    keyLength*: uint32
    refs*: uint32
    hash*: uint32
    keyData*: array[1, byte]
  LeveldbHandleTable* = object
    length*: uint32
    elems*: uint32
    list*: ptr UncheckedArray[ptr LeveldbLRUHandle]
  LeveldbLRUCache* = object
    capacity*: uint32
    mutex*: LeveldbPortMutex
    usage*: uint32
    lru*: LeveldbLRUHandle
    table*: LeveldbHandleTable
  LeveldbShardedLRUCache* = ref object of LeveldbCache
    shard*: array[16, LeveldbLRUCache]
    idMutex*: LeveldbPortMutex
    lastId*: uint64
  LeveldbSnapshot* = ref object of RootObj
  LeveldbSnapshotImpl* = ref object of LeveldbSnapshot
    number*: uint64
    prev* {.cursor.}: LeveldbSnapshotImpl
    next* {.cursor.}: LeveldbSnapshotImpl
    list*: pointer
  LeveldbTableSaver* = proc (arg: pointer, k: LeveldbSlice, v: LeveldbSlice) {.nimcall, raises: [].}
  LeveldbTableRep* = ref object
    options*: LeveldbOptions
    status*: LevelDbStatus
    file*: LeveldbRandomAccessFile
    cacheId*: uint64
    filter*: ptr LeveldbFilterBlockReader
    filterData*: LeveldbBuf
    metaindexHandle*: LeveldbBlockHandle
    indexBlock*: ptr LeveldbBlock
  LeveldbTable* = object
    rep*: LeveldbTableRep
  LeveldbTableBuilderRep* = ref object
    options*: LeveldbOptions
    indexBlockOptions*: LeveldbOptions
    file* {.cursor.}: LeveldbWritableFile
    status*: LevelDbStatus
    offset*: uint64
    dataBlock*: LeveldbBlockBuilder
    indexBlock*: LeveldbBlockBuilder
    lastKey*: string
    numEntries*: int64
    closed*: bool
    filterBlock*: ptr LeveldbFilterBlockBuilder
    pendingIndexEntry*: bool
    pendingHandle*: LeveldbBlockHandle
    compressedOutput*: string
  LeveldbTableBuilder* = object
    rep*: LeveldbTableBuilderRep
  LeveldbTableAndFile* = object
    file*: LeveldbRandomAccessFile
    table*: ptr LeveldbTable
  LeveldbTableCache* = object
    env* {.cursor.}: LeveldbEnv
    dbname*: string
    options*: ptr LeveldbOptions
    cache*: LeveldbCache
  LeveldbBlockFunction* = proc (arg: pointer, options: LeveldbReadOptions, indexValue: LeveldbSlice): LeveldbIterator {.nimcall, raises: [].}
  LeveldbTwoLevelIterator* = ref object of LeveldbIterator
    blockFunction*: LeveldbBlockFunction
    arg*: pointer
    options*: LeveldbReadOptions
    statusVal*: LevelDbStatus
    indexIter*: LeveldbIteratorWrapper
    dataIter*: LeveldbIteratorWrapper
    dataBlockHandle*: string
  LeveldbVersionOverlapFunc* = proc (arg: pointer, level: int32, f: ptr LeveldbFileMetaData): bool {.nimcall, raises: [].}
  LeveldbVersion* = object
    vset*: ptr LeveldbVersionSet
    next*: ptr LeveldbVersion
    prev*: ptr LeveldbVersion
    refs*: int32
    files*: array[7, seq[ptr LeveldbFileMetaData]]
    fileToCompact*: ptr LeveldbFileMetaData
    fileToCompactLevel*: int32
    compactionScore*: float64
    compactionLevel*: int32
  LeveldbVersionLevelFileNumIterator* = ref object of LeveldbIterator
    icmp*: LeveldbInternalKeyComparator
    flist*: ptr seq[ptr LeveldbFileMetaData]
    index*: uint32
    valueBuf*: array[16, char]
  LeveldbVersionState* = object
    stats*: LeveldbVersionGetStats
    matches*: int32
  LeveldbVersionSaver* = object
    state*: int32
    ucmp*: LeveldbComparator
    userKey*: LeveldbSlice
    value*: ptr string
  LeveldbVersionEdit* = object
    comparator*: string
    logNumber*: uint64
    prevLogNumber*: uint64
    nextFileNumber*: uint64
    lastSequence*: uint64
    hasComparator*: bool
    hasLogNumber*: bool
    hasPrevLogNumber*: bool
    hasNextFileNumber*: bool
    hasLastSequence*: bool
    compactPointers*: seq[(int32, LeveldbInternalKey)]
    deletedFiles*: SortedSet[(int32, uint64)]
    newFiles*: seq[(int32, LeveldbFileMetaData)]
  LeveldbVersionSetBuilderLevelState* = object
    deletedFiles*: SortedSet[uint64]
    addedFiles*: seq[ptr LeveldbFileMetaData]
  LeveldbVersionSetBuilder* = object
    vset*: ptr LeveldbVersionSet
    base*: ptr LeveldbVersion
    levels*: array[7, LeveldbVersionSetBuilderLevelState]
  LeveldbVersionSet* = object
    env* {.cursor.}: LeveldbEnv
    dbname*: string
    options*: ptr LeveldbOptions
    tableCache*: ptr LeveldbTableCache
    icmp*: LeveldbInternalKeyComparator
    nextFileNumber*: uint64
    manifestFileNumber*: uint64
    lastSequence*: uint64
    logNumber*: uint64
    prevLogNumber*: uint64
    descriptorFile*: LeveldbWritableFile
    descriptorLog*: ptr LeveldbLogWriter
    dummyVersions*: LeveldbVersion
    current*: ptr LeveldbVersion
    compactPointer*: array[7, string]
  LeveldbVersionSetLogReporter* = ref object of LeveldbLogReaderReporter
    status*: ptr LevelDbStatus
  LeveldbWritableFileEncrypted* = ref object of LeveldbWritableFile
    file*: LeveldbWritableFile
    cipher*: CryptoSymmetricSymmetric
  LeveldbWriteBatch* = object
    rep*: ptr string
    repCapacity*: uint32
  LeveldbWriteBatchInternal* = object
  LeveldbZlibCompressor* = ref object of LeveldbCompressor
    compressionLevel*: int32
  Leveldb* = object
  LeveldbCrc32c* = object
  LeveldbPort* = object
  LeveldbBuf* = ptr UncheckedArray[byte]
  LeveldbBlockContents* = object
    data*: LeveldbSlice
    cachable*: bool
    heapAllocated*: bool
  LeveldbCacheHandle* = object
  LeveldbDBImplCompactionState* = object
    compaction*: ptr LeveldbCompaction
    smallestSnapshot*: uint64
    outputs*: seq[LeveldbDBImplCompactionStateOutput]
    outfile*: LeveldbWritableFile
    builder*: ptr LeveldbTableBuilder
    totalBytes*: uint64
  LeveldbDBImplWriter* = object

    status*: LevelDbStatus
    batch*: ptr LeveldbWriteBatch
    sync*: bool
    done*: bool
    cv*: LeveldbPortCondVar
  LeveldbFileMetaData* = object
    refs*: int32
    allowedSeeks*: int32
    number*: uint64
    fileSize*: uint64
    smallest*: LeveldbInternalKey
    largest*: LeveldbInternalKey
  LeveldbFileType* = distinct int32
  LeveldbLogRecordType* = distinct int32
  LeveldbRange* = object

    start*: LeveldbSlice
    limit*: LeveldbSlice
  LeveldbReadOptions* = object
    verifyChecksums*: bool
    fillCache*: bool
    snapshot* {.cursor.}: LeveldbSnapshot
  LeveldbSlice* = object
    data*: LeveldbBuf
    size*: uint32
  LeveldbStatusCode* = distinct int32
  LeveldbValueType* = distinct int32
  LeveldbVersionGetStats* = object
    seekFile*: ptr LeveldbFileMetaData
    seekFileLevel*: int32
  LeveldbVersionSetLevelSummaryStorage* = object

    buffer*: array[100, char]
  LeveldbWriteOptions* = object
    sync*: bool
  DataStructuresByteQueue* = object
    readBuffer*: ptr UncheckedArray[uint8]
    readOffset*: uint32
    writeOffset*: uint32
    lengthAllocated*: uint32
  DataStructures* = object
  RakNet* = object
  RakBitStream* = object
    numberOfBitsUsed*: uint32
    numberOfBitsAllocated*: uint32
    readOffset*: uint32
    data*: ptr UncheckedArray[uint8]
    copyData*: bool
    stackData*: array[256, uint8]
  RakSystemAddress* = object
    address*: array[128, uint8]
    debugPort*: uint16
    systemIndex*: uint16
  RakNetGuid* = object
    g*: uint64
    systemIndex*: uint16
  RakAddressOrGuid* = object
    rakNetGuid*: RakNetGuid
    systemAddress*: RakSystemAddress
  RakPacket* = object
    systemAddress*: RakSystemAddress
    guid*: RakNetGuid
    length*: uint32
    bitSize*: uint32
    data*: ptr UncheckedArray[uint8]
    deleteData*: bool
    wasGeneratedLocally*: bool
  RakSocketDescriptor* = object
    port*: uint16
    hostAddress*: array[32, char]
    socketFamily*: uint16
    unk24*: array[16, uint8]
  RakNetStatistics* = object
    valueOverLastSecond*: array[7, uint64]
    runningTotal*: array[7, uint64]
    connectionStartTime*: uint64
    isLimitedByCongestionControl*: bool
    bpsLimitByCongestionControl*: uint64
    isLimitedByOutgoingBandwidthLimit*: bool
    bpsLimitByOutgoingBandwidthLimit*: uint64
    messageInSendBuffer*: array[4, uint32]
    bytesInSendBuffer*: array[4, float64]
    messagesInResendBuffer*: uint32
    bytesInResendBuffer*: uint64
    packetlossLastSecond*: float32
    packetlossTotal*: float32
  HuffmanEncodingTreeNode* = object
    value*: uint8
    weight*: uint32
    left*: ptr HuffmanEncodingTreeNode
    right*: ptr HuffmanEncodingTreeNode
    parent*: ptr HuffmanEncodingTreeNode
  PacketPriority* = distinct int32
  PacketReliability* = distinct int32
  RakNetInternalPacket* = object
    reliableMessageNumber*: RakNetUint24_t
    orderingIndex*: RakNetUint24_t
    sequencingIndex*: RakNetUint24_t
    orderingChannel*: uint8
    splitPacketId*: uint16
    splitPacketIndex*: uint32
    splitPacketCount*: uint32
    dataBitLength*: uint32
    reliability*: PacketReliability
    messageInternalOrder*: RakNetUint24_t
    messageNumberAssigned*: bool
    creationTime*: uint64
    nextActionTime*: uint64
    retransmissionTime*: uint64
    headerLength*: uint32
    data*: ptr UncheckedArray[uint8]
    allocationScheme*: int32
    refCountedData*: ptr RakNetInternalPacketRefCountedData
    timesSent*: uint8
    priority*: PacketPriority
    sendReceiptSerial*: uint32
    resendPrev*: ptr RakNetInternalPacket
    resendNext*: ptr RakNetInternalPacket
    unreliablePrev*: ptr RakNetInternalPacket
    unreliableNext*: ptr RakNetInternalPacket
    stackData*: array[128, uint8]
  RakNetInternalPacketRefCountedData* = object
    sharedDataBlock*: ptr UncheckedArray[uint8]
    refCount*: uint32
  RakNetPI2_FailedConnectionAttemptReason* = distinct int32
  RakNetPI2_LostConnectionReason* = distinct int32
  RakNetPublicKey* = object
  RakNetRNS2Type* = distinct int32
  RakNetRakPeerBufferedCommandStruct* = object
    numberOfBitsToSend*: uint32
    priority*: PacketPriority
    reliability*: PacketReliability
    orderingChannel*: char
    systemIdentifier*: RakAddressOrGuid
    broadcast*: bool
    connectionMode*: RakNetRakPeerRemoteSystemStructConnectMode
    networkID*: uint64
    blockingCommand*: bool
    data*: pointer
    haveRakNetCloseSocket*: bool
    connectionSocketIndex*: uint32
    remotePortRakNetWasStartedOn_PS3*: uint16
    extraSocketOptions*: uint32
    socket*: pointer
    port*: uint16
    receipt*: uint32
    command*: int32
  RakNetRakPeerRemoteSystemStructConnectMode* {.pure, size: 4.} = enum
    NO_ACTION, DISCONNECT_ASAP, DISCONNECT_ASAP_SILENTLY, DISCONNECT_ON_NO_ACK, REQUESTED_CONNECTION, HANDLING_CONNECTION_REQUEST, UNVERIFIED_SENDER, CONNECTED
  RakNetRakPeerRequestedConnectionStruct* = object
    systemAddress*: RakSystemAddress
    nextRequestTime*: uint64
    requestsMade*: uint8
    data*: pointer
    dataLength*: uint16
    outgoingPassword*: array[256, char]
    outgoingPasswordLength*: uint8
    socketIndex*: uint32
    extraData*: uint32
    sendConnectionAttemptCount*: uint32
    timeBetweenSendConnectionAttemptsMS*: uint32
    timeoutTime*: uint32
    publicKeyMode*: int32
    socket* {.cursor.}: RakNetRakNetSocket2
    actionToTake*: int32
  RakNetRakPeerSocketQueryOutput* = object
    sockets*: DataStructuresList[RakNetRakNetSocket2]
  RakNetReliabilityLayerDatagramHistoryNode* = object
    head*: ptr RakNetReliabilityLayerMessageNumberNode
    timeSent*: uint64
  RakNetReliabilityLayerMessageNumberNode* = object
    messageNumber*: RakNetUint24_t
    next*: ptr RakNetReliabilityLayerMessageNumberNode
  RakNetRemoteSystemIndex* = object
    index*: uint32
    next*: ptr RakNetRemoteSystemIndex
  RakNetSplitPacketChannel* = object
    lastUpdateTime*: uint64
    splitPacketData*: ptr UncheckedArray[ptr RakNetInternalPacket]
    splitPacketAllocationSize*: uint32
    splitPacketAddedCount*: uint32
    splitPacketId*: uint16
    firstPacket*: ptr RakNetInternalPacket
  RakNetUint24_t* = object
    val*: uint32
  StrAndBool* = object
    str*: ptr char
    b*: bool
  RakNetRakStringSharedString* = object
    refCountMutex*: ptr RakNetSimpleMutex
    refCount*: uint32
    bytesUsed*: uint32
    bigString*: ptr char
    cStr*: ptr char
    smallString*: array[112, char]
  RakNetRNS2_BerkleyBindParameters* = object
    port*: uint16
    hostAddress*: cstring
    addressFamily*: uint16
    kind*: int32
    protocol*: int32
    nonBlockingSocket*: bool
    setBroadcast*: int32
    setIPHdrIncl*: int32
    doNotFragment*: int32
    pollingThreadPriority*: int32
    eventHandler* {.cursor.}: RakNetRNS2EventHandler
    remotePortRakNetWasStartedOn*: uint16
  RakNetRNS2_SendParameters* = object
    data*: ptr char
    length*: int32
    systemAddress*: RakSystemAddress
    ttl*: int32
  RakNetRNS2RecvStruct* = object
    data*: array[1492, uint8]
    bytesRead*: int32
    systemAddress*: RakSystemAddress
    timeRead*: uint64
    socket* {.cursor.}: RakNetRakNetSocket2
  RakNetRNS2EventHandler* = ref object of RootObj
  RakDebugLogProc* = proc (format: string, args: openArray[FormatArg]): int32 {.nimcall, raises: [].}
  RakMallocProc* = proc (size: uint32): pointer {.nimcall, raises: [].}
  RakReallocProc* = proc (p: pointer, size: uint32): pointer {.nimcall, raises: [].}
  RakFreeProc* = proc (p: pointer) {.nimcall, raises: [].}
  RakMallocExProc* = proc (size: uint32, file: cstring, line: uint32): pointer {.nimcall, raises: [].}
  RakReallocExProc* = proc (p: pointer, size: uint32, file: cstring, line: uint32): pointer {.nimcall, raises: [].}
  RakFreeExProc* = proc (p: pointer, file: cstring, line: uint32) {.nimcall, raises: [].}
  RakNotifyOomProc* = proc (file: cstring, line: int32) {.nimcall, raises: [].}
  RakMMapProc* = proc (size: uint32): pointer {.nimcall, raises: [].}
  RakMUnmapProc* = proc (p: pointer, size: uint32): int32 {.nimcall, raises: [].}
  RakNetBPSTrackerTimeAndValue2* = object
    value1*: uint64
    time*: uint64
  RakNetBPSTracker* = object
    total1*: uint64
    lastSec1*: uint64
    dataQueue*: DataStructuresQueue[RakNetBPSTrackerTimeAndValue2]
  RakNetCCRakNetSlidingWindow* = object
    maximumMtuIncludingUdpHeader*: uint32
    cwnd*: float64
    ssThresh*: float64
    oldestUnsentAck*: uint64
    nextDatagramSequenceNumber*: RakNetUint24_t
    nextCongestionControlBlock*: RakNetUint24_t
    backoffThisBlock*: bool
    speedUpThisBlock*: bool
    expectedNextSequenceNumber*: RakNetUint24_t
    isContinuousSend*: bool
    lastRtt*: float64
    estimatedRTT*: float64
    deviationRtt*: float64
  RakNetHuffmanCharacterEncoding* = object
    encoding*: ptr uint8
    bitLength*: uint16
  RakNetHuffmanEncodingTree* = object
    root*: ptr HuffmanEncodingTreeNode
    encodingTable*: array[256, RakNetHuffmanCharacterEncoding]
  RakNetIRNS2_Berkley* = object
  RakNetLocklessUint32_t* = object
    lock*: RakNetSimpleMutex
    value*: uint32
  RakNetNetworkAdapter* = object
    attributeFlags*: uint32
    interfaceIndex*: int32
    isDisabled*: bool
    addresses*: array[21, RakSystemAddress]
  RakNetPluginInterface2* = ref object of RootObj
    rakPeerInterface* {.cursor.}: RakNetRakPeerInterface
    tcpInterface* {.cursor.}: RakNetTCPInterface
  RakNetRakNetRandom* = object
    state*: array[625, uint32]
    next*: ptr uint32
    left*: int32
  RakNetRakNetSocket2* = ref object of RootObj
    eventHandler* {.cursor.}: RakNetRNS2EventHandler
    socketType*: RakNetRNS2Type
    boundAddress*: RakSystemAddress
    userConnectionSocketIndex*: uint32
  RakNetRakNetSocket2Allocator* = object
  RakNetRakPeerPingAndClockDifferential* = object
    pingTime*: uint16
    clockDifferential*: uint64
  RakNetRakPeerBanStruct* = object
    ip*: cstring
    timeout*: uint32
  RakNetRakPeerRNS2EventHandler* = ref object of RakNetRNS2EventHandler
    peer* {.cursor.}: RakNetRakPeer
  RakNetRakPeerInterface* = ref object of RootObj
  RakNetRakPeer* = ref object of RakNetRakPeerInterface
    rns2EventHandler*: RakNetRakPeerRNS2EventHandler
    endThreads*: bool
    isMainLoopThreadActive*: bool
    occasionalPing*: bool
    maximumNumberOfPeers*: uint32
    maximumIncomingConnections*: uint32
    offlinePingResponse*: RakBitStream
    incomingPassword*: array[256, char]
    incomingPasswordLength*: uint8
    remoteSystemList*: ptr UncheckedArray[RakNetRakPeerRemoteSystemStruct]
    activeSystemList*: ptr UncheckedArray[ptr RakNetRakPeerRemoteSystemStruct]
    activeSystemListSize*: uint32
    remoteSystemLookup*: ptr UncheckedArray[ptr RakNetRemoteSystemIndex]
    remoteSystemIndexPool*: DataStructuresMemoryPool[RakNetRemoteSystemIndex]
    rakPeerMutexes*: array[2, RakNetSimpleMutex]
    updateCycleIsRunning*: bool
    bytesSentPerSecond*: uint32
    bytesReceivedPerSecond*: uint32
    validationInteger*: uint32
    incomingQueueMutex*: RakNetSimpleMutex
    banListMutex*: RakNetSimpleMutex
    banList*: DataStructuresList[ptr RakNetRakPeerBanStruct]
    pluginListTS*: DataStructuresList[RakNetPluginInterface2]
    pluginListNTS*: DataStructuresList[RakNetPluginInterface2]
    requestedConnectionQueue*: DataStructuresQueue[ptr RakNetRakPeerRequestedConnectionStruct]
    requestedConnectionQueueMutex*: RakNetSimpleMutex
    bufferedCommands*: DataStructuresThreadsafeAllocatingQueue[RakNetRakPeerBufferedCommandStruct]
    bufferedPacketsFreePool*: DataStructuresQueue[ptr RakNetRNS2RecvStruct]
    bufferedPacketsFreePoolMutex*: RakNetSimpleMutex
    bufferedPacketsQueue*: DataStructuresQueue[ptr RakNetRNS2RecvStruct]
    bufferedPacketsQueueMutex*: RakNetSimpleMutex
    socketQueryOutput*: DataStructuresThreadsafeAllocatingQueue[RakNetRakPeerSocketQueryOutput]
    securityExceptionMutex*: RakNetSimpleMutex
    defaultMTUSize*: int32
    trackFrequencyTable*: bool
    socketList*: DataStructuresList[RakNetRakNetSocket2]
    replyFromTargetBS*: ptr RakBitStream
    replyFromTargetPlayer*: RakSystemAddress
    replyFromTargetBroadcast*: bool
    defaultTimeoutTime*: uint32
    myGuid*: RakNetGuid
    maxOutgoingBPS*: uint32
    allowConnectionResponseIPMigration*: bool
    firstExternalID*: RakSystemAddress
    splitMessageProgressInterval*: int32
    unreliableTimeout*: uint32
    incomingDatagramEventHandler*: proc (a0: ptr RakNetRNS2RecvStruct): bool {.nimcall, raises: [].}
    securityExceptionList*: DataStructuresList[RakNetRakString]
    ipList*: array[21, RakSystemAddress]
    adapterList*: array[11, RakNetNetworkAdapter]
    allowInternalRouting*: bool
    userUpdateThreadPtr*: proc (a0: RakNetRakPeerInterface, a1: pointer) {.nimcall, raises: [].}
    userUpdateThreadData*: pointer
    quitAndDataEvents*: RakNetSignaledEvent
    limitConnectionFrequencyFromTheSameIP*: bool
    packetAllocationPoolMutex*: RakNetSimpleMutex
    packetAllocationPool*: DataStructuresMemoryPool[RakPacket]
    packetReturnMutex*: RakNetSimpleMutex
    packetReturnQueue*: DataStructuresQueue[ptr RakPacket]
    sendReceiptSerialMutex*: RakNetSimpleMutex
    sendReceiptSerial*: uint32
  RakNetRakPeerRemoteSystemStruct* = object
    isActive*: bool
    systemAddress*: RakSystemAddress
    myExternalSystemAddress*: RakSystemAddress
    theirInternalSystemAddress*: array[20, RakSystemAddress]
    reliabilityLayer*: RakNetReliabilityLayer
    weInitiatedTheConnection*: bool
    pingAndClockDifferential*: array[5, RakNetRakPeerPingAndClockDifferential]
    pingAndClockDifferentialWriteIndex*: uint64
    lowestPing*: uint16
    nextPingTime*: uint64
    lastReliableSend*: uint64
    connectionTime*: uint64
    guid*: RakNetGuid
    mtuSize*: int32
    rakNetSocket* {.cursor.}: RakNetRakNetSocket2
    remoteSystemIndex*: uint16
    connectMode*: RakNetRakPeerRemoteSystemStructConnectMode
  RakNetRakString* = object
    sharedString*: ptr RakNetRakStringSharedString
  RakNetRakThread* = object
  RakNetReliabilityLayerUnreliableWithAckReceiptNode* = object
    datagramNumber*: RakNetUint24_t
    sendReceiptSerial*: uint32
    nextActionTime*: uint64
  RakNetReliabilityLayer* = object
    outputQueue*: DataStructuresQueue[ptr RakNetInternalPacket]
    splitMessageProgressInterval*: int32
    unreliableTimeout*: uint64
    datagramHistory*: DataStructuresQueue[RakNetReliabilityLayerDatagramHistoryNode]
    datagramHistoryMessagePool*: DataStructuresMemoryPool[RakNetReliabilityLayerMessageNumberNode]
    unreliableWithAckReceiptHistory*: DataStructuresList[RakNetReliabilityLayerUnreliableWithAckReceiptNode]
    datagramHistoryPopCount*: RakNetUint24_t
    internalPacketPool*: DataStructuresMemoryPool[RakNetInternalPacket]
    resendBuffer*: array[512, ptr RakNetInternalPacket]
    resendLinkedListHead*: ptr RakNetInternalPacket
    unreliableLinkedListHead*: ptr RakNetInternalPacket
    timeLastDatagramArrived*: uint32
    outgoingPacketBuffer*: DataStructuresHeap[uint64, ptr RakNetInternalPacket]
    outgoingPacketBufferNextWeights*: array[4, uint64]
    splitPacketChannelList*: DataStructuresOrderedList[uint16, ptr RakNetSplitPacketChannel]
    sendReliableMessageNumberIndex*: RakNetUint24_t
    internalOrderIndex*: RakNetUint24_t
    deadConnection*: bool
    cheater*: bool
    splitPacketId*: uint16
    timeoutTime*: uint32
    statistics*: RakNetStatistics
    orderedWriteIndex*: array[32, RakNetUint24_t]
    sequencedWriteIndex*: array[32, RakNetUint24_t]
    orderedReadIndex*: array[32, RakNetUint24_t]
    highestSequencedReadIndex*: array[32, RakNetUint24_t]
    orderingHeaps*: array[32, DataStructuresHeap[uint64, ptr RakNetInternalPacket]]
    heapIndexOffsets*: array[32, RakNetUint24_t]
    hasReceivedPacketQueue*: DataStructuresQueue[bool]
    receivedPacketsBaseIndex*: RakNetUint24_t
    resetReceivedPackets*: bool
    lastUpdateTime*: uint64
    timeBetweenPackets*: uint64
    nextSendTime*: uint64
    ackPingSum*: uint64
    ackPingIndex*: uint8
    remoteSystemTime*: uint64
    nextAllowedThroughputSample*: uint64
    bandwidthExceededStatistic*: bool
    throughputCapCountdown*: int64
    receivePacketCount*: uint32
    elapsedTimeSinceLastUpdate*: uint64
    nextAckTimeToSend*: uint64
    congestionManager*: RakNetCCRakNetSlidingWindow
    unacknowledgedBytes*: uint32
    packetsToSendThisUpdate*: DataStructuresList[ptr RakNetInternalPacket]
    packetsToDeallocThisUpdate*: DataStructuresList[bool]
    packetsToSendThisUpdateDatagramBoundaries*: DataStructuresList[uint32]
    datagramsToSendThisUpdateIsPair*: DataStructuresList[bool]
    datagramSizesInBytes*: DataStructuresList[uint32]
    datagramSizeSoFar*: uint32
    allDatagramSizesSoFar*: uint32
    totalUserDataBytesAcked*: float64
    timeOfLastContinualSend*: uint64
    timeToNextUnreliableCull*: uint64
    incomingAcks*: DataStructuresRangeList[RakNetUint24_t]
    countdownToNextPacketPair*: int32
    acknowlegements*: DataStructuresRangeList[RakNetUint24_t]
    naks*: DataStructuresRangeList[RakNetUint24_t]
    remoteSystemNeedsBAndAS*: bool
    refCountedDataPool*: DataStructuresMemoryPool[RakNetInternalPacketRefCountedData]
    bpsMetrics*: array[7, RakNetBPSTracker]
    lastBpsClear*: uint64
  RakNetRemoteClient* = object
    socket*: int32
    systemAddress*: RakSystemAddress
    outgoingData*: DataStructuresByteQueue
    isActive*: bool
    outgoingDataMutex*: RakNetSimpleMutex
    isActiveMutex*: RakNetSimpleMutex
  RakNetRNS2_Berkley* = ref object of RakNetRakNetSocket2
    rns2Socket*: int32
    binding*: RakNetRNS2_BerkleyBindParameters
    isRecvFromLoopThreadActive*: RakNetLocklessUint32_t
    endThreads*: bool
  RakNetRNS2_Linux* = ref object of RakNetRNS2_Berkley
  RakNetRNS2_Windows_Linux_360* = object
  RakNetSignaledEvent* = object
    isSignaledMutex*: RakNetSimpleMutex
    isSignaled*: bool
    eventList*: uint32
    hMutex*: uint32
    attr*: uint32
  RakNetSimpleMutex* = object
    hMutex*: uint32
  RakNetSocketLayer* = object
  RakNetStringCompressor* = object
    huffmanEncodingTrees*: DataStructuresMap[int32, ptr RakNetHuffmanEncodingTree]
  RakNetStringTable* = object
    orderedStringList*: DataStructuresOrderedList[ptr char, StrAndBool]
  RakNetTCPInterface* = ref object of RootObj
    messageHandlerList*: DataStructuresList[RakNetPluginInterface2]
    isStarted*: RakNetLocklessUint32_t
    threadRunning*: RakNetLocklessUint32_t
    listenSocket*: int32
    headPush*: DataStructuresQueue[ptr RakPacket]
    tailPush*: DataStructuresQueue[ptr RakPacket]
    remoteClients*: ptr UncheckedArray[RakNetRemoteClient]
    remoteClientsLength*: int32
    incomingMessages*: DataStructuresThreadsafeAllocatingQueue[RakPacket]
    newIncomingConnections*: DataStructuresThreadsafeAllocatingQueue[RakSystemAddress]
    lostConnections*: DataStructuresThreadsafeAllocatingQueue[RakSystemAddress]
    requestedCloseConnections*: DataStructuresThreadsafeAllocatingQueue[RakSystemAddress]
    newRemoteClients*: DataStructuresThreadsafeAllocatingQueue[ptr RakNetRemoteClient]
    completedConnectionAttemptMutex*: RakNetSimpleMutex
    failedConnectionAttemptMutex*: RakNetSimpleMutex
    completedConnectionAttempts*: DataStructuresQueue[RakSystemAddress]
    failedConnectionAttempts*: DataStructuresQueue[RakSystemAddress]
    threadPriority*: int32
    blockingSocketList*: DataStructuresList[int32]
    blockingSocketListMutex*: RakNetSimpleMutex
  Packet* = ref object of RootObj
    unk4*: int32
    unk8*: int32
  AddBehaviorTreePacket* = ref object of Packet
    tree*: string
  AddEntityPacket* = ref object of Packet
    links*: seq[EntityLink]
    unpackedData*: seq[DataItem]
    rot*: Vec2
    uniqueId*: EntityUniqueID
    runtimeId*: EntityRuntimeID
    entityData*: ptr SynchedEntityData
    entityType*: uint32
    pos*: Vec3
    velocity*: Vec3
    attributes*: seq[AttributeInstanceHandle]
    syncedAttributes*: seq[SyncedAttribute]
  AddHangingEntityPacket* = ref object of Packet
    uniqueId*: EntityUniqueID
    runtimeId*: EntityRuntimeID
    pos*: BlockPos
    direction*: int32
  AddItemEntityPacket* = ref object of Packet
    unpackedData*: seq[DataItem]
    entityData*: ptr SynchedEntityData
    uniqueId*: EntityUniqueID
    runtimeId*: EntityRuntimeID
    item*: ItemInstance
    pos*: Vec3
    velocity*: Vec3
  AddItemPacket* = ref object of Packet
    item*: ItemInstance
  AddPaintingPacket* = ref object of AddHangingEntityPacket
    motive*: string
  AddPlayerPacket* = ref object of Packet
    name*: string
    uuid*: MceUUID
    uniqueId*: EntityUniqueID
    runtimeId*: EntityRuntimeID
    pos*: Vec3
    velocity*: Vec3
    rot*: Vec2
    yHeadRot*: float32
    carriedItem*: ItemInstance
    unpackedData*: seq[DataItem]
    entityData*: ptr SynchedEntityData
  AdventureSettingsPacket* = ref object of Packet
    flags*: uint32
    userPermissions*: uint8
  AnimatePacket* = ref object of Packet
    runtimeId*: EntityRuntimeID
    action*: int32
    data*: float32
  AvailableCommandsPacket* = ref object of Packet
    commands*: string
    unk10*: string
  BlockEntityDataPacket* = ref object of Packet
    pos*: BlockPos
    data*: CompoundTag
  BlockEventPacket* = ref object of Packet
    pos*: BlockPos
    b0*: int32
    b1*: int32
  BlockPickRequestPacket* = ref object of Packet
    pos*: BlockPos
    slot*: uint8
  BossEventPacket* = ref object of Packet
    unkc*: int64
    bossId*: EntityUniqueID
    playerId*: EntityUniqueID
    eventType*: uint32
    name*: string
    healthPercent*: float32
    color*: uint32
    overlay*: uint32
    darkenSky*: uint8
    createWorldFog*: bool
  CameraPacket* = ref object of Packet
    cameraId*: EntityUniqueID
    targetPlayerId*: EntityUniqueID
  ChangeDimensionPacket* = ref object of Packet
    dimension*: int32
    pos*: Vec3
    respawn*: bool
  ChunkRadiusUpdatedPacket* = ref object of Packet
    radius*: int32
  ClientboundMapItemDataPacket* = ref object of Packet
    mapIds*: seq[EntityUniqueID]
    scale*: int8
    decorations*: seq[ref MapDecoration]
    startX*: int32
    startY*: int32
    width*: int32
    height*: int32
    typeFlags*: uint32
    mapPixels*: seq[uint32]
  ClientToServerHandshakePacket* = ref object of Packet
  CommandBlockUpdatePacket* = ref object of Packet
    pos*: BlockPos
    mode*: uint8
    redstoneMode*: bool
    conditional*: bool
    runtimeId*: EntityRuntimeID
    command*: string
    lastOutput*: string
    name*: string
    trackOutput*: bool
    isBlock*: bool
  CommandStepPacket* = ref object of Packet
    commandName*: string
    overloadName*: string
    unk14*: uint8
    unk15*: uint8
    unk16*: bool
    source*: NetworkIdentifier
    origin*: CommandOriginData
    inputJson*: string
    outputJson*: string
  ContainerClosePacket* = ref object of Packet
    containerId*: uint8
  ContainerOpenPacket* = ref object of Packet
    containerId*: uint8
    containerType*: uint8
    pos*: BlockPos
    entityId*: EntityUniqueID
  ContainerSetContentPacket* = ref object of Packet
    containerId*: int8
    targetId*: EntityUniqueID
    items*: seq[ItemInstance]
    hotbar*: seq[int32]
  ContainerSetDataPacket* = ref object of Packet
    id*: int32
    value*: int32
    containerId*: uint8
  ContainerSetSlotPacket* = ref object of Packet
    containerId*: uint8
    slot*: int32
    hotbarSlot*: int32
    item*: ItemInstance
    selectSlot*: uint8
  CraftingDataPacket* = ref object of Packet
    entries*: seq[CraftingDataEntry]
    clearRecipes*: bool
  CraftingEventPacket* = ref object of Packet
    containerId*: uint8
    containerType*: int32
    recipeId*: MceUUID
    input*: seq[ItemInstance]
    output*: seq[ItemInstance]
  DisconnectPacket* = ref object of Packet
    hideDisconnectionMessage*: bool
    message*: string
  DropItemPacket* = ref object of Packet
    dropType*: uint8
    item*: ItemInstance
  EntityEventPacket* = ref object of Packet
    runtimeId*: EntityRuntimeID
    eventId*: uint8
    data*: int32
  EntityFallPacket* = ref object of Packet
    runtimeId*: EntityRuntimeID
    fallDistance*: float32
    inVoid*: bool
  EventPacket* = ref object of Packet
    playerId*: EntityUniqueID
    data*: EventPacketData
    details*: EventPacketEventDetails
  EventPacketEventDetails* = object
    unk0*: string
    unk4*: string
    unk8*: string
  ExplodePacket* = ref object of Packet
    pos*: Vec3
    radius*: float32
    blocks*: seq[BlockPos]
  FullChunkDataPacket* = ref object of Packet
    pos*: ChunkPos
    data*: string
  GameRulesChangedPacket* = ref object of Packet
    data*: GameRulesChangedPacketData
  GameRulesChangedPacketData* = object
    rules*: seq[GameRulesChangedPacketDataNamedRule]
  HurtArmorPacket* = ref object of Packet
    health*: int32
  InteractPacket* = ref object of Packet
    action*: uint8
    targetId*: EntityRuntimeID
  InventoryActionPacket* = ref object of Packet
    item*: ItemInstance
    action*: uint8
    unk3c*: int32
    unk40*: int32
  ItemFrameDropItemPacket* = ref object of Packet
    pos*: BlockPos
  LevelEventPacket* = ref object of Packet
    eventId*: int32
    pos*: Vec3
    data*: int32
  LevelSoundEventPacket* = ref object of Packet
    sound*: uint8
    pos*: Vec3
    extraData*: int32
    pitch*: int32
    unk24*: bool
    unk25*: bool
  LoginPacket* = ref object of Packet
    connectionType*: uint8
    protocolVersion*: int32
    connectionRequest*: ConnectionRequest
  MapInfoRequestPacket* = ref object of Packet
    mapId*: EntityUniqueID
  MinecraftPackets* = object
  MobArmorEquipmentPacket* = ref object of Packet
    runtimeId*: EntityRuntimeID
    head*: ItemInstance
    torso*: ItemInstance
    legs*: ItemInstance
    feet*: ItemInstance
    unkc4*: bool
  MobEffectPacket* = ref object of Packet
    runtimeId*: EntityRuntimeID
    duration*: int32
    eventId*: uint8
    effectId*: int32
    amplifier*: int32
    showParticles*: bool
  MobEquipmentPacket* = ref object of Packet
    runtimeId*: EntityRuntimeID
    item*: ItemInstance
    slot*: int32
    selectedSlot*: int32
    unk48*: bool
    containerId*: uint8
    slotByte*: uint8
    selectedSlotByte*: uint8
    containerIdByte*: uint8
  MoveEntityPacket* = ref object of Packet
    data*: MoveEntityPacketData
  MoveEntityPacketData* = object
    runtimeId*: EntityRuntimeID
    pos*: Vec3
    onGround*: bool
    teleported*: bool
    pitch*: int8
    yHeadRot*: int8
    yaw*: int8
  MovePlayerPacket* = ref object of Packet
    runtimeId*: EntityRuntimeID
    pos*: Vec3
    rot*: Vec2
    yHeadRot*: float32
    mode*: uint8
    onGround*: bool
    ridingId*: EntityRuntimeID
    unk38*: int32
    unk3c*: int32
  ClientboundMapItemDataPacketType* = enum
    textureUpdate = 2
    decorationUpdate = 4
    creation = 8
  EntityRuntimeID* = object
    id*: uint64
  EventPacketAgentResult* = distinct int32
  EventPacketData* = object
    eventType*: int32
    usePlayerId*: uint8
    unk8*: int32
    unkc*: int32
    unk10*: int32
    unk14*: int32
    unk18*: int32
  GameRulesChangedPacketDataNamedRule* = object
    name*: string
    rule*: GameRule
  InventoryAction* = distinct int32
  MinecraftEventingAchievementIds* = distinct int32
  MinecraftEventingInteractionType* = distinct int32
  SyncedAttribute* = object
    name*: string
    unk4*: float32
    unk8*: float32
    unkc*: float32
  PacketUtil* = object
  PlayerActionPacket* = ref object of Packet
    pos*: BlockPos
    face*: int32
    action*: int32
    runtimeId*: EntityRuntimeID
  PlayerInputPacket* = ref object of Packet
    move*: Vec2
    jumping*: bool
    sneaking*: bool
  PlayerListPacket* = ref object of Packet
    entries*: seq[PlayerListEntry]
    action*: uint8
  PlaySoundPacket* = ref object of Packet
    name*: string
    pos*: BlockPos
    volume*: float32
    pitch*: float32
  PlayStatusPacket* = ref object of Packet
    status*: int32
  RemoveBlockPacket* = ref object of Packet
    pos*: BlockPos
  RemoveEntityPacket* = ref object of Packet
    entityId*: EntityUniqueID
  ReplaceItemInSlotPacket* = ref object of Packet
    item*: ItemInstance
    slot*: int32
  RequestChunkRadiusPacket* = ref object of Packet
    radius*: int32
  ResourcePackChunkDataPacket* = ref object of Packet
    packId*: string
    chunkIndex*: uint32
    progress*: uint64
    data*: seq[uint8]
  ResourcePackChunkRequestPacket* = ref object of Packet
    packId*: string
    chunkIndex*: uint32
  ResourcePackClientResponsePacket* = ref object of Packet
    packIds*: SortedSet[string]
    response*: uint8
  ResourcePackDataInfoPacket* = ref object of Packet
    packId*: string
    maxChunkSize*: uint32
    chunkCount*: uint32
    compressedPackSize*: uint64
    hash*: string
  ResourcePacksInfoPacket* = ref object of Packet
    mustAccept*: bool
    behaviorPacks*: seq[ResourcePackInfoData]
    resourcePacks*: seq[ResourcePackInfoData]
  ResourcePackStackPacket* = ref object of Packet
    behaviorPacks*: seq[PackIdVersion]
    resourcePacks*: seq[PackIdVersion]
    mustAccept*: bool
  RespawnPacket* = ref object of Packet
    pos*: Vec3
  RiderJumpPacket* = ref object of Packet
    jumpStrength*: int32
  ServerToClientHandshakePacket* = ref object of Packet
    serverPublicKey*: string
    serverToken*: string
  SetCommandsEnabledPacket* = ref object of Packet
    enabled*: bool
  SetDifficultyPacket* = ref object of Packet
    difficulty*: uint32
  SetEntityDataPacket* = ref object of Packet
    runtimeId*: EntityRuntimeID
    items*: seq[DataItem]
  SetEntityLinkPacket* = ref object of Packet
    link*: EntityLink
  SetEntityMotionPacket* = ref object of Packet
    runtimeId*: EntityRuntimeID
    motion*: Vec3
  SetHealthPacket* = ref object of Packet
    health*: int32
  SetPlayerGameTypePacket* = ref object of Packet
    gameType*: int32
  SetSpawnPositionPacket* = ref object of Packet
    pos*: BlockPos
    spawnType*: int32
    forced*: bool
  SetTimePacket* = ref object of Packet
    time*: int32
  SetTitlePacket* = ref object of Packet
    titleType*: int32
    text*: string
    fadeInTime*: int32
    stayTime*: int32
    fadeOutTime*: int32
  ShowCreditsPacket* = ref object of Packet
    runtimeId*: EntityRuntimeID
    state*: int32
  SimpleEventPacket* = ref object of Packet
    eventType*: uint32
  SpawnExperienceOrbPacket* = ref object of Packet
    pos*: Vec3
    count*: int32
  StartGamePacket* = ref object of Packet
    settings*: LevelSettings
    uniqueId*: EntityUniqueID
    runtimeId*: EntityRuntimeID
    gameType*: int32
    spawn*: Vec3
    rotation*: Vec2
    levelId*: string
    worldName*: string
    templateName*: string
    isTrial*: bool
    time*: uint64
  StopSoundPacket* = ref object of Packet
    name*: string
    stopAll*: bool
  StructureBlockUpdatePacket* = ref object of Packet
    pos*: BlockPos
    structureType*: uint32
    data*: StructureEditorData
    unk74*: bool
    unk75*: bool
  TakeItemEntityPacket* = ref object of Packet
    itemId*: EntityRuntimeID
    playerId*: EntityRuntimeID
  TextPacket* = ref object of Packet
    textType*: uint8
    source*: string
    message*: string
    parameters*: seq[string]
  TransferPacket* = ref object of Packet
    address*: string
    port*: uint16
  UpdateAttributesPacket* = ref object of Packet
    runtimeId*: EntityRuntimeID
    attributes*: seq[UpdateAttributesPacketAttributeData]
  UpdateAttributesPacketAttributeData* = object
    current*: float32
    min*: float32
    max*: float32
    default*: float32
    name*: string
  UpdateBlockPacket* = ref object of Packet
    pos*: BlockPos
    blockId*: uint8
    data*: uint8
    flags*: uint8
  UpdateEquipPacket* = ref object of Packet
    containerId*: uint8
    containerType*: uint8
    unk10*: int32
    entityId*: EntityUniqueID
    data*: CompoundTag
  UpdateTradePacket* = ref object of Packet
    containerId*: uint8
    containerType*: uint8
    displayName*: string
    unk14*: int32
    unk18*: int32
    unk1c*: bool
    willing*: bool
    entityId*: EntityUniqueID
    playerId*: EntityUniqueID
    data*: CompoundTag
  UseItemPacket* = ref object of Packet
    pos*: BlockPos
    blockId*: uint8
    face*: int8
    playerPos*: Vec3
    clickPos*: Vec3
    item*: ItemInstance
    slot*: int32
  Certificate* = ref object of RootObj
    unverified*: UnverifiedCertificate
    parent*: Certificate
    valid*: bool
  NetEventCallback* = ref object of RootObj
  ClassroomModeNetworkHandler* = ref object of NetEventCallback
  ClientNetworkHandler* = ref object of NetEventCallback
    network* {.cursor.}: NetworkHandler
    packetSender* {.cursor.}: PacketSender
    privateKeyManager* {.cursor.}: PrivateKeyManager
    commands*: ptr MinecraftCommands
    game* {.cursor.}: MinecraftGame
    level* {.cursor.}: Level
    unk1c*: bool
    loggedIn*: bool
  SkinInfoData* = ref object of RootObj
    unk4*: bool
    geometryName*: string
    capeName*: string
    skinId*: string
    visualModel*: PlayerModel
  ClientSkinInfoData* = ref object of SkinInfoData
    texture*: ref TexturePair
    unk1c*: ClientSkinInfoData
    validTexture*: bool
    releaseLink*: ReleaseLink
  ConnectionRequest* = ref object of RootObj
    certificateData*: UnverifiedCertificate
    certificate*: Certificate
    rawToken*: WebToken
  Crypto* = object
  CryptoAsymmetric* = object
  CryptoAsymmetricAsymmetric* = ref object of RootObj
    system*: CryptoAsymmetricSystem
    impl*: CryptoAsymmetricOpenSSLInterface
  CryptoAsymmetricOpenSSLInterface* = ref object of RootObj
    system*: CryptoAsymmetricSystem
    kind*: int32
    keyBits*: int32
    exponent*: int32
  CryptoHash* = object
  CryptoHashHMAC* = object
    impl*: CryptoHashIHash
    key*: string
    size*: int32
  CryptoHashHash* = ref object of RootObj
    impl*: CryptoHashIHash
    version*: int32
  CryptoHashIHash* = ref object of RootObj
  CryptoHashOpenSSLHashInterface* = ref object of CryptoHashIHash
    hashType*: CryptoHashHashType
    ctx*: pointer
  CryptoHashMd5* = ref object of CryptoHashIHash
    lo*: uint32
    hi*: uint32
    a*: uint32
    b*: uint32
    c*: uint32
    d*: uint32
    buffer*: array[64, uint8]
  CryptoPkcs7OpenSSLpkcs7Interface* = ref object of RootObj
  CryptoPkcs7Pkcs7Verifier* = ref object of RootObj
    impl*: CryptoPkcs7OpenSSLpkcs7Interface
  CryptoRandom* = object
  CryptoRandomRandom* = object
  CryptoSymmetricOpenSSLSymmetricInterface* = ref object of RootObj
    system*: CryptoSymmetricSystem
    mode*: CryptoSymmetricOperationMode
    padded*: bool
    encryptCtx*: pointer
    decryptCtx*: pointer
  CryptoSymmetricSymmetric* = ref object of RootObj
    impl*: CryptoSymmetricOpenSSLSymmetricInterface
  CryptoUtils* = object
  CSHA1* = object
    state*: array[5, uint32]
    count*: array[2, uint32]
    reserved1c*: uint32
    buffer*: array[64, uint8]
    digest*: array[20, uint8]
    reserved74*: array[12, uint8]
    workspace*: array[16, uint32]
    blockPtr*: pointer
  ExtendedCertificate* = object
  NullGameCallbacks* = ref object of GameCallbacks
  GameSession* = object
    network* {.cursor.}: NetworkHandler
    level*: Level
    gameMode*: GameMode
    serverNetworkHandler*: ServerNetworkHandler
    unk10*: NetEventCallback
    clientNetworkHandler*: NetEventCallback
    loopbackPacketSender* {.cursor.}: LoopbackPacketSender
  KeyManager* = ref object of RootObj
    publicKey*: string
    asymmetric*: CryptoAsymmetricAsymmetric
  LegacyClientNetworkHandler* = ref object of ClientNetworkHandler
    levelListener*: LevelListener
    client* {.cursor.}: ClientInstance
    soundPlayer* {.cursor.}: SoundPlayer
    clientLevel* {.cursor.}: Level
    serverId*: NetworkIdentifier
    legacySender* {.cursor.}: PacketSender
    entityLinks*: seq[EntityLink]
    unkd0*: int32
    unkd4*: NetworkIdentifier
    certificate*: Certificate
  PacketSender* = ref object of RootObj
  LoopbackPacketSender* = ref object of PacketSender
    network* {.cursor.}: NetworkHandler
    loopbackCallbacks*: seq[Unowned[NetEventCallback]]
    userList*: ptr seq[Player]
  ADRole* = distinct int32
  AddMobPacket* = object
  CSHA1REPORT_TYPE* = distinct int32
  CryptoAsymmetricPadding* = distinct int32
  CryptoAsymmetricSystem* = distinct int32
  CryptoHashHashType* = distinct int32
  CryptoSymmetricOperationMode* = distinct int32
  CryptoSymmetricSystem* = distinct int32
  Kernel_sockaddr_storage* = object
    data*: array[128, uint8]
  NetworkPeer* = ref object of RootObj
  PacketObserver* = object
  PurchaseReceiptPacket* = object
  ServerLocator* = ref object of RootObj
  ShowStoreOfferPacket* = object
  TrafficTotals* = object
    sent*, sentRaw*, received*, receivedRaw*: int64
  NetworkHandler* = ref object of RootObj
    localTraffic*: TrafficTotals
    ipSupportVtbl*: pointer
    localCallbacksVtbl*: pointer
    rakNetInstance*: RakNetInstance
    localConnector*: LocalConnector
    serverLocator*: RakNetServerLocator
    upnp*: ptr UPNPInterface
    connections*: seq[NetworkHandlerConnection]
    observer* {.cursor.}: NetworkStatistics
    callback* {.cursor.}: NetEventCallback
    resourcePackManager*: ResourcePackTransmissionManager
    useIPv6OnlyFlag*: bool
    defaultGamePort*: int16
    defaultGamePortv6*: int16
  NetworkHandlerConnection* = object
    id*: NetworkIdentifier
    connectionType*: int32
    unk94*: int32
    encryptedPeer*: EncryptedNetworkPeer
    compressedPeer*: CompressedNetworkPeer
    batchedPeer*: BatchedNetworkPeer
    peer* {.cursor.}: NetworkPeer
    unka8*: int64
    closeConnection*: bool
  NetworkIdentifier* = object
    guid*: uint64
    systemIndex*: uint16
    sock*: Kernel_sockaddr_storage
    idType*: int32
  PingedCompatibleServer* = object
    unk0*: string
    unk4*: string
    unk8*: int64
    unk10*: string
    unk14*: int64
    address*: RakSystemAddress
    pongTime*: uint32
    guid*: uint64
    systemIndex*: uint16
  PlayerListEntry* = object
    id*: EntityUniqueID
    uuid*: MceUUID
    name*: string
    skinId*: string
    skinData*: seq[uint8]
  PrivateKeyManager* = ref object of KeyManager
    privateKey*: string
  QueryResponse* = object
    unk0*: int32
    strings*: seq[string]
    documents*: HashMap[string, QueryResponseQueryListDocument]
  QueryResponseQueryListDocument* = object
    unk0*: string
    unk4*: string
    list8*: seq[string]
    unk14*: string
    list18*: seq[string]
    unk24*: string
    unk28*: string
    unk2c*: string
    unk30*: string
  ResourcePackFileDownloaderManager* = ref object of RootObj
    weakAnchor*: WeakAnchor
    sender* {.cursor.}: PacketSender
    id*: NetworkIdentifier
    unk14*: string
    unk18*: string
    downloadDir*: string
    zipPath*: string
    deleteFiles*: bool
    chunkManager*: UploadChunkManager
    completionCallback*: proc (a0: bool, a1: string) {.closure, raises: [].}
    progressCallback*: proc (a0: float32) {.closure, raises: [].}
    pendingTasks*: MPMCQueue[proc () {.closure, raises: [].}]
    lastChunk*: UploadChunkInfo
    attempts*: int32
  ResourcePackFileUploadManager* = ref object of FileUploadManager
    tempZips*: seq[string]
  ResourcePackTransmissionManager* = object
    downloadManagers*: HashMap[uint32, HashMap[string, ResourcePackFileDownloaderManager]]
    uploadManagers*: HashMap[uint32, HashMap[string, ResourcePackFileUploadManager]]
  ServerNetworkHandler* = ref object of NetEventCallback
    levelListener*: LevelListener
    gameCallbacks* {.cursor.}: GameCallbacks
    level* {.cursor.}: Level
    gameMode* {.cursor.}: GameMode
    network* {.cursor.}: NetworkHandler
    privateKeyManager* {.cursor.}: PrivateKeyManager
    serverLocator* {.cursor.}: ServerLocator
    packetSender* {.cursor.}: PacketSender
    skinInfoFactory*: ptr SkinInfoFactory
    whitelistActive*: bool
    whitelist*: ptr Whitelist
    opsList*: ptr OpsList
    unk34*: bool
    unk35*: bool
    unk38*: NetworkIdentifier
    unkc8*: int32
    commands*: ptr MinecraftCommands
    api* {.cursor.}: MinecraftApiApi
    app* {.cursor.}: IMinecraftApp
    unkd8*: ClassroomModeNetworkHandler
    tenantId*: string
    unke0*: int32
    allowIncoming*: bool
    hostPlayer* {.cursor.}: Player
    hostUuid*: MceUUID
    serverName*: string
    unk100*: string
    trustedKeys*: seq[string]
    maxNumPlayers*: int32
    pendingRequests*: HashMap[NetworkIdentifier, ConnectionRequest]
    isTrial*: bool
    packKeys*: HashMap[PackIdVersion, string]
  ServerSkinInfoData* = ref object of SkinInfoData
    data*: seq[uint8]
  SkinInfoFactory* = object
    createSkin*: proc (): SkinInfoData {.closure, raises: [].}
  TrustedKeys* = object
  UnverifiedCertificate* = ref object of RootObj
    rawToken*: WebToken
    parentUnverified*: UnverifiedCertificate
  WebTokenAlgorithm* = object
    system*: CryptoAsymmetricSystem
    name*: string
    hashType*: CryptoHashHashType
    signatureSize*: int32
  WebToken* = ref object of RootObj
    headerRaw*: string
    headerInfo*: JsonValue
    dataRaw*: string
    dataInfo*: JsonValue
    signature*: string
  BatchedNetworkPeer* = ref object of NetworkPeer
    peer* {.cursor.}: NetworkPeer
    stream*: BinaryStream
    readStream*: ReadOnlyBinaryStream
  CompressedNetworkPeer* = ref object of NetworkPeer
    traffic*: TrafficTotals
    peer* {.cursor.}: NetworkPeer
  DatagramHeaderFormat* = object
    datagramNumber*: uint32
    arrivalRate*: float32
    isACK*: bool
    isNAK*: bool
    isPacketPair*: bool
    hasBAndAS*: bool
    isContinuousSend*: bool
    needsBAndAs*: bool
    isValid*: bool
  DebugUdpProxy* = object
    host*: string
    port*: uint16
    latency*: int32
    bandwidth*: int32
    loss*: float32
    random*: Random
    running*: bool
    thread*: uint32
    socket*: int32
    incoming*: seq[DebugUdpProxyDelayedPacket]
    outgoing*: seq[DebugUdpProxyDelayedPacket]
    incomingBytes*: array[10, int32]
    outgoingBytes*: array[10, int32]
    slot*: int32
    serverAddress*: DebugUdpProxySockaddr
    clientAddress*: DebugUdpProxySockaddr
  EncryptedNetworkPeer* = ref object of NetworkPeer
    peer* {.cursor.}: NetworkPeer
    cipher*: CryptoSymmetricSymmetric
    hmac*: ptr CryptoHashHMAC
    sendCounter*: uint64
    receiveCounter*: uint64
  LocalConnectivitySystem* = object
    host*: LocalConnector
  LocalConnector* = ref object of RootObj
    callbacks* {.cursor.}: NetworkHandler
    localId*: NetworkIdentifier
    connections*: seq[LocalConnectorLocalConnection]
    events*: seq[proc () {.closure, raises: [].}]
  LocalConnectorLocalConnection* = object
    connector* {.cursor.}: LocalConnector
    peer*: LocalNetworkPeer
  LocalNetworkPeer* = ref object of NetworkPeer
    otherPeer* {.cursor.}: LocalNetworkPeer
    incoming*: Deque[string]
  CloseStatusCode* = distinct int32
  ConnectorConnectionStateListener* = ref object of RootObj
  DebugUdpProxyDelayedPacket* = object
    data*: array[2000, uint8]
    length*: int32
    release*: int64
  DebugUdpProxySockaddr* = object
    family*: uint16
    port*: uint16
    address*: uint32
    zero*: array[8, uint8]
  DebugUdpProxyTransfer* = object
    release*: int64
    skip*: bool
  DevConnectionQuality* = distinct int32
  LocalConnectorConnectionCallbacks* = object
  NetworkPeerNetworkStatus* = object
    unk0*: uint64
    unk8*: uint64
    unk10*: uint64
  NetworkPeerReliability* = distinct int32
  NetworkStatisticsPacketStats* = object
    id*: int32
    sentPackets*: int32
    sentBytes*: int32
    receivedPackets*: int32
    receivedBytes*: int32
  NetworkStatisticsSample* = object
    packetBytesSent*: int32
    dataBytesSent*: int32
    packetBytesReceived*: int32
    dataBytesReceived*: int32
  OpCode* = distinct int32
  RakNetInstanceConnectionCallbacks* = object
  RakNetInstanceNATState* = enum
    notStarted = 0
    punchRequested = 1
    punchStarted = 2
    punchAddressRegistered = 3
    sendingPunchPings = 4
    punchSucceeded = 5
    punchFailed = 6
  RakPeerHelperIPSupportInterface* = object
  UPNPInterfaceConnectionStateListener* = ref object of RootObj
  UPNPResult* = object
    success*: bool
    data*: array[0x105, uint8]
  UpnpState* {.size: 4.} = enum
    startup = 0
    requested = 1
    started = 2
    succeeded = 3
    failed = 4
    invalid = 5
  NetworkStatistics* = ref object of RootObj
    network* {.cursor.}: NetworkHandler
    ticks*: int32
    unkc*: NetworkStatisticsSample
    totals*: array[0x5e, NetworkStatisticsPacketStats]
    previous*: array[0x5e, NetworkStatisticsPacketStats]
    stats*: array[0x5e, NetworkStatisticsPacketStats]
    packetNames*: array[0x5e, string]
    current*: NetworkStatisticsSample
    samples*: seq[NetworkStatisticsSample]
  RakDataInput* = ref object of BytesDataInput
    stream*: ptr RakBitStream
  RakDataOutput* = ref object of BytesDataOutput
    stream*: ptr RakBitStream
  NatPunchInfo* = object
    unk0*: bool
    unk1*: bool
    unk2*: bool
    address*: RakSystemAddress
    unk88*: uint32
    unk8c*: uint32
    unk90*: uint32
    unk94*: uint32
  NatPunchTarget* = object
    address*: RakSystemAddress
    lastSendTime*: uint32
    sendCount*: uint32
    pongReceived*: bool
  RakNetInstance* = ref object of RootObj
    callbacks* {.cursor.}: NetworkHandler
    unk8*: NetworkIdentifier
    unk98*: SocialGameConnectionInfo
    unkb8*: bool
    rakPeer*: RakNetRakPeerInterface
    unkc0*: NetworkIdentifier
    natPunchInfo*: NatPunchInfo
    natState*: RakNetInstanceNATState
    natTargets*: seq[NatPunchTarget]
    peerHelper*: RakPeerHelper
    ipSupport* {.cursor.}: NetworkHandler
    unk210*: bool
    isServer*: bool
    unk212*: bool
    unk213*: bool
    connectedGameInfo*: SocialGameConnectionInfo
    peers*: seq[RakNetInstanceRakNetNetworkPeer]
    listeners*: seq[ConnectorConnectionStateListener]
    resumeHost*: bool
    resumePort*: uint16
    resumePortv6*: uint16
    resumeMaxPlayers*: int32
    localIp*: string
  RakNetInstanceRakNetNetworkPeer* = ref object of NetworkPeer
    rakPeer* {.cursor.}: RakNetRakPeerInterface
    id*: NetworkIdentifier
    sendBuffer*: string
    incoming*: Deque[string]
    unka8*: int32
    unkac*: int32
    unkb0*: int32
  RakNetServerLocator* = ref object of ServerLocator
    rakNetInstance* {.cursor.}: RakNetInstance
    finderPeer*: RakNetRakPeerInterface
    peerHelper*: RakPeerHelper
    serverList*: seq[PingedCompatibleServer]
    unk2c*: bool
    unk30*: int32
    unk34*: int32
    unk38*: int32
    broadcastV4*: seq[string]
    broadcastV6*: seq[string]
  RakPeerHelper* = object
    result*: int32
    ipv4Index*: int32
    ipv6Index*: int32
    boundPorts*: array[2, uint16]
    ipSupport* {.cursor.}: NetworkHandler
  RakStringCleanup* = object
  TcpProxy* = ref object of RootObj
  RakTcpProxy* = ref object of TcpProxy
    tcp*: RakNetTCPInterface
  RakWebSocketClientHandshakeTimer* = object
    flag1*: bool
    start*: int64
    timeoutSeconds*: int64
    flag14*: bool
  WsHttpHeaders* = object
    headers*: SortedMap[string, string]
    statusLine*: string
    state*: int32
    name*: string
    value*: string
    valueIndex*: int32
  RakWebSocketClient* = ref object of RootObj
    proxy*: TcpProxy
    address*: RakSystemAddress
    readStream*: RakBitStream
    closeReason*: string
    closeCode*: uint16
    errored*: bool
    maxFrameSize*: uint32
    parser*: RakWebSocketDataFrameParser
    activeSubProtocol*: string
    onMessage*: proc (a0: RakWebSocketDataFrame) {.closure, raises: [].}
    onClose*: proc (a0: CloseStatusCode, a1: string) {.closure, raises: [].}
    onConnected*: proc (a0: string) {.closure, raises: [].}
    uri*: string
    scheme*: string
    authority*: string
    host*: string
    path*: string
    port*: uint16
    secure*: bool
    key*: string
    request*: string
    statusCode*: string
    headers*: WsHttpHeaders
    random*: Random
    timer*: RakWebSocketClientHandshakeTimer
    subProtocols*: seq[string]
    state*: int32
  RakWebSocketDataFrame* = ref object of RootObj
    header*: RakWebSocketDataFrameHeader
    payload*: RakBitStream
    remaining*: uint64
    mask*: uint32
    closeCode*: uint16
    lengthBytes*: uint8
    maskBytes*: uint8
    codeBytes*: uint8
    parseState*: int32
  RakWebSocketDataFrameHeader* = object
    b0*: uint8
    b1*: uint8
  RakWebSocketDataFrameParser* = object
    pending*: RakWebSocketDataFrame
    frame*: RakWebSocketDataFrame
    onFail*: proc (a0: string, a1: CloseStatusCode) {.closure, raises: [].}
    masked*: bool
  UPNPPortMapping* = object
    result*: UPNPResult
    unk106*: array[2, uint8]
    state*: UpnpState
    active*: bool
    unk10d*: array[3, uint8]
    pending*: bool
    unk111*: bool
    unk112*: array[2, uint8]
    startLow*: uint32
    startHigh*: uint32
    timeoutLow*: uint32
    timeoutHigh*: uint32
    unk124*: bool
    unk125*: array[11, uint8]
  UPNPExternalIp* = object
    success*: bool
    address*: array[0x100, uint8]
    unk101*: array[3, uint8]
    state*: UpnpState
    active*: bool
    unk109*: array[3, uint8]
    pending*: bool
    unk10d*: bool
    unk10e*: array[2, uint8]
    startLow*: uint32
    startHigh*: uint32
    timeoutLow*: uint32
    timeoutHigh*: uint32
    unk120*: bool
    unk121*: array[11, uint8]
  UPNPInterface* = object
    listeners*: seq[UPNPInterfaceConnectionStateListener]
    portMappingv4*: UPNPPortMapping
    portMappingv6*: UPNPPortMapping
    externalIP*: UPNPExternalIp
    tasks*: MPMCQueue[proc () {.closure, raises: [].}]
  WSAStartupSingleton* = object
  AppPlatform* = ref object of RootObj
    pointerFocus*: bool
    keyboardVisible*: bool
    uriListenerRegistrationDone*: bool
    controllerType*: ControllerType
    hardwareInformation*: AppPlatformHardwareInformation
    listeners*: seq[tuple[priority: float32, listener: Unowned[AppPlatformListener]]]
    uriListeners*: seq[tuple[uri: string, listener: UriListener]]
    storagePermissionCallback*: proc () {.closure, raises: [].}
    appLifecycleContext*: AppLifecycleContext
    focusState*: int32
    fileInterface*: FileInterface
    packageFileInterface*: FileInterface
    dpi*: int32
    uiScalingRules*: UIScalingRules
    scalingOverridden*: bool
    showLostFocusToasts*: bool
    allowLostFocusToasts*: bool
    threadsFrozen*: bool
    lowMemoryDevice*: bool
    tempPath*: string
    deviceId*: string
    textToSpeechEnabled*: bool
    initializerTaskGroup*: TaskGroup
    initializerTasks*: seq[proc () {.closure, raises: [].}]
  AppPlatformHardwareInformation* = object
    unk0*: string
    unk4*: string
    unk8*: string
    unkc*: string
    unk10*: string
    unk14*: int32
    unk18*: int32
    unk1c*: int32
    unk20*: bool
    unk24*: int32
    unk28*: int32
  AppPlatform_android* = ref object of AppPlatform
    unkb8*: int32
    screenWidth*: int32
    screenHeight*: int32
    unkc4*: string
    storageDirectoryChangeDenied*: proc (a0: FileStorageDirectory) {.closure, raises: [].}
    storageDirectoryChanged*: proc (a0: string) {.closure, raises: [].}
    storageDirectory*: FileStorageDirectory
    externalStoragePath*: string
    currentStoragePath*: string
    platformTempPath*: string
    internalStoragePath*: string
    userdataPath*: string
    unk100*: bool
    nativeActivity*: pointer
    systemRegion*: string
    tablet*: bool
    fireTV*: bool
    activityObject*: pointer
    engine*: ptr MC_ENGINE
    initialized*: bool
    firstSnoopLaunch*: bool
    hardwareInformationChanged*: bool
    javaVM*: pointer
  AppPlatform_android23* = ref object of AppPlatform_android
  ZipFileInfo* = object
    sec*: int32
    min*: int32
    hour*: int32
    mday*: int32
    mon*: int32
    year*: int32
    dosDate*: uint32
    internalFa*: uint32
    externalFa*: uint32
  JheadSection* = object
    data*: seq[uint8]
    kind*: int32
    size*: int32
  JheadState* = object
    fileName*: string
    comments*: string
    unk478*: int32
    unk49c*: int32
    unk4a0*: int32
    sections*: seq[JheadSection]
    haveAll*: int32
  JpegCompress* = object
    err*: pointer
    state*: pointer
    clientData*: pointer
    imageWidth*: uint32
    imageHeight*: uint32
    inputComponents*: int32
    inColorSpace*: int32
    unkD8*: int32
    nextScanline*: uint32
  JavaEnv* = object
    env*: pointer
    valid*: bool
    framePushed*: bool
  JavaUtil* = object
  JavaVMAttachArgs* = object
    version*: int32
    name*: pointer
    group*: pointer
  JStringToString* = object
    value*: string
  JVMAttacher* = object
    vm*: pointer
    env*: pointer
    attached*: bool
    framePushed*: bool
    unka*: bool
  SecureStorage* = ref object of RootObj
  NullSecureStorage* = ref object of SecureStorage
  ControllerType* = distinct int32
  FileStorageDirectory* = distinct int32
  FullscreenMode* = distinct int32
  MC_ENGINE* = object
    app*: pointer
    width*: int32
    height*: int32
    game*: pointer
    hasDisplay*: bool
    unk11*: bool
    display*: pointer
    unk18*: int32
    surface*: pointer
  PermissionRequestReason* = distinct int32
  UIScalingRules* {.pure, size: 4.} = enum
    Desktop = 0
    PocketApple = 1
    PocketAndroid = 2
    PocketWindows = 3
  LibcTm* = object
    sec*: int32
    min*: int32
    hour*: int32
    mday*: int32
    mon*: int32
    year*: int32
    wday*: int32
    yday*: int32
    isdst*: int32
    gmtoff*: int32
    zone*: pointer
  LibcFdSet* = object
    bits*: array[128, uint8]
  LibcTimeval* = object
    sec*: int32
    usec*: int32
  LibcAddrInfo* = object
    flags*: int32
    family*: int32
    socktype*: int32
    protocol*: int32
    addressLength*: uint32
    address*: array[128, uint8]
  ZStream* = object
    nextIn*: pointer
    availIn*: uint32
    totalIn*: uint32
    nextOut*: pointer
    availOut*: uint32
    totalOut*: uint32
    msg*: pointer
    state*: pointer
    zalloc*: pointer
    zfree*: pointer
    opaque*: pointer
    dataType*: int32
    adler*: uint32
    reserved*: uint32
  UIComponent* = ref object of RootObj
    owner* {.cursor.}: UIControl
  AnchoredOffsetComponent* = ref object of UIComponent
    unk8*: float32
  AnimationComponent* = ref object of UIComponent
    animations*: seq[UIAnim]
    pendingEvents*: seq[ScreenEvent]
    controlFactory*: UIControlFactory
    tickAttached*: bool
    unk2c*: int64
    unk34*: bool
    fastForwardDisabled*: bool
  ButtonComponent* = ref object of UIComponent
    defaultStateControl*: WeakRef[UIControl]
    hoverStateControl*: WeakRef[UIControl]
    pressedStateControl*: WeakRef[UIControl]
    lockedStateControl*: WeakRef[UIControl]
    pressed*: bool
    hover*: bool
  CollectionComponent* = ref object of UIComponent
    length*: int32
    collectionName*: string
    controlBindings*: seq[string]
  CollectionItemComponent* = ref object of UIComponent
    collectionIndex*: int32
  RenderableComponent* = ref object of UIComponent
  CustomRenderComponent* = ref object of RenderableComponent
    renderer*: UICustomRenderer
  DataBindingComponent* = ref object of UIComponent
    bindings*: seq[DataBindingComponentDataBinding]
    highPriorityBindings*: seq[DataBindingComponentDataBinding]
    alwaysBindings*: seq[DataBindingComponentDataBinding]
  DataBindingComponentDataBinding* = object
    bindingType*: BindingType
    condition*: BindingCondition
    sourceName*: string
    expression*: UiExpression
    targetName*: string
    collectionName*: string
    detailsName*: string
    viewExpression*: UiExpression
    viewTargetName*: string
    viewControl*: WeakRef[UIControl]
    collectionNameHash*: uint32
    sourceNameHash*: uint32
    collectionIndex*: int32
    bound*: bool
    lastVisible*: bool
  DebugComponent* = ref object of UIComponent
    description*: string
  DropdownComponent* = ref object of UIComponent
    dropdownNameId*: int16
    dropdownContentControl*: WeakRef[UIControl]
    dropdownAreaControl*: WeakRef[UIControl]
  FactoryComponent* = ref object of UIComponent
    controlFactory*: WeakRef[UIControlFactory]
    factoryName*: string
    controlIdToTemplateName*: HashMap[string, string]
    controlTemplate*: UIControl
    createdControls*: seq[WeakRef[UIControl]]
    factoryIsChild*: bool
    maxSize*: int32
    insertPosition*: ChildInsertPosition
  FocusComponent* = ref object of UIComponent
    focusManager* {.cursor.}: FocusManager
    defaultFocusPrecedence*: int32
    unk10*: GlmVec2
    focusIdentifier*: string
    focusChangeOverrides*: array[4, string]
    focusEnabled*: bool
    unk2cBit1*: bool
  GestureComponent* = ref object of UIComponent
    unk8*: bool
    trackpadButtonId*: int16
  GridComponent* = ref object of UIComponent
    gridDimensions*: GlmIVec2
    gridItemTemplate*: UIControl
    controlFactory*: WeakRef[UIControlFactory]
    gridDimensionBinding*: string
    collectionName*: string
    gridRescalingType*: UiOrientationType
    gridFillDirection*: UiOrientationType
    maximumGridItems*: int32
  GridItemComponent* = ref object of UIComponent
    collectionIndex*: int32
    gridPosition*: GlmIVec2
  InputComponent* = ref object of UIComponent
    buttonMappings*: seq[InputComponentScreenButtonMapping]
    hoverMappings*: seq[InputComponentScreenHoverButtonMapping]
    remappingScope*: ScreenEventScope
    alwaysHandlePointer*: bool
    hasRemappingMapping*: bool
    alwaysListensToInput*: bool
    modal*: bool
    inlineModal*: bool
    pressStats*: HashMap[int16, InputComponentPressStats]
  LayoutComponent* = ref object of UIComponent
    layoutVariables*: WeakRef[LayoutVariables]
    variables*: array[10, LayoutVariable]
    anchorFrom*: UiAnchorPoint
    anchorTo*: UiAnchorPoint
    offset*: UiLayoutOffset
    size*: UiLayoutOffset
    minSize*: UiLayoutOffset
    maxSize*: UiLayoutOffset
    offsetDelta*: GlmVec2
    unk31c*: GlmVec2
    unk324*: GlmVec2
    draggable*: UiDraggable
    beingDragged*: bool
    contained*: bool
    followsCursor*: bool
    active*: bool
  ScreenComponent* = ref object of UIComponent
    screenIsNotFlushable*: bool
    renderGameBehind*: bool
    absorbsInput*: bool
    isShowingMenu*: bool
    isModal*: bool
    shouldStealMouse*: bool
    screenDrawsLast*: bool
    isVRMode*: bool
    forceRenderBelow*: bool
    sendEvents*: bool
    lowFreqRendering*: bool
    closeOnPlayerHurt*: bool
  ScrollbarBoxComponent* = ref object of UIComponent
    scrollView*: WeakRef[UIControl]
  ScrollTrackComponent* = ref object of UIComponent
    scrollView*: WeakRef[UIControl]
  ScrollViewComponent* = ref object of UIComponent
    scrollViewPort*: WeakRef[UIControl]
    scrollContent*: WeakRef[UIControl]
    scrollTrack*: WeakRef[UIControl]
    scrollBox*: WeakRef[UIControl]
    boxAndTrackPanel*: WeakRef[UIControl]
    scrollbarBoxTrackButton*: int16
    scrollbarTouchButton*: int16
    scrollbarActiveEventId*: int16
    scrollbarReleasedEventId*: int16
    scrollBarBottomEventId*: int16
    touchButtonState*: uint8
    scrollBoxPressed*: ButtonState
    unk3c*: float32
    scrollSpeed*: float32
    gestureControlMode*: bool
    touchMode*: bool
    dynamics*: ScrollbarDynamics
    unk8c*: bool
    unk90*: float32
    jumpToBottomOnUpdate*: bool
    unk98*: float32
  SliderBoxComponent* = ref object of UIComponent
    hover*: bool
    sliderControl*: WeakRef[UIControl]
    defaultControl*: WeakRef[UIControl]
    hoverControl*: WeakRef[UIControl]
    lockedControl*: WeakRef[UIControl]
  SliderComponent* = ref object of UIComponent
    sliderBoxControl*: WeakRef[UIControl]
    sliderBoxTrackButton*: int16
    trackActive*: bool
    sliderDirection*: UiOrientationType
    percentage*: float32
    currentStep*: int32
    numberSteps*: int32
    sliderSpeed*: float32
    sliderTimeout*: float32
    lastInputTime*: float64
    stepped*: bool
    hover*: bool
    sliderNameId*: int16
    sliderCollectionName*: string
    lastDirection*: uint8
  SliderManagerComponent* = ref object of UIComponent
    behavior*: SliderManagerBehavior
    groupNames*: seq[int16]
  SoundComponent* = ref object of UIComponent
    soundPlayer* {.cursor.}: UISoundPlayer
    volume*: float32
    pitch*: float32
    soundName*: string
  SpriteComponent* = ref object of RenderableComponent
    resourceLocation*: ResourceLocation
    texture*: MceTexturePtr
    materialName*: string
    grayscaleMaterialName*: string
    uv*: GlmVec2
    uvSize*: GlmVec2
    color*: Color
    nineSliceSize*: UiSliceSize
    clipDirection*: UiClipDirection
    tiledScale*: GlmVec2
    clipRatio*: float32
    clipPixelPerfect*: bool
    tiled*: bool
    unk70Bit2*: bool
    pixelPerfect*: bool
    keepRatio*: bool
    grayscaleEnabled*: bool
    unk70Bit6*: bool
    forceReloadTexture*: bool
    unk70Bit8*: bool
    zipFolder*: string
  StackPanelComponent* = ref object of UIComponent
    orientation*: UiOrientationType
  TextComponent* = ref object of RenderableComponent
    font* {.cursor.}: Font
    unkc*: float32
    color*: Color
    lockedAlpha*: float32
    lockedColor*: Color
    fontSize*: UiFontSize
    fontScaleFactor*: float32
    alignment*: UiTextAlignment
    shadow*: bool
    shouldRenderCaret*: bool
    localize*: bool
    caretVisible*: bool
    literalText*: string
    caretBlinkTime*: float32
    caretPosition*: int32
    unk50*: int32
    unk54*: string
    layoutSizeOverride*: GlmVec2
    unk60*: bool
    unk64*: string
    text*: string
    unk6c*: string
    unk70*: int32
    caretOffsets*: seq[int32]
    caretHeightOffset*: float32
  TextEditComponent* = ref object of UIComponent
    maxLength*: uint32
    constrainedToRect*: bool
    enabledNewline*: bool
    textType*: TextType
    font* {.cursor.}: Font
    labelControl*: WeakRef[UIControl]
    placeHolderControl*: WeakRef[UIControl]
    gridCollectionName*: string
    textEditComponentId*: int16
    canBeDeselectedFlag*: bool
    unk2f*: bool
  ToggleComponent* = ref object of UIComponent
    checkedStateControl*: WeakRef[UIControl]
    uncheckedStateControl*: WeakRef[UIControl]
    checkedHoverStateControl*: WeakRef[UIControl]
    uncheckedHoverStateControl*: WeakRef[UIControl]
    checkedLockedStateControl*: WeakRef[UIControl]
    checkedLockedHoverStateControl*: WeakRef[UIControl]
    uncheckedLockedStateControl*: WeakRef[UIControl]
    uncheckedLockedHoverStateControl*: WeakRef[UIControl]
    checked*: bool
    unk48Bit1*: bool
    radioToggleGroup*: bool
    defaultState*: bool
    gridCollectionName*: string
    toggleNameId*: int16
    forcedGroupIndex*: int32
    defaultGroupSelectedIndex*: int32
  ToggleManagerComponent* = ref object of UIComponent
    behavior*: ToggleManagerBehavior
    groupNames*: seq[int16]
  AnimEvent* = distinct int32
  AnimationComponentNewAnimation* = object
    name*: string
    duration*: float32
    time*: float32
  BindingCondition* {.pure.} = enum
    None = 0
    Once = 1
    Always = 2
    AlwaysWhenVisible = 3
    Visible = 4
    VisibilityChanged = 5
  ButtonMappingType* = distinct int32
  ButtonScreenEventData* = object
    toButton*: int16
    fromButton*: int16
    previousState*: uint8
    state*: uint8
    flagC*: bool
    flagB*: bool
    propertyBag*: pointer
    position*: GlmVec2
  ComponentReceiveActionType* = distinct int32
  ControllerDirectionEventData* = object
    controller*: int32
    x*: float32
    y*: float32
  HoverScreenEventData* = object
    unk0*: int32
    hover*: bool
    propertyBag*: pointer
  ImageInfo* = object
    position*: GlmVec2
    size*: GlmVec2
    uv*: GlmVec2
    uvSize*: GlmVec2
  InputComponentPressType* = distinct int32
  InputComponentPressStats* = object
    state*: int32
    timeMs*: int32
    position*: GlmVec2
  InputComponentScreenButtonMapping* = object
    fromButton*: int16
    toButton*: int16
    mappingType*: ButtonMappingType
    scope*: uint8
    lastState*: uint8
    flagA*: bool
    flagB*: bool
    flagC*: bool
    contentPanel*: bool
  InputComponentScreenHoverButtonMapping* = object
    buttonId*: int16
    scope*: uint8
  MceTimeStep* = object
    dt*: float32
    dtSquared*: float32
    alpha*: float32
    remainder*: float32
    resumed*: bool
    startTime*: int64
  PointerMoveScreenEventData* = object
    position*: GlmVec2
    delta*: GlmVec2
  ScreenEventScope* = distinct int32
  SliderManagerBehavior* = distinct int32
  TextType* = distinct int32
  ToggleManagerBehavior* {.pure.} = enum
    Clear = 0
    Select = 1
    Gather = 2
    Default = 3
  UIMeasureStrategy* = ref object of RootObj
  UIRenderContext* = ref object of RootObj
  UiAnchorPoint* {.pure.} = enum
    TopLeft = 0
    TopMiddle = 1
    TopRight = 2
    LeftMiddle = 3
    Center = 4
    RightMiddle = 5
    BottomLeft = 6
    BottomMiddle = 7
    BottomRight = 8
  UiCardinalDirection* = distinct int32
  UiDraggable* {.pure.} = enum
    NotDraggable = 0
    Horizontal = 1
    Vertical = 2
    Both = 3
  UiFontSize* {.pure.} = enum
    Small = 0
    Normal = 1
    Large = 2
    ExtraLarge = 3
    Hud = 4
  UiLayoutAxisOffsetContainerType* = distinct int32
  ContainerManagerController* = ref object of RootObj
    weakSelf*: WeakRef[ContainerManagerController]
    containerManagerModel*: WeakRef[ContainerManagerModel]
    containers*: HashMap[string, ContainerController]
    splitStackSlots*: seq[ContainerSplitStackSlot]
    containerDirty*: bool
    weakAnchor*: WeakAnchor
  AnvilContainerManagerController* = ref object of ContainerManagerController
    anvilContainerManagerModel*: WeakRef[AnvilContainerManagerModel]
    cost*: int32
    unk4c*: int32
    resultName*: string
    recipe* {.cursor.}: Recipe
    resultCrafted*: bool
  ContainerManagerModel* = ref object of IContainerManager
    player* {.cursor.}: Player
    containerId*: ContainerID
    containerType*: ContainerType
    containers*: HashMap[string, ContainerModel]
    weakAnchor*: WeakAnchor
    releaseLink*: ReleaseLink
  AnvilContainerManagerModel* = ref object of ContainerManagerModel
    blockPos*: BlockPos
  ContainerController* = ref object of RootObj
    containerModel*: WeakRef[ContainerModel]
    dropItemsOnDelete*: bool
  AnvilResultContainerController* = ref object of ContainerController
  ArmorContainerController* = ref object of ContainerController
  ContainerModel* = ref object of RootObj
    contentListener*: ContainerContentChangeListener
    containerStringName*: string
    containerEnumName*: ContainerEnumName
    containerOffset*: int32
    items*: seq[ItemInstance]
    complexItems*: seq[ItemInstance]
    onContainerChangedCallbacks*: seq[ContainerItemChangedCallback]
    playerNotificationCallback*: ContainerItemChangedCallback
    weakAnchor*: WeakAnchor
  ArmorContainerModel* = ref object of ContainerModel
    player* {.cursor.}: Player
  LevelContainerManagerModel* = ref object of ContainerManagerModel
    blockPos*: BlockPos
    entityUniqueId*: EntityUniqueID
    blockEntityType*: BlockEntityType
  BaseCommandBlockContainerManagerModel* = ref object of LevelContainerManagerModel
    command*: string
    lastOutput*: string
    hoverName*: string
    trackOutput*: bool
  BeaconContainerManagerController* = ref object of ContainerManagerController
    beaconContainerManagerModel*: WeakRef[BeaconContainerManagerModel]
  BeaconContainerManagerModel* = ref object of LevelContainerManagerModel
    paymentContainerModel*: WeakRef[ContainerModel]
    primaryEffect*: int32
    secondaryEffect*: int32
    selectedPrimaryEffect*: int32
    selectedSecondaryEffect*: int32
    effectsChanged*: bool
  BeaconPaymentContainerController* = ref object of ContainerController
  BrewingStandContainerManagerController* = ref object of ContainerManagerController
    brewingStandContainerManagerModel*: WeakRef[BrewingStandContainerManagerModel]
  BrewingStandContainerManagerModel* = ref object of ContainerManagerModel
    blockPos*: BlockPos
    sentBrewTime*: int32
  BrewingStandInputContainerController* = ref object of ContainerController
  BrewingStandResultContainerController* = ref object of ContainerController
  LevelContainerManagerController* = ref object of ContainerManagerController
    levelContainerManagerModel*: WeakRef[LevelContainerManagerModel]
  ChestContainerManagerController* = ref object of LevelContainerManagerController
    chestContainerManagerModel*: WeakRef[ChestContainerManagerModel]
  ChestContainerManagerModel* = ref object of LevelContainerManagerModel
    chestBlockEntityType*: BlockEntityType
    chestLink*: ReleaseLink
  CommandBlockContainerManagerController* = ref object of LevelContainerManagerController
    commandBlockContainerManagerModel*: WeakRef[BaseCommandBlockContainerManagerModel]
  CommandBlockContainerManagerModel* = ref object of BaseCommandBlockContainerManagerModel
    mode*: CommandBlockMode
    conditional*: bool
    redstone*: bool
  CraftingContainerManagerController* = ref object of ContainerManagerController
    craftingContainerManagerModel*: WeakRef[CraftingContainerManagerModel]
    unk48*: bool
    filteredRecipes*: seq[Unowned[Recipe]]
    currentRecipe* {.cursor.}: Recipe
    resultItem*: ItemInstance
    unk88*: seq[ItemInstance]
  CraftingContainerManagerModel* = ref object of ContainerManagerModel
    blockPos*: BlockPos
    isWorkBench*: bool
    unk38*: array[7, seq[ItemInstance]]
    unk8c*: seq[ItemInstance]
    searchString*: string
  CraftingOutputContainerController* = ref object of ContainerController
  DispenserContainerManagerModel* = ref object of LevelContainerManagerModel
  DropperContainerManagerModel* = ref object of LevelContainerManagerModel
  EnchantingContainerManagerController* = ref object of ContainerManagerController
    enchantingContainerManagerModel*: WeakRef[EnchantingContainerManagerModel]
  EnchantingOption* = object
    cost*: int32
    enchants*: ItemEnchants
  EnchantingContainerManagerModel* = ref object of ContainerManagerModel
    blockPos*: BlockPos
    shouldBookBeOpen*: bool
    enchants*: seq[EnchantingOption]
    enchantNames*: seq[string]
    enchantmentCosts*: seq[int32]
  EnchantingInputContainerController* = ref object of ContainerController
  EnchantingMaterialContainerController* = ref object of ContainerController
  FilteredContainerModel* = ref object of ContainerModel
    filteredSize*: int32
    filteredItems*: seq[ItemInstance]
    filteredIndices*: seq[int32]
    filter*: ContainerItemFilter
  InventoryContainerModel* = ref object of ContainerModel
    player* {.cursor.}: Player
  FilteredInventoryContainerModel* = ref object of InventoryContainerModel
    filteredSize*: int32
    filteredIndices*: seq[int32]
    filter*: ContainerItemFilter
  FixedInventoryContainerModel* = ref object of FilteredInventoryContainerModel
    sizeChangeListener*: ContainerSizeChangeListener
    isClientSide*: bool
  FurnaceContainerManagerController* = ref object of ContainerManagerController
    furnaceContainerManagerModel*: WeakRef[FurnaceContainerManagerModel]
  FurnaceContainerManagerModel* = ref object of ContainerManagerModel
    blockPos*: BlockPos
    sentTickCount*: int32
    sentLitTime*: int32
    sentLitDuration*: int32
    sentFuelId*: int32
    sentFuelAux*: int32
    sentInputId*: int32
    sentInputAux*: int32
    outputName*: string
    outputId*: int32
  FurnaceFuelContainerController* = ref object of ContainerController
  FurnaceInputContainerController* = ref object of ContainerController
  FurnaceResultContainerController* = ref object of ContainerController
  HopperContainerManagerModel* = ref object of LevelContainerManagerModel
  HorseContainerManagerController* = ref object of LevelContainerManagerController
    horseContainerManagerModel*: WeakRef[HorseContainerManagerModel]
    equipTabOpen*: bool
  HorseContainerManagerModel* = ref object of LevelContainerManagerModel
    equipModel*: WeakRef[ContainerModel]
  HorseEquipContainerController* = ref object of ContainerController
    saddleItems*: seq[ItemInstance]
    armorItems*: seq[ItemInstance]
  HudContainerManagerController* = ref object of ContainerManagerController
    hudContainerManagerModel*: WeakRef[HudContainerManagerModel]
  HudContainerManagerModel* = ref object of ContainerManagerModel
    lastSlots*: seq[ItemInstance]
  HudContainerModel* = ref object of ContainerModel
    player* {.cursor.}: Player
  LevelContainerModel* = ref object of ContainerModel
    player* {.cursor.}: Player
    isClientSide*: bool
    blockPos*: BlockPos
    blockEntityType*: BlockEntityType
    entityUniqueId*: EntityUniqueID
  OffhandContainerController* = ref object of ContainerController
  OffhandContainerModel* = ref object of ContainerModel
    player* {.cursor.}: Player
  ShulkerBoxContainerController* = ref object of ContainerController
  TradeContainerManagerController* = ref object of LevelContainerManagerController
    tradeContainerManagerModel*: WeakRef[TradeContainerManagerModel]
    recipeIndex*: int32
  TradeContainerManagerModel* = ref object of LevelContainerManagerModel
    currentRecipeIndex*: int32
    tradeLink*: ReleaseLink
  TradeIngredientContainerController* = ref object of ContainerController
    tradeItem*: ItemInstance
  TradeResultContainerController* = ref object of ContainerController
  BeaconContainerManagerControllerButtonId* = distinct int32
  ContainerEnumName* = enum
    cenAnvilInput = 0
    cenAnvilMaterial = 1
    cenAnvilResult = 2
    cenArmor = 3
    cenLevelEntity = 4
    cenBeaconPayment = 5
    cenBrewingInput = 6
    cenBrewingResult = 7
    cenCombinedHotbarAndInventory = 8
    cenCraftingInput = 9
    cenCraftingOutput = 10
    cenCreativeBuildingBlocks = 11
    cenCreativeDecorations = 12
    cenCreativeMiscellaneous = 13
    cenCreativeSearch = 14
    cenCreativeTools = 15
    cenEnchantingInput = 16
    cenEnchantingLapis = 17
    cenFurnaceFuel = 18
    cenFurnaceIngredient = 19
    cenFurnaceOutput = 20
    cenHorseEquip = 21
    cenHotbar = 22
    cenUnnamed23 = 23
    cenInventory = 24
    cenFixedInventory = 25
    cenContainer26 = 26
    cenTradeIngredient1 = 27
    cenTradeIngredient2 = 28
    cenTradeResult = 29
    cenOffhand = 30
  ContainerID* = distinct int32
  ItemPlaceType* = enum
    placeType0 = 0
    placeType1 = 1
  ItemTakeType* = enum
    takeType0 = 0
    takeType1 = 1
    takeType2 = 2
  ContainerItemChangedCallback* = proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].}
  ContainerItemFilter* = proc (item: ItemInstance): bool {.closure, raises: [].}
  ContainerSplitStackSlot* = object
    unk0*: int32
    containerName*: string
    unk8*: int32
  ScreenController* = ref object of RootObj
    controlFactoryCreateCallback*: proc (a0: string, a1: UIPropertyBag) {.closure, raises: [].}
    controlFactoryDestroyCallback*: proc (a0: string, a1: string) {.closure, raises: [].}
    controlFactoryDestroyAllCallback*: proc (a0: string) {.closure, raises: [].}
    nameRegistry*: ptr NameRegistry
    buttonEventHandlers*: HashMap[(int16, uint8), seq[(ScreenControllerPreviousButtonStateRequirement, ScreenControllerButtonHandler)]]
    genericButtonUpEventHandler*: proc (a0: var ScreenEvent): UiViewRequest {.closure, raises: [].}
    rawInputEventHandler*: proc (a0: var RawInputScreenEventData): UiViewRequest {.closure, raises: [].}
    focusMovedEventHandlers*: seq[proc (a0: var FocusMoveScreenEventData): UiViewRequest {.closure, raises: [].}]
    inputModeChangedEventHandlers*: seq[proc (a0: var InputModeChangeScreenEventData): UiViewRequest {.closure, raises: [].}]
    holoInputModeChangedEventHandlers*: seq[proc (a0: var HoloInputModeChangeScreenEventData): UiViewRequest {.closure, raises: [].}]
    pointerHeldEventHandlers*: seq[proc (a0: var PointerHeldScreenEventData): UiViewRequest {.closure, raises: [].}]
    textEditEventHandlers*: HashMap[int16, seq[(bool, ScreenControllerTextEditHandler)]]
    toggleChangeEventHandlers*: HashMap[int16, seq[proc (a0: var ToggleChangeEventData): UiViewRequest {.closure, raises: [].}]]
    subControllers*: seq[ScreenController]
    sliderEventHandlers*: HashMap[int16, seq[(bool, ScreenControllerSliderHandler)]]
    animationEventHandlers*: HashMap[int16, seq[proc (): UiViewRequest {.closure, raises: [].}]]
    globalBinds*: HashMap[uint32, proc (a0: string, a1: UIPropertyBag) {.closure, raises: [].}]
    collectionBinds*: HashMap[uint32, proc (a0: int32, a1: string, a2: UIPropertyBag) {.closure, raises: [].}]
    anyCollectionBinds*: HashMap[uint32, proc (a0: string, a1: int32, a2: string, a3: UIPropertyBag) {.closure, raises: [].}]
  MinecraftScreenController* = ref object of ScreenController
    weakAnchor*: WeakAnchor
    unk174*: int32
    unk178*: int32
    model*: MinecraftScreenModel
    exitBehavior*: ScreenExitBehavior
    inputMode*: int32
    holoUIInputMode*: int32
    unk190*: bool
    modalCallback*: proc (a0: bool) {.closure, raises: [].}
    leaveScreenRequested*: bool
  AchievementScreenController* = ref object of MinecraftScreenController
    unk1a8*: seq[pointer]
    unk1b4*: string
    unk1b8*: string
    unk1bc*: string
    unk1c0*: string
    unk1c8*: bool
  AddExternalServerScreenController* = ref object of MinecraftScreenController
    unk1a8*: int32
    unk1ac*: bool
    serverName*: string
    serverAddress*: string
    serverPort*: int32
    serverId*: int32
  ContainerScreenController* = ref object of MinecraftScreenController
    interactionModel*: InteractionModel
    unk1ac*: proc (a0: var ContainerScreenControllerItemTransfer) {.closure, raises: [].}
    buttonIds*: array[6, int16]
    cursorStack*: ContainerItemStack
    containerManagerController*: ContainerManagerController
    heldButton*: ProgressiveTakeButtonData
    unk21c*: bool
    unk21d*: bool
    unk220*: float32
    unk224*: int32
    unk228*: int32
    flags22c*: uint8
    selectedSlot*: SelectedSlotData
    unk239*: bool
    unk23c*: bool
    associatedBlockPos*: BlockPos
    associatedEntityId*: EntityUniqueID
    associationType*: int32
    coalesceOrderMap*: HashMap[string, seq[string]]
    autoPlaceOrderMap*: HashMap[string, seq[AutoPlaceItem]]
  AnvilScreenController* = ref object of ContainerScreenController
    anvilContainerManagerController*: AnvilContainerManagerController
    unk298*: int32
  BeaconScreenController* = ref object of ContainerScreenController
    beaconContainerManagerController*: BeaconContainerManagerController
  BlockScreenController* = ref object of ContainerScreenController
    levelContainerManagerController*: LevelContainerManagerController
  BrewingStandScreenController* = ref object of ContainerScreenController
    unk290*: int32
    brewingStandContainerManagerController*: BrewingStandContainerManagerController
  CellularDataWarningScreenController* = ref object of MinecraftScreenController
    callback*: proc (a0: bool) {.closure, raises: [].}
  ChalkboardScreenController* = ref object of MinecraftScreenController
    pos*: BlockPos
    text*: string
  ChatScreenController* = ref object of MinecraftScreenController
    unk1a8*: proc () {.closure, raises: [].}
    unk1b8*: proc () {.closure, raises: [].}
    messageText*: string
    unk1cc*: int32
    needsLayoutUpdate*: bool
    keyboardWasActive*: bool
    sendRequested*: bool
    intellisenseDirty*: bool
    intellisense*: IntellisenseHandler
  ChestScreenController* = ref object of BlockScreenController
  ClientInstanceModel* = ref object of RootObj
    client* {.cursor.}: ClientInstance
  ClientTestModel* = ref object of RootObj
  CommandBlockScreenController* = ref object of BlockScreenController
    unk298*: proc (a0: string) {.closure, raises: [].}
    commandBlockContainerManagerController*: CommandBlockContainerManagerController
    trackOutput*: bool
    unk2b1*: bool
    unk2b2*: bool
    unk2b3*: bool
    unk2b4*: bool
  ContainerScreenControllerItemTransfer* = object
    fromCollection*: string
    toCollection*: string
    fromIndex*: int32
    itemId*: int32
    color*: int32
    toIndices*: seq[int32]
  SettingsScreenControllerBase* = ref object of MinecraftScreenController
    stepSliderValues*: HashMap[string, int32]
    sliderProgressValues*: HashMap[string, float32]
    dropdownStates*: HashMap[string, bool]
  ControlsSettingsScreenController* = ref object of SettingsScreenControllerBase
    gamepadLayout* {.cursor.}: RemappingLayout
    keyboardLayout* {.cursor.}: RemappingLayout
    gamepadBindings*: seq[ControlsSettingsScreenControllerBindingInfo]
    keyboardBindings*: seq[ControlsSettingsScreenControllerBindingInfo]
    activeBindingIndex*: int32
  ControlsSettingsScreenControllerBindingInfo* = object
    action*: string
    keys*: seq[int32]
    unk10*: bool
  CraftingScreenController* = ref object of ContainerScreenController
    craftingContainerManagerController*: CraftingContainerManagerController
    unk298*: bool
    blockPos*: BlockPos
    unk2a8*: bool
    unk2a9*: bool
    unk2ac*: proc (a0: var ScreenViewTabSwitch) {.closure, raises: [].}
    unk2bc*: bool
    unk2c0*: int32
    unk2c4*: proc (a0: string) {.closure, raises: [].}
    unk2d4*: proc (a0: string) {.closure, raises: [].}
    unk2e4*: proc (a0: string): bool {.closure, raises: [].}
    unk2f4*: proc (a0: string, a1: int32) {.closure, raises: [].}
    unk304*: int32
    focusRestorationCollection*: string
    focusRestorationIndex*: int32
  CreditsScreenController* = ref object of MinecraftScreenController
    callback*: proc () {.closure, raises: [].}
    unk1b8*: bool
  DeathScreenController* = ref object of MinecraftScreenController
  DevConsoleScreenController* = ref object of MinecraftScreenController
    unk1a8*: string
    maxMessages*: int32
  DisconnectScreenController* = ref object of MinecraftScreenController
    title*: string
    message*: string
    unk1b0*: bool
  EnchantingScreenController* = ref object of ContainerScreenController
    enchantingContainerManagerController*: EnchantingContainerManagerController
    selectedOption*: int32
  EncryptionWarningScreenController* = ref object of MinecraftScreenController
    callback*: proc (a0: bool) {.closure, raises: [].}
  FileDownloadScreenController* = ref object of MinecraftScreenController
    unk1a8*: string
    unk1ac*: string
    unk1b0*: int32
    unk1b4*: bool
    unk1b5*: bool
    unk1b6*: bool
    unk1b8*: int32
  FileUploadScreenController* = ref object of MinecraftScreenController
    unk1a8*: string
    unk1ac*: string
    unk1b0*: bool
    unk1b4*: int32
    unk1b8*: bool
    unk1b9*: bool
    unk1ba*: bool
    unk1bc*: int32
  FurnaceScreenController* = ref object of ContainerScreenController
    furnaceContainerManagerController*: FurnaceContainerManagerController
    unk298*: int32
  GeneralSettingsScreenController* = ref object of SettingsScreenControllerBase
    languages*: seq[(string, string)]
    unk208*: int32
    contentManager*: ref ContentManager
    globalSource* {.cursor.}: ContentSource
  GlobalPauseScreenController* = ref object of MinecraftScreenController
  MashupTab* = ref object of RootObj
    tabType*: MashupTabType
    iconTexture*: string
    toggle*: bool
    name*: string
  HomeTab* = ref object of MashupTab
  HorseScreenController* = ref object of BlockScreenController
    unk298*: bool
    unk299*: bool
  HudScreenController* = ref object of MinecraftScreenController
    bossEventListener*: BossEventListener
    inputDelayTimer*: int32
    unk1b0*: string
    unk1b4*: string
    unk1b8*: int32
    unk1bc*: BlockPos
    coordinateLanguage*: string
    dirtyFlags*: uint32
    hudContainerManagerController*: HudContainerManagerController
    unk1d4*: bool
    unk1d5*: bool
    unk1d6*: bool
    unk1d7*: bool
  InBedScreenController* = ref object of MinecraftScreenController
    player* {.cursor.}: Player
  PlayScreenController* = ref object of MinecraftScreenController
    playScreenModel*: PlayScreenModel
    dlcPreCheckHandler*: pointer
    defaultTab*: PlayScreenDefaultTab
    unk1b8*: bool
    unk1b9*: bool
    unk1ba*: bool
    unk1bc*: int32
    unk1c0*: bool
    unk1c4*: int32
    unk1c9*: bool
  LocalWorldUploadScreenController* = ref object of PlayScreenController
    unk1cc*: string
  ManifestValidationScreenController* = ref object of MinecraftScreenController
    location*: ResourceLocation
    path*: string
    unk1b8*: string
    clipboardText*: string
    unk1c0*: bool
    unk1c1*: bool
    packItem* {.cursor.}: PackContentItem
    manifestFactory*: PackManifestFactory
    manifest*: PackManifest
  MashupScreenController* = ref object of RootObj
  MinecraftScreenModel* = ref object of RootObj
    weakAnchor*: WeakAnchor
    game* {.cursor.}: MinecraftGame
    client* {.cursor.}: ClientInstance
    dirty*: bool
    unk18*: array[3, int32]
    emptySkinPackModel*: SkinPackModel
    emptyStoreCatalogItem*: StoreCatalogItemModel
    unk48*: int32
    patchNotesModel*: ptr PatchNotesModel
    worldSeedCatalogModel*: pointer
    clientModel*: ClientInstanceModel
    skinPackCollections*: seq[MinecraftScreenModelSkinPackCollectionInfo]
    unk64*: seq[pointer]
    skinPreviewIndex*: int32
    resourcePackDownloadingState*: int32
    worldFileDownloadManager*: WorldFileDownloadManager
    worldFileUploadManager*: WorldFileUploadManager
    worldTemplateManager*: ptr WorldTemplateManager
  MinecraftScreenModelSkinPackCollectionInfo* = object
    nameToIndex*: HashMap[string, int32]
    idToIndex*: HashMap[string, int32]
    packs*: seq[SkinPackModel]
  MinecraftScreenModelSkinInfo* = object
    packType*: int32
    name*: string
    skinIndex*: int32
  MobEffectScreenController* = ref object of MinecraftScreenController
    effectCount*: int32
    panes*: seq[MobEffectScreenControllerPane]
    dirty*: bool
  MobEffectScreenControllerPane* = object
    id*: int32
    duration*: string
    name*: string
  ModalScreenData* = object
    title*: string
    titleParams*: seq[string]
    message*: string
    messageParams*: seq[string]
    eventName*: string
    firstButton*: string
    secondButton*: string
    buttonMode*: ModalScreenButtonMode
    unk30*: bool
  NoWifiWarningScreenController* = ref object of MinecraftScreenController
  NpcInteractScreenController* = ref object of MinecraftScreenController
    player* {.cursor.}: Player
    entityId*: EntityUniqueID
    unk1b4*: bool
  PauseScreenController* = ref object of MinecraftScreenController
    unk1a5*: bool
    unk1a6*: bool
    unk1a7*: bool
    playerLobby*: HashMap[MceUUID, PlayerListEntry]
    unk1c4*: seq[pointer]
    playerList*: seq[PlayerListInfo]
    gamerpics*: HashMap[string, string]
    gamerpicsBuffer*: HashMap[string, string]
    mutex*: uint32
  PlayScreenModel* = ref object of MinecraftScreenModel
    playDirty*: bool
    localWorlds*: seq[LocalWorldInfo]
    worldTemplateInfos*: seq[WorldTemplateInfo]
    friendsWorlds*: seq[NetworkWorldInfo]
    lanWorlds*: seq[NetworkWorldInfo]
    serverWorlds*: seq[NetworkWorldInfo]
    realmsWorlds*: seq[RealmsWorld]
    thirdPartyServerWorlds*: seq[NetworkWorldInfo]
    nextUpdateTimes*: array[6, int64]
    worlds*: seq[pointer]
    partitionIndex*: int32
    pendingInviteCount*: int32
    unk12c*: int32
    unk130*: int64
    unk138*: bool
    unk13c*: int64
    unk144*: int32
    unk148*: int32
    unk14c*: int32
    unk150*: int32
    realmsFirstFetchComplete*: bool
    realmsStatus*: int32
    lastPlayerCountUpdate*: int64
  PlayScreenModelLiveServer* = object
  PortfolioScreenControllerPhotoRecord* = object
    path*: string
    caption*: string
    state*: int32
  PortfolioScreenController* = ref object of MinecraftScreenController
    photoRecords*: seq[PortfolioScreenControllerPhotoRecord]
    currentPage*: int32
    unk1b8*: int32
    captionCount*: int32
  ProgressiveTakeButtonData* = object
    releaseBehavior*: ProgressiveTakeReleaseBehavior
    collectionName*: string
    totalStackCount*: int32
    collectionIndex*: int32
    unk10*: int32
    heldTime*: int32
    startHeldTime*: int32
    startTimeSet*: bool
  ProgressScreenController* = ref object of MinecraftScreenController
    unk1a5*: bool
    unk1a6*: bool
    unk1a7*: bool
    startTime*: int64
    unk1b0*: bool
    title*: string
    progressHandler*: ProgressHandler
    progressHandlers*: seq[ProgressHandler]
    unk1e4*: bool
    unk1e8*: array[44, uint8]
    started*: bool
  RedstoneScreenController* = ref object of BlockScreenController
  ResourcePacksScreenController* = ref object of SettingsScreenControllerBase
    contentManager*: ptr ContentManager
    selectedView* {.cursor.}: ContentView
    availableView* {.cursor.}: ContentView
    invalidView* {.cursor.}: ContentView
    unk20c*: string
    selectedId*: uint64
    alive*: ref bool
    unk220*: int32
    unk224*: bool
    filterGroup*: InvalidPacksFilterGroup
    unk234*: seq[pointer]
    dlcPreCheckHandler*: pointer
    cycleSeconds*: int64
    lastCycleTime*: int64
    unk254*: int32
    unk258*: bool
  SafeZoneScreenController* = ref object of MinecraftScreenController
    unk1a8*: float32
    unk1ac*: float32
  ScreenChooser* = ref object of RootObj
    game* {.cursor.}: MinecraftGame
    client* {.cursor.}: ClientInstance
    soundPlayer*: MinecraftUISoundPlayer
    canInvite*: bool
    playScreen*: WeakRef[BaseScreen]
  ScreenControllerButtonHandler* = proc (a0: UIPropertyBag): UiViewRequest {.closure, raises: [].}
  ScreenControllerTextEditHandler* = proc (a0: var TextEditScreenEventData, a1: int32): UiViewRequest {.closure, raises: [].}
  ScreenControllerSliderHandler* = proc (a0: int32, a1: float32): UiViewRequest {.closure, raises: [].}
  ScreenControllerButtonEventCallbackKeyHasher* = object
  ScreenStack* = object
    screens*: seq[AbstractScreen]
    scheduledScreens*: seq[AbstractScreen]
    scheduledPopCount*: int32
    changedThisFrame*: bool
    screenTicking*: bool
    bufferTextCharEvents*: bool
    bufferedTextCharEvents*: seq[TextCharEventData]
    prePushScreenCallback*: proc (a0: AbstractScreen) {.closure, raises: [].}
    pushScreenCallback*: proc (a0: AbstractScreen) {.closure, raises: [].}
    popCallback*: proc (a0: AbstractScreen, a1: bool) {.closure, raises: [].}
  SelectedSlotData* = object
    collectionName*: string
    index*: int32
    unk8*: bool
  SettingsScreenController* = ref object of SettingsScreenControllerBase
    currentTab*: int32
    unk200*: bool
    initialTab*: SettingsTabIndex
    unk208*: string
    mode*: SettingsScreenMode
    unk210*: bool
    realmsWorld*: RealmsWorld
    unk258*: int32
    unk25c*: int32
    unk260*: bool
    unk261*: bool
    unk264*: proc (a0: var ScreenViewTabSwitch) {.closure, raises: [].}
    unk274*: proc (a0: string): bool {.closure, raises: [].}
    levelSummary*: LevelSummary
    tabNames*: HashMap[int32, string]
  SignScreenController* = ref object of MinecraftScreenController
    unk1a8*: int32
    pos*: BlockPos
    font* {.cursor.}: Font
    lines*: seq[string]
    unk1c8*: proc () {.closure, raises: [].}
    unk1d8*: proc () {.closure, raises: [].}
  SkinPackModel* = object
    pack* {.cursor.}: SkinPack
    emptySkinModel*: SkinModel
    skinModels*: seq[SkinModel]
    repository* {.cursor.}: SkinRepository
  SkinPackTab* = ref object of MashupTab
    skinPackName*: string
  SkinPickerScreenControllerSkinGridState* = object
    offset*: int32
    count*: int32
    packId*: string
  SkinPickerScreenController* = ref object of MinecraftScreenController
    unk1a5*: bool
    unk1a8*: int32
    unk1ac*: int32
    selectedSkin*: SkinLookupInfo
    unk1bc*: SkinLookupInfo
    unk1c8*: SkinLookupInfo
    unk1d4*: SkinLookupInfo
    gridStates*: HashMap[int32, SkinPickerScreenControllerSkinGridState]
    unk1fc*: seq[SkinLookupInfo]
    previewSkins*: seq[SkinLookupInfo]
  StartMenuScreenController* = ref object of MinecraftScreenController
    licenseChanged*: bool
    unk1a6*: bool
    unk1a7*: bool
    signedIn*: bool
    unk1ac*: int32
    unk1b0*: bool
    unk1b4*: string
    unk1b8*: int32
    unk1bc*: int32
    unk1c0*: int32
    unk1c4*: int32
  StorageDependencyScreenController* = ref object of MinecraftScreenController
    contentManager*: ptr ContentManager
    items*: ptr seq[ptr ContentItem]
    dependencies*: seq[Unowned[PackContentItem]]
  StorageManagementScreenControllerContentTab* = object
    name*: string
    view*: ContentView
    expanded*: bool
  StorageManagementScreenController* = ref object of MinecraftScreenController
    unk1a5*: bool
    contentManager*: ptr ContentManager
    views*: array[7, Unowned[ContentView]]
    selectedItems*: seq[ptr ContentItem]
    tabs*: seq[StorageManagementScreenControllerContentTab]
    unk1e0*: uint32
    dependencyController* {.cursor.}: StorageDependencyScreenController
    unk1e8*: proc (a0: string) {.closure, raises: [].}
    unk1f8*: bool
    unk1f9*: bool
    unk1fa*: bool
    unk1fb*: bool
    unk1fc*: bool
    unk200*: string
    unk204*: string
    unk208*: bool
  StructureEditorData* = object
    structureName*: string
    unk4*: string
    offset*: BlockPos
    size*: BlockPos
    unk20*: bool
    unk21*: bool
    unk22*: bool
    unk23*: bool
    settings*: StructureSettings
  StructureEditorScreenController* = ref object of MinecraftScreenController
    blockPos*: BlockPos
    modeDropdownOpen*: bool
    rotationDropdownOpen*: bool
    mirrorDropdownOpen*: bool
    editing*: bool
    unk1b8*: bool
    unk1b9*: bool
    unk1ba*: bool
    unk1bc*: int32
    unk1c0*: int32
  TexturePackTab* = ref object of MashupTab
  ToastManager* = object
    game* {.cursor.}: MinecraftGame
    toasts*: seq[ToastMessage]
    currentToast*: ToastMessage
    unk14*: AreaBinding
    unk24*: BooleanBinding
    unk34*: bool
    refreshPendingInvites*: bool
  ToastMessage* = ref object of RootObj
    kind*: ToastMessageType
    title*: string
    subtitle*: string
    data*: string
  ToastScreenController* = ref object of MinecraftScreenController
    unk1a5*: bool
  TradeScreenController* = ref object of ContainerScreenController
    recipeIndex*: int32
    unk294*: int32
    tradeContainerManagerController*: TradeContainerManagerController
  AnimationEventData* = object
    id*: int16
  BossEventUpdateType* = distinct int32
  CommandBlockScreenControllerCommandBlockColorContext* = distinct int32
  DragBehavior* = distinct int32
  DropItemAmount* = distinct int32
  FocusMoveScreenEventData* = object
  HoloInputModeChangeScreenEventData* = object
    mode*: int32
  InputModeChangeScreenEventData* = object
    mode*: int32
  InteractionModel* = distinct int32
  ManifestValidationScreenControllerIssueType* = distinct int32
  MashupData* = object
  MashupTabType* = distinct int32
  ModalScreenButtonMode* = distinct int32
  NetworkWorldType* {.size: 4.} = enum
    nwtNone = 0
    nwtLan = 1
    nwtServers = 2
    nwtFriends = 3
    nwtThirdParty = 4
  PackListType* = distinct int32
  PackMoveResult* = object
    code*: int32
    productId*: string
  PackSelectResult* = distinct int32
  PlayScreenDefaultTab* = distinct int32
  PointerHeldScreenEventData* = object
    unk0*: array[0x10, uint8]
    moved*: bool
  ProgressiveTakeReleaseBehavior* = distinct int32
  RawInputScreenEventData* = object
    id*: int32
    inputType*: uint8
    state*: uint8
    unk6*: bool
  RealmType* = distinct int32
  RedstoneScreenType* = distinct int32
  ScreenControllerPreviousButtonStateRequirement* = distinct int32
  ScreenExitBehavior* = distinct int32
  SettingsScreenMode* = distinct int32
  SettingsTabIndex* = distinct int32
  SkinLookupInfo* = object
    packType*: int32
    packId*: string
    skinIndex*: int32
  SkinRepositoryPickCustomSkinResult* = distinct int32
  SliderChangeEventData* = object
    id*: int16
    index*: int32
    value*: float32
    finished*: bool
  StoreNavigationOrigin* = distinct int32
  TextEditScreenEventData* {.packed.} = object
    id*: int16
    pad2: int16
    unk4*: int32
    finished*: bool
    pad9: array[3, uint8]
    properties*: pointer
    unk10*: int32
    unk14*: bool
  ToastMessageType* = distinct int32
  ToggleChangeEventData* {.packed.} = object
    id*: int16
    pad2: int16
    index*: int32
    state*: bool
    unk9*: bool
    pada: int16
    properties*: pointer
  UiGameEventNotification* = distinct int32
  UiViewRequest* = distinct int32
  VRAlignScreenController* = ref object of MinecraftScreenController
    unk1a5*: bool
  VRInformationScreenController* = ref object of MinecraftScreenController
  VRSchemeScreenController* = ref object of MinecraftScreenController
    unk1a5*: bool
    unk1a6*: bool
    unk1a7*: bool
  WorldSettingsScreenController* = ref object of SettingsScreenControllerBase
    mode*: SettingsScreenMode
    unk200*: string
    unk204*: string
    levelSummary*: LevelSummary
    levelData*: LevelData
    contentManager*: ref ContentManager
    dlcPreCheckHandler*: pointer
    levelSource* {.cursor.}: ContentSource
    unk32c*: bool
    unk32d*: bool
    unk330*: uint32
  WorldTab* = ref object of MashupTab
  WorldTemplatesScreenController* = ref object of MinecraftScreenController
    playScreenModel*: PlayScreenModel
    unk1b0*: string
    filterGroup*: InvalidPacksFilterGroup
    invalidPacks*: seq[ResourceLocation]
    loadingPacks*: seq[ResourceLocation]
    nextInvalidCheck*: int64
    nextLoadingCheck*: int64
    currentTab*: int32
    unk1ec*: bool
  LayoutManager* = object
    layoutVariables*: LayoutVariables
    size*: GlmVec2
    delayedLayouts*: seq[WeakRef[UIControl]]
  LayoutRule* = object
    terms*: seq[LayoutRuleTerm]
  LayoutRuleTerm* = object
    termType*: LayoutRuleTermType
    variables*: array[3, VariableRef]
    computeFn*: proc (a0: array[3, VariableRef]): float32 {.closure, raises: [].}
    factor*: float32
    constant*: float32
  LayoutVariable* = object
    variableType*: LayoutVariableType
    control* {.cursor.}: UIControl
    dependsOnMe*: seq[VariableRef]
    value*: float32
    satisfied*: bool
    overridden*: bool
    rule*: LayoutRule
    minRule*: LayoutRule
    maxRule*: LayoutRule
  LayoutVariablesUnsatisfiedVar* = object
    variable*: VariableRef
    done*: bool
  LayoutVariables* = ref object of RootObj
    variables*: seq[LayoutVariablesUnsatisfiedVar]
    weakAnchor*: WeakAnchor
  MeasureResult* = object
    text*: string
    size*: GlmVec2
    lineWidths*: seq[int32]
    unk18*: float32
  MinecraftUIMeasureStrategy* = ref object of UIMeasureStrategy
  MinecraftUIRenderContext* = ref object of UIRenderContext
    client* {.cursor.}: ClientInstance
    measureStrategy*: MinecraftUIMeasureStrategy
    textAlpha*: float32
    textures* {.cursor.}: MceTextureGroup
    textItems*: seq[MinecraftUIRenderContextTextItem]
    imageItems*: seq[MinecraftUIRenderContextImageItem]
    persistentMeshes*: seq[ref MinecraftUIRenderContextPersistentMeshItem]
    stencilRef*: uint8
    unk3c*: int32
    font* {.cursor.}: Font
  MinecraftUIRenderContextImageItem* = object
    texture*: MceTexturePtr
    position*: GlmVec2
    size*: GlmVec2
    uv*: GlmVec2
    uvSize*: GlmVec2
  MinecraftUIRenderContextPersistentMeshItem* = object
    batchKey*: BatchKey
    textures*: seq[MceTexturePtr]
    unk5c*: string
    unk60*: uint32
    lifetime*: int32
    material*: MceMaterialPtr
    mesh*: MceMesh
  ScreenEvent* = object
    kind*: int32
    data*: array[0x20, uint8]
    unk1c*: bool
    unk1d*: bool
  ScreenInputContext* = object
    eventQueue*: seq[ScreenEvent]
    buttonUpRequests*: seq[ScreenInputContextButtonUpRequest]
  ScreenInputContextButtonUpRequest* = object
    buttonId*: int16
    control*: WeakRef[UIControl]
  AbstractScreen* = ref object of RootObj
  BaseScreen* = ref object of AbstractScreen
    weakAnchor*: WeakAnchor
    screenSetupCleanup*: AbstractScreenSetupCleanupStrategy
  ScreenViewAdapter* = ref object of BaseScreen
  ScreenView* = ref object of ScreenViewAdapter
    controlFactory*: UIControlFactory
    eventQueue*: seq[ScreenEvent]
    defaultFocusImpact*: FocusImpact
    unk3c*: float32
    unk40*: float32
    unk44*: float32
    unk48*: float32
    unk4c*: bool
    unk50*: float32
    unk54*: float32
    lastInputTime*: float64
    size*: Vec2
    nameRegistry*: ptr NameRegistry
    unk6c*: int32
    unk70*: int32
    unk74*: int32
    unk78*: int32
    unk7c*: int32
    unk80*: int32
    controller*: ScreenController
    visualTree*: VisualTree
    controlCollections*: array[10, seq[UIControl]]
    pendingRemovals*: SortedMap[ptr seq[UIControl], seq[UIControl]]
    renderBatch*: ref ScreenRenderBatch
    animationController*: ref AnimationController
    buttonUpLists*: HashMap[int16, seq[WeakRef[UIControl]]]
    unk144*: bool
    selectedControl*: WeakRef[UIControl]
    inputMode*: InputMode
    holoInputMode*: HoloUIInputMode
    layoutManager*: ref LayoutManager
    focusManager*: FocusManager
    focusedControl*: WeakRef[UIControl]
    stickCardinals*: HashMap[int32, int32]
    unk184*: int32
    unk188*: int32
    unk18c*: float32
    unk190*: float32
    stickDirections*: array[4, Vec2]
    pointerLocation*: Vec2
    unk1bc*: bool
    unk1c0*: int64
    unk1c8*: int64
    unk1d0*: int64
    unk1d8*: float32
    unk1dc*: float32
    unk1e0*: bool
    unk1e1*: bool
    keyboardManager* {.cursor.}: KeyboardManager
    renderingAABB*: RectangleArea
    measureStrategy* {.cursor.}: UIMeasureStrategy
    unk1fc*: bool
  ScreenViewCommand* = object
    flyingItem*: proc (a0: var ContainerScreenControllerItemTransfer) {.closure, raises: [].}
    switchTab*: proc (a0: var ScreenViewTabSwitch) {.closure, raises: [].}
    showKeyboard*: proc () {.closure, raises: [].}
    hideKeyboard*: proc () {.closure, raises: [].}
    selectControl*: proc (a0: string) {.closure, raises: [].}
    setSelectedText*: proc (a0: string) {.closure, raises: [].}
    focusHasAncestor*: proc (a0: string): bool {.closure, raises: [].}
    scrollToControl*: proc (a0: string) {.closure, raises: [].}
    focusGridItem*: proc (a0: string, a1: int32) {.closure, raises: [].}
  ScrollbarDynamics* = object
    currentPos*: float32
    lastPos*: float32
    velocity*: float32
    acceleration*: float32
    minRange*: float32
    maxRange*: float32
    maxDisplacementPastMinMax*: float32
    unk1c*: float32
    unk20*: float32
    targetPosDelta*: float32
    targetPointActive*: bool
    deltaSim*: ScrollbarDynamicsTargetPosDeltaSim
    unk3c*: bool
    targetPointMoved*: float32
  ScrollbarDynamicsTargetPosDeltaSim* = object
    unk0*: float32
    unk4*: float32
    unk8*: float32
    unkc*: float32
  Ui* = object
  UiAxisOffset* = object
    axisType*: UiLayoutAxisType
    value*: float32
    operation*: UiLayoutAxisOperation
  UiAxisOffsetContainer* = object
    offsets*: seq[UiAxisOffset]
    containerType*: UiLayoutAxisOffsetContainerType
  UiLayoutOffset* = object
    x*: seq[UiAxisOffset]
    y*: seq[UiAxisOffset]
    xType*: UiLayoutAxisOffsetContainerType
    yType*: UiLayoutAxisOffsetContainerType
  UiSliceSize* = object
    unk0*: float32
    unk4*: float32
    unk8*: float32
    unkc*: float32
  GlmVec2* = object
    x*: float32
    y*: float32
  GlmIVec2* = object
    x*: int32
    y*: int32
  UIIndexInfo* = object
    index*: int32
    value*: ref JsonValue
    removed*: bool
  BindingType* {.pure.} = enum
    None = 0
    Global = 1
    Collection = 2
    CollectionDetails = 3
    View = 4
  ChildInsertPosition* = distinct int32
  LayoutRuleTermType* = distinct int32
  LayoutVariableStringType* = distinct int32
  LayoutVariableType* = distinct int32
  MinecraftUIRenderContextTextItem* = object
    area*: RectangleArea
    text*: string
    colorR*: float32
    colorG*: float32
    colorB*: float32
    alpha*: float32
    flag24*: bool
    flag25*: bool
    unk28*: int32
    unk2c*: float32
    font*: Font
    alignment*: UiTextAlignment
  NinesliceInfoSlice* = object
    position*: GlmVec2
    size*: GlmVec2
    uv*: GlmVec2
    uvSize*: GlmVec2
  NinesliceInfo* = object
    corners*: array[4, NinesliceInfoSlice]
    unk80*: seq[NinesliceInfoSlice]
    unk8c*: seq[NinesliceInfoSlice]
    unk98*: seq[NinesliceInfoSlice]
    unka4*: seq[NinesliceInfoSlice]
    unkb0*: seq[NinesliceInfoSlice]
  PackReportInfo* = object
    report*: PackReport
    fileName*: ptr string
    controlName*: ptr string
  ScreenViewTabSwitch* = object
    index*: int32
    found*: bool
  UIAnimLayoutApplyTo* = distinct int32
  UICondition* = object
    controlName*: string
    where*: ptr JsonValue
  UIOperation* = distinct int32
  UIPropertyBagContextObject* = distinct int32
  UiAnimationType* {.pure.} = enum
    Alpha = 0
    Clip = 1
    Color = 2
    FlipBook = 3
    Offset = 4
    Size = 5
    Uv = 6
    Wait = 7
    None = 8
  UiClipDirection* {.pure.} = enum
    None = 0
    Left = 1
    Right = 2
    Up = 3
    Down = 4
    Center = 5
  UiDirtyFlag* = distinct int32
  UiLayoutAxisOperation* = distinct int32
  UiLayoutAxisType* = distinct int32
  UiOrientationType* {.pure.} = enum
    Horizontal = 0
    Vertical = 1
    None = 2
  UiTextAlignment* {.pure.} = enum
    Left = 0
    Right = 1
    Center = 2
  UIAnim* = ref object of RootObj
    animationType*: UiAnimationType
    time*: float32
    easing*: proc (a0: float32, a1: float32, a2: float32): float32 {.closure, raises: [].}
    state*: int32
    endEventId*: int16
    playEventId*: int16
    resetEventId*: int16
    duration*: float32
    nextAnimName*: string
    controlNameToDestroy*: string
  UIAnimAlpha* = ref object of UIAnim
    fromAlpha*: float32
    toAlpha*: float32
  UIAnimClip* = ref object of UIAnim
    fromClip*: float32
    toClip*: float32
  UIAnimColor* = ref object of UIAnim
    fromColor*: Color
    toColor*: Color
  UIAnimFlipbook* = ref object of UIAnim
    elapsed*: float32
    frame*: float32
    fps*: float32
    frameCount*: int32
    frameStep*: float32
    reversing*: bool
    reversible*: bool
  UIAnimLayout* = ref object of UIAnim
    applyTo*: UIAnimLayoutApplyTo
    current*: UiLayoutOffset
    fromOffset*: UiLayoutOffset
    toOffset*: UiLayoutOffset
  UIAnimUV* = ref object of UIAnim
    fromUV*: GlmVec2
    toUV*: GlmVec2
  UIControl* = ref object of RootObj
    weakThis*: WeakRef[UIControl]
    weakAnchor*: WeakAnchor
    name*: string
    parentRelativePosition*: GlmVec2
    size*: GlmVec2
    minSize*: GlmVec2
    maxSize*: GlmVec2
    alpha*: float32
    zOrder*: int32
    layer*: int32
    clipOffset*: Vec2
    hover*: bool
    visible*: bool
    visibleInTree*: bool
    enabled*: bool
    allAncestorsEnabled*: bool
    selected*: bool
    clipsChildren*: bool
    allowClipping*: bool
    enableClippingScissorTest*: bool
    renderOnlyWhenTopmost*: bool
    isTemplateFlag*: bool
    propagateAlphaFlag*: bool
    positionDirty*: bool
    cachedPosition*: GlmVec2
    propertyBag*: UIPropertyBag
    parent*: WeakRef[UIControl]
    children*: seq[UIControl]
    componentMask*: uint32
    components*: seq[UIComponent]
    renderableComponents*: seq[Unowned[RenderableComponent]]
    controlResolutionInfos*: seq[UIControlControlResolutionInfo]
    postCreateCallbacks*: seq[proc (a0: UIControl) {.closure, raises: [].}]
    screenAction* {.cursor.}: ControlScreenAction
    controlCollectionFlags*: uint32
    modalAncestor*: WeakRef[UIControl]
  UIControlControlResolutionInfo* = object
    name*: string
    scope*: NameResolutionScope
    callback*: proc (a0: UIControl, a1: UIControl) {.closure, raises: [].}
  UIControlFactory* = ref object of RootObj
    weakThis*: WeakRef[UIControlFactory]
    weakAnchor*: WeakAnchor
    defRepository*: ptr UIDefRepository
    nameRegistry*: ptr NameRegistry
    soundPlayer* {.cursor.}: UISoundPlayer
    currentNamespace*: string
    globalVars*: JsonValue
    variableStack*: seq[ptr JsonValue]
    fonts*: array[4, Unowned[Font]]
    initSelectedControl*: WeakRef[UIControl]
  UIDefNamespace* {.byref.} = object
    name*: string
    defs*: HashMap[string, JsonValue]
  UIDefRepository* {.byref.} = object
    namespaces*: HashMap[string, UIDefNamespace]
  UIDefRepositoryDefEntry* = object
    index*: int32
    namespace*: string
    name*: string
    baseNamespace*: string
    baseName*: string
    json*: JsonValue
  UIEval* = object
  UiExpression* = object
    tokens*: seq[ExprToken]
    isStaticFlag*: bool
  UIModification* = object
    value*: ptr JsonValue
    indicies*: seq[UIIndexInfo]
    controlsArray*: bool
  UIPropertyBagCallback* = proc (a0: WeakRef[UIControl], a1: string, a2: JsonValue, a3: UIPropertyBagContextObject) {.closure, raises: [].}
  UIPropertyBag* = ref object of RootObj
    bag*: PropertyBag
    propertyChangedNotifications*: HashMap[string, seq[UIPropertyBagPropertyChangedNotificationInfo]]
  UIPropertyBagPropertyChangedNotificationInfo* = object
    targetPropertyName*: string
    control*: WeakRef[UIControl]
    callback*: UIPropertyBagCallback
  UIResolvedDef* {.byref.} = object
    ignored*: bool
    namespace*: string
    name*: string
    def*: ptr JsonValue
    baseDef*: ptr JsonValue
    nameRegistry*: ptr NameRegistry
    variables*: ref JsonValue
    variableStack*: ptr seq[ptr JsonValue]
    unk2c*: HashMap[string, pointer]
  UIScreenContext* = object
    renderContext*: UIRenderContext
    unk4*: int32
    unk8*: int32
    unkc*: float32
  VariableRef* = object
    control*: pointer
    weakControl*: WeakRef[UIControl]
    layoutComponent*: pointer
    variableType*: LayoutVariableType
  VisualTreeDependency* = object
    key*: pointer
    control*: WeakRef[UIControl]
  VisualTree* = ref object of ControlScreenAction
    rootControl*: UIControl
    dirtyFlags*: uint32
    clearPersistantMeshes*: bool
    measureStrategy* {.cursor.}: UIMeasureStrategy
    deadDependencies*: seq[VisualTreeDependency]
    controlsToUpdate*: seq[UIControl]
    controlsToUpdateBack*: seq[UIControl]
    controlsToRemoveFromCollections*: seq[UIControl]
    controlsToBind*: seq[UIControl]
    controlCollectionUpdateFromRoot*: bool
    bindUpdateFromRoot*: bool
  BlankButton* = ref object of Button
  ImageButton* = ref object of Button
    imageDef*: ImageDef
    imageColor*: Color
    unkb4*: bool
    yOffset*: int32
  CategoryButton* = ref object of ImageButton
    selectedButton*: ptr ImageButton
    unselectedLayer* {.cursor.}: NinePatchLayer
    selectedLayer* {.cursor.}: NinePatchLayer
  ControllerButtonRenderer* = ref object of GuiElement
    buttonNames*: SortedMap[int32, string]
    buttonColors*: SortedMap[int32, Color]
    game* {.cursor.}: MinecraftGame
  Screen* = ref object of BaseScreen
    guiComponent*: GuiComponent
    width*: int32
    height*: int32
    minecraftGame* {.cursor.}: MinecraftGame
    client* {.cursor.}: ClientInstance
    buttons*: seq[Button]
    textBoxes*: seq[GuiElement]
    tabElements*: seq[GuiElement]
    guiElements*: seq[GuiElement]
    tabButtons*: seq[Button]
    buttonIndex*: int32
    tabButtonIndex*: int32
    controllerButtonRenderer*: ControllerButtonRenderer
    font* {.cursor.}: Font
    pressedButton*: Button
    unk70*: bool
    stickDirections*: HashMap[int32, StickDirection]
  CubemapBackgroundScreen* = ref object of Screen
    material*: MceMaterialPtr
    textures*: seq[MceTexturePtr]
    textureLocations*: seq[ResourceLocation]
  GuiDataSlot* = object
    containerId*: ContainerID
    slot*: int32
  GuiData* = ref object of RootObj
    appPlatformListener*: AppPlatformListener
    pointerX*: int16
    pointerY*: int16
    preexistingMessagesTaken*: bool
    toolbarWasRendered*: bool
    tickSlot*: int32
    tickContainerId*: ContainerID
    numSlots*: int32
    flashSlotId*: int32
    flashSlotStartTime*: float64
    client* {.cursor.}: ClientInstance
    mobEffectsOverlay*: MobEffectsOverlay
    unk58*: RectangleArea
    toolbarArea*: RectangleArea
    lastPopupText*: string
    lastPopupSubtitleText*: string
    tickCount*: int32
    itemNameOverlayTime*: float32
    newPopupNotice*: bool
    messages*: seq[GuiMessage]
    devConsoleMessages*: seq[string]
    devConsoleMaxMessages*: int32
    titleMessage*: TitleMessage
    unkc0*: string
    unkc4*: int32
    unkc8*: bool
    muteChat*: bool
    forcedMuteChat*: bool
    isChatting*: bool
    currentDropTicks*: float32
    currentDropSlot*: GuiDataSlot
    lastSelectedSlot*: GuiDataSlot
    unke0*: float32
    showProgress*: bool
    tipMessage*: string
    tipMessageLength*: float32
    guiWidth*: int32
    rcFeedbackOuter*: MceMesh
    rcFeedbackInner*: MceMesh
    vignette*: MceMesh
    unk220*: MceMesh
    invFillMat*: MceMaterialPtr
    crosshairMat*: MceMaterialPtr
    cursorMat*: MceMaterialPtr
    iconTex*: MceTexturePtr
    atlasTex*: MceTexturePtr
    guiTex*: MceTexturePtr
    unk2e4*: MceTexturePtr
    ttsManager*: ref TTSManager
    devConsoleLogger*: ptr DevConsoleLogger
  GuiDataPlatformListener* = ref object of AppPlatformListener
    owner* {.cursor.}: GuiData
  GuiMessage* = object
    message*: string
    user*: string
    fullString*: string
    forceVisible*: bool
  LargeImageButton* = ref object of ImageButton
    unkbc*: float32
  ImageWithBackground* = ref object of LargeImageButton
    backgroundLayer1*: NinePatchLayer
    backgroundLayer2*: NinePatchLayer
  InGamePlayScreen* = ref object of Screen
    projMatrix*: Matrix
    viewWorldMatrix*: Matrix
    renderSettings*: LevelRenderSettings
    pickDirection*: Vec3
    turnDelta*: Vec2
    lastRot*: Vec2
    handRotTarget*: Vec2
    handRot*: Vec2
    handRotVel*: Vec2
    lastHandTime*: float64
    lastStickDir*: Vec3
    rollTurn*: float32
    rollTurnSmoothed*: float32
    accumDelta*: Vec2
    smoothDelta*: Vec2
    lastSmoothTime*: float32
    ticks*: int32
    stickTurning*: bool
    wasStickTurning*: bool
    stickWasOut*: bool
    rollTurnLatched*: bool
    lastStick*: Vec2
    totalTurn*: Vec2
    unk1a0*: array[0x10, uint8]
    fullScreenEffectRenderer*: FullScreenEffectRenderer
  InGameLivingRoomScreen* = ref object of InGamePlayScreen
    cursorDirection*: Vec3
    cursorOrigin*: Vec3
    savedWidth*: int32
    savedHeight*: int32
    savedGuiScale*: float32
    savedUISize*: bool
  InGameRealityModeScreen* = ref object of InGamePlayScreen
    transitionTarget*: float32
    transitionFactor*: float32
    prevTransitionFactor*: float32
    unk1c0*: bool
    pitchAssistAngle*: float32
    gazeAdjust*: float32
    rawStick*: Vec2
    smoothStick*: Vec2
    holoscreenHalfWidth*: float32
    unk1e0*: int32
    aimDirection*: Vec3
    aimSettleFrames*: int32
    cursorDirection*: Vec3
    cursorOrigin*: Vec3
    cursorBrightness*: float32
    cutoutFade*: float32
    frameVisible*: bool
    stickyHit*: bool
    hitResult*: HitResult
  InGameRealityTransitionScreen* = ref object of InGameRealityModeScreen
  InventoryScreenTabButtonWithMeta* = object
    paneType*: int32
    button*: ImageButton
  InventoryScreenGridSlot* = object
    status*: int32
    item*: ref ItemInstance
  InventoryScreen* = ref object of Screen
    inventoryPaneCallback*: TouchIInventoryPaneCallback
    unk94*: int32
    unk98*: int32
    unk9c*: float32
    unka0*: int32
    unka4*: int32
    colora8*: Color
    colorb8*: Color
    colorc8*: Color
    colord8*: Color
    colore8*: Color
    unkf8*: float32
    unkfc*: float32
    unk100*: int32
    buttonSize*: int32
    unk108*: int32
    closeButton*: ImageWithBackground
    layer114*: NinePatchLayer
    tabLayer*: NinePatchLayer
    tabSelectedLayer*: NinePatchLayer
    layer12c*: NinePatchLayer
    layer134*: NinePatchLayer
    layer13c*: NinePatchLayer
    layer144*: NinePatchLayer
    layer14c*: NinePatchLayer
    inventoryPane*: TouchInventoryPane
    armorPane*: TouchInventoryPane
    craftingPane*: TouchInventoryPane
    creativePanes*: array[4, TouchInventoryPane]
    armorSlotButtons*: array[5, BlankButton]
    craftButton*: TouchTButton
    unk1bc*: int32
    unk1c0*: int32
    unk1c4*: int32
    unk1c8*: int32
    armorButtons*: array[5, Button]
    unk1f4*: IntRectangle
    unk204*: IntRectangle
    unk214*: bool
    tabs*: seq[InventoryScreenTabButtonWithMeta]
    gridButtons*: array[9, BlankButton]
    selectedTab*: ImageButton
    unk274*: int32
    unk278*: int32
    unk27c*: int32
    currentPane*: InventoryScreenInventoryPaneType
    unk284*: int32
    unk288*: bool
    unk28c*: array[4, int32]
    lastPane* {.cursor.}: TouchInventoryPane
    lastItem*: int32
    unk2a4*: int32
    selectedSlot*: int32
    lastAddResult*: int32
    heldItem*: ItemInstance
    inventoryDirty*: bool
    unk2e0*: float32
    unk2e4*: float32
    unk2e8*: int32
    armorItems*: seq[ptr ItemInstance]
    craftingGroups*: seq[ItemGroup]
    craftingItems*: seq[CItem]
    label310*: Label
    noRecipesLabel*: Label
    craftingType*: CraftingType
    grid*: array[9, InventoryScreenGridSlot]
    currentItem*: CItem
    cannotCreateText*: string
    armorListFocused*: bool
    armorItemIndex*: int32
    armorSlotIndex*: int32
    blockPos*: BlockPos
    inventoryMenu*: InventoryMenu
  Label* = ref object of GuiElement
    text*: string
    game* {.cursor.}: MinecraftGame
    color*: Color
    unk48*: int32
    unk4c*: int32
    hasWidth*: bool
    unk51*: bool
    centered*: bool
    unk53*: bool
    wrap*: bool
  LeaveLevelScreen* = ref object of Screen
    tickCount*: int32
    material*: MceMaterialPtr
    textures*: seq[MceTexturePtr]
    unkac*: bool
    unkad*: bool
    unkb0*: int32
  NinePatchLayer* = ref object of GuiElement
    layerWidth*: float32
    layerHeight*: float32
    description*: NinePatchDescription
    texture*: MceTexturePtr
    excluded*: int32
    quads*: array[9, NinePatchLayerCachedQuad]
  ScrollBar* = object
    unk0*: float32
    unk4*: float32
    unk8*: float32
    unkc*: float32
    scale*: float32
    unk14*: float32
    unk18*: int32
    margin1c*: float32
    margin20*: float32
    margin24*: float32
    unk28*: bool
    renderColorType*: ScrollBarRenderColorType
    unk30*: NinePatchLayer
    area*: RectangleArea
    unk44*: ref ScrollBar
    unk4c*: ref ScrollBar
  ButtonState* = distinct int32
  ControlCollectionChange* = distinct int32
  ControlCollectionFlag* = distinct int32
  ControllerButtonRendererButtonIcon* = distinct int32
  CraftingType* = distinct int32
  DirectionId* = distinct int32
  HoloUIInputMode* = distinct int32
  IntRectangle* = object
    x*: int32
    y*: int32
    width*: int32
    height*: int32
  ImageDef* = object
    texture*: MceTexturePtr
    x*: int32
    y*: int32
    width*: float32
    height*: float32
    uv*: IntRectangle
    unk34*: bool
  InventoryScreenIngredientSlotStatus* = distinct int32
  InventoryScreenInventoryPaneType* = distinct int32
  MojangConnectionStatus* = distinct int32
  NinePatchLayerCachedQuad* = object
    x0*: float32
    x1*: float32
    y0*: float32
    y1*: float32
    z*: float32
    u0*: float32
    u1*: float32
    v0*: float32
    v1*: float32
  PointerLocationEventData* = object
    unk0*: int32
    x*: int16
    y*: int16
    flag*: bool
  ScrollBarRenderColorType* = distinct int32
  ScrollingPaneGridItem* = object
    id*: int32
    column*: int32
    row*: int32
    x*: float32
    y*: float32
    selected*: bool
    pad15*: array[3, uint8]
  StickDirection* = distinct int32
  TextCharEventData* = object
    text*: array[5, char]
    keyboardClosed*: bool
  TextCharEventResult* = distinct int32
  VoiceCommand* = object
    kind*: int32
  BackgroundRenderer* = ref object of UICustomRenderer
  DebugScreenRenderer* = ref object of UICustomRenderer
  EnchantingBookRenderer* = ref object of UICustomRenderer
    shaderManager*: EntityShaderManager
    model*: EnchantingBookModel
    unk66c*: bool
    unk670*: array[6, float32]
  UiFlyingItem* = object
    item*: ItemInstance
    startTime*: float64
    originX*: float32
    originY*: float32
    destinationX*: float32
    destinationY*: float32
    glint*: bool
  FlyingItemRenderer* = ref object of UICustomRenderer
    flyingItems*: seq[UiFlyingItem]
  GradientRenderer* = ref object of UICustomRenderer
    gradientDirection*: GradientRendererGradientDirection
    color1*: Color
    color2*: Color
  HolographicPostRenderer* = ref object of UICustomRenderer
    appPlatformListener*: AppPlatformListener
    materials*: array[4, MceMaterialPtr]
    uiQuadWidth*: float32
    uiQuadHeight*: float32
    levelWidth*: float32
    levelHeight*: float32
    uiQuadMesh*: MceMesh
    levelMesh*: MceMesh
    levelMeshDirty*: bool
  HotBarWipeRenderer* = ref object of UICustomRenderer
  HotBarCooldownRenderer* = ref object of HotBarWipeRenderer
  HotBarDropRenderer* = ref object of HotBarWipeRenderer
  HoverTextRenderer* = ref object of UICustomRenderer
    text*: string
    unk8*: GlmVec2
    offset*: GlmVec2
    unk18*: GlmVec2
    material*: MceMaterialPtr
    ninePatch*: NinePatchLayer
  HudArmorRenderer* = ref object of UICustomRenderer
  HudBubblesRenderer* = ref object of UICustomRenderer
    bubbles*: seq[BlitParams]
  HudCursorRenderer* = ref object of UICustomRenderer
    material*: MceMaterialPtr
    texture*: MceTexturePtr
  HudDebugOverlayRenderer* = ref object of UICustomRenderer
    hardwareLines*: seq[string]
    deviceName*, cpuName*, videoMemory*: string
    previousTraffic*: TrafficTotals
    previousRebuilds*: int64
    sampleStart*, rebuildRate*: float64
    sentRate*, receivedRate*: string
    lines*: seq[string]
    refreshedAt*: float64
    frameStart*: float64
    frames*: int32
    fps*: float64
    material*: MceMaterialPtr
  HudHeartRenderer* = ref object of UICustomRenderer
    icons*: seq[BlitParams]
  HudHorseHeartRenderer* = ref object of UICustomRenderer
  HudHorseJumpRenderer* = ref object of UICustomRenderer
  HudHungerRenderer* = ref object of UICustomRenderer
    tickCount*: int32
    icons*: seq[BlitParams]
  HudMobEffectsRenderer* = ref object of UICustomRenderer
  HudPlayerPositionRenderer* = ref object of UICustomRenderer
  HudProgressRenderer* = ref object of UICustomRenderer
    alpha*: float32
    mesh*: MceMesh
    mesh2*: MceMesh
  HudVignetteRenderer* = ref object of UICustomRenderer
    intensity*: float32
    mesh*: MceMesh
  LiveHorseRenderer* = ref object of UICustomRenderer
  LivePlayerRenderer* = ref object of UICustomRenderer
  NameTagRenderer* = ref object of UICustomRenderer
    propertyName*: string
  PanoramaRenderer* = ref object of UICustomRenderer
    unk4*: int32
    unk8*: float32
    unkc*: float32
    unk10*: bool
  PaperDollRenderer* = ref object of UICustomRenderer
    unk4*: int32
    useSelectedSkin*: bool
    unk9*: bool
    unkc*: float32
    unk10*: float32
    skin*: ptr Skin
    skinInfo*: ClientSkinInfoData
    unk1c*: int32
    unk20*: string
    unk24*: int32
  ProgressBarRenderer* = ref object of UICustomRenderer
    primaryColor*: Color
    secondaryColor*: Color
  SliderRenderer* = ref object of UICustomRenderer
    backgroundColor*: Color
    progressColor*: Color
    outlineColor*: Color
    backgroundHoverColor*: Color
    progressHoverColor*: Color
    outlineHoverColor*: Color
    backgroundLockedColor*: Color
    progressLockedColor*: Color
    outlineLockedColor*: Color
  SplashTextRenderer* = ref object of UICustomRenderer
    splashIndex*: int32
    elapsed*: float64
    unk10*: bool
  StructureVolumeRendererSourceListener* = ref object of BlockSourceListener
    owner* {.cursor.}: StructureVolumeRenderer
  StructureVolumeRenderer* = ref object of UICustomRenderer
    blockSourceListener*: BlockSourceListener
    unk8*: bool
    unkc*: float32
    unk10*: float32
    area*: AABB
    visible*: seq[Unowned[RenderChunk]]
    builder*: RenderChunkBuilder
    chunks*: HashMap[BlockPos, RenderChunk]
    tick*: Tick
    blockSource* {.cursor.}: BlockSource
  TrialTimerTextRenderer* = ref object of UICustomRenderer
    text*: string
  GradientRendererGradientDirection* = distinct int32
  UIHoloCursorRenderer* = ref object of UICustomRenderer

proc `=destroy`*(x: var typeof(MceTexturePtr()[])) {.raises: [].} =
  if x.group != nil:
    x.group.texturePtrs.excl(cast[pointer](addr x))
  `=destroy`(x.resourceLocation)

proc `=destroy`*(x: var typeof(MceMaterialPtr()[])) {.raises: [].} =
  if x.group != nil:
    x.group.materialPtrs.excl(cast[pointer](addr x))
  `=destroy`(x.name)

proc threadMutexLock*(mutex: pointer) {.raises: [].}
proc threadMutexUnlock*(mutex: pointer) {.raises: [].}
proc threadCondBroadcast*(cond: pointer) {.raises: [].}
proc threadCondDestroy*(cond: pointer) {.raises: [].}
proc threadJoin*(thread: uint32) {.raises: [].}
proc stdCallOnce*(once: var uint32, call: proc () {.closure, raises: [].}) {.raises: [].}

proc `=destroy`*[T](self: var StdFutureStateObj[T]) {.raises: [].} =
  if self.isAsync:
    let state = addr self
    stdCallOnce(self.joinOnce, proc () {.closure, raises: [].} =
      threadJoin(state.thread)
      state.thread = 0)
    `=destroy`(self.storage)
    doAssert self.thread == 0
  threadCondDestroy(addr self.cond)
  `=destroy`(self.result)

proc `=destroy`*[T](self: var StdPromise[T]) {.raises: [].} =
  if self.future != nil and not isUniqueRef(self.future) and self.storage != nil:
    self.storage.error = 4
    threadMutexLock(addr self.future.mutex)
    swap(self.future.result, self.storage)
    threadMutexUnlock(addr self.future.mutex)
    threadCondBroadcast(addr self.future.cond)
  `=destroy`(self.storage)
  `=destroy`(self.future)

proc `=copy`*[T](dest: var StdPromise[T], src: StdPromise[T]) {.error: "std::promise can not be copied".}

const
  stat_FilePathManager_TEMP_DIR* = "minecraftpe/"
  stat_FilePathManager_HOME_DIR* = "games/com.mojang/"
  stat_FilePathManager_WORLDS_DIR* = "minecraftWorlds/"
  stat_FilePathManager_REALM_WORLDS_DIR* = "worlds/"
  stat_FilePathManager_RESOURCE_PACKS_DIR* = "images/"
  stat_FilePathManager_ARCHIVE_DIR* = "archive/"
  stat_AABB_EMPTY* = AABB(min: Vec3(x: 0'f32, y: 0'f32, z: 0'f32), max: Vec3(x: 0'f32, y: 0'f32, z: 0'f32), empty: true)
  stat_BlockPos_MIN* = BlockPos(x: int32.low, y: int32.low, z: int32.low)
  stat_BlockPos_MAX* = BlockPos(x: int32.high, y: int32.high, z: int32.high)
  stat_BlockPos_ONE* = BlockPos(x: 1, y: 1, z: 1)
  stat_BlockPos_ZERO* = BlockPos(x: 0, y: 0, z: 0)
  stat_Brightness_MAX* = Brightness(value: 15)
  stat_Brightness_MIN* = Brightness(value: 0)
  stat_Brightness_INVALID* = Brightness(value: 255)
  stat_ChunkPos_INVALID* = ChunkPos(x: int32.low, z: int32.low)
  stat_Color_WHITE* = Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32)
  stat_Color_GREY* = Color(r: 0.5'f32, g: 0.5'f32, b: 0.5'f32, a: 1'f32)
  stat_Color_BLACK* = Color(r: 0'f32, g: 0'f32, b: 0'f32, a: 1'f32)
  stat_Color_RED* = Color(r: 1'f32, g: 0'f32, b: 0'f32, a: 1'f32)
  stat_Color_GREEN* = Color(r: 0'f32, g: 1'f32, b: 0'f32, a: 1'f32)
  stat_Color_BLUE* = Color(r: 0'f32, g: 0'f32, b: 1'f32, a: 1'f32)
  stat_Color_YELLOW* = Color(r: 1'f32, g: 1'f32, b: 0'f32, a: 1'f32)
  stat_Color_ORANGE* = Color(r: 0.85'f32, g: 0.5'f32, b: 0.2'f32, a: 1'f32)
  stat_Color_PURPLE* = Color(r: 1'f32, g: 0'f32, b: 1'f32, a: 1'f32)
  stat_Color_CYAN* = Color(r: 0'f32, g: 1'f32, b: 1'f32, a: 1'f32)
  stat_Color_NIL* = Color(r: 0'f32, g: 0'f32, b: 0'f32, a: 0'f32)
  stat_Color_SHADE_DOWN* = Color(r: 0.5'f32, g: 0.5'f32, b: 0.5'f32, a: 1'f32)
  stat_Color_SHADE_UP* = Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32)
  stat_Color_SHADE_NORTH_SOUTH* = Color(r: 0.8'f32, g: 0.8'f32, b: 0.8'f32, a: 1'f32)
  stat_Color_SHADE_WEST_EAST* = Color(r: 0.6'f32, g: 0.6'f32, b: 0.6'f32, a: 1'f32)
  stat_Direction_DIRECTION_FACING*: array[4, int8] = [3'i8, 4, 2, 5]
  stat_Direction_FACING_DIRECTION*: array[6, int8] = [-1'i8, -1, 2, 0, 1, 3]
  stat_Direction_DIRECTION_OPPOSITE*: array[4, int8] = [2'i8, 3, 0, 1]
  stat_Direction_DIRECTION_CLOCKWISE*: array[4, int8] = [1'i8, 2, 3, 0]
  stat_Direction_DIRECTION_COUNTER_CLOCKWISE*: array[4, int8] = [3'i8, 0, 1, 2]
  stat_Direction_RELATIVE_DIRECTION_FACING*: array[4, array[6, int8]] = [[0'i8, 1, 3, 2, 5, 4], [0'i8, 1, 5, 4, 2, 3],
    [0'i8, 1, 2, 3, 4, 5], [0'i8, 1, 4, 5, 3, 2]]
  stat_Direction_STEP_X*: array[4, int32] = [0'i32, -1, 0, 1]
  stat_Direction_STEP_Z*: array[4, int32] = [1'i32, 0, -1, 0]
  stat_Facing_OPPOSITE_FACING*: array[8, int8] = [1'i8, 0, 3, 2, 5, 4, 0, 0]
  stat_Facing_STEP_X*: array[6, int32] = [0'i32, 0, 0, 0, -1, 1]
  stat_Facing_STEP_Y*: array[6, int32] = [-1'i32, 1, 0, 0, 0, 0]
  stat_Facing_STEP_Z*: array[6, int32] = [0'i32, 0, -1, 1, 0, 0]
  stat_Facing_DIRECTIONS*: array[6, int8] = [0'i8, 1, 2, 3, 4, 5]
  stat_Facing_BY2DDATA*: array[4, int8] = [2'i8, 3, 4, 5]
  stat_Facing_ALL_FACES*: array[6, int8] = [1'i8, 0, 2, 3, 4, 5]
  stat_Facing_ALL_EXCEPT*: array[6, array[5, int8]] = [[1'i8, 2, 3, 4, 5], [0'i8, 2, 3, 4, 5], [1'i8, 0, 3, 4, 5],
    [1'i8, 0, 2, 4, 5], [1'i8, 0, 2, 3, 5], [1'i8, 0, 2, 3, 4]]
  stat_Facing_ALL_EXCEPT_AXIS_Y*: array[6, seq[int8]] = [@[], @[], @[3'i8, 4, 5], @[2'i8, 4, 5], @[2'i8, 3, 5], @[2'i8, 3, 4]]
  stat_Facing_DIRECTION*: array[6, BlockPos] = [BlockPos(x: 0, y: -1, z: 0), BlockPos(x: 0, y: 1, z: 0), BlockPos(x: 0, y: 0, z: -1),
    BlockPos(x: 0, y: 0, z: 1), BlockPos(x: -1, y: 0, z: 0), BlockPos(x: 1, y: 0, z: 0)]
  stat_Facing_NORMAL*: array[6, Vec3] = [Vec3(x: 0'f32, y: -1'f32, z: 0'f32), Vec3(x: 0'f32, y: 1'f32, z: 0'f32), Vec3(x: 0'f32, y: 0'f32, z: -1'f32),
    Vec3(x: 0'f32, y: 0'f32, z: 1'f32), Vec3(x: -1'f32, y: 0'f32, z: 0'f32), Vec3(x: 1'f32, y: 0'f32, z: 0'f32)]
  stat_FacingPlane_HORIZONTAL*: array[4, int8] = [2'i8, 5, 3, 4]
  stat_Math_PI* = 3.1415927410125732'f32
  stat_Math_TAU* = 6.2831854820251465'f32
  stat_Math_DEGRAD* = 0.01745329238474369'f32
  stat_Math_RADDEG* = 57.2957763671875'f32
  stat_Math_mSinScale* = 10430.3779296875'f32
  stat_Matrix_IDENTITY* = Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
  stat_Random_genrand_int32*: array[2, uint32] = [0'u32, 0x9908b0df'u32]
  stat_SharedConstants_MajorVersion* = 1'i32
  stat_SharedConstants_MinorVersion* = 1'i32
  stat_SharedConstants_PatchVersion* = 5'i32
  stat_SharedConstants_RevisionVersion* = 0'i32
  stat_SharedConstants_IsBeta* = false
  stat_SharedConstants_NetworkProtocolVersion* = 113'i32
  stat_SharedConstants_AutomationProtocolVersion* = 1'i32
  stat_SharedConstants_CompanionAppProtocolVersion* = 2'i32
  stat_SharedConstants_MaxChatLength* = 100'i32
  stat_SharedConstants_LevelDBCompressorID* = 16'i32
  stat_SharedConstants_CurrentStorageVersion* = 5'i32
  stat_SharedConstants_CurrentLevelChunkFormat* = 4'u8
  stat_SharedConstants_CurrentSubLevelChunkFormat* = 0'u8
  stat_SharedConstants_NetworkDefaultGamePort* = 19132'u16
  stat_SharedConstants_NetworkDefaultGamePortv6* = 19133'u16
  stat_SharedConstants_NetworkDefaultMaxConnections* = 30'i32
  stat_SimplexNoise_GRAD3*: array[12, array[3, int32]] = [[1'i32, 1, 0], [-1'i32, 1, 0], [1'i32, -1, 0], [-1'i32, -1, 0],
    [1'i32, 0, 1], [-1'i32, 0, 1], [1'i32, 0, -1], [-1'i32, 0, -1],
    [0'i32, 1, 1], [0'i32, -1, 1], [0'i32, 1, -1], [0'i32, -1, -1]]
  stat_SimplexNoise_SQRT3* = 1.7320507764816284'f32
  stat_SimplexNoise_F2* = 0.3660253882408142'f32
  stat_SimplexNoise_G2* = 0.21132487058639526'f32
  stat_Tick_MAX* = Tick(t: uint64.high)
  stat_Util_EMPTY_STRING* = ""
  stat_Util_NEW_LINE* = "\n"
  stat_Util_EMPTY_GUID* = "00000000-0000-0000-0000-000000000000"
  stat_Vec2_ZERO* = Vec2(x: 0'f32, y: 0'f32)
  stat_Vec2_ONE* = Vec2(x: 1'f32, y: 1'f32)
  stat_Vec2_UNIT_X* = Vec2(x: 1'f32, y: 0'f32)
  stat_Vec2_NEG_UNIT_X* = Vec2(x: -1'f32, y: 0'f32)
  stat_Vec2_UNIT_Y* = Vec2(x: 0'f32, y: 1'f32)
  stat_Vec2_NEG_UNIT_Y* = Vec2(x: 0'f32, y: -1'f32)
  stat_Vec2_MAX* = Vec2(x: 3.4028234663852886e38'f32, y: 3.4028234663852886e38'f32)
  stat_Vec2_MIN* = Vec2(x: 1.1754943508222875e-38'f32, y: 1.1754943508222875e-38'f32)
  stat_Vec3_ZERO* = Vec3(x: 0'f32, y: 0'f32, z: 0'f32)
  stat_Vec3_ONE* = Vec3(x: 1'f32, y: 1'f32, z: 1'f32)
  stat_Vec3_UNIT_X* = Vec3(x: 1'f32, y: 0'f32, z: 0'f32)
  stat_Vec3_NEG_UNIT_X* = Vec3(x: -1'f32, y: 0'f32, z: 0'f32)
  stat_Vec3_UNIT_Y* = Vec3(x: 0'f32, y: 1'f32, z: 0'f32)
  stat_Vec3_NEG_UNIT_Y* = Vec3(x: 0'f32, y: -1'f32, z: 0'f32)
  stat_Vec3_UNIT_Z* = Vec3(x: 0'f32, y: 0'f32, z: 1'f32)
  stat_Vec3_NEG_UNIT_Z* = Vec3(x: 0'f32, y: 0'f32, z: -1'f32)
  stat_Vec3_MAX* = Vec3(x: 3.4028234663852886e38'f32, y: 3.4028234663852886e38'f32, z: 3.4028234663852886e38'f32)
  stat_Vec3_MIN* = Vec3(x: -3.4028234663852886e38'f32, y: -3.4028234663852886e38'f32, z: -3.4028234663852886e38'f32)
  stat_ChestBlockEntity_ITEMS_SIZE* = 27'i32
  stat_BedBlock_HEAD_DIRECTION_OFFSETS* = [[0'i32, 1'i32], [-1'i32, 0'i32], [0'i32, -1'i32], [1'i32, 0'i32]]
  stat_BedBlock_HEAD_PIECE_DATA* = 8'u8
  stat_BedBlock_OCCUPIED_DATA* = 4'u8
  stat_Block_SIZE_OFFSET* = 0.0001'f32
  stat_BushBlock_MAX_GROWTH* = 7'u8
  stat_Dimension_MOON_BRIGHTNESS_PER_PHASE*: array[8, float32] = [1.0'f32, 0.75, 0.5, 0.25, 0.0, 0.25, 0.5, 0.75]
  stat_TheEndDimension_AMBIENT_MULTIPLIER*: float32 = 0.15'f32
  stat_FlatLevelSource_DEFAULT_LAYERS* = "[7,3,3,2]"
  stat_EntityShaderManager_GLINT_SCROLL_SCALE_L1* = 1750'f32
  stat_EntityShaderManager_GLINT_SCROLL_SCALE_L2* = 3000'f32
  stat_ItemInHandRenderer_vrBowHandOffset* = Vec3(x: -0.08'f32, y: -0.28'f32, z: 0'f32)
  stat_BlockGraphics_SIZE_OFFSET*: float32 = 0.0001'f32
  stat_HumanoidModel_ARM_ANGLE_X_USE_ITEM_STARTUP* = -1.0471976'f32
  stat_HumanoidModel_ARM_ANGLE_Y_USE_ITEM_STARTUP* = -0.3926991'f32
  stat_HumanoidModel_ARM_ANGLE_Z_USE_ITEM_STARTUP* = -0.09817477'f32
  stat_HumanoidModel_ARM_ANGLE_X_USE_ITEM_INTERVAL* = 0.19634955'f32
  stat_ContainerModel_ContainerEnumNameMap*: array[ContainerEnumName, string] = [
    "anvil_input_items", "anvil_material_items", "anvil_result_items", "armor_items",
    "container_items", "beacon_payment_items", "brewing_input_item", "brewing_result_items",
    "combined_hotbar_and_inventory_items", "crafting_input_items", "crafting_output_items",
    "creative_building_blocks", "creative_decorations", "creative_miscellaneous",
    "creative_search", "creative_tools", "enchanting_input_items", "enchanting_lapis_items",
    "furnace_fuel_items", "furnace_ingredient_items", "furnace_output_items",
    "horse_equip_items", "hotbar_items", "", "inventory_items", "fixed_inventory_items",
    "container_items", "trade_ingredient1_items", "trade_ingredient2_items",
    "trade_result_item", "offhand_items"]
  stat_SkinPickerScreenController_MAX_SKINS_PER_ROW* = 5'i32
  stat_SkinPickerScreenController_MAX_RECENT_SKINS* = 3'i32
  stat_SkinPickerScreenController_SKINS_UNDO_SIZE* = 100'i32
  stat_SkinPickerScreenController_standardPackName* = "skins.skinpackHeader.standard"
  stat_ToastMessage_DisplaySeconds* = 3.0'f32
  stat_ToastMessage_TransitionInSeconds* = 1.0'f32
  stat_ToastMessage_TransitionOutSeconds* = 0.5'f32
  stat_ToastMessage_ToastHeight* = 26'i32
  stat_InventoryScreen_tabAbove*: array[7, int32] = [1'i32, 2, 0, 4, 5, 6, 3]
  stat_InventoryScreen_tabBelow*: array[7, int32] = [2'i32, 0, 1, 6, 3, 4, 5]
  stat_InventoryScreen_tabAcross*: array[7, int32] = [3'i32, 4, 5, 0, 1, 2, 2]
  stat_InventoryScreen_tabDimColor* = Color(r: 0.75, g: 0.75, b: 0.75, a: 1.0)
let
  stat_Math_mSin*: array[65536, float32] = block:
    var t: array[65536, float32]
    for i in 0 ..< 65536:
      t[i] = sinf(float32(i) * 9.58738019107841e-05'f32)
    t
var
  stat_MusicManager_MENU*: Music = Music(category: MusicCategory(0), name: "music.menu", minDelay: 20, maxDelay: 600)
  stat_MusicManager_GAME*: Music = Music(category: MusicCategory(1), name: "music.game", minDelay: 12000, maxDelay: 24000)
  stat_MusicManager_CREATIVE*: Music = Music(category: MusicCategory(2), name: "music.game.creative", minDelay: 1200, maxDelay: 3600)
  stat_MusicManager_NETHER*: Music = Music(category: MusicCategory(3), name: "music.game.nether", minDelay: 1200, maxDelay: 3600)
  stat_MusicManager_END*: Music = Music(category: MusicCategory(4), name: "music.game.end", minDelay: 1200, maxDelay: 3600)
  stat_MusicManager_ENDBOSS*: Music = Music(category: MusicCategory(5), name: "music.game.endboss", minDelay: 1200, maxDelay: 3600)
  stat_MusicManager_CREDITS*: Music = Music(category: MusicCategory(6), name: "music.game.credits", minDelay: 0, maxDelay: 0)
  stat_ClientInstance_emptyWhitelist*: Whitelist
  stat_ClientInstance_emptyOpsList*: OpsList
  stat_LocalPlayer_GLIDE_STOP_DELAY*: int32 = 10
  stat_LocalPlayer_ITEM_ACTIVATION_ANIMATION_LENGTH*: int32 = 40
  stat_LocalPlayer_containerErrorPosted*: bool
  stat_LocalPlayer_paddleForceLeft*: float32
  stat_LocalPlayer_paddleForceRight*: float32
  stat_LocalPlayer_lastHmdDelta*: Vec3
  stat_MinecraftGame_INTERACTION_FREQ_MS*: int32 = 2000
  stat_MinecraftGame_GUI_SCALE_VALUES*: array[8, float32] = [1'f32, 2, 3, 4, 5, 6, 7, 8]
  stat_MinecraftGame_hasInitedStatics*: bool
  stat_MinecraftGame_WORLD_PATH*: string = "minecraftWorlds/"
  stat_MinecraftGame_RESOURCE_PACKS_SAVE_FILENAME*: string = "global_resource_packs.json"
  stat_MinecraftGame_profilerScopeTop*: pointer
  stat_MinecraftGame_emptyThirdPartyInfo*: ThirdPartyInfo
  stat_MinecraftGame_noConnectionInfo*: SocialGameConnectionInfo = SocialGameConnectionInfo(connectionType: -1)
  stat_MinecraftGame_screenshotStampCounter*: int32
  stat_MinecraftGame_screenshotNameCounter*: int32
  stat_MinecraftGame_localServerWhitelist*: Whitelist
  stat_MinecraftGame_localServerOps*: OpsList
  stat_MinecraftGame_localServerOpsReady*: bool
  stat_DeviceButtons_sEventQueue*: seq[DeviceButtonEvent]
  stat_GameControllerHandler_Android_swipeLastX*: float32 = -1.0'f32
  stat_GameControllerHandler_Android_swipeLastY*: float32 = -1.0'f32
  stat_GameControllerHandler_Android_swipeX*: float32
  stat_GameControllerHandler_Android_swipeY*: float32
  stat_GameControllerManager_sGamePadManager*: GameControllerManager = GameControllerManager(controllers: @[GameController(), GameController(), GameController(), GameController()], lastActiveControllerId: -1, maxButtons: 0xe)
  stat_GameControllerManager_sMotionControllerManager*: GameControllerManager = GameControllerManager(controllers: @[GameController(), GameController(), GameController(), GameController()], lastActiveControllerId: -1, maxButtons: 0xe)
  stat_Keyboard_index*: int32 = -1
  stat_Keyboard_textIndex*: int32 = -1
  stat_Keyboard_caretLocationIndex*: int32 = -1
  stat_Keyboard_lastTextId*: uint8 = 255
  stat_Keyboard_states*: array[256, int32]
  stat_Keyboard_inputs*: seq[KeyboardInput]
  stat_Keyboard_inputText*: seq[TextInput]
  stat_Keyboard_inputCaretLocation*: seq[int32]
  stat_Keyboard_keyNames*: array[256, string] = [
    "", "", "", "", "", "", "", "",
    "BACK", "TAB", "", "", "", "RETURN", "", "",
    "SHIFT", "CONTROL", "", "PAUSE", "CAPITAL", "", "", "",
    "", "", "", "ESCAPE", "", "", "", "",
    "SPACE", "PRIOR", "NEXT", "END", "HOME", "LEFT", "UP", "RIGHT",
    "DOWN", "", "", "", "", "INSERT", "DELETE", "",
    "0", "1", "2", "3", "4", "5", "6", "7",
    "8", "9", "", "", "", "", "", "",
    "", "A", "B", "C", "D", "E", "F", "G",
    "H", "I", "J", "K", "L", "M", "N", "O",
    "P", "Q", "R", "S", "T", "U", "V", "W",
    "X", "Y", "Z", "", "", "", "", "",
    "NUMPAD0", "NUMPAD1", "NUMPAD2", "NUMPAD3", "NUMPAD4", "NUMPAD5", "NUMPAD6", "NUMPAD7",
    "NUMPAD8", "NUMPAD9", "MULTIPLY", "ADD", "", "SUBTRACT", "DECIMAL", "DIVIDE",
    "F1", "F2", "F3", "F4", "F5", "F6", "F7", "F8",
    "F9", "F10", "F11", "F12", "F13", "", "", "",
    "", "", "", "", "", "", "", "",
    "", "", "", "", "", "", "", "",
    "NUMLOCK", "SCROLL", "", "", "", "", "", "",
    "", "", "", "", "", "", "", "",
    "", "", "", "", "", "", "", "",
    "", "", "", "", "", "", "", "",
    "", "", "", "", "", "", "", "",
    "", "", "SEMICOLON", "EQUALS", "COMMA", "MINUS", "PERIOD", "SLASH",
    "GRAVE", "", "", "", "", "", "", "",
    "", "", "", "", "", "", "", "",
    "", "", "", "", "", "", "", "",
    "", "", "", "LBRACKET", "BACKSLASH", "RBRACKET", "APOSTRAPHE", "",
    "", "", "", "", "", "", "", "",
    "", "", "", "", "", "", "", "",
    "", "", "", "", "", "", "", "",
    "", "", "", "", "", "", "", ""]
  stat_MenuGamePad_DIRECTION_X_THRESHOLD*: float32 = 0.3'f32
  stat_MenuGamePad_DIRECTION_Y_THRESHOLD*: float32 = 0.3'f32
  stat_MenuGamePad_mStickValuesX*: array[3, float32]
  stat_MenuGamePad_mStickValuesY*: array[3, float32]
  stat_MenuGamePad_mIsTouchedValues*: array[3, bool]
  stat_MenuPointer_mX*: int16
  stat_MenuPointer_mY*: int16
  stat_MenuPointer_mPressed*: bool
  stat_Mouse_instance*: MouseDevice = default(MouseDevice)
  stat_Multitouch_index*: int32 = -1
  stat_Multitouch_activePointerList*: array[12, int32] = [-1'i32, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
  stat_Multitouch_activePointerThisUpdateList*: array[12, int32] = [-1'i32, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
  stat_Multitouch_activePointerCount*: int32
  stat_Multitouch_activePointerThisUpdateCount*: int32
  stat_Multitouch_wasPressed*: array[12, bool]
  stat_Multitouch_wasReleased*: array[12, bool]
  stat_Multitouch_wasEdgeTouch*: array[12, bool]
  stat_Multitouch_wasPressedThisUpdate*: array[12, bool]
  stat_Multitouch_wasReleasedThisUpdate*: array[12, bool]
  stat_Multitouch_pointers*: array[12, MouseDevice] = default(array[12, MouseDevice])
  stat_Multitouch_inputs*: seq[MouseAction]
  stat_Options_mPropertyFilePath*: string
  stat_Options_not_available*: string = ""
  stat_Options_do_not_save*: string = ""
  stat_Options_mOptions*: array[OptionID, Option]
  stat_Options_mGamePadRemappings*: array[4, GamePadRemappingLayout]
  stat_Options_mTouchRemapping*: GamePadRemappingLayout
  stat_Options_mMotionControllerRemapping*: GamePadRemappingLayout
  stat_Options_mKeyboardRemapping*: KeyboardRemappingLayout
  stat_Options_realmsEndpoint*: string = "https://pocket.realms.minecraft.net/"
  stat_Options_realmsEndpointPayment*: string = "https://payments.realms.minecraft.net/"
  stat_Options_xboxLiveSandbox*: string = "RETAIL"
  stat_GGVDeviceManager_sVoiceDevice*: VoiceDevice
  stat_GGVDeviceManager_sGGDevices*: seq[ref GGDevice] = @[new(GGDevice)]
  stat_McFile_uniquePathSeed*: int32
  stat_McFile_localtimeBuffer*: LibcTm
  stat_JpegData_jhead*: JheadState
  stat_Tag_NullString*: string
  stat_ExternalContentManager_TEMPLATE_PATH*: string = "world_templates"
  stat_FileUploadManager_BOUNDARY*: string = "VoCGQUvtNLQvNLG1GuojzOR1fL4esQP8"
  stat_GlobalResourcesCrashRecovery_mResourceInitLockPath*: string
  stat_GlobalResourcesCrashRecovery_mMenuLoadLockPath*: string
  stat_GlobalResourcesCrashRecovery_mGlobalResourcesFilePath*: string
  stat_PackAccessStrategy_PACK_IMPORT_LOCK_FILE*: string = "import_lock"
  stat_PackDiscoveryError_sEventErrorMessages*: HashMap[int32, string] = block:
    var m = initHashMap[int32, string](10)
    m[0'i32] = ""
    m[1'i32] = ""
    m[2'i32] = "unsupported_file_format"
    m[3'i32] = "incomplete_pack"
    m[4'i32] = "no_manifest;"
    m[5'i32] = "parse_error;"
    m[6'i32] = "missing_property:%s;"
    m[7'i32] = "missing_property:%s,%s;"
    m[8'i32] = "wrong_property_type:%s;"
    m[9'i32] = "empty_property:%s;"
    m[10'i32] = "empty_property:%s,%s;"
    m[11'i32] = "invalid_property:%s;"
    m[12'i32] = ""
    m[13'i32] = ""
    m[14'i32] = ""
    m[15'i32] = ""
    m[19'i32] = ""
    m[20'i32] = ""
    m[17'i32] = "duplicate_uuid;"
    m[16'i32] = "duplicate_uuid_upgraded;"
    m[18'i32] = "invalid_property:%s;"
    m[23'i32] = "invalid_format_version:%s;"
    m[21'i32] = "multiple_modules;"
    m[22'i32] = "multiple_modules_upgrade;"
    m[24'i32] = "manifest_upgrade;"
    m[25'i32] = ""
    m
  stat_PackDiscoveryError_sLocErrorMessages*: HashMap[int32, string] = block:
    var m = initHashMap[int32, string](10)
    m[0'i32] = ""
    m[1'i32] = "packdiscoveryerror.manifest_pack_error"
    m[2'i32] = "packdiscoveryerror.unsupported_file_format"
    m[3'i32] = "packdiscoveryerror.incomplete_pack"
    m[4'i32] = "packdiscoveryerror.missing_manifest"
    m[5'i32] = "packdiscoveryerror.manifest_parse_error"
    m[6'i32] = "packdiscoveryerror.required_manifest_property_missing"
    m[8'i32] = "packdiscoveryerror.required_manifest_property_wrong_type"
    m[9'i32] = "packdiscoveryerror.required_manifest_property_empty"
    m[11'i32] = "packdiscoveryerror.required_manifest_property_invalid_value"
    m[12'i32] = "packdiscoveryerror.malformed_uuid"
    m[13'i32] = "packupgradewarning.malformed_uuid"
    m[14'i32] = "packdiscoveryerror.malformed_version"
    m[15'i32] = "packupgradewarning.malformed_version"
    m[18'i32] = "packupgradewarning.invalidpacktype"
    m[19'i32] = "packdiscoveryerror.missing_modules"
    m[17'i32] = "packdiscoveryerror.duplicate_uuid"
    m[16'i32] = "packupgradewarning.duplicate_uuid"
    m[20'i32] = "packdiscoveryerror.missing_dependency"
    m[23'i32] = "packdiscoveryerror.unsupported_format_version"
    m[21'i32] = "packdiscoveryerror.multiple_modules"
    m[22'i32] = "packupgradewarning.multiple_modules"
    m[24'i32] = "packupgradewarning.manifest_upgraded"
    m[25'i32] = ""
    m
  stat_PackManifestFactory_DEFAULT_MANIFEST_VERSION*: int32 = 0
  stat_PackManifestFactory_CURRENT_MANIFEST_VERSION*: int32 = 1
  stat_PackManifestFactory_mContentKeys*: HashMap[string, seq[uint8]] = {"be1576d2-9c3a-48a2-9b79-28f510abeb6c": @[0x54'u8, 0x56'u8, 0x03'u8, 0x00'u8, 0x01'u8, 0x73'u8, 0x5c'u8, 0x73'u8, 0x0b'u8, 0x53'u8, 0x07'u8, 0x54'u8, 0x00'u8, 0x0d'u8, 0x24'u8, 0x0b'u8, 0x00'u8, 0x55'u8, 0x06'u8, 0x7a'u8, 0x05'u8, 0x7d'u8, 0x52'u8, 0x70'u8, 0x05'u8, 0x09'u8, 0x25'u8, 0x52'u8, 0x50'u8, 0x51'u8, 0x05'u8, 0x55'u8], "8f8052e5-0e5b-4175-86bf-9e0436011891": @[0x79'u8, 0x54'u8, 0x09'u8, 0x03'u8, 0x77'u8, 0x76'u8, 0x26'u8, 0x07'u8, 0x08'u8, 0x21'u8, 0x04'u8, 0x55'u8, 0x00'u8, 0x07'u8, 0x72'u8, 0x0c'u8, 0x79'u8, 0x07'u8, 0x21'u8, 0x55'u8, 0x0f'u8, 0x55'u8, 0x01'u8, 0x06'u8, 0x06'u8, 0x72'u8, 0x72'u8, 0x70'u8, 0x06'u8, 0x79'u8, 0x09'u8, 0x01'u8], "ef9723df-01a4-4c1d-a362-a6bb74f94001": @[0x21'u8, 0x52'u8, 0x0e'u8, 0x75'u8, 0x74'u8, 0x03'u8, 0x25'u8, 0x56'u8, 0x76'u8, 0x72'u8, 0x51'u8, 0x06'u8, 0x00'u8, 0x22'u8, 0x02'u8, 0x5c'u8, 0x58'u8, 0x70'u8, 0x02'u8, 0x74'u8, 0x58'u8, 0x00'u8, 0x51'u8, 0x5a'u8, 0x07'u8, 0x72'u8, 0x23'u8, 0x0e'u8, 0x02'u8, 0x74'u8, 0x07'u8, 0x70'u8], "461f4df8-6833-4805-8a45-9a1b91f0c0e3": @[0x51'u8, 0x05'u8, 0x54'u8, 0x56'u8, 0x0c'u8, 0x02'u8, 0x05'u8, 0x0c'u8, 0x07'u8, 0x5d'u8, 0x56'u8, 0x00'u8, 0x00'u8, 0x0b'u8, 0x55'u8, 0x56'u8, 0x59'u8, 0x00'u8, 0x05'u8, 0x04'u8, 0x0d'u8, 0x07'u8, 0x02'u8, 0x04'u8, 0x0b'u8, 0x54'u8, 0x5e'u8, 0x05'u8, 0x51'u8, 0x06'u8, 0x57'u8, 0x06'u8], "bd49c9c7-d2c9-432d-a24f-5227a3bde5f1": @[0x04'u8, 0x54'u8, 0x05'u8, 0x5a'u8, 0x56'u8, 0x5d'u8, 0x52'u8, 0x52'u8, 0x53'u8, 0x05'u8, 0x55'u8, 0x5c'u8, 0x00'u8, 0x01'u8, 0x56'u8, 0x02'u8, 0x03'u8, 0x57'u8, 0x56'u8, 0x52'u8, 0x50'u8, 0x0a'u8, 0x53'u8, 0x51'u8, 0x04'u8, 0x00'u8, 0x06'u8, 0x56'u8, 0x00'u8, 0x57'u8, 0x02'u8, 0x00'u8], "e8ad3b41-ddd3-4247-907b-090419cdb7ca": @[0x04'u8, 0x0e'u8, 0x0c'u8, 0x5d'u8, 0x56'u8, 0x32'u8, 0x5f'u8, 0x79'u8, 0x13'u8, 0x09'u8, 0x56'u8, 0x75'u8, 0x0d'u8, 0x42'u8, 0x4e'u8, 0x43'u8, 0x0e'u8, 0x68'u8, 0x7c'u8, 0x01'u8, 0x46'u8, 0x57'u8, 0x5e'u8, 0x51'u8, 0x5c'u8, 0x61'u8, 0x34'u8, 0x11'u8, 0x06'u8, 0x66'u8, 0x04'u8, 0x04'u8], "98330b0a-2c79-4d30-b9c8-136098340edc": @[0x4e'u8, 0x4c'u8, 0x00'u8, 0x42'u8, 0x05'u8, 0x15'u8, 0x60'u8, 0x05'u8, 0x61'u8, 0x50'u8, 0x5d'u8, 0x6c'u8, 0x5a'u8, 0x21'u8, 0x57'u8, 0x72'u8, 0x56'u8, 0x6d'u8, 0x31'u8, 0x0a'u8, 0x77'u8, 0x67'u8, 0x04'u8, 0x48'u8, 0x7f'u8, 0x5f'u8, 0x72'u8, 0x5f'u8, 0x49'u8, 0x2d'u8, 0x3e'u8, 0x55'u8], "db79d265-2285-4646-916a-73228c727be9": @[0x55'u8, 0x23'u8, 0x07'u8, 0x78'u8, 0x54'u8, 0x71'u8, 0x03'u8, 0x00'u8, 0x74'u8, 0x77'u8, 0x0b'u8, 0x71'u8, 0x00'u8, 0x06'u8, 0x77'u8, 0x06'u8, 0x7b'u8, 0x74'u8, 0x03'u8, 0x53'u8, 0x73'u8, 0x02'u8, 0x0b'u8, 0x06'u8, 0x00'u8, 0x51'u8, 0x71'u8, 0x04'u8, 0x71'u8, 0x56'u8, 0x24'u8, 0x09'u8], "1ece5830-0b47-4511-8b67-04df547a4d9e": @[0x75'u8, 0x24'u8, 0x54'u8, 0x54'u8, 0x02'u8, 0x79'u8, 0x72'u8, 0x00'u8, 0x09'u8, 0x27'u8, 0x03'u8, 0x06'u8, 0x00'u8, 0x07'u8, 0x04'u8, 0x09'u8, 0x79'u8, 0x53'u8, 0x04'u8, 0x75'u8, 0x07'u8, 0x04'u8, 0x26'u8, 0x54'u8, 0x00'u8, 0x77'u8, 0x04'u8, 0x59'u8, 0x02'u8, 0x57'u8, 0x0d'u8, 0x57'u8], "ca3bca92-6c18-4a09-8d39-1c911d766e74": @[0x55'u8, 0x27'u8, 0x0b'u8, 0x52'u8, 0x5a'u8, 0x51'u8, 0x7a'u8, 0x76'u8, 0x05'u8, 0x52'u8, 0x03'u8, 0x0c'u8, 0x00'u8, 0x23'u8, 0x08'u8, 0x0e'u8, 0x01'u8, 0x52'u8, 0x70'u8, 0x09'u8, 0x04'u8, 0x20'u8, 0x7d'u8, 0x77'u8, 0x05'u8, 0x27'u8, 0x72'u8, 0x0f'u8, 0x70'u8, 0x52'u8, 0x02'u8, 0x00'u8], "bbfcfdc8-83b9-4534-9daa-0ba9aa5bb42f": @[0x26'u8, 0x53'u8, 0x51'u8, 0x52'u8, 0x24'u8, 0x53'u8, 0x5a'u8, 0x00'u8, 0x00'u8, 0x76'u8, 0x50'u8, 0x0b'u8, 0x00'u8, 0x70'u8, 0x0a'u8, 0x0d'u8, 0x00'u8, 0x22'u8, 0x53'u8, 0x55'u8, 0x71'u8, 0x5b'u8, 0x54'u8, 0x00'u8, 0x23'u8, 0x23'u8, 0x74'u8, 0x5a'u8, 0x27'u8, 0x05'u8, 0x74'u8, 0x23'u8], "f7c5dd73-227a-4d19-a6e8-9f7bfb87b8a1": @[0x51'u8, 0x75'u8, 0x52'u8, 0x70'u8, 0x51'u8, 0x5c'u8, 0x73'u8, 0x06'u8, 0x05'u8, 0x03'u8, 0x71'u8, 0x25'u8, 0x00'u8, 0x56'u8, 0x00'u8, 0x7c'u8, 0x23'u8, 0x74'u8, 0x51'u8, 0x7d'u8, 0x0d'u8, 0x55'u8, 0x71'u8, 0x26'u8, 0x55'u8, 0x26'u8, 0x0c'u8, 0x76'u8, 0x57'u8, 0x0a'u8, 0x27'u8, 0x06'u8], "abb8b284-a5f0-48b1-a1a0-9444cc541c78": @[0x03'u8, 0x17'u8, 0x10'u8, 0x69'u8, 0x2e'u8, 0x06'u8, 0x0a'u8, 0x02'u8, 0x16'u8, 0x02'u8, 0x00'u8, 0x63'u8, 0x4e'u8, 0x5b'u8, 0x5a'u8, 0x41'u8, 0x22'u8, 0x61'u8, 0x06'u8, 0x03'u8, 0x0d'u8, 0x76'u8, 0x4c'u8, 0x71'u8, 0x25'u8, 0x3b'u8, 0x5d'u8, 0x4d'u8, 0x77'u8, 0x17'u8, 0x46'u8, 0x4a'u8], "094c02f5-bd87-4588-acd3-8fab523f3293": @[0x65'u8, 0x61'u8, 0x7f'u8, 0x24'u8, 0x5d'u8, 0x0b'u8, 0x0b'u8, 0x52'u8, 0x1a'u8, 0x52'u8, 0x6b'u8, 0x02'u8, 0x78'u8, 0x77'u8, 0x56'u8, 0x55'u8, 0x54'u8, 0x33'u8, 0x21'u8, 0x49'u8, 0x01'u8, 0x31'u8, 0x20'u8, 0x16'u8, 0x79'u8, 0x46'u8, 0x46'u8, 0x05'u8, 0x01'u8, 0x43'u8, 0x48'u8, 0x0b'u8], "ed7234b2-4f29-46cd-a45f-2f2e04d76f32": @[0x16'u8, 0x51'u8, 0x44'u8, 0x07'u8, 0x56'u8, 0x5e'u8, 0x17'u8, 0x76'u8, 0x46'u8, 0x13'u8, 0x06'u8, 0x4c'u8, 0x57'u8, 0x5e'u8, 0x16'u8, 0x22'u8, 0x53'u8, 0x50'u8, 0x47'u8, 0x33'u8, 0x74'u8, 0x13'u8, 0x46'u8, 0x0d'u8, 0x51'u8, 0x47'u8, 0x14'u8, 0x76'u8, 0x54'u8, 0x03'u8, 0x43'u8, 0x77'u8], "b4f0298e-0dc0-45e4-9569-9acd62792082": @[0x11'u8, 0x01'u8, 0x15'u8, 0x05'u8, 0x57'u8, 0x53'u8, 0x4d'u8, 0x21'u8, 0x42'u8, 0x11'u8, 0x57'u8, 0x45'u8, 0x57'u8, 0x5d'u8, 0x10'u8, 0x72'u8, 0x0b'u8, 0x51'u8, 0x44'u8, 0x6c'u8, 0x7f'u8, 0x14'u8, 0x17'u8, 0x0c'u8, 0x57'u8, 0x41'u8, 0x47'u8, 0x78'u8, 0x50'u8, 0x55'u8, 0x48'u8, 0x77'u8], "9ed86ce1-4f5e-4f23-a8c5-ae6b7ae4dc5c": @[0x4a'u8, 0x50'u8, 0x17'u8, 0x0d'u8, 0x53'u8, 0x09'u8, 0x10'u8, 0x75'u8, 0x46'u8, 0x13'u8, 0x01'u8, 0x10'u8, 0x57'u8, 0x0e'u8, 0x47'u8, 0x75'u8, 0x53'u8, 0x5c'u8, 0x11'u8, 0x60'u8, 0x27'u8, 0x10'u8, 0x42'u8, 0x0a'u8, 0x56'u8, 0x12'u8, 0x15'u8, 0x75'u8, 0x06'u8, 0x06'u8, 0x45'u8, 0x26'u8], "d637ef26-1c09-42a1-8ad4-e7316325ddc0": @[0x17'u8, 0x03'u8, 0x40'u8, 0x02'u8, 0x00'u8, 0x0c'u8, 0x47'u8, 0x72'u8, 0x43'u8, 0x16'u8, 0x04'u8, 0x4c'u8, 0x57'u8, 0x5a'u8, 0x14'u8, 0x77'u8, 0x0a'u8, 0x05'u8, 0x16'u8, 0x61'u8, 0x23'u8, 0x42'u8, 0x47'u8, 0x59'u8, 0x57'u8, 0x40'u8, 0x42'u8, 0x74'u8, 0x06'u8, 0x01'u8, 0x13'u8, 0x75'u8], "8d1cce17-c707-4ae5-bf45-989e49e9b504": @[0x4b'u8, 0x51'u8, 0x42'u8, 0x56'u8, 0x06'u8, 0x0f'u8, 0x44'u8, 0x73'u8, 0x11'u8, 0x42'u8, 0x04'u8, 0x42'u8, 0x57'u8, 0x09'u8, 0x10'u8, 0x73'u8, 0x50'u8, 0x02'u8, 0x46'u8, 0x60'u8, 0x7f'u8, 0x4d'u8, 0x4d'u8, 0x0d'u8, 0x55'u8, 0x4a'u8, 0x15'u8, 0x78'u8, 0x00'u8, 0x50'u8, 0x40'u8, 0x71'u8], "b9cd3646-0da8-4e09-a239-e2594a0673d8": @[0x11'u8, 0x0c'u8, 0x10'u8, 0x51'u8, 0x56'u8, 0x5c'u8, 0x41'u8, 0x72'u8, 0x42'u8, 0x11'u8, 0x55'u8, 0x4d'u8, 0x57'u8, 0x0d'u8, 0x45'u8, 0x7f'u8, 0x53'u8, 0x56'u8, 0x41'u8, 0x6c'u8, 0x23'u8, 0x47'u8, 0x41'u8, 0x51'u8, 0x55'u8, 0x12'u8, 0x40'u8, 0x77'u8, 0x55'u8, 0x56'u8, 0x14'u8, 0x7d'u8]}.toHashMap
  stat_PackManifestFactory_MANIFEST_PATH*: string = "manifest.json"
  stat_PackManifestFactory_MANIFEST_PATH_OLD*: string = "pack_manifest.json"
  stat_PackManifestFactory_MANIFEST_PATH_OLD_BACKUP*: string = "manifest.json_old"
  stat_PackManifestFactory_MANIFEST_LOG_PATH*: string = "upgrade_report.log"
  stat_PackManifestFactory_MANIFEST_PACK_UUID_UPGRADE_SALT*: string = "pack_id"
  stat_PackManifestFactory_packTypeNames*: array[7, (string, int8)] = [("skin_pack", 5'i8), ("interface", 2'i8), ("world_template", 3'i8), ("plugin", 2'i8), ("data", 2'i8), ("resources", 1'i8), ("invalid", 0'i8)]
  stat_Resource_mLoaders*: SortedMap[int32, ResourceLoader]
  stat_ResourceInformation_sResourceTypeNames*: array[7, string] = ["invalid", "resources", "data", "plugin", "interface", "mandatory", "world_template"]
  stat_ResourcePack_RESOURCE_PACK_ICON_PATH*: string = "pack_icon.png"
  stat_ResourcePack_TEXTURES_LIST_PATH*: string = "textures/textures_list.json"
  stat_ResourcePackRepository_RESOURCE_PACKS_PATH*: string = "resource_packs"
  stat_ResourcePackRepository_BEHAVIOR_PACK_PATH*: string = "behavior_packs"
  stat_ResourcePackRepository_SKIN_PACKS_PATH*: string = "skin_packs"
  stat_ResourcePackRepository_TEMPLATE_PACK_PATH*: string = "world_templates"
  stat_ResourcePackRepository_RESOURCE_PACK_DOWNLOAD_CACHE_PATH*: string = "resource_pack_download_cache"
  stat_ResourcePackRepository_KNOWN_VALID_PACKS_FILE_NAME*: string = "valid_known_packs.json"
  stat_ResourcePackRepository_KNOWN_INVALID_PACKS_FILE_NAME*: string = "invalid_known_packs.json"
  stat_ResourcePackRepository_EXPECTED_EXTENSIONS*: seq[string] = @["db", "fragment", "fsb", "fxh", "h", "hlsl", "json", "lang", "list", "material", "png", "tga", "vertex", "fsb", "ogg", "wav"]
  stat_SkinRepository_SKIN_PACKS_PATH*: string = "skin_packs"
  stat_SkinRepository_GEOMETRY_CUSTOM*: string = "geometry.humanoid.custom"
  stat_SkinRepository_GEOMETRY_CUSTOM_SLIM*: string = "geometry.humanoid.customSlim"
  stat_StreamFileDownloader_READ_BUFFER_SIZE*: int32 = 1048576
  stat_UIPackError_sLocErrorMessages*: HashMap[int32, string] = {1'i32: "uiPackError.invalidChildNames", 2'i32: "uiPackError.parseError", 3'i32: "uiPackError.missingControl", 4'i32: "uiPackError.missingControlTarget", 5'i32: "uiPackError.missingArrayName", 6'i32: "uiPackError.missingCondition", 7'i32: "uiPackError.missingValue", 8'i32: "uiPackError.missingOperation", 9'i32: "uiPackError.invalidOperationName"}.toHashMap
  stat_UIPackError_sEventErrorMessages*: HashMap[int32, string]
  stat_UIResourcePackMergeStrategy_operationNames*: array[11, (string, int32)] = [("insert_back", 1'i32), ("insert_front", 2'i32), ("insert_after", 3'i32), ("insert_before", 4'i32), ("move_back", 5'i32), ("move_front", 6'i32), ("move_after", 7'i32), ("move_before", 8'i32), ("swap", 9'i32), ("remove", 10'i32), ("replace", 11'i32)]
  stat_WorldFileUploadManager_CHUNK_UPLOAD_SIZE*: int32 = 1048576
  stat_BackgroundWorker_FRAME_MISS_TOLERANCE*: float64 = 0.0016666666666666668
  stat_BackgroundWorker_gLocalWorkerMapMutex*: int32
  stat_BackgroundWorker_gLocalWorkerMap*: HashMap[uint32, BackgroundWorker]
  stat_ColorFormat_ESCAPE*: string = "§"
  stat_ColorFormat_BLACK*: string = "§0"
  stat_ColorFormat_DARK_BLUE*: string = "§1"
  stat_ColorFormat_DARK_GREEN*: string = "§2"
  stat_ColorFormat_DARK_AQUA*: string = "§3"
  stat_ColorFormat_DARK_RED*: string = "§4"
  stat_ColorFormat_DARK_PURPLE*: string = "§5"
  stat_ColorFormat_GOLD*: string = "§6"
  stat_ColorFormat_GRAY*: string = "§7"
  stat_ColorFormat_DARK_GRAY*: string = "§8"
  stat_ColorFormat_BLUE*: string = "§9"
  stat_ColorFormat_GREEN*: string = "§a"
  stat_ColorFormat_AQUA*: string = "§b"
  stat_ColorFormat_RED*: string = "§c"
  stat_ColorFormat_LIGHT_PURPLE*: string = "§d"
  stat_ColorFormat_YELLOW*: string = "§e"
  stat_ColorFormat_WHITE*: string = "§f"
  stat_ColorFormat_OBFUSCATED*: string = "§k"
  stat_ColorFormat_BOLD*: string = "§l"
  stat_ColorFormat_ITALIC*: string = "§o"
  stat_ColorFormat_RESET*: string = "§r"
  stat_ColorFormat_COLORS*: array[16, Color] = [
    Color(r: 0'f32, g: 0'f32, b: 0'f32, a: 1'f32),
    Color(r: 0'f32, g: 0'f32, b: 0.6666667'f32, a: 1'f32),
    Color(r: 0'f32, g: 0.6666667'f32, b: 0'f32, a: 1'f32),
    Color(r: 0'f32, g: 0.6666667'f32, b: 0.6666667'f32, a: 1'f32),
    Color(r: 0.6666667'f32, g: 0'f32, b: 0'f32, a: 1'f32),
    Color(r: 0.6666667'f32, g: 0'f32, b: 0.6666667'f32, a: 1'f32),
    Color(r: 1'f32, g: 0.6666667'f32, b: 0'f32, a: 1'f32),
    Color(r: 0.6666667'f32, g: 0.6666667'f32, b: 0.6666667'f32, a: 1'f32),
    Color(r: 0.33333334'f32, g: 0.33333334'f32, b: 0.33333334'f32, a: 1'f32),
    Color(r: 0.33333334'f32, g: 0.33333334'f32, b: 1'f32, a: 1'f32),
    Color(r: 0.33333334'f32, g: 1'f32, b: 0.33333334'f32, a: 1'f32),
    Color(r: 0.33333334'f32, g: 1'f32, b: 1'f32, a: 1'f32),
    Color(r: 1'f32, g: 0.33333334'f32, b: 0.33333334'f32, a: 1'f32),
    Color(r: 1'f32, g: 0.33333334'f32, b: 1'f32, a: 1'f32),
    Color(r: 1'f32, g: 1'f32, b: 0.33333334'f32, a: 1'f32),
    Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32)]
  stat_DebugLog_priorityFilter*: uint32 = 0xffffffff'u32
  stat_DebugLog_areaFilter*: uint32 = 0xffffffff'u32
  stat_DebugLog_logFileName*: string = ""
  stat_DebugLog_logFile*: Raw[244]
  stat_DebugLog_flushImmediate*: bool
  stat_DebugLog_timestamp*: bool
  stat_DebugLog_trace*: bool
  stat_DebugLog_append*: bool
  stat_DebugLog_areaFilterMap*: SortedMap[string, uint32]
  stat_DebugLog_priorityFilterMap*: SortedMap[string, uint32]
  stat_Easing_mEasingFuncs*: seq[EasingFunc]
  stat_Frustum_mFrustum*: Frustum
  stat_GUIDGenerator_once_control*: int32
  stat_I18n_mLanguageSupportsHypenSplitting*: bool = true
  stat_I18n_mCurrentLanguage*: Localization
  stat_I18n_mCurrentPackMetaLanguage*: Localization
  stat_I18n_mSkinRepository*: SkinRepository
  stat_I18n_mResourcePackManager*: ResourcePackManager
  stat_I18n_mLanguages*: seq[Localization]
  stat_I18n_mLanguageCodes*: seq[string]
  stat_I18n_mLanguageNames*: HashMap[string, string]
  stat_I18n_mAdditionalTranslationsBackup*: seq[Localization]
  stat_I18n_mPackKeywordLanguages*: seq[Localization]
  stat_I18n_mPackReservedKeys*: seq[string] = @["pack.name", "pack.description"]
  stat_I18n_mFormatDictionary*: HashMap[string, seq[string]]
  stat_Logger_crashLogWriter*: pointer
  stat_Logger_crashLogWriterReady*: bool
  stat_Math_fastRandom*: uint32 = 123456789
  stat_Math_fastRandom2*: uint32 = 362436069
  stat_Math_fastRandom3*: uint32 = 521288629
  stat_Math_fastRandom4*: uint32 = 88675123
  stat_Math_mRandom*: Random = Random(mti: 625)
  stat_MatrixStack_camera*: MceCamera = block:
    var view = newSeqOfCap[Matrix](16)
    view.add Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
    var world = newSeqOfCap[Matrix](16)
    world.add Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
    var projection = newSeqOfCap[Matrix](16)
    projection.add Matrix(m: [1'f32, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
    MceCamera(viewMatrixStack: MatrixStack(stack: move(view), dirty: true), worldMatrixStack: MatrixStack(stack: move(world), dirty: true), projectionMatrixStack: MatrixStack(stack: move(projection), dirty: true))
  stat_MemoryTracker_root*: MemoryTracker
  stat_NullLogger_instance*: NullLogger = NullLogger()
  stat_PerfTimer_MultiplyDeBruijnBitPosition*: array[32, int32] = [0'i32, 1, 28, 2, 29, 14, 24, 3, 30, 22, 20, 15, 25, 17, 4, 8, 31, 27, 13, 23, 21, 19, 16, 7, 26, 12, 18, 6, 11, 5, 10, 9]
  stat_PerfTimer_mPath*: string = ""
  stat_PerfTimer_test*: ThreadLocal[ref PerfTimer]
  stat_PerfTimer_mEnabled*: bool
  stat_ProfilerLite_gProfilerLiteInstance*: ProfilerLite = ProfilerLite(logPath: "", unk4b0: 1.7976931348623157e308)
  stat_ProfilerLite_scopeNames*: array[24, string] = ["Root", "\tTick", "\t\tTickUI", "\t\t\tHandleDirty", "\t\t\t\tPopulateControls",
    "\t\t\t\tBindData", "\t\t\t\tSetupPositions", "\t\t\t\tRefresh", "\t\tTickEntity", "\t\tTickPiston", "\tBeginFrame",
    "\tRender", "\t\tRenderLevel", "\t\t\tCulling", "\t\t\tRenderChunkNear", "\t\t\tRenderChunkFar",
    "\t\t\tRenderEntity", "\t\tRenderUI", "\t\t\tBatchUpdate", "\t\t\tRenderBatches", "\tInput", "\tEndFrame",
    "\t\tPresent", "\t\t\tPresentPlatform"]
  stat_Random_Random*: Raw[2500]
  stat_Scheduler_MAX_FRAMES_BEFORE_STARVING*: int32 = 30
  stat_Scheduler_MAX_FRAMES_BEFORE_NORMAL*: int32 = 10
  stat_Scheduler_AVERAGE_TASK_TOLERANCE*: float32 = 6.0'f32
  stat_Scheduler_mInstance*: ptr Scheduler
  stat_TaskGroup_DISK*: TaskGroup
  stat_WorkerPool_MAIN_THREAD*: ptr WorkerPool
  stat_WorkerPool_ASYNC*: ptr WorkerPool
  stat_WorkerPool_DISK*: ptr WorkerPool
  stat_WorkerPool_NETWORK*: ptr WorkerPool
  stat_AgentLookControl_sBaseYMax*: float32 = 30.0'f32
  stat_BodyControl_MAX_CLAMP_ANGLE*: float32 = 75.0'f32
  stat_DragonChargePlayerGoal_CHARGE_RECOVERY_TIME*: int32 = 10
  stat_DragonChargePlayerGoal_SITTING_CHARGE_VIEW_RANGE*: float32 = 150.0'f32
  stat_DragonFlamingGoal_ROAR_DURATION*: int32 = 40
  stat_DragonFlamingGoal_FLAME_DURATION*: int32 = 200
  stat_DragonFlamingGoal_SITTING_FLAME_ATTACK_COUNT*: int32 = 4
  stat_DragonFlamingGoal_WARMUP_TIME*: int32 = 10
  stat_DragonScanningGoal_SITTING_SCANNING_IDLE_TICKS*: int32 = 100
  stat_DragonScanningGoal_SITTING_ATTACK_VIEW_RANGE*: float32 = 20.0'f32
  stat_DragonScanningGoal_SITTING_CHARGE_VIEW_RANGE*: float32 = 150.0'f32
  stat_DragonStrafePlayerGoal_FIREBALL_CHARGE_AMOUNT*: int32 = 5
  stat_MoveControl_MIN_SPEED*: float32 = 0.0005'f32
  stat_MoveControl_MIN_SPEED_SQR*: float32 = 2.5000003e-07'f32
  stat_Village_DEBUG_DRAWING*: bool
  stat_Villages_MAX_DOOR_DIST*: int32 = 32
  stat_Villages_VILLAGE_FILE_ID*: string = "mVillages"
  stat_BehaviorTreeDefinitionPtr_NONE*: BehaviorTreeDefinitionPtr
  stat_BeaconBlockEntity_effectList*: seq[MobEffect]
  stat_BeaconBlockEntity_tierEffectList*: seq[seq[MobEffect]]
  stat_BlockEntity_idClassMap*: SortedMap[string, BlockEntityType]
  stat_BlockEntity_classIdMap*: SortedMap[BlockEntityType, string]
  stat_BlockEntity_runningIdImpl*: int32
  stat_CauldronBlockEntity_WATER_COLOR*: Color = Color(r: 0.2065'f32, g: 0.3185'f32, b: 0.35'f32, a: 0.75'f32)
  stat_EnderChestBlockEntity_ITEMS_SIZE*: int32 = 27
  stat_EndGatewayBlockEntity_SPAWN_TIME*: int32 = 200
  stat_EndGatewayBlockEntity_COOLDOWN_TIME*: int32 = 20
  stat_EndGatewayBlockEntity_EVENT_COOLDOWN*: int32 = 1
  stat_PistonBlockEntity_ARM_ANIMATION_SPEED*: float32 = 0.5'f32
  stat_ShulkerBoxBlockEntity_ITEMS_SIZE*: int32 = 27
  stat_StructureBlockEntity_DEFAULT_STRUCTURE_TYPE*: int32 = 5
  stat_StructureBlockEntity_SCAN_CORNER_BLOCKS_RANGE*: int32 = 5
  stat_StructureBlockEntity_STRUCTURE_ASSET_FILE_PREFIX*: string = "structures/"
  stat_StructureBlockEntity_STRUCTURE_FILE_PREFIX*: string = "/games/com.mojang/minecraftStructures/"
  stat_StructureBlockEntity_STRUCTURE_FILE_POSTFIX*: string = ".nbt"
  stat_StructureBlockEntity_DEFAULT_STRUCTURE_SIZE*: BlockPos = BlockPos(x: 0, y: 0, z: 0)
  stat_StructureBlockEntity_DEFAULT_STRUCTURE_OFFSET*: BlockPos = BlockPos(x: 0, y: 1, z: 0)
  stat_StructureBlockEntity_MIN_STRUCTURE_SIZE*: BlockPos = BlockPos(x: 0, y: 0, z: 0)
  stat_StructureBlockEntity_MAX_STRUCTURE_SIZE*: BlockPos = BlockPos(x: 32, y: 256, z: 32)
  stat_StructureBlockEntity_MIN_STRUCTURE_OFFSET*: BlockPos = BlockPos(x: int32.low, y: int32.low, z: int32.low)
  stat_StructureBlockEntity_MAX_STRUCTURE_OFFSET*: BlockPos = BlockPos(x: int32.high, y: int32.high, z: int32.high)
  stat_BaseRailBlock_DIR_FLAT_Z*: uint8 = 0
  stat_BaseRailBlock_DIR_FLAT_X*: uint8 = 1
  stat_BedBlock_messagePrefix*: string = "\xc2\xa77"
  stat_Block_mPushesOutItems*: array[256, bool] = block:
    var t: array[256, bool]
    t[0] = true
    t
  stat_Block_BLOCK_DESCRIPTION_PREFIX*: string = "tile."
  stat_Block_mBlocks*: array[256, Block]
  stat_Block_mOwnedBlocks*: seq[Block]
  stat_Block_mBlockLookupMap*: HashMap[string, Block]
  stat_Block_mLightBlock*: array[256, Brightness]
  stat_Block_mLightEmission*: array[256, Brightness]
  stat_Block_mSolid*: array[256, bool]
  stat_Block_mTranslucency*: array[256, float32]
  stat_Block_mShouldTick*: array[256, bool]
  stat_Block_mAir*: Block
  stat_Block_mStone*: Block
  stat_Block_mGrass*: Block
  stat_Block_mDirt*: Block
  stat_Block_mCobblestone*: Block
  stat_Block_mWoodPlanks*: Block
  stat_Block_mSapling*: Block
  stat_Block_mBedrock*: Block
  stat_Block_mFlowingWater*: Block
  stat_Block_mStillWater*: Block
  stat_Block_mFlowingLava*: Block
  stat_Block_mStillLava*: Block
  stat_Block_mSand*: Block
  stat_Block_mGravel*: Block
  stat_Block_mGoldOre*: Block
  stat_Block_mIronOre*: Block
  stat_Block_mCoalOre*: Block
  stat_Block_mLog*: Block
  stat_Block_mLeaves*: Block
  stat_Block_mBorder*: Block
  stat_Block_mAllow*: Block
  stat_Block_mDeny*: Block
  stat_Block_mSponge*: Block
  stat_Block_mGlass*: Block
  stat_Block_mLapisOre*: Block
  stat_Block_mLapisBlock*: Block
  stat_Block_mDispenser*: Block
  stat_Block_mSandStone*: Block
  stat_Block_mNote*: Block
  stat_Block_mBed*: Block
  stat_Block_mGoldenRail*: Block
  stat_Block_mDetectorRail*: Block
  stat_Block_mWeb*: Block
  stat_Block_mTallgrass*: Block
  stat_Block_mDeadBush*: Block
  stat_Block_mPiston*: Block
  stat_Block_mStickyPiston*: Block
  stat_Block_mPistonArm*: Block
  stat_Block_mMovingBlock*: Block
  stat_Block_mObserver*: Block
  stat_Block_mWool*: Block
  stat_Block_mYellowFlower*: Block
  stat_Block_mRedFlower*: Block
  stat_Block_mBrownMushroom*: Block
  stat_Block_mRedMushroom*: Block
  stat_Block_mGoldBlock*: Block
  stat_Block_mIronBlock*: Block
  stat_Block_mDoubleStoneSlab*: Block
  stat_Block_mStoneSlab*: Block
  stat_Block_mBrick*: Block
  stat_Block_mTNT*: Block
  stat_Block_mBookshelf*: Block
  stat_Block_mMossyCobblestone*: Block
  stat_Block_mObsidian*: Block
  stat_Block_mTorch*: Block
  stat_Block_mMobSpawner*: Block
  stat_Block_mOakStairs*: Block
  stat_Block_mChest*: Block
  stat_Block_mRedStoneDust*: Block
  stat_Block_mDiamondOre*: Block
  stat_Block_mDiamondBlock*: Block
  stat_Block_mWorkBench*: Block
  stat_Block_mWheatCrop*: Block
  stat_Block_mFarmland*: Block
  stat_Block_mFurnace*: Block
  stat_Block_mLitFurnace*: Block
  stat_Block_mSign*: Block
  stat_Block_mWoodenDoor*: Block
  stat_Block_mLadder*: Block
  stat_Block_mRail*: Block
  stat_Block_mStoneStairs*: Block
  stat_Block_mWallSign*: Block
  stat_Block_mLever*: Block
  stat_Block_mStonePressurePlate*: Block
  stat_Block_mIronDoor*: Block
  stat_Block_mWoodPressurePlate*: Block
  stat_Block_mRedStoneOre*: Block
  stat_Block_mLitRedStoneOre*: Block
  stat_Block_mUnlitRedStoneTorch*: Block
  stat_Block_mLitRedStoneTorch*: Block
  stat_Block_mStoneButton*: Block
  stat_Block_mTopSnow*: Block
  stat_Block_mIce*: Block
  stat_Block_mSnow*: Block
  stat_Block_mCactus*: Block
  stat_Block_mClay*: Block
  stat_Block_mReeds*: Block
  stat_Block_mFence*: Block
  stat_Block_mNetherFence*: Block
  stat_Block_mPumpkin*: Block
  stat_Block_mNetherrack*: Block
  stat_Block_mSoulSand*: Block
  stat_Block_mGlowStone*: Block
  stat_Block_mPortal*: Block
  stat_Block_mLitPumpkin*: Block
  stat_Block_mCake*: Block
  stat_Block_mUnpoweredRepeater*: Block
  stat_Block_mPoweredRepeater*: Block
  stat_Block_mInvisibleBedrock*: Block
  stat_Block_mTrapdoor*: Block
  stat_Block_mMonsterStoneEgg*: Block
  stat_Block_mStoneBrick*: Block
  stat_Block_mBrownMushroomBlock*: Block
  stat_Block_mRedMushroomBlock*: Block
  stat_Block_mIronFence*: Block
  stat_Block_mGlassPane*: Block
  stat_Block_mMelon*: Block
  stat_Block_mPumpkinStem*: Block
  stat_Block_mMelonStem*: Block
  stat_Block_mVine*: Block
  stat_Block_mFenceGateOak*: Block
  stat_Block_mBrickStairs*: Block
  stat_Block_mMycelium*: Block
  stat_Block_mWaterlily*: Block
  stat_Block_mBrewingStand*: Block
  stat_Block_mCauldron*: Block
  stat_Block_mEndPortal*: Block
  stat_Block_mEndPortalFrame*: Block
  stat_Block_mEndBrick*: Block
  stat_Block_mEndStone*: Block
  stat_Block_mEndRod*: Block
  stat_Block_mUnlitRedStoneLamp*: Block
  stat_Block_mLitRedStoneLamp*: Block
  stat_Block_mCocoa*: Block
  stat_Block_mEmeraldOre*: Block
  stat_Block_mEmeraldBlock*: Block
  stat_Block_mSpruceStairs*: Block
  stat_Block_mBirchStairs*: Block
  stat_Block_mJungleStairs*: Block
  stat_Block_mBeacon*: Block
  stat_Block_mWoodButton*: Block
  stat_Block_mAcaciaStairs*: Block
  stat_Block_mDarkOakStairs*: Block
  stat_Block_mStoneBrickStairs*: Block
  stat_Block_mNetherBrick*: Block
  stat_Block_mNetherBrickStairs*: Block
  stat_Block_mRedNetherBrick*: Block
  stat_Block_mNetherWart*: Block
  stat_Block_mNetherWartBlock*: Block
  stat_Block_mEnchantingTable*: Block
  stat_Block_mDropper*: Block
  stat_Block_mActivatorRail*: Block
  stat_Block_mSandstoneStairs*: Block
  stat_Block_mTripwireHook*: Block
  stat_Block_mTripwire*: Block
  stat_Block_mCobblestoneWall*: Block
  stat_Block_mFlowerPot*: Block
  stat_Block_mCarrotCrop*: Block
  stat_Block_mPotatoCrop*: Block
  stat_Block_mSkull*: Block
  stat_Block_mAnvil*: Block
  stat_Block_mTrappedChest*: Block
  stat_Block_mLightWeightedPressurePlate*: Block
  stat_Block_mHeavyWeightedPressurePlate*: Block
  stat_Block_mUnpoweredComparator*: Block
  stat_Block_mPoweredComparator*: Block
  stat_Block_mCommandBlock*: Block
  stat_Block_mRepeatingCommandBlock*: Block
  stat_Block_mChainCommandBlock*: Block
  stat_Block_mDaylightDetector*: Block
  stat_Block_mRedstoneBlock*: Block
  stat_Block_mQuartzOre*: Block
  stat_Block_mHopper*: Block
  stat_Block_mBoneBlock*: Block
  stat_Block_mQuartzBlock*: Block
  stat_Block_mQuartzStairs*: Block
  stat_Block_mPurpurBlock*: Block
  stat_Block_mPurpurStairs*: Block
  stat_Block_mChorusPlantBlock*: Block
  stat_Block_mChorusFlowerBlock*: Block
  stat_Block_mWoodenDoorSpruce*: Block
  stat_Block_mWoodenDoorBirch*: Block
  stat_Block_mWoodenDoorJungle*: Block
  stat_Block_mWoodenDoorAcacia*: Block
  stat_Block_mWoodenDoorDarkOak*: Block
  stat_Block_mDoubleWoodenSlab*: Block
  stat_Block_mWoodenSlab*: Block
  stat_Block_mStainedClay*: Block
  stat_Block_mLeaves2*: Block
  stat_Block_mLog2*: Block
  stat_Block_mSlimeBlock*: Block
  stat_Block_mMagmaBlock*: Block
  stat_Block_mIronTrapdoor*: Block
  stat_Block_mHayBlock*: Block
  stat_Block_mWoolCarpet*: Block
  stat_Block_mCoalBlock*: Block
  stat_Block_mHardenedClay*: Block
  stat_Block_mPackedIce*: Block
  stat_Block_mDoublePlant*: Block
  stat_Block_mDaylightDetectorInverted*: Block
  stat_Block_mRedSandstone*: Block
  stat_Block_mRedSandstoneStairs*: Block
  stat_Block_mDoubleStoneSlab2*: Block
  stat_Block_mStoneSlab2*: Block
  stat_Block_mSpuceFenceGate*: Block
  stat_Block_mBirchFenceGate*: Block
  stat_Block_mJungleFenceGate*: Block
  stat_Block_mDarkOakFenceGate*: Block
  stat_Block_mAcaciaFenceGate*: Block
  stat_Block_mDragonEgg*: Block
  stat_Block_mGrassPathBlock*: Block
  stat_Block_mItemFrame*: Block
  stat_Block_mStructureBlock*: Block
  stat_Block_mStructureVoid*: Block
  stat_Block_mPodzol*: Block
  stat_Block_mBeetrootCrop*: Block
  stat_Block_mStonecutterBench*: Block
  stat_Block_mGlowingObsidian*: Block
  stat_Block_mNetherReactor*: Block
  stat_Block_mInfoUpdateGame1*: Block
  stat_Block_mInfoUpdateGame2*: Block
  stat_Block_mInfoReserved6*: Block
  stat_Block_mFire*: Block
  stat_Block_mEnderChest*: Block
  stat_Block_mEndGateway*: Block
  stat_Block_mStainedGlass*: Block
  stat_Block_mStainedGlassPane*: Block
  stat_Block_mPrismarine*: Block
  stat_Block_mSeaLantern*: Block
  stat_Block_mCameraBlock*: Block
  stat_Block_mChalkboard*: Block
  stat_Block_mShulkerBox*: Block
  stat_Block_mFrostedIce*: Block
  stat_Block_mGlazedTerracottaWhite*: Block
  stat_Block_mGlazedTerracottaOrange*: Block
  stat_Block_mGlazedTerracottaMagenta*: Block
  stat_Block_mGlazedTerracottaLightBlue*: Block
  stat_Block_mGlazedTerracottaYellow*: Block
  stat_Block_mGlazedTerracottaLime*: Block
  stat_Block_mGlazedTerracottaPink*: Block
  stat_Block_mGlazedTerracottaGray*: Block
  stat_Block_mGlazedTerracottaSilver*: Block
  stat_Block_mGlazedTerracottaCyan*: Block
  stat_Block_mGlazedTerracottaPurple*: Block
  stat_Block_mGlazedTerracottaBlue*: Block
  stat_Block_mGlazedTerracottaBrown*: Block
  stat_Block_mGlazedTerracottaGreen*: Block
  stat_Block_mGlazedTerracottaRed*: Block
  stat_Block_mGlazedTerracottaBlack*: Block
  stat_Block_mConcrete*: Block
  stat_Block_mConcretePowder*: Block
  stat_BrewingStandBlock_mNoDrop*: bool
  stat_CauldronBlock_MAX_FILL_LEVEL*: int32 = 6
  stat_CauldronBlock_BASE_WATER_PIXEL*: int32 = 5
  stat_CauldronBlock_PIXEL_PER_LEVEL*: int32 = 2
  stat_CauldronBlock_MIN_FILL_LEVEL*: int32 = 0
  stat_ChorusFlowerBlock_DEAD_AGE*: uint8 = 5
  stat_ChorusFlowerBlock_GROW_RATE*: int32 = 1
  stat_ChorusFlowerBlock_BRANCH_DIRECTIONS*: int32 = 4
  stat_ChorusPlantBlock_PLANT_WIDTH*: float32 = 0.25'f32
  stat_ChorusPlantBlock_PLANT_HEIGHT*: float32 = 0.25'f32
  stat_ChorusPlantBlock_PLANT_ITEM_DIMENSION*: float32 = 0.125'f32
  stat_CommandBlock_mCBModeMap*: array[3, int32]
  stat_FrostedIceBlock_AGE_MASK*: int32 = 3
  stat_FrostedIceBlock_MIN_NEIGHBORS*: int32 = 2
  stat_FrostedIceBlock_MAX_AGE*: int32 = 3
  stat_FurnaceBlock_mNoDrop*: bool
  stat_GrassBlock_MIN_BRIGHTNESS*: uint8 = 4
  stat_LeafBlock_seasonsNoise*: PerlinSimplexNoise
  stat_LeafBlock_seasonsNoiseInit*: bool
  stat_LeafBlock_mobToSpawn*: MobSpawnerData
  stat_LeafBlock_mobToSpawnInit*: bool
  stat_MyceliumBlock_MIN_BRIGHTNESS*: uint8 = 4
  stat_NetherWartBlock_MAX_AGE*: int32 = 3
  stat_NoteBlock_soundNames*: seq[string] = @["harp", "bd", "snare", "hat", "bassattack"]
  stat_PistonBlock_ARM_DIRECTION_OFFSETS*: array[6, BlockPos] = [BlockPos(x: 0, y: -1, z: 0), BlockPos(x: 0, y: 1, z: 0), BlockPos(x: 0, y: 0, z: 1), BlockPos(x: 0, y: 0, z: -1), BlockPos(x: 1, y: 0, z: 0), BlockPos(x: -1, y: 0, z: 0)]
  stat_RepeaterBlock_DELAY_RENDER_OFFSETS*: array[4, float32] = [-0.0625'f32, 0.0625'f32, 0.1875'f32, 0.3125'f32]
  stat_RepeaterBlock_DELAYS*: array[4, int32] = [1'i32, 2, 3, 4]
  stat_RotatedPillarBlock_mRotatedX*: array[6, int32] = [5'i32, 4, 2, 3, 0, 1]
  stat_RotatedPillarBlock_mRotatedZ*: array[6, int32] = [3'i32, 2, 0, 1, 4, 5]
  stat_Sapling_TYPE_DEFAULT*: int32 = 0
  stat_Sapling_TYPE_EVERGREEN*: int32 = 1
  stat_Sapling_TYPE_BIRCH*: int32 = 2
  stat_Sapling_TYPE_JUNGLE*: int32 = 3
  stat_Sapling_TYPE_ACACIA*: int32 = 4
  stat_Sapling_TYPE_ROOFED_OAK*: int32 = 5
  stat_StairBlock_DEAD_SPACES*: array[8, array[2, int32]] = [[2'i32, 6], [3'i32, 7], [2'i32, 3], [6'i32, 7], [0'i32, 4], [1'i32, 5], [0'i32, 1], [4'i32, 5]]
  stat_StoneSlabBlock_SLAB_NAMES_COUNT*: int32 = 8
  stat_StoneSlabBlock_SLAB_NAMES*: array[8, string] = ["stone", "sand", "wood", "cobble", "brick", "smoothStoneBrick", "quartz", "nether_brick"]
  stat_StoneSlabBlock2_SLAB_NAMES_COUNT*: int32 = 2
  stat_StoneSlabBlock2_SLAB_NAMES*: array[2, string] = ["red_sandstone", "purpur"]
  stat_TopSnowBlock_MAX_HEIGHT*: int32 = 8
  stat_TopSnowBlock_HEIGHT_IMPASSABLE*: int32 = 5
  stat_TopSnowBlock_HEIGHT_MASK*: int32 = 7
  stat_TopSnowBlock_HAS_COVERED_MASK*: int32 = 8
  stat_TopSnowBlock_mRecoverableLookupSet*: HashSetStd[int32]
  stat_TorchBlock_DATA_FROM_FACING*: array[6, int8] = [5'i8, 5, 4, 3, 2, 1]
  stat_TorchBlock_FACING_FROM_DATA*: array[6, int8] = [1'i8, 5, 4, 3, 2, 1]
  stat_VineBlock_VINE_SOUTH*: uint32 = 1
  stat_VineBlock_VINE_NORTH*: uint32 = 4
  stat_VineBlock_VINE_EAST*: uint32 = 8
  stat_VineBlock_VINE_WEST*: uint32 = 2
  stat_VineBlock_VINE_ALL*: uint32 = 15
  stat_WallBlock_WALL_WIDTH*: float32 = 0.1875'f32
  stat_WallBlock_WALL_HEIGHT*: float32 = 0.8125'f32
  stat_WallBlock_POST_WIDTH*: float32 = 0.25'f32
  stat_WallBlock_POST_HEIGHT*: float32 = 0.9999'f32
  stat_WallBlock_COBBLE_NAMES*: array[2, string] = ["normal", "mossy"]
  stat_WeightedPressurePlateBlock_MAX_WEIGHT_LIGHT*: int32 = 15
  stat_WeightedPressurePlateBlock_MAX_WEIGHT_HEAVY*: int32 = 150
  stat_WoodBlock_WOOD_NAMES*: array[6, string] = ["oak", "spruce", "birch", "jungle", "acacia", "big_oak"]
  stat_AgentCommandsCommand_InspectKey*: string = "blockName"
  stat_AgentCommandsCommand_InspectDataKey*: string = "data"
  stat_AgentCommandsCommand_GetItemCountKey*: string = "stackCount"
  stat_AgentCommandsCommand_GetItemSpaceKey*: string = "spaceCount"
  stat_AgentCommandsCommand_GetItemDetailKey*: string = "itemName"
  stat_AgentServerCommands_agentNameSuffix*: string = ".Agent"
  stat_Automation_HeaderData*: string = "header"
  stat_Automation_BodyData*: string = "body"
  stat_Automation_RequestId*: string = "requestId"
  stat_Automation_MsgPurpose*: string = "messagePurpose"
  stat_Automation_VersionData*: string = "version"
  stat_Automation_Header*: string = "header"
  stat_Automation_Body*: string = "body"
  stat_Automation_StatusCode*: string = "statusCode"
  stat_Automation_StatusMsg*: string = "statusMessage"
  stat_AutomationAutomationClient_encryptionProtocol*: string = "com.microsoft.minecraft.wsencrypt"
  stat_BaseCommandBlock_DefaultCommandBlockName*: string = "@"
  stat_CommandParser_itemTypeEnum*: seq[string]
  stat_CommandParser_itemTypeEnumReady*: bool
  stat_CommandParser_blockTypeEnum*: seq[string]
  stat_CommandParser_blockTypeEnumReady*: bool
  stat_CommandParser_gameRuleEnum*: seq[string]
  stat_CommandParser_gameRuleEnumReady*: bool
  stat_CommandParser_abilityEnum*: seq[string]
  stat_CommandParser_abilityEnumReady*: bool
  stat_CommandParser_enchantmentEnum*: seq[string]
  stat_CommandParser_enchantmentEnumReady*: bool
  stat_CommandParser_featureEnum*: seq[string]
  stat_CommandParser_featureEnumReady*: bool
  stat_CommandParser_effectEnum*: seq[string]
  stat_CommandParser_effectEnumReady*: bool
  stat_CommandPayloadParser_CommandNameKey*: string = "name"
  stat_CommandPayloadParser_CommandVersionKey*: string = "version"
  stat_CommandPayloadParser_CommandOverloadKey*: string = "overload"
  stat_CommandPayloadParser_CommandParametersKey*: string = "input"
  stat_CommandTarget_argName*: string = "name"
  stat_CommandTarget_argValue*: string = "value"
  stat_CommandTarget_argX*: string = "x"
  stat_CommandTarget_argY*: string = "y"
  stat_CommandTarget_argZ*: string = "z"
  stat_CommandTarget_argR*: string = "r"
  stat_CommandTarget_argRM*: string = "rm"
  stat_CommandTarget_argNameFilter*: string = "name"
  stat_CommandTarget_argTypeFilter*: string = "type"
  stat_CommandTarget_argM*: string = "m"
  stat_CommandTarget_argGameType*: string = "gametype"
  stat_CommandTarget_argEntityType*: string = "entitytype"
  stat_CommandTarget_argInverted*: string = "inverted"
  stat_CommandTargetIterator_sInvalidIndex*: int32 = -1
  stat_ParserInterface_parser*: ParserInterface
  stat_ServerCommands_compareLimit*: int32
  stat_ServerCommands_compareLimitReady*: bool
  stat_ServerCommands_cloneLimit*: int32
  stat_ServerCommands_cloneLimitReady*: bool
  stat_VariantParameterList_entityClassId*: int64
  stat_VariantParameterList_entityClassIdSet*: bool
  stat_VariantParameterList_playerClassId*: int64
  stat_VariantParameterList_playerClassIdSet*: bool
  stat_VariantParameterList_mobClassId*: int64
  stat_VariantParameterList_mobClassIdSet*: bool
  stat_VariantParameterList_villagerClassId*: int64
  stat_VariantParameterList_villagerClassIdSet*: bool
  stat_AgeableComponent_FORCED_AGE_PARTICLE_TICKS*: int32 = 40
  stat_AgentCommandComponent_COMMAND_INTERVAL*: int32 = 10
  stat_BoostableComponent_SPEED_MODIFIER_BOOSTING_UUID*: MceUUID = MceUUID(hi: 0xd984a84760c7423f'u64, lo: 0x94c5d2f902057847'u64)
  stat_BoostableComponent_SPEED_MODIFIER_BOOSTING*: AttributeModifier = AttributeModifier(amount: 1.35'f32, operation: 1, operand: 2, name: "Boosting speed boost", id: MceUUID(hi: 0xd984a84760c7423f'u64, lo: 0x94c5d2f902057847'u64), serialize: true)
  stat_EntityDefinitionIdentifier_NAMESPACE_SEPARATOR*: string = ":"
  stat_EntityDefinitionIdentifier_EVENT_BEGIN*: string = "<"
  stat_EntityDefinitionIdentifier_EVENT_END*: string = ">"
  stat_EntityDefinitionPtr_NONE*: EntityDefinitionPtr
  stat_EnvironmentFilter_conditions*: HashMap[string, EnvironmentCondition]
  stat_EnvironmentFilter_biomeNames*: HashMap[string, BiomeBiomeType]
  stat_GoalDefinition_mGoalMap*: HashMap[string, proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].}]
  stat_NpcComponent_NAME_TAG*: string = "Name"
  stat_NpcComponent_INTERACTIVE_TAG*: string = "InterativeText"
  stat_NpcComponent_URL_TAG*: string = "Url"
  stat_ProjectileComponent_DELAY_ON_HIT*: int32 = 5
  stat_ProjectileFactory_mSubcomponentMap*: HashMap[string, proc (): OnHitSubcomponent {.closure, raises: [].}]
  stat_AreaEffectCloud_TIME_BETWEEN_APPLICATIONS*: int32 = 5
  stat_Arrow_ARROW_BASE_DAMAGE*: float32 = 2.0'f32
  stat_AttributeCollection_mInstance*: AttributeCollection
  stat_AttributeCollection_mInstanceInit*: bool
  stat_AttributeModifier_mInvalidUUID*: MceUUID = MceUUID(hi: 0x708503293fcf41cf'u64, lo: 0x85befc3437059cad'u64)
  stat_BaseAttributeMap_mInvalidInstance*: AttributeInstance = AttributeInstance()
  stat_Entity_TOTAL_AIR_SUPPLY*: int32 = 300
  stat_Entity_mEntityCounter*: int32 = 0
  stat_Entity_RIDING_TAG*: string = "Riding"
  stat_Entity_dustParticleCount*: uint32
  stat_Entity_dustParticleCountInit*: bool
  stat_EntityBlockRenderer_instance*: ptr EntityBlockRenderer
  stat_EntityFactory_mFactories*: HashMap[string, int32]
  stat_EntityFactory_mDefinitions*: EntityDefinitionGroup
  stat_EntityFactory_mRefCount*: int32
  stat_ExperienceOrb_LIFETIME*: int32 = 6000
  stat_HumanoidMonster_MAX_WEARING_ARMOR_CHANCE*: float32 = 0.15000000596046448'f32
  stat_HumanoidMonster_MAX_PICKUP_LOOT_CHANCE*: float32 = 0.550000011920929'f32
  stat_HumanoidMonster_MAX_ENCHANTED_ARMOR_CHANCE*: float32 = 0.5'f32
  stat_HumanoidMonster_MAX_ENCHANTED_WEAPON_CHANCE*: float32 = 0.25'f32
  stat_ItemEntity_LIFETIME*: int32 = 6000
  stat_Mob_PLAYER_HURT_EXPERIENCE_TIME*: int32 = 100
  stat_MobEffect_DEFAULT_COLOR*: Color = Color(r: 0.21960786'f32, g: 0.3647059'f32, b: 0.77647066'f32, a: 1'f32)
  stat_MobEffect_MOVEMENT_SPEED*: MobEffect
  stat_MobEffect_MOVEMENT_SLOWDOWN*: MobEffect
  stat_MobEffect_DIG_SPEED*: MobEffect
  stat_MobEffect_DIG_SLOWDOWN*: MobEffect
  stat_MobEffect_DAMAGE_BOOST*: MobEffect
  stat_MobEffect_HEAL*: MobEffect
  stat_MobEffect_HARM*: MobEffect
  stat_MobEffect_JUMP*: MobEffect
  stat_MobEffect_CONFUSION*: MobEffect
  stat_MobEffect_REGENERATION*: MobEffect
  stat_MobEffect_DAMAGE_RESISTANCE*: MobEffect
  stat_MobEffect_FIRE_RESISTANCE*: MobEffect
  stat_MobEffect_WATER_BREATHING*: MobEffect
  stat_MobEffect_INVISIBILITY*: MobEffect
  stat_MobEffect_BLINDNESS*: MobEffect
  stat_MobEffect_NIGHT_VISION*: MobEffect
  stat_MobEffect_HUNGER*: MobEffect
  stat_MobEffect_WEAKNESS*: MobEffect
  stat_MobEffect_POISON*: MobEffect
  stat_MobEffect_WITHER*: MobEffect
  stat_MobEffect_HEALTH_BOOST*: MobEffect
  stat_MobEffect_ABSORPTION*: MobEffect
  stat_MobEffect_SATURATION*: MobEffect
  stat_MobEffect_LEVITATION*: MobEffect
  stat_MobEffect_mMobEffects*: array[25, MobEffect]
  stat_MobEffect_mEffectsByName*: HashMap[string, MobEffect]
  stat_MobEffectInstance_NO_EFFECT*: MobEffectInstance
  stat_Player_DEFAULT_PLAYER_HEIGHT_OFFSET*: float32 = 1.62'f32
  stat_Player_PLAYER_GLIDING_CAMERA_OFFSET*: float32 = -1.1'f32
  stat_Player_DEFAULT_WALK_SPEED*: float32 = 0.1'f32
  stat_Player_DEFAULT_FLY_SPEED*: float32 = 0.02'f32
  stat_Player_DEFAULT_BB_WIDTH*: float32 = 0.6'f32
  stat_Player_DEFAULT_BB_HEIGHT*: float32 = 1.8'f32
  stat_Player_DISTANCE_TO_TRAVELLED_EVENT*: float32 = 1.0'f32
  stat_Player_DISTANCE_TO_TRANSFORM_EVENT*: float32 = 1.0'f32
  stat_Player_HUNGER*: Attribute = Attribute(redefinitionMode: RedefinitionMode(0), syncable: true, name: "minecraft:player.hunger")
  stat_Player_SATURATION*: Attribute = Attribute(redefinitionMode: RedefinitionMode(0), syncable: true, name: "minecraft:player.saturation")
  stat_Player_EXHAUSTION*: Attribute = Attribute(redefinitionMode: RedefinitionMode(0), syncable: true, name: "minecraft:player.exhaustion")
  stat_Player_LEVEL*: Attribute = Attribute(redefinitionMode: RedefinitionMode(0), syncable: true, name: "minecraft:player.level")
  stat_Player_EXPERIENCE*: Attribute = Attribute(redefinitionMode: RedefinitionMode(0), syncable: true, name: "minecraft:player.experience")
  stat_RailMovement_EXITS*: array[10, array[2, array[3, int32]]] = [
    [[0'i32, 0, -1], [0'i32, 0, 1]],
    [[-1'i32, 0, 0], [1'i32, 0, 0]],
    [[-1'i32, -1, 0], [1'i32, 0, 0]],
    [[-1'i32, 0, 0], [1'i32, -1, 0]],
    [[0'i32, 0, -1], [0'i32, -1, 1]],
    [[0'i32, -1, -1], [0'i32, 0, 1]],
    [[0'i32, 0, 1], [1'i32, 0, 0]],
    [[0'i32, 0, 1], [-1'i32, 0, 0]],
    [[0'i32, 0, -1], [-1'i32, 0, 0]],
    [[0'i32, 0, -1], [1'i32, 0, 0]]]
  stat_RopeSystem_sEpsilon*: float32 = 1.1920928955078125e-07'f32
  stat_RopeSystem_sBucketLength*: float32 = 0.949999988079071'f32
  stat_RopeSystem_sEnabled*: bool
  stat_SharedAmplifiers_HEAL*: Amplifier = ShiftedValueAmplifier(base: 4, factor: 1.0)
  stat_SharedAmplifiers_HARM*: Amplifier = ShiftedValueAmplifier(base: 6, factor: -1.0)
  stat_SharedAmplifiers_HUNGER_VALUE*: Amplifier = MultiplyValueAmplifier(factor: 0.025)
  stat_SharedAmplifiers_SATURATION*: Amplifier = MultiplyValueAmplifier(factor: 1.0)
  stat_SharedAmplifiers_ABSORPTION*: Amplifier = MultiplyValueAmplifier(factor: 4.0)
  stat_SharedAmplifiers_REGENERATION*: Amplifier = ShiftedDurationAmplifier(interval: 50)
  stat_SharedAmplifiers_POISON*: Amplifier = ShiftedDurationAmplifier(interval: 25)
  stat_SharedAmplifiers_WITHER*: Amplifier = ShiftedDurationAmplifier(interval: 40)
  stat_SharedAmplifiers_HUNGER_DURATION*: Amplifier = ShiftedDurationAmplifier(interval: 1)
  stat_SharedAttributes_HEALTH*: Attribute = Attribute(redefinitionMode: RedefinitionMode(0), syncable: true, name: "minecraft:health")
  stat_SharedAttributes_FOLLOW_RANGE*: Attribute = Attribute(redefinitionMode: RedefinitionMode(1), syncable: false, name: "minecraft:follow_range")
  stat_SharedAttributes_KNOCKBACK_RESISTANCE*: Attribute = Attribute(redefinitionMode: RedefinitionMode(1), syncable: false, name: "minecraft:knockback_resistance")
  stat_SharedAttributes_MOVEMENT_SPEED*: Attribute = Attribute(redefinitionMode: RedefinitionMode(1), syncable: true, name: "minecraft:movement")
  stat_SharedAttributes_ATTACK_DAMAGE*: Attribute = Attribute(redefinitionMode: RedefinitionMode(1), syncable: false, name: "minecraft:attack_damage")
  stat_SharedAttributes_ABSORPTION*: Attribute = Attribute(redefinitionMode: RedefinitionMode(1), syncable: true, name: "minecraft:absorption")
  stat_SharedAttributes_LUCK*: Attribute = Attribute(redefinitionMode: RedefinitionMode(1), syncable: true, name: "minecraft:luck")
  stat_SharedAttributes_FALL_DAMAGE*: Attribute = Attribute(redefinitionMode: RedefinitionMode(1), syncable: true, name: "minecraft:fall_damage")
  stat_SharedAttributes_JUMP_STRENGTH*: Attribute = Attribute(redefinitionMode: RedefinitionMode(1), syncable: true, name: "minecraft:horse.jump_strength")
  stat_SharedBuffs_FOOD_POSIONING*: AttributeBuff = TemporalAttributeBuff(amount: 15.0'f32 / 600'f32, info: AttributeBuffInfo(kind: AttributeBuffType(0), source: EntityUniqueID(id: -1)), scale: 1.0, id: 0xfa3d28db'u32, operand: 2, duration: 600, lifeTimer: -1, baseAmount: 15.0, serializable: false)
  stat_SharedBuffs_PUFFER_POSIONING*: AttributeBuff = TemporalAttributeBuff(amount: 22.5'f32 / 300'f32, info: AttributeBuffInfo(kind: AttributeBuffType(0), source: EntityUniqueID(id: -1)), scale: 1.0, id: 0x19bb06ae'u32, operand: 2, duration: 300, lifeTimer: -1, baseAmount: 22.5, serializable: false)
  stat_SharedBuffs_HARM*: AttributeBuff = TemporalAttributeBuff(amount: -10.0'f32 / 300'f32, info: AttributeBuffInfo(kind: AttributeBuffType(4), source: EntityUniqueID(id: -1)), scale: 1.0, id: 0x92886f8b'u32, operand: 2, duration: 300, lifeTimer: -1, baseAmount: -10.0, serializable: false)
  stat_SharedBuffs_HEAL*: AttributeBuff = TemporalAttributeBuff(amount: 10.0'f32 / 300'f32, info: AttributeBuffInfo(kind: AttributeBuffType(3), source: EntityUniqueID(id: -1)), scale: 1.0, id: 0x2842da75'u32, operand: 2, duration: 300, lifeTimer: -1, baseAmount: 10.0, serializable: false)
  stat_SharedBuffs_SATURATION*: AttributeBuff = TemporalAttributeBuff(amount: 1.0'f32 / 1'f32, info: AttributeBuffInfo(kind: AttributeBuffType(1), source: EntityUniqueID(id: -1)), scale: 1.0, id: 0x4914de97'u32, operand: 2, duration: 1, lifeTimer: -1, baseAmount: 1.0, serializable: false)
  stat_SharedBuffs_ABSORPTION*: AttributeBuff = InstantaneousAttributeBuff(amount: 1.0, info: AttributeBuffInfo(kind: AttributeBuffType(9), source: EntityUniqueID(id: -1)), scale: 1.0, operand: 2)
  stat_SharedBuffs_WITHER*: AttributeBuff = TemporalAttributeBuff(amount: -1.0'f32 / 1'f32, info: AttributeBuffInfo(kind: AttributeBuffType(6), source: EntityUniqueID(id: -1)), scale: 1.0, id: 0xf42c353d'u32, operand: 2, duration: 1, lifeTimer: -1, baseAmount: -1.0, serializable: false)
  stat_SharedBuffs_POISON*: AttributeBuff = TemporalAttributeBuff(amount: -1.0'f32 / 1'f32, info: AttributeBuffInfo(kind: AttributeBuffType(7), source: EntityUniqueID(id: -1)), scale: 1.0, id: 0x2785df92'u32, operand: 2, duration: 1, lifeTimer: -1, baseAmount: -1.0, serializable: false)
  stat_SharedBuffs_REGENERATION*: AttributeBuff = TemporalAttributeBuff(amount: 1.0'f32 / 1'f32, info: AttributeBuffInfo(kind: AttributeBuffType(3), source: EntityUniqueID(id: -1)), scale: 1.0, id: 0xc44214b1'u32, operand: 2, duration: 1, lifeTimer: -1, baseAmount: 1.0, serializable: false)
  stat_SharedModifiers_DAMAGE_BOOST*: AttributeModifier = AttributeModifier(amount: 2.5, operation: 2, operand: 2, name: "DamageBoost", id: MceUUID(hi: 0x648D70646A604F59'u64, lo: 0x8ABEC2C23A6DD7A9'u64), serialize: false)
  stat_SharedModifiers_MOVEMENT_SPEED*: AttributeModifier = AttributeModifier(amount: 0.2, operation: 2, operand: 2, name: "MovementSpeed", id: MceUUID(hi: 0x91AEAA56376B4498'u64, lo: 0x935B2F7F68070635'u64), serialize: false)
  stat_SharedModifiers_MOVEMENT_SLOWDOWN*: AttributeModifier = AttributeModifier(amount: -0.15, operation: 2, operand: 2, name: "MovementSlowdown", id: MceUUID(hi: 0x7107DE5E7CE84030'u64, lo: 0x940E514C1F160890'u64), serialize: false)
  stat_SharedModifiers_WEAKNESS*: AttributeModifier = AttributeModifier(amount: 2.0, operation: 0, operand: 2, name: "Weakness", id: MceUUID(hi: 0x22653B89116E49DC'u64, lo: 0x9B6B9971489B5BE5'u64), serialize: false)
  stat_SharedModifiers_HEALTH_BOOST*: AttributeModifier = AttributeModifier(amount: 4.0, operation: 0, operand: 1, name: "HealthBoost", id: MceUUID(hi: 0x5D6F0BA2118646AC'u64, lo: 0xB896C61C5CEE99CC'u64), serialize: false)
  stat_SharedModifiers_SPRINTING_BOOST*: AttributeModifier = AttributeModifier(amount: 0.3, operation: 2, operand: 2, name: "Sprinting speed boost", id: MceUUID(hi: 0xD208FC0042AA4AAD'u64, lo: 0x9276D5446530DE43'u64), serialize: false)
  stat_EnderChestContainer_ITEMS_SIZE*: int32 = 27
  stat_ArmorItem_mHealthPerSlot*: array[4, int32] = [11'i32, 16, 15, 13]
  stat_ArmorItem_LEATHER*: ArmorItemArmorMaterial = ArmorItemArmorMaterial(durabilityMultiplier: 5, slotDefense: [1'i32, 3, 2, 1], enchantValue: 15)
  stat_ArmorItem_CHAIN*: ArmorItemArmorMaterial = ArmorItemArmorMaterial(durabilityMultiplier: 15, slotDefense: [2'i32, 5, 4, 1], enchantValue: 12)
  stat_ArmorItem_IRON*: ArmorItemArmorMaterial = ArmorItemArmorMaterial(durabilityMultiplier: 15, slotDefense: [2'i32, 6, 5, 2], enchantValue: 9)
  stat_ArmorItem_GOLD*: ArmorItemArmorMaterial = ArmorItemArmorMaterial(durabilityMultiplier: 7, slotDefense: [2'i32, 5, 3, 1], enchantValue: 25)
  stat_ArmorItem_DIAMOND*: ArmorItemArmorMaterial = ArmorItemArmorMaterial(durabilityMultiplier: 33, slotDefense: [3'i32, 8, 6, 3], enchantValue: 10)
  stat_ArmorItem_ELYTRA*: ArmorItemArmorMaterial = ArmorItemArmorMaterial(durabilityMultiplier: 27, slotDefense: [0'i32, 0, 0, 0], enchantValue: 0)
  stat_BucketItem_DRINK_DURATION*: int32 = 32
  stat_BucketItem_BUCKET_MILK*: int32 = 1
  stat_BucketItem_BUCKET_EMPTY*: int32 = 0
  stat_ClockItemSpriteCalculator_shared*: ClockItemSpriteCalculator
  stat_CompassItemSpriteCalculator_shared*: CompassItemSpriteCalculator
  stat_DyePowderItem_COLOR_RGB*: array[16, int32] = [0x1d1d21'i32, 0xb02e26, 0x5e7c16, 0x835432, 0x3c44aa, 0x8932b8, 0x169c9c, 0x9d9d97, 0x474f52, 0xf38baa, 0x80c71f, 0xfed83d, 0x3ab3da, 0xc74ebd, 0xf9801d, 0xf0f0f0]
  stat_DyePowderItem_COLOR_DESCS*: array[16, string] = ["black", "red", "green", "brown", "blue", "purple", "cyan", "silver", "gray", "pink", "lime", "yellow", "lightBlue", "magenta", "orange", "white"]
  stat_DyePowderItem_COLOR_DESCS_MIXED_CASE*: array[16, string] = ["Black", "Red", "Green", "Brown", "Blue", "Purple", "Cyan", "Silver", "Gray", "Pink", "Lime", "Yellow", "LightBlue", "Magenta", "Orange", "White"]
  stat_Enchant_mEnchants*: seq[Enchant]
  stat_EnchantUtils_PROTECTIONFACTOR_PRIMARYCAP*: int32 = 25
  stat_EnchantUtils_PROTECTIONFACTOR_SECONDARYCAP*: int32 = 20
  stat_EnchantUtils_mSharedRandom*: Random
  stat_EnchantUtils_mEnchantmentNames*: seq[string] = @["the ", "elder ", "scrolls ", "klaatu ", "berata ", "niktu ", "xyzzy ", "bless ", "curse ", "light ", "darkness ", "fire ", "air ", "earth ", "water ", "hot ", "dry ", "cold ", "wet ", "ignite ", "snuff ", "embiggen ", "twist ", "shorten ", "stretch ", "fiddle ", "destroy ", "imbue ", "galvanize ", "enchant ", "free ", "limited ", "range ", "of ", "towards ", "inside ", "sphere ", "cube ", "self ", "other ", "ball ", "mental ", "physical ", "grow ", "shrink ", "demon ", "elemental ", "spirit ", "animal ", "creature ", "beast ", "humanoid ", "undead ", "fresh ", "stale "]
  stat_FoodConstants_MAX_FOOD*: int32 = 20
  stat_FoodConstants_HEALTH_TICK_COUNT*: int32 = 80
  stat_FoodConstants_HEAL_LEVEL*: int32 = 18
  stat_FoodConstants_MAX_SATURATION*: float32 = 20.0
  stat_FoodConstants_START_SATURATION*: float32 = 5.0
  stat_FoodConstants_FOOD_SPRINT_LEVEL*: float32 = 6.0
  stat_FoodConstants_MAX_EXHAUSTION*: float32 = 4.0
  stat_FoodConstants_STARVE_LEVEL*: int32 = 0
  stat_FoodConstants_FOOD_SATURATION_POOR*: float32 = cast[float32](0x3dcccccd'u32)
  stat_FoodConstants_FOOD_SATURATION_LOW*: float32 = cast[float32](0x3e99999a'u32)
  stat_FoodConstants_FOOD_SATURATION_NORMAL*: float32 = cast[float32](0x3f19999a'u32)
  stat_FoodConstants_FOOD_SATURATION_GOOD*: float32 = cast[float32](0x3f4ccccd'u32)
  stat_FoodConstants_FOOD_SATURATION_MAX*: float32 = cast[float32](0x3f800000'u32)
  stat_FoodConstants_FOOD_SATURATION_SUPERNATURAL*: float32 = cast[float32](0x3f99999a'u32)
  stat_FoodConstants_EXHAUSTION_HEAL*: float32 = cast[float32](0x40400000'u32)
  stat_FoodConstants_EXHAUSTION_JUMP*: float32 = cast[float32](0x3e4ccccd'u32)
  stat_FoodConstants_EXHAUSTION_SPRINT_JUMP*: float32 = cast[float32](0x3f4ccccd'u32)
  stat_FoodConstants_EXHAUSTION_MINE*: float32 = cast[float32](0x3ccccccd'u32)
  stat_FoodConstants_EXHAUSTION_ATTACK*: float32 = cast[float32](0x3e99999a'u32)
  stat_FoodConstants_EXHAUSTION_DAMAGE*: float32 = cast[float32](0x3dcccccd'u32)
  stat_FoodConstants_EXHAUSTION_WALK*: float32 = cast[float32](0x3c23d70a'u32)
  stat_FoodConstants_EXHAUSTION_SPRINT*: float32 = cast[float32](0x3dcccccc'u32)
  stat_FoodConstants_EXHAUSTION_SWIM*: float32 = cast[float32](0x3c75c28f'u32)
  stat_FurnaceRecipes_mInstance*: ref FurnaceRecipes
  stat_HorseArmorItem_mHealthPerTier*: array[5, int32] = [0'i32, 3, 5, 7, 11]
  stat_Item_mGenerateDenyParticleEffect*: bool = false
  stat_Item_ICON_DESCRIPTION_PREFIX*: string = "item."
  stat_Item_mRandom*: Random
  stat_Item_mItemTextureAtlas*: TextureAtlas
  stat_Item_mItemLookupMap*: HashMap[string, Item]
  stat_Item_mItems*: array[512, Item]
  stat_Item_mCreativeList*: seq[ItemInstance]
  stat_Item_mGoldIngot*: Item
  stat_Item_mIronIngot*: Item
  stat_Item_mDiamond*: Item
  stat_Item_mShovel_iron*: Item
  stat_Item_mPickAxe_iron*: Item
  stat_Item_mHatchet_iron*: Item
  stat_Item_mFlintAndSteel*: Item
  stat_Item_mApple*: Item
  stat_Item_mBow*: Item
  stat_Item_mArrow*: Item
  stat_Item_mCoal*: Item
  stat_Item_mSword_iron*: Item
  stat_Item_mSword_wood*: Item
  stat_Item_mShovel_wood*: Item
  stat_Item_mPickAxe_wood*: Item
  stat_Item_mHatchet_wood*: Item
  stat_Item_mSword_stone*: Item
  stat_Item_mShovel_stone*: Item
  stat_Item_mPickAxe_stone*: Item
  stat_Item_mHatchet_stone*: Item
  stat_Item_mSword_diamond*: Item
  stat_Item_mShovel_diamond*: Item
  stat_Item_mPickAxe_diamond*: Item
  stat_Item_mHatchet_diamond*: Item
  stat_Item_mStick*: Item
  stat_Item_mBowl*: Item
  stat_Item_mMushroomStew*: Item
  stat_Item_mSword_gold*: Item
  stat_Item_mShovel_gold*: Item
  stat_Item_mPickAxe_gold*: Item
  stat_Item_mHatchet_gold*: Item
  stat_Item_mString*: Item
  stat_Item_mFeather*: Item
  stat_Item_mSulphur*: Item
  stat_Item_mHoe_wood*: Item
  stat_Item_mHoe_stone*: Item
  stat_Item_mHoe_iron*: Item
  stat_Item_mHoe_diamond*: Item
  stat_Item_mHoe_gold*: Item
  stat_Item_mSeeds_wheat*: Item
  stat_Item_mWheat*: Item
  stat_Item_mBread*: Item
  stat_Item_mHelmet_leather*: Item
  stat_Item_mChestplate_leather*: Item
  stat_Item_mLeggings_leather*: Item
  stat_Item_mBoots_leather*: Item
  stat_Item_mElytra*: Item
  stat_Item_mHelmet_chain*: Item
  stat_Item_mChestplate_chain*: Item
  stat_Item_mLeggings_chain*: Item
  stat_Item_mBoots_chain*: Item
  stat_Item_mHelmet_iron*: Item
  stat_Item_mChestplate_iron*: Item
  stat_Item_mLeggings_iron*: Item
  stat_Item_mBoots_iron*: Item
  stat_Item_mHelmet_diamond*: Item
  stat_Item_mChestplate_diamond*: Item
  stat_Item_mLeggings_diamond*: Item
  stat_Item_mBoots_diamond*: Item
  stat_Item_mHelmet_gold*: Item
  stat_Item_mChestplate_gold*: Item
  stat_Item_mLeggings_gold*: Item
  stat_Item_mBoots_gold*: Item
  stat_Item_mFlint*: Item
  stat_Item_mPorkChop_raw*: Item
  stat_Item_mPorkChop_cooked*: Item
  stat_Item_mPainting*: Item
  stat_Item_mChorusFruit*: Item
  stat_Item_mChorusFruitPopped*: Item
  stat_Item_mApple_gold*: Item
  stat_Item_mApple_enchanted*: Item
  stat_Item_mSign*: Item
  stat_Item_mDoor_wood*: Item
  stat_Item_mBucket*: Item
  stat_Item_mMinecart*: Item
  stat_Item_mSaddle*: Item
  stat_Item_mDoor_iron*: Item
  stat_Item_mRedStone*: Item
  stat_Item_mSnowBall*: Item
  stat_Item_mBoat*: Item
  stat_Item_mMobPlacer*: Item
  stat_Item_mExperiencePotionItem*: Item
  stat_Item_mFireCharge*: Item
  stat_Item_mPumpkinPie*: Item
  stat_Item_mLeatherHorseArmor*: Item
  stat_Item_mIronHorseArmor*: Item
  stat_Item_mGoldHorseArmor*: Item
  stat_Item_mDiamondHorseArmor*: Item
  stat_Item_mLead*: Item
  stat_Item_mLeather*: Item
  stat_Item_mRabbitHide*: Item
  stat_Item_mBrick*: Item
  stat_Item_mClay*: Item
  stat_Item_mReeds*: Item
  stat_Item_mPaper*: Item
  stat_Item_mBook*: Item
  stat_Item_mSlimeBall*: Item
  stat_Item_mChestMinecart*: Item
  stat_Item_mEgg*: Item
  stat_Item_mCompass*: Item
  stat_Item_mFishingRod*: Item
  stat_Item_mClock*: Item
  stat_Item_mYellowDust*: Item
  stat_Item_mCarrotOnAStick*: Item
  stat_Item_mFish_raw_cod*: Item
  stat_Item_mFish_raw_salmon*: Item
  stat_Item_mFish_raw_clownfish*: Item
  stat_Item_mFish_raw_pufferfish*: Item
  stat_Item_mFish_cooked_cod*: Item
  stat_Item_mFish_cooked_salmon*: Item
  stat_Item_mMelonSlice*: Item
  stat_Item_mSpeckled_melon*: Item
  stat_Item_mSeeds_pumpkin*: Item
  stat_Item_mSeeds_melon*: Item
  stat_Item_mDye_powder*: Item
  stat_Item_mBone*: Item
  stat_Item_mSugar*: Item
  stat_Item_mCake*: Item
  stat_Item_mBed*: Item
  stat_Item_mRepeater*: Item
  stat_Item_mCookie*: Item
  stat_Item_mPotato*: Item
  stat_Item_mPotatoBaked*: Item
  stat_Item_mCarrot*: Item
  stat_Item_mGoldenCarrot*: Item
  stat_Item_mBeetroot*: Item
  stat_Item_mSeeds_beetroot*: Item
  stat_Item_mBeetrootSoup*: Item
  stat_Item_mSpider_eye*: Item
  stat_Item_mFermented_spider_eye*: Item
  stat_Item_mPoisonous_potato*: Item
  stat_Item_mSkull*: Item
  stat_Item_mEnderpearl*: Item
  stat_Item_mEnderEye*: Item
  stat_Item_mEndCrystal*: Item
  stat_Item_mBlazeRod*: Item
  stat_Item_mNether_wart*: Item
  stat_Item_mGold_nugget*: Item
  stat_Item_mIron_nugget*: Item
  stat_Item_mBlazePowder*: Item
  stat_Item_mNetherStar*: Item
  stat_Item_mShears*: Item
  stat_Item_mBeef_raw*: Item
  stat_Item_mBeef_cooked*: Item
  stat_Item_mChicken_raw*: Item
  stat_Item_mChicken_cooked*: Item
  stat_Item_mMutton_raw*: Item
  stat_Item_mMutton_cooked*: Item
  stat_Item_mRotten_flesh*: Item
  stat_Item_mRabbitRaw*: Item
  stat_Item_mRabbitCooked*: Item
  stat_Item_mRabbitStew*: Item
  stat_Item_mRabbitFoot*: Item
  stat_Item_mNameTag*: Item
  stat_Item_mDoor_spruce*: Item
  stat_Item_mDoor_birch*: Item
  stat_Item_mDoor_jungle*: Item
  stat_Item_mDoor_acacia*: Item
  stat_Item_mDoor_darkoak*: Item
  stat_Item_mGhast_tear*: Item
  stat_Item_mMagma_cream*: Item
  stat_Item_mBrewing_stand*: Item
  stat_Item_mCauldron*: Item
  stat_Item_mEnchanted_book*: Item
  stat_Item_mComparator*: Item
  stat_Item_mNetherbrick*: Item
  stat_Item_mNetherQuartz*: Item
  stat_Item_mTNTMinecart*: Item
  stat_Item_mCommandBlockMinecart*: Item
  stat_Item_mPrismarineShard*: Item
  stat_Item_mPrismarineCrystals*: Item
  stat_Item_mEmerald*: Item
  stat_Item_mItemFrame*: Item
  stat_Item_mFlowerPot*: Item
  stat_Item_mPotion*: Item
  stat_Item_mSplash_potion*: Item
  stat_Item_mLingering_potion*: Item
  stat_Item_mGlass_bottle*: Item
  stat_Item_mDragon_breath*: Item
  stat_Item_mHopperMinecart*: Item
  stat_Item_mHopper*: Item
  stat_Item_mFilledMap*: Item
  stat_Item_mEmptyMap*: Item
  stat_Item_mPortfolioBook*: Item
  stat_Item_mChalkboard*: Item
  stat_Item_mCamera*: Item
  stat_Item_mShulkerShell*: Item
  stat_Item_mTotem*: Item
  stat_ItemTier_WOOD*: ItemTier = ItemTier(level: 0, uses: 59, speed: 2.0'f32, damage: 0, enchantmentValue: 15)
  stat_ItemTier_STONE*: ItemTier = ItemTier(level: 1, uses: 131, speed: 4.0'f32, damage: 1, enchantmentValue: 5)
  stat_ItemTier_IRON*: ItemTier = ItemTier(level: 2, uses: 250, speed: 6.0'f32, damage: 2, enchantmentValue: 14)
  stat_ItemTier_DIAMOND*: ItemTier = ItemTier(level: 3, uses: 1561, speed: 8.0'f32, damage: 3, enchantmentValue: 10)
  stat_ItemTier_GOLD*: ItemTier = ItemTier(level: 0, uses: 32, speed: 12.0'f32, damage: 0, enchantmentValue: 22)
  stat_ItemInstance_MAX_STACK_SIZE*: int32 = 255
  stat_ItemInstance_TAG_DISPLAY*: string = "display"
  stat_ItemInstance_TAG_DISPLAY_NAME*: string = "Name"
  stat_ItemInstance_TAG_LORE*: string = "Lore"
  stat_ItemInstance_TAG_REPAIR_COST*: string = "RepairCost"
  stat_ItemInstance_TAG_ENCHANTS*: string = "ench"
  stat_ItemInstance_TAG_CAN_PLACE_ON*: string = "minecraft:can_place_on"
  stat_ItemInstance_TAG_CAN_DESTROY*: string = "minecraft:can_destroy"
  stat_ItemInstance_TAG_STORE_CAN_PLACE_ON*: string = "CanPlaceOn"
  stat_ItemInstance_TAG_STORE_CAN_DESTROY*: string = "CanDestroy"
  stat_ItemInstance_EMPTY_ITEM*: ItemInstance = ItemInstance(valid: true)
  stat_MapCloningRecipe_ID*: MceUUID = MceUUID(hi: 0x85939755ba104d9d'u64, lo: 0xa4ccefb7a8e943c4'u64)
  stat_MapExtendingRecipe_ID*: MceUUID = MceUUID(hi: 0xd392b0754ba140ae'u64, lo: 0x8789af868d56f6ce'u64)
  stat_MapItem_TAG_MAP_SCALING*: string = "map_is_scaling"
  stat_MapItem_TAG_MAP_PLAYER_DISPLAY*: string = "map_display_players"
  stat_MapItem_TAG_MAP_UUID*: string = "map_uuid"
  stat_MapItem_TAG_MAP_NAME_INDEX*: string = "map_name_index"
  stat_MapUpgradingRecipe_ID*: MceUUID = MceUUID(hi: 0xaecd22944b94434b'u64, lo: 0x86674499bb2c9327'u64)
  stat_Motive_mKebab*: Motive = Motive(name: "Kebab", width: 16, height: 16, uo: 0, vo: 0, publicFlag: true)
  stat_Motive_mDefaultImage*: ptr Motive = addr stat_Motive_mKebab
  stat_Motive_mAztec*: Motive = Motive(name: "Aztec", width: 16, height: 16, uo: 16, vo: 0, publicFlag: true)
  stat_Motive_mAlban*: Motive = Motive(name: "Alban", width: 16, height: 16, uo: 32, vo: 0, publicFlag: true)
  stat_Motive_mAztec2*: Motive = Motive(name: "Aztec2", width: 16, height: 16, uo: 48, vo: 0, publicFlag: true)
  stat_Motive_mBomb*: Motive = Motive(name: "Bomb", width: 16, height: 16, uo: 64, vo: 0, publicFlag: true)
  stat_Motive_mPlant*: Motive = Motive(name: "Plant", width: 16, height: 16, uo: 80, vo: 0, publicFlag: true)
  stat_Motive_mWasteland*: Motive = Motive(name: "Wasteland", width: 16, height: 16, uo: 96, vo: 0, publicFlag: true)
  stat_Motive_mPool*: Motive = Motive(name: "Pool", width: 32, height: 16, uo: 0, vo: 32, publicFlag: true)
  stat_Motive_mCourbet*: Motive = Motive(name: "Courbet", width: 32, height: 16, uo: 32, vo: 32, publicFlag: true)
  stat_Motive_mSea*: Motive = Motive(name: "Sea", width: 32, height: 16, uo: 64, vo: 32, publicFlag: true)
  stat_Motive_mSunset*: Motive = Motive(name: "Sunset", width: 32, height: 16, uo: 96, vo: 32, publicFlag: true)
  stat_Motive_mCreebet*: Motive = Motive(name: "Creebet", width: 32, height: 16, uo: 128, vo: 32, publicFlag: true)
  stat_Motive_mWanderer*: Motive = Motive(name: "Wanderer", width: 16, height: 32, uo: 0, vo: 64, publicFlag: true)
  stat_Motive_mGraham*: Motive = Motive(name: "Graham", width: 16, height: 32, uo: 16, vo: 64, publicFlag: true)
  stat_Motive_mMatch*: Motive = Motive(name: "Match", width: 32, height: 32, uo: 0, vo: 128, publicFlag: true)
  stat_Motive_mBust*: Motive = Motive(name: "Bust", width: 32, height: 32, uo: 32, vo: 128, publicFlag: true)
  stat_Motive_mStage*: Motive = Motive(name: "Stage", width: 32, height: 32, uo: 64, vo: 128, publicFlag: true)
  stat_Motive_mVoid*: Motive = Motive(name: "Void", width: 32, height: 32, uo: 96, vo: 128, publicFlag: true)
  stat_Motive_mSkullAndRoses*: Motive = Motive(name: "SkullAndRoses", width: 32, height: 32, uo: 128, vo: 128, publicFlag: true)
  stat_Motive_mWither*: Motive = Motive(name: "Wither", width: 32, height: 32, uo: 160, vo: 128, publicFlag: true)
  stat_Motive_mFighters*: Motive = Motive(name: "Fighters", width: 64, height: 32, uo: 0, vo: 96, publicFlag: true)
  stat_Motive_mPointer*: Motive = Motive(name: "Pointer", width: 64, height: 64, uo: 0, vo: 192, publicFlag: true)
  stat_Motive_mPigscene*: Motive = Motive(name: "Pigscene", width: 64, height: 64, uo: 64, vo: 192, publicFlag: true)
  stat_Motive_mBurningSkull*: Motive = Motive(name: "BurningSkull", width: 64, height: 64, uo: 128, vo: 192, publicFlag: true)
  stat_Motive_mSkeleton*: Motive = Motive(name: "Skeleton", width: 64, height: 48, uo: 192, vo: 64, publicFlag: true)
  stat_Motive_mDonkeyKong*: Motive = Motive(name: "DonkeyKong", width: 64, height: 48, uo: 192, vo: 112, publicFlag: true)
  stat_Motive_mEarth*: Motive = Motive(name: "Earth", width: 32, height: 32, uo: 0, vo: 160, publicFlag: false)
  stat_Motive_mWind*: Motive = Motive(name: "Wind", width: 32, height: 32, uo: 32, vo: 160, publicFlag: false)
  stat_Motive_mFire*: Motive = Motive(name: "Fire", width: 32, height: 32, uo: 64, vo: 160, publicFlag: false)
  stat_Motive_mWater*: Motive = Motive(name: "Water", width: 32, height: 32, uo: 96, vo: 160, publicFlag: false)
  stat_Potion_mPotions*: array[64, ref Potion]
  stat_Potion_Water*: ref Potion = (ref Potion)(prefix: "", descriptionId: "", effect: MobEffectInstance(id: 0, duration: 0, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Mundane*: ref Potion = (ref Potion)(prefix: "mundane", descriptionId: "", effect: MobEffectInstance(id: 0, duration: 0, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongMundane*: ref Potion = (ref Potion)(prefix: "mundane.extended", descriptionId: "", effect: MobEffectInstance(id: 0, duration: 0, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Thick*: ref Potion = (ref Potion)(prefix: "thick", descriptionId: "", effect: MobEffectInstance(id: 0, duration: 0, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Awkward*: ref Potion = (ref Potion)(prefix: "awkward", descriptionId: "", effect: MobEffectInstance(id: 0, duration: 0, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Nightvision*: ref Potion = (ref Potion)(prefix: "", descriptionId: "nightVision", effect: MobEffectInstance(id: 16, duration: 3600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongNightvision*: ref Potion = (ref Potion)(prefix: "", descriptionId: "nightVision", effect: MobEffectInstance(id: 16, duration: 9600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Invisibility*: ref Potion = (ref Potion)(prefix: "", descriptionId: "invisibility", effect: MobEffectInstance(id: 14, duration: 3600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongInvisibility*: ref Potion = (ref Potion)(prefix: "", descriptionId: "invisibility", effect: MobEffectInstance(id: 14, duration: 9600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Leaping*: ref Potion = (ref Potion)(prefix: "", descriptionId: "jump", effect: MobEffectInstance(id: 8, duration: 3600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongLeaping*: ref Potion = (ref Potion)(prefix: "", descriptionId: "jump", effect: MobEffectInstance(id: 8, duration: 9600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_StrongLeaping*: ref Potion = (ref Potion)(prefix: "", descriptionId: "jump", effect: MobEffectInstance(id: 8, duration: 1800, amplifier: 1, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_FireResistance*: ref Potion = (ref Potion)(prefix: "", descriptionId: "fireResistance", effect: MobEffectInstance(id: 12, duration: 3600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongFireResistance*: ref Potion = (ref Potion)(prefix: "", descriptionId: "fireResistance", effect: MobEffectInstance(id: 12, duration: 9600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Swiftness*: ref Potion = (ref Potion)(prefix: "", descriptionId: "moveSpeed", effect: MobEffectInstance(id: 1, duration: 3600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongSwiftness*: ref Potion = (ref Potion)(prefix: "", descriptionId: "moveSpeed", effect: MobEffectInstance(id: 1, duration: 9600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_StrongSwiftness*: ref Potion = (ref Potion)(prefix: "", descriptionId: "moveSpeed", effect: MobEffectInstance(id: 1, duration: 1800, amplifier: 1, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Slowness*: ref Potion = (ref Potion)(prefix: "", descriptionId: "moveSlowdown", effect: MobEffectInstance(id: 2, duration: 1800, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongSlowness*: ref Potion = (ref Potion)(prefix: "", descriptionId: "moveSlowdown", effect: MobEffectInstance(id: 2, duration: 4800, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_WaterBreathing*: ref Potion = (ref Potion)(prefix: "", descriptionId: "waterBreathing", effect: MobEffectInstance(id: 13, duration: 3600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongWaterBreathing*: ref Potion = (ref Potion)(prefix: "", descriptionId: "waterBreathing", effect: MobEffectInstance(id: 13, duration: 9600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Healing*: ref Potion = (ref Potion)(prefix: "", descriptionId: "heal", effect: MobEffectInstance(id: 6, duration: 1, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_StrongHealing*: ref Potion = (ref Potion)(prefix: "", descriptionId: "heal", effect: MobEffectInstance(id: 6, duration: 1, amplifier: 1, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Harming*: ref Potion = (ref Potion)(prefix: "", descriptionId: "harm", effect: MobEffectInstance(id: 7, duration: 1, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_StrongHarming*: ref Potion = (ref Potion)(prefix: "", descriptionId: "harm", effect: MobEffectInstance(id: 7, duration: 1, amplifier: 1, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Poison*: ref Potion = (ref Potion)(prefix: "", descriptionId: "poison", effect: MobEffectInstance(id: 19, duration: 900, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongPoison*: ref Potion = (ref Potion)(prefix: "", descriptionId: "poison", effect: MobEffectInstance(id: 19, duration: 2400, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_StrongPoison*: ref Potion = (ref Potion)(prefix: "", descriptionId: "poison", effect: MobEffectInstance(id: 19, duration: 450, amplifier: 1, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Regeneration*: ref Potion = (ref Potion)(prefix: "", descriptionId: "regeneration", effect: MobEffectInstance(id: 10, duration: 900, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongRegeneration*: ref Potion = (ref Potion)(prefix: "", descriptionId: "regeneration", effect: MobEffectInstance(id: 10, duration: 2400, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_StrongRegeneration*: ref Potion = (ref Potion)(prefix: "", descriptionId: "regeneration", effect: MobEffectInstance(id: 10, duration: 450, amplifier: 1, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Strength*: ref Potion = (ref Potion)(prefix: "", descriptionId: "damageBoost", effect: MobEffectInstance(id: 5, duration: 3600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongStrength*: ref Potion = (ref Potion)(prefix: "", descriptionId: "damageBoost", effect: MobEffectInstance(id: 5, duration: 9600, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_StrongStrength*: ref Potion = (ref Potion)(prefix: "", descriptionId: "damageBoost", effect: MobEffectInstance(id: 5, duration: 1800, amplifier: 1, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Weakness*: ref Potion = (ref Potion)(prefix: "", descriptionId: "weakness", effect: MobEffectInstance(id: 18, duration: 1800, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_LongWeakness*: ref Potion = (ref Potion)(prefix: "", descriptionId: "weakness", effect: MobEffectInstance(id: 18, duration: 4800, amplifier: 0, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_Wither*: ref Potion = (ref Potion)(prefix: "", descriptionId: "wither", effect: MobEffectInstance(id: 20, duration: 800, amplifier: 1, ambient: false, noCounter: false, effectVisible: true))
  stat_Potion_mLastId*: int32
  stat_PotionBrewing_mPotionMixes*: seq[PotionBrewingPotionMix]
  stat_PotionBrewing_mContainerMixes*: seq[PotionBrewingContainerMix]
  stat_PotionBrewing_mValidIngredients*: HashSetStd[int32]
  stat_PotionBrewing_mValidContainers*: seq[PotionBrewingIngredient]
  stat_ProtectionEnchant_THORNS_CHANCE_PER_LEVEL*: float32 = 0.15'f32
  stat_Recipes_mInstance*: Recipes
  stat_RepairItemRecipe_ID*: MceUUID = MceUUID(hi: 0x0000000000000000'u64, lo: 0x0000000000000001'u64)
  stat_ShulkerBoxRecipe_ID*: MceUUID = MceUUID(hi: 0xb3840292a2a74762'u64, lo: 0xa81432e3e7ee7dc0'u64)
  stat_DragonFireball_SPLASH_RANGE*: float32 = 4.0'f32
  stat_EnderCrystal_HEAL_DISTANCE*: float32 = 32.0'f32
  stat_EnderDragon_GROWL_INTERVAL_MIN*: int32 = 200
  stat_EnderDragon_GROWL_INTERVAL_MAX*: int32 = 400
  stat_EnderDragon_SITTING_ALLOWED_DAMAGE_PERCENTAGE*: float32 = 0.25'f32
  stat_EnderMan_mMayTake*: array[256, bool]
  stat_EnderMan_mMayTakeIsSetup*: bool
  stat_EnderMan_SPEED_MODIFIER_ATTACKING_UUID*: MceUUID = MceUUID(hi: 0x020e0dfb87ae4653'u64, lo: 0x9556831010e291a0'u64)
  stat_EnderMan_SPEED_MODIFIER_ATTACKING*: AttributeModifier = AttributeModifier(amount: 0.15'f32, operation: 0, operand: 0, name: "Attacking speed boost", id: MceUUID(hi: 0x020e0dfb87ae4653'u64, lo: 0x9556831010e291a0'u64), serialize: true)
  stat_Guardian_ATTACK_TIME*: int32 = 80
  stat_Guardian_FIRST_DAMAGE_TIME*: int32 = 60
  stat_Horse_DATA_AGE*: int32 = 25
  stat_Horse_DONKEY_CHEST_COUNT*: int32 = 15
  stat_MinecartChest_ITEMS_SIZE*: int32 = 27
  stat_MinecartTNT_DEFAULT_FUSE_LENGTH*: int32 = 80
  stat_Npc_SKIN_ID_TAG*: string = "SkinId"
  stat_Npc_Skins*: seq[tuple[id, texture: string]] = @[
    ("npc_1", "textures/entity/npc/npc_1"),
    ("npc_2", "textures/entity/npc/npc_2"),
    ("npc_3", "textures/entity/npc/npc_3"),
    ("npc_4", "textures/entity/npc/npc_4"),
    ("npc_5", "textures/entity/npc/npc_5"),
    ("npc_6", "textures/entity/npc/npc_6"),
    ("npc_7", "textures/entity/npc/npc_7"),
    ("npc_8", "textures/entity/npc/npc_8"),
    ("npc_9", "textures/entity/npc/npc_9"),
    ("npc_10", "textures/entity/npc/npc_10")]
  stat_Ocelot_SNEAK_SPEED_MOD*: float32 = 0.6000000238418579'f32
  stat_Ocelot_WALK_SPEED_MOD*: float32 = 0.800000011920929'f32
  stat_Ocelot_FOLLOW_SPEED_MOD*: float32 = 1.0'f32
  stat_Ocelot_SPRINT_SPEED_MOD*: float32 = 1.3300000429153442'f32
  stat_PigZombie_SPEED_MODIFIER_ATTACK_UUID*: MceUUID = MceUUID(hi: 0xa09ccf5642964a82'u64, lo: 0x80c848b93d448392'u64)
  stat_PolarBear_STAND_ANIMATION_TICKS*: float32 = 6.0'f32
  stat_Sheep_EAT_ANIMATION_TICKS*: int32 = 40
  stat_Shulker_COVERED_ARMOR_MODIFIER_UUID*: MceUUID = MceUUID(hi: 0xd984a84760c7423f'u64, lo: 0x94c5d2f902057847'u64)
  stat_Shulker_COVERED_ARMOR_MODIFIER*: AttributeModifier = AttributeModifier(amount: 20'f32, operation: 0, operand: 2, name: "Closed Armor Modifier", id: MceUUID(hi: 0xd984a84760c7423f'u64, lo: 0x94c5d2f902057847'u64), serialize: true)
  stat_Skeleton_SPEED_MODIFIER_ATTACK_UUID*: MceUUID = MceUUID(hi: 0xa73743474e97469b'u64, lo: 0xab9afad43ada02e4'u64)
  stat_ThrownPotion_SPLASH_RANGE*: float32 = 4.0'f32
  stat_Witch_DATA_USING_ITEM*: int32 = 21
  stat_Witch_SPEED_MODIFIER_DRINKING_UUID*: MceUUID = MceUUID(hi: 0x5cd17e52a79a43d3'u64, lo: 0xa52990fde04b181e'u64)
  stat_Witch_SPEED_MODIFIER_DRINKING*: AttributeModifier = AttributeModifier(amount: -0.25'f32, operation: 0, operand: 0, name: "Drinking speed penalty", id: MceUUID(hi: 0x5cd17e52a79a43d3'u64, lo: 0xa52990fde04b181e'u64), serialize: true)
  stat_WitherBoss_TIME_BEFORE_MOVING*: int32 = 120
  stat_WitherBoss_MAX_HEALTH_CAP_UUID*: MceUUID = MceUUID(hi: 0x57d213f19dbe4194'u64, lo: 0xb3ba89d3ef237171'u64)
  stat_Zombie_SPAWN_BONUS_UUID*: MceUUID = MceUUID(hi: 0xC30FCD331E5646A0'u64, lo: 0xB46ED73DDF6972FD'u64)
  stat_Zombie_SPAWN_REINFORCEMENTS_CHANCE*: Attribute = Attribute(redefinitionMode: RedefinitionMode(1), syncable: false, name: "minecraft:zombie.spawn_reinforcements")
  stat_Redstone_SIGNAL_NONE*: int32 = 0
  stat_Redstone_SIGNAL_MIN*: int32 = 0
  stat_Redstone_SIGNAL_MAX*: int32 = 15
  stat_ExternalFileLevelStorageSource_levelStorageName*: string = "External File Level Storage"
  stat_LevelStorage_LOCAL_PLAYER_TAG*: string = "~local_player"
  stat_EndCityPieces_mOverwriteSettings*: StructureSettings = StructureSettings(integrity: 1.0'f32, seed: 0, mirror: mirrorNone, rotation: rotNone, ignoreEntities: false, ignoreStructureBlocks: true, ignoreBlock: nil, chunkPos: ChunkPos(x: low(int32), z: low(int32)), boundingBox: BoundingBox(x0: high(int32), y0: high(int32), z0: high(int32), x1: -high(int32), y1: -high(int32), z1: -high(int32)))
  stat_EndCityPieces_mInsertSettings*: StructureSettings = StructureSettings(integrity: 1.0'f32, seed: 0, mirror: mirrorNone, rotation: rotNone, ignoreEntities: false, ignoreStructureBlocks: true, ignoreBlock: nil, chunkPos: ChunkPos(x: low(int32), z: low(int32)), boundingBox: BoundingBox(x0: high(int32), y0: high(int32), z0: high(int32), x1: -high(int32), y1: -high(int32), z1: -high(int32)))
  stat_EndCityPieces_towerBridges*: seq[(Rotation, BlockPos)] = @[(rotNone, BlockPos(x: 1, y: -1, z: 0)), (rot90, BlockPos(x: 6, y: -1, z: 1)), (rot270, BlockPos(x: 0, y: -1, z: 5)), (rot180, BlockPos(x: 5, y: -1, z: 6))]
  stat_EndCityPieces_fatTowerBridges*: seq[(Rotation, BlockPos)] = @[(rotNone, BlockPos(x: 4, y: -1, z: 0)), (rot90, BlockPos(x: 12, y: -1, z: 4)), (rot270, BlockPos(x: 0, y: -1, z: 8)), (rot180, BlockPos(x: 8, y: -1, z: 12))]
  stat_EndDragonFight_MAX_TICKS_BEFORE_DRAGON_RESPAWN*: int32 = 1200
  stat_EndDragonFight_TIME_BETWEEN_CRYSTAL_SCANS*: int32 = 100
  stat_EndDragonFight_TIME_BETWEEN_PORTAL_SCANS*: int32 = 100
  stat_EndDragonFight_TIME_BETWEEN_PLAYER_SCANS*: int32 = 20
  stat_EndDragonFight_ARENA_SIZE_CHUNKS*: int32 = 8
  stat_EndDragonFight_GATEWAY_COUNT*: int32 = 20
  stat_EndDragonFight_GATEWAY_DISTANCE*: int32 = 96
  stat_EndDragonFight_RESPAWN_PILLAR_INTERVAl*: int32 = 40
  stat_EndPortalShape_mPortalPattern*: seq[seq[BlockID]]
  stat_Igloo_STRUCTURE_LOCATION_IGLOO_TRAPDOOR*: string = "igloo/igloo_top_trapdoor"
  stat_Igloo_STRUCTURE_LOCATION_IGLOO_NO_TRAPDOOR*: string = "igloo/igloo_top_no_trapdoor"
  stat_Igloo_STRUCTURE_LOCATION_LADDER*: string = "igloo/igloo_middle"
  stat_Igloo_STRUCTURE_LOCATION_LABORATORY*: string = "igloo/igloo_bottom"
  stat_JunglePyramidPiece_stoneSelector*: MossStoneSelector = MossStoneSelector()
  stat_OceanMonumentPiece_mLeftWingIndex*: int32 = 1001
  stat_OceanMonumentPiece_mRightWingIndex*: int32 = 1002
  stat_OceanMonumentPiece_mPenthouseIndex*: int32 = 1003
  stat_OceanMonumentPiece_mBaseGray*: FullBlock
  stat_OceanMonumentPiece_mBaseLight*: FullBlock
  stat_OceanMonumentPiece_mBaseBlack*: FullBlock
  stat_OceanMonumentPiece_mDotDeco*: FullBlock
  stat_OceanMonumentPiece_mLampBlock*: FullBlock
  stat_OceanMonumentPiece_mFillBlock*: FullBlock
  stat_OceanMonumentPiece_mGridroomSourceIndex*: int32 = 2
  stat_OceanMonumentPiece_mGridroomTopConnectIndex*: int32 = 52
  stat_OceanMonumentPiece_mGridroomLeftWingConnectIndex*: int32 = 25
  stat_OceanMonumentPiece_mGridroomRightWingConnectIndex*: int32 = 29
  stat_PortalForcer_PORTAL_FILE_ID*: string = "portals"
  stat_StrongholdPiece_smoothStoneSelector*: SmoothStoneSelector = SmoothStoneSelector()
  stat_StructureSettings_INTEGRITY_MAX*: float32 = 1.0'f32
  stat_StructureSettings_INTEGRITY_MIN*: float32 = 0.0'f32
  stat_StructureSettings_MAX_STRUCTURE_SIZE*: int32 = 32
  stat_StructureTemplate_STRUCTURE_VERSION*: int32 = 1
  stat_StructureTemplate_CHUNK_SIZE*: int32 = 16
  stat_StructureTemplate_SIZE_TAG*: string = "size"
  stat_StructureTemplate_AUTHOR_TAG*: string = "author"
  stat_StructureTemplate_VERSION_TAG*: string = "version"
  stat_StructureTemplate_PALETTE_TAG*: string = "palette"
  stat_StructureTemplate_BLOCKS_TAG*: string = "blocks"
  stat_StructureTemplate_BLOCK_TAG_POS*: string = "pos"
  stat_StructureTemplate_BLOCK_TAG_STATE*: string = "state"
  stat_StructureTemplate_BLOCK_TAG_NBT*: string = "nbt"
  stat_StructureTemplate_ENTITIES_TAG*: string = "entities"
  stat_StructureTemplate_ENTITY_TAG_POS*: string = "pos"
  stat_StructureTemplate_ENTITY_TAG_BLOCKPOS*: string = "blockPos"
  stat_StructureTemplate_ENTITY_TAG_NBT*: string = "nbt"
  stat_StructureTemplate_MINECRAFT_PREFIX*: string = "minecraft:"
  stat_StructureTemplate_defaultSettings*: StructureSettings = StructureSettings(integrity: 1.0'f32, seed: 0, mirror: mirrorNone, rotation: rotNone, ignoreEntities: false, ignoreStructureBlocks: true, ignoreBlock: nil, chunkPos: ChunkPos(x: low(int32), z: low(int32)), boundingBox: BoundingBox(x0: high(int32), y0: high(int32), z0: high(int32), x1: -high(int32), y1: -high(int32), z1: -high(int32)))
  stat_StructureTemplate_rotatableBlocks*: seq[int32]
  stat_StructureTemplate_rotatableBlocksReady*: bool
  stat_VillagePiece_mossyStoneSelector*: MossyStoneSelector = MossyStoneSelector()
  stat_Abilities_INVULNERABLE*: string = "invulnerable"
  stat_Abilities_FLYING*: string = "flying"
  stat_Abilities_INSTABUILD*: string = "instabuild"
  stat_Abilities_LIGHTNING*: string = "lightning"
  stat_Abilities_FLYSPEED*: string = "flySpeed"
  stat_Abilities_WALKSPEED*: string = "walkSpeed"
  stat_Abilities_NOCLIP*: string = "noclip"
  stat_Abilities_MAYFLY*: string = "mayfly"
  stat_Abilities_WORLDBUILDER*: string = "worldbuilder"
  stat_Abilities_MUTED*: string = "mute"
  stat_Abilities_TAG*: string = "abilities"
  stat_BlockID_AIR*: BlockID = BlockID(value: 0)
  stat_ChunkSource_mFeatureNames*: SortedMap[StructureFeatureType, string]
  stat_ChunkSource_mFeatureIds*: SortedMap[string, StructureFeatureType]
  stat_DBChunkStorage_threadBatch*: ThreadLocal[ref LeveldbWriteBatch]
  stat_DBChunkStorage_threadBuffer*: ThreadLocal[ref string]
  stat_FishRewardMgr_g_fishRewardMgr*: ptr FishRewardMgr
  stat_FullBlock_AIR*: FullBlock = FullBlock(id: BlockID(value: 0), data: 0)
  stat_GameMode_PICKRANGE_VR_SURVIVAL*: float32 = 7.0'f32
  stat_GameMode_PICKRANGE_VR_CREATIVE*: float32 = 12.0'f32
  stat_GameMode_PICKRANGE_MOUSE*: float32 = 5.699999809265137'f32
  stat_GameMode_PICKRANGE_GAMEPAD*: float32 = 5.599999904632568'f32
  stat_GameMode_PICKRANGE_TOUCH_CREATIVE*: float32 = 12.0'f32
  stat_GameMode_PICKRANGE_TOUCH_SURVIVAL*: float32 = 6.699999809265137'f32
  stat_GameMode_PICKRANGE_SERVER_MAXIMUM*: float32 = 14.0'f32
  stat_GameRules_COMMAND_BLOCK_OUTPUT*: string = "commandblockoutput"
  stat_GameRules_DO_DAYLIGHT_CYCLE*: string = "dodaylightcycle"
  stat_GameRules_DO_ENTITY_DROPS*: string = "doentitydrops"
  stat_GameRules_DO_FIRE_TICK*: string = "dofiretick"
  stat_GameRules_DO_MOB_LOOT*: string = "domobloot"
  stat_GameRules_DO_MOB_SPAWNING*: string = "domobspawning"
  stat_GameRules_DO_TILE_DROPS*: string = "dotiledrops"
  stat_GameRules_DO_WEATHER_CYCLE*: string = "doweathercycle"
  stat_GameRules_DROWNING_DAMAGE*: string = "drowningdamage"
  stat_GameRules_FALL_DAMAGE*: string = "falldamage"
  stat_GameRules_FIRE_DAMAGE*: string = "firedamage"
  stat_GameRules_KEEP_INVENTORY*: string = "keepinventory"
  stat_GameRules_MOB_GRIEFING*: string = "mobgriefing"
  stat_GameRules_PVP*: string = "pvp"
  stat_GameRules_SEND_COMMAND_FEEDBACK*: string = "sendcommandfeedback"
  stat_GameRules_GLOBAL_MUTE*: string = "globalmute"
  stat_GameRules_ALLOW_DESTRUCTIVE_OBJECTS*: string = "allowdestructiveobjects"
  stat_GameRules_ALLOW_MOBS*: string = "allowmobs"
  stat_Level_tickingChunksOffset*: array[57, ChunkPos] = block:
    const raw = [-1'i32, -4, 0, -4, 1, -4, -2, -3, -1, -3, 0, -3, 1, -3, 2, -3, -3, -2, -2, -2, -1, -2, 0, -2, 1, -2,
      2, -2, 3, -2, -4, -1, -3, -1, -2, -1, -1, -1, 0, -1, 1, -1, 2, -1, 3, -1, 4, -1, -4, 0, -3, 0, -2, 0, -1, 0,
      0, 0, 1, 0, 2, 0, 3, 0, 4, 0, -4, 1, -3, 1, -2, 1, -1, 1, 0, 1, 1, 1, 2, 1, 3, 1, 4, 1, -3, 2, -2, 2, -1, 2,
      0, 2, 1, 2, 2, 2, 3, 2, -2, 3, -1, 3, 0, 3, 1, 3, 2, 3, -1, 4, 0, 4, 1, 4]
    var t: array[57, ChunkPos]
    for i in 0 ..< 57:
      t[i] = ChunkPos(x: raw[i * 2], z: raw[i * 2 + 1])
    t
  stat_Level_playerColors*: array[15, Color]
  stat_Level_playerColorsReady*: bool
  stat_LevelArchiver_EXTENSION_VANILLA*: string = "mcworld"
  stat_LevelArchiver_EXTENSION_TEMPLATE*: string = "mctemplate"
  stat_LevelArchiver_EXTENSION_RESOURCEPACK*: string = "zip"
  stat_LevelArchiver_IMPORT_LOCK_FILE*: string = "import_lock"
  stat_LevelChunk_UPDATE_MAP_BIT_SHIFT*: int32 = 4
  stat_LevelChunk_mPool*: PoolAllocator
  stat_LevelChunk_mTickRandom*: uint32 = 42184323'u32
  stat_MapConstants_MAP_SIZE*: int32 = 128
  stat_MapConstants_HALF_MAP_SIZE*: int32 = 64
  stat_MapConstants_MAX_SCALE*: int32 = 4
  stat_MapConstants_DEFAULT_SCALE*: int32 = 0
  stat_MapConstants_MAP_HANDS_HEIGHT_SCALE*: float32 = -1.2000000476837158'f32
  stat_MapConstants_MAP_HANDS_TILT_SCALE*: float32 = -0.5'f32
  stat_MapConstants_MAP_PLAYER_PITCH_SCALE*: float32 = 45.0'f32
  stat_MapConstants_MAP_PRE_ROT_SCALE*: float32 = 0.3799999952316284'f32
  stat_MapConstants_MAP_FINAL_SCALE*: float32 = 0.015625'f32
  stat_MapConstants_MAP_BORDER*: float32 = 7.0'f32
  stat_MapConstants_MAP_HEIGHT*: float32 = 128.0'f32
  stat_MapConstants_MAP_WIDTH*: float32 = 128.0'f32
  stat_MapConstants_MAP_SWING_POS_SCALE*: Vec3 = Vec3(x: -0.4'f32, y: 0.2'f32, z: -0.2'f32)
  stat_MapConstants_MAP_HANDS_POS*: Vec3 = Vec3(x: 0'f32, y: 0.04'f32, z: -0.72'f32)
  stat_MapConstants_MAP_HANDS_ROT*: Vec3 = Vec3(x: 0'f32, y: 90'f32, z: -85'f32)
  stat_MapConstants_MAP_RIGHTHAND_ROT*: Vec3 = Vec3(x: 64'f32, y: 54'f32, z: -62'f32)
  stat_MapConstants_MAP_RIGHTHAND_POS*: Vec3 = Vec3(x: 0.25'f32, y: -0.85'f32, z: 0.75'f32)
  stat_MapConstants_MAP_LEFTHAND_ROT*: Vec3 = Vec3(x: 45'f32, y: 92'f32, z: 41'f32)
  stat_MapConstants_MAP_LEFTHAND_POS*: Vec3 = Vec3(x: -0.3'f32, y: -1.1'f32, z: 0.45'f32)
  stat_MapConstants_MAP_SWING_ROT*: Vec3 = Vec3(x: -80'f32, y: -20'f32, z: -20'f32)
  stat_MapConstants_MAP_GLOBAL_ROT*: Vec3 = Vec3(x: 0'f32, y: 90'f32, z: 180'f32)
  stat_MapConstants_MAP_GLOBAL_POS*: Vec3 = Vec3(x: -1'f32, y: -1'f32, z: 0'f32)
  stat_MapConstants_MAP_NORMAL*: Vec3 = Vec3(x: 0'f32, y: 0'f32, z: -1'f32)
  stat_Material_mMaterials*: seq[Material]
  stat_Material_mInitialized*: bool
  stat_Minecraft_initialized*: bool
  stat_ServerInstance_nullGameCallbacks*: GameCallbacks = NullGameCallbacks()
  stat_ServerInstance_nullSoundPlayer*: SoundPlayer = NullSoundPlayer()
  stat_ServerInstance_nullSkinInfoFactory*: SkinInfoFactory
  stat_Spawner_SPAWN_RING_OFFSETS*: HashSetStd[ChunkPos]
  stat_SubChunk_mPool*: PoolAllocator
  stat_SubChunkRelighter_mDarkSubChunk*: SubChunk
  stat_SubChunkRelighter_mLitSubChunk*: SubChunk
  stat_SubChunkRelighter_mStaticsReady*: bool
  stat_Biome_RAIN_TEMP_THRESHOLD*: float32 = 0.15
  stat_Biome_DEFAULT_WATER_COLOR*: Color = Color(r: 0.5960784554481506, g: 0.9098039865493774, b: 1.0, a: 0.0)
  stat_Biome_DEFAULT_UNDERWATER_COLOR*: Color = Color(r: 0.019607843831181526, g: 0.019607843831181526, b: 0.19607844948768616, a: 0.0)
  stat_Biome_HEIGHTS_DEFAULT*: BiomeBiomeHeight = BiomeBiomeHeight(depth: 0.1, scale: 0.2)
  stat_Biome_HEIGHTS_RIVER*: BiomeBiomeHeight = BiomeBiomeHeight(depth: -0.5, scale: 0.0)
  stat_Biome_HEIGHTS_OCEAN*: BiomeBiomeHeight = BiomeBiomeHeight(depth: -1.0, scale: 0.1)
  stat_Biome_HEIGHTS_DEEP_OCEAN*: BiomeBiomeHeight = BiomeBiomeHeight(depth: -1.8, scale: 0.1)
  stat_Biome_HEIGHTS_LOWLANDS*: BiomeBiomeHeight = BiomeBiomeHeight(depth: 0.125, scale: 0.05)
  stat_Biome_HEIGHTS_TAIGA*: BiomeBiomeHeight = BiomeBiomeHeight(depth: 0.2, scale: 0.2)
  stat_Biome_HEIGHTS_MOUNTAINS*: BiomeBiomeHeight = BiomeBiomeHeight(depth: 0.45, scale: 0.3)
  stat_Biome_HEIGHTS_HIGHLANDS*: BiomeBiomeHeight = BiomeBiomeHeight(depth: 1.5, scale: 0.025)
  stat_Biome_HEIGHTS_EXTREME*: BiomeBiomeHeight = BiomeBiomeHeight(depth: 1.0, scale: 0.5)
  stat_Biome_HEIGHTS_BEACH*: BiomeBiomeHeight = BiomeBiomeHeight(depth: 0.0, scale: 0.025)
  stat_Biome_HEIGHTS_STONE_BEACH*: BiomeBiomeHeight = BiomeBiomeHeight(depth: 0.1, scale: 0.8)
  stat_Biome_HEIGHTS_MUSHROOM*: BiomeBiomeHeight = BiomeBiomeHeight(depth: 0.2, scale: 0.3)
  stat_Biome_HEIGHTS_SWAMPLAND*: BiomeBiomeHeight = BiomeBiomeHeight(depth: -0.2, scale: 0.1)
  stat_Biome_ocean*: Biome
  stat_Biome_plains*: Biome
  stat_Biome_desert*: Biome
  stat_Biome_extremeHills*: Biome
  stat_Biome_forest*: Biome
  stat_Biome_taiga*: Biome
  stat_Biome_swampland*: Biome
  stat_Biome_river*: Biome
  stat_Biome_hell*: Biome
  stat_Biome_sky*: Biome
  stat_Biome_frozenOcean*: Biome
  stat_Biome_frozenRiver*: Biome
  stat_Biome_iceFlats*: Biome
  stat_Biome_iceMountains*: Biome
  stat_Biome_mushroomIsland*: Biome
  stat_Biome_mushroomIslandShore*: Biome
  stat_Biome_beaches*: Biome
  stat_Biome_desertHills*: Biome
  stat_Biome_forestHills*: Biome
  stat_Biome_taigaHills*: Biome
  stat_Biome_smallerExtremeHills*: Biome
  stat_Biome_jungle*: Biome
  stat_Biome_jungleHills*: Biome
  stat_Biome_jungleEdge*: Biome
  stat_Biome_deepOcean*: Biome
  stat_Biome_stoneBeach*: Biome
  stat_Biome_coldBeach*: Biome
  stat_Biome_birchForest*: Biome
  stat_Biome_birchForestHills*: Biome
  stat_Biome_roofedForest*: Biome
  stat_Biome_taigaCold*: Biome
  stat_Biome_taigaColdHills*: Biome
  stat_Biome_redwoodTaiga*: Biome
  stat_Biome_redwoodTaigaHills*: Biome
  stat_Biome_extremeHillsWithTrees*: Biome
  stat_Biome_savanna*: Biome
  stat_Biome_savannaRock*: Biome
  stat_Biome_mesa*: Biome
  stat_Biome_mesaRock*: Biome
  stat_Biome_mesaClearRock*: Biome
  stat_Biome_plainsMutated*: Biome
  stat_Biome_desertMutated*: Biome
  stat_Biome_forestMutated*: Biome
  stat_Biome_taigaMutated*: Biome
  stat_Biome_swamplandMutated*: Biome
  stat_Biome_iceFlatsMutated*: Biome
  stat_Biome_jungleMutated*: Biome
  stat_Biome_jungleEdgeMutated*: Biome
  stat_Biome_taigaColdMutated*: Biome
  stat_Biome_savannaMutated*: Biome
  stat_Biome_savannaRockMutated*: Biome
  stat_Biome_mesaMutated*: Biome
  stat_Biome_mesaRockMutated*: Biome
  stat_Biome_mesaClearRockMutated*: Biome
  stat_Biome_birchForestMutated*: Biome
  stat_Biome_birchForestHillsMutated*: Biome
  stat_Biome_roofedForestMutated*: Biome
  stat_Biome_redwoodTaigaMutated*: Biome
  stat_Biome_extremeHillsMutated*: Biome
  stat_Biome_extremeHillsWithTreesMutated*: Biome
  stat_Biome_redwoodTaigaHillsMutated*: Biome
  stat_Biome_DEFAULT*: Biome
  stat_Biome_emptyMobList*: seq[MobSpawnerData]
  stat_Biome_defaultTotalEnemyWeight*: int32
  stat_Biome_defaultTotalFriendlyWeight*: int32
  stat_Biome_EMPTY_MOBLIST2*: seq[MobSpawnerData]
  stat_Biome_mBiomes*: array[256, Biome]
  stat_BiomeBiomeHeight_MIN_DEPTH*: float32 = -2.0
  stat_BiomeDecorator_SNOW_CUTOFF*: float32 = 0.5'f32
  stat_BiomeDecorator_SNOW_SCALE*: float32 = 0.30000001192092896'f32
  stat_BiomeDecorator_gaussianKernel*: array[25, uint8] = [2'u8, 7, 12, 7, 2, 7, 22, 34, 22, 7, 12, 34, 0, 34, 12, 7, 22, 34, 22, 7, 2, 7, 12, 7, 2]
  stat_EndPodiumFeature_PODIUM_RADIUS*: int32 = 4
  stat_EndPodiumFeature_PODIUM_PILLAR_HEIGHT*: int32 = 4
  stat_EndPodiumFeature_RIM_RADIUS*: int32 = 1
  stat_EndPodiumFeature_CORNER_ROUNDING*: float32 = 0.5'f32
  stat_EndPodiumFeature_END_PODIUM_LOCATION*: BlockPos = BlockPos(x: 0, y: 100, z: 0)
  stat_EndPodiumFeature_END_PODIUM_CHUNK_POSITION*: BlockPos = BlockPos(x: -16, y: 0, z: -16)
  stat_ExtremeHillsBiome_GENERATE_EMERALD_ORE*: bool = true
  stat_FoliageColor_GRASS_TOP_LEFT*: Color = Color(r: 0.27843138575553894, g: 0.8156863451004028, b: 0.20000001788139343, a: 0.0)
  stat_FoliageColor_GRASS_TOP_RIGHT*: Color = Color(r: 0.4235294461250305, g: 0.7058823704719543, b: 0.5764706134796143, a: 0.0)
  stat_FoliageColor_GRASS_BOTTOM_LEFT*: Color = Color(r: 0.7490196228027344, g: 0.7137255072593689, b: 0.3333333432674408, a: 0.0)
  stat_FoliageColor_GRASS_BOTTOM_RIGHT*: Color = Color(r: 0.501960813999176, g: 0.7058823704719543, b: 0.5921568870544434, a: 0.0)
  stat_FoliageColor_FOLIAGE_TOP_LEFT*: Color = Color(r: 0.10196079313755035, g: 0.7490196228027344, b: 0.0, a: 0.0)
  stat_FoliageColor_FOLIAGE_TOP_RIGHT*: Color = Color(r: 0.29411765933036804, g: 0.658823549747467, b: 0.458823561668396, a: 0.0)
  stat_FoliageColor_FOLIAGE_BOTTOM_LEFT*: Color = Color(r: 0.6823529601097107, g: 0.6431372761726379, b: 0.16470588743686676, a: 0.0)
  stat_FoliageColor_FOLIAGE_BOTTOM_RIGHT*: Color = Color(r: 0.3764706254005432, g: 0.6313725709915161, b: 0.48235297203063965, a: 0.0)
  stat_FoliageColor_foliageColors*: seq[int32]
  stat_FoliageColor_foliageBirchColors*: seq[int32]
  stat_FoliageColor_foliageEvergreenColors*: seq[int32]
  stat_FoliageColor_foliageSwampColors*: seq[int32]
  stat_FoliageColor_swampGrassColors*: seq[int32]
  stat_FoliageColor_grassColors*: seq[int32]
  stat_FoliageColor_GRASS_NOISE*: ref PerlinSimplexNoise
  stat_FossilFeature_STRUCTURE_LOCATION_FOSSIL*: array[8, string] = ["fossils/fossil_spine_01", "fossils/fossil_spine_02", "fossils/fossil_spine_03", "fossils/fossil_spine_04", "fossils/fossil_skull_01", "fossils/fossil_skull_02", "fossils/fossil_skull_03", "fossils/fossil_skull_04"]
  stat_FossilFeature_STRUCTURE_LOCATION_FOSSIL_COAL*: array[8, string] = ["fossils/fossil_spine_01_coal", "fossils/fossil_spine_02_coal", "fossils/fossil_spine_03_coal", "fossils/fossil_spine_04_coal", "fossils/fossil_skull_01_coal", "fossils/fossil_skull_02_coal", "fossils/fossil_skull_03_coal", "fossils/fossil_skull_04_coal"]
  stat_RandomLevelSource_SNOW_CUTOFF*: float32 = 0.5'f32
  stat_RandomLevelSource_SNOW_SCALE*: float32 = 0.30000001192092896'f32
  stat_BaseEntityRenderer_NAME_TAG_COLOR*: Color = Color(r: 0'f32, g: 0'f32, b: 0'f32, a: 0.25'f32)
  stat_BeaconRenderer_SOLID_BEAM_RADIUS*: float32 = 0.20000000298023224'f32
  stat_BeaconRenderer_BEAM_GLOW_RADIUS*: float32 = 0.25'f32
  stat_BeaconRenderer_ROTATION_SPEED*: float32 = -0.03750000149011612'f32
  stat_BeaconRenderer_SCROLL_SPEED*: float32 = 0.05000000074505806'f32
  stat_BlockEntityRenderDispatcher_instance*: ref BlockEntityRenderDispatcher
  stat_BlockEntityRenderDispatcher_playerPosition*: Vec3
  stat_BlockEntityRenderDispatcher_cameraPos*: Vec3
  stat_DebugRenderer_sInstance*: ptr DebugRenderer
  stat_DebugRenderer_sDebugEntity*: Entity
  stat_DebugRenderer_sDebugBlockPos*: BlockPos
  stat_DebugRenderer_sDebugBlockEntity*: BlockEntity
  stat_DebugRenderer_sDebugBlock*: Block
  stat_EntityRenderDispatcher_offset*: Vec3
  stat_EntityRenderDispatcher_cameraPos*: Vec3
  stat_EntityRenderDispatcher_instance*: EntityRenderDispatcher
  stat_EntityShaderManager_GLINT_TEXTURE_LOCATION*: ResourceLocation = ResourceLocation(path: "textures/misc/enchanted_item_glint")
  stat_EntityShaderManager_glintColor*: Color = Color(r: 0.38'f32, g: 0.19'f32, b: 0.608'f32, a: 1'f32)
  stat_FishHookRenderer_BOBBER_SIZE*: float32 = 0.10000000149011612'f32
  stat_GameRenderer_incompleteCamera*: MceCamera
  stat_GameRenderer_incompleteCameraReady*: bool
  stat_GameRenderer_incompleteClock*: MceClock
  stat_GameRenderer_incompleteClockReady*: bool
  stat_GameRenderer_debugUsedMemory*: int64
  stat_GameRenderer_debugFrameCounter*: uint64
  stat_HolosceneRenderer_tvIconMesh*: MceMesh
  stat_HolosceneRenderer_tvIconMeshReady*: bool
  stat_HolosceneRenderer_tvIconLoaded*: bool
  stat_ItemFrameRenderer_atlasTexture*: MceTexturePtr = MceTexturePtr()
  stat_ItemRenderer_instance*: ItemRenderer
  stat_ItemRenderer_mItemGraphics*: seq[MceTexturePtr]
  stat_PlayerRenderer_skinPtr*: MceTexturePtr
  stat_ScreenRenderer_singletonPtr*: ptr ScreenRenderer
  stat_ScreenRenderer_mScreenMaterials*: array[7, MceMaterialPtr] = [MceMaterialPtr(), MceMaterialPtr(), MceMaterialPtr(), MceMaterialPtr(), MceMaterialPtr(), MceMaterialPtr(), MceMaterialPtr()]
  stat_ScreenRenderer_guiTex*: MceTexturePtr = MceTexturePtr()
  stat_ScreenRenderer_touchguiTex*: MceTexturePtr = MceTexturePtr()
  stat_ScreenRenderer_touchGui2Tex*: MceTexturePtr = MceTexturePtr()
  stat_ScreenRenderer_spritesheetTex*: MceTexturePtr = MceTexturePtr()
  stat_ScreenRenderer_spritesheetTex2*: MceTexturePtr = MceTexturePtr()
  stat_VillagerZombieRenderer_professionColors*: array[5, Color] = [
    Color(r: cast[float32](0x3efafafc'u32), g: cast[float32](0x3eb8b8b9'u32), b: cast[float32](0x3ed2d2d4'u32), a: 1'f32),
    Color(r: cast[float32](0x3f67e7e9'u32), g: cast[float32](0x3f67e7e9'u32), b: cast[float32](0x3f67e7e9'u32), a: 1'f32),
    Color(r: cast[float32](0x3f0e8e8f'u32), g: cast[float32](0x3e8c8c8d'u32), b: cast[float32](0x3ed2d2d4'u32), a: 1'f32),
    Color(r: cast[float32](0x3e58d8da'u32), g: cast[float32](0x3e58d8da'u32), b: cast[float32](0x3e58d8da'u32), a: 1'f32),
    Color(r: cast[float32](0x3f39b9ba'u32), g: cast[float32](0x3f39b9ba'u32), b: cast[float32](0x3f39b9ba'u32), a: 1'f32)]
  stat_BlockGraphics_mTerrainTextureAtlas*: TextureAtlas
  stat_BlockGraphics_mBlocks*: array[256, BlockGraphics]
  stat_BlockGraphics_mOwnedBlocks*: seq[BlockGraphics]
  stat_BlockGraphics_mBlockLookupMap*: HashMap[string, BlockGraphics]
  stat_BlockTessellator_TEXTURE_OFFSET*: float32 = 0.0001'f32
  stat_BlockTessellatorCache_mUnsetBlockValue*: Block = nil
  stat_BlockTextureTessellator_TEXTURE_OFFSET*: float32 = 0.0001'f32
  stat_BlockTextureTessellator_mTessellatedTextures*: HashMap[ResourceLocation, seq[Rect2D]]
  stat_LevelRenderer_Z_NEAR*: float32 = 0.025'f32
  stat_LevelRenderer_Z_FAR_MIN*: float32 = 2500'f32
  stat_LevelRendererCamera_emptyChunk*: Boxed_RenderChunk
  stat_RenderChunk_sFadingChunksMaterial*: MceMaterialPtr
  stat_RenderChunk_sFadingSeasonsChunksMaterial*: MceMaterialPtr
  stat_RenderChunk_sFadingSeasonsAlphaChunkMaterial*: MceMaterialPtr
  stat_RenderChunk_sBelowWaterStencilMaterial*: MceMaterialPtr
  stat_RenderChunk_sMaterialMap*: array[13, MceMaterialPtr]
  stat_RenderChunk_sFogMaterialMap*: array[13, MceMaterialPtr]
  stat_RenderChunk_sLitMaterialMap*: array[13, MceMaterialPtr]
  stat_RenderChunk_endPortalTexture*: MceTexturePtr
  stat_RenderChunk_endPortalColorTexture*: MceTexturePtr
  stat_RenderChunk_atlasTexture*: MceTexturePtr
  stat_RenderChunk_foliageTexture*: MceTexturePtr
  stat_RenderChunk_brightnessTexture*: MceTexturePtr
  stat_RenderChunkBuilder_queuePool*: ThreadLocal[ref array[10, BlockQueue]]
  stat_Tessellator_instance*: Tessellator
  stat_VisibilityExtimator_pool*: ThreadLocal[VisibilityExtimator]
  stat_WeatherRenderer_paramsRain*: array[5, float32] = [0.6'f32, 0.5'f32, 0.1'f32, 0.6'f32, 0.1'f32]
  stat_WeatherRenderer_paramsSnow*: array[5, float32] = [0.05'f32, 0.2'f32, 0.2'f32, 1.0'f32, 0.05'f32]
  stat_WeatherRenderer_biomeOffsets*: array[9, BlockPos] = [BlockPos(x: 0, y: 0, z: 0), BlockPos(x: -16, y: 0, z: 0),
    BlockPos(x: -12, y: 0, z: -12), BlockPos(x: 0, y: 0, z: -16), BlockPos(x: 12, y: 0, z: -12),
    BlockPos(x: 16, y: 0, z: 0), BlockPos(x: 12, y: 0, z: 12), BlockPos(x: 0, y: 0, z: 16),
    BlockPos(x: -12, y: 0, z: 12)]
  stat_Mce_defaultChipset*: MceChipsetInfo = MceChipsetInfo(name: "Default", unk4: 0)
  stat_Mce_chipsets*: array[15, MceChipsetInfo] = [
    MceChipsetInfo(name: "Adreno 220", unk4: 1), MceChipsetInfo(name: "Adreno 225", unk4: 1), MceChipsetInfo(name: "Adreno 302", unk4: 1),
    MceChipsetInfo(name: "Adreno 304", unk4: 1), MceChipsetInfo(name: "Adreno 305", unk4: 1), MceChipsetInfo(name: "Adreno 306", unk4: 1),
    MceChipsetInfo(name: "Adreno 320", unk4: 1), MceChipsetInfo(name: "Adreno 330", unk4: 0), MceChipsetInfo(name: "Adreno 405", unk4: 0),
    MceChipsetInfo(name: "Adreno 418", unk4: 0), MceChipsetInfo(name: "Adreno 420", unk4: 1), MceChipsetInfo(name: "Adreno 430", unk4: 0),
    MceChipsetInfo(name: "Adreno 505", unk4: 0), MceChipsetInfo(name: "Adreno 510", unk4: 0), MceChipsetInfo(name: "Adreno 530", unk4: 0)]
  stat_MceEnableScissorTest_mScissorTestEnabled*: bool
  stat_MceEnableScissorTest_mActiveScissorBox*: array[4, float32]
  stat_MceMaterialPtr_wideNames*: SortedMap[string, ref seq[int32]]
  stat_MceMaterialPtr_NONE*: MceMaterialPtr = MceMaterialPtr()
  stat_MceQuadIndexBuffer_instance*: MceQuadIndexBuffer
  stat_MceRenderMaterial_lastUsed*: MceRenderMaterial
  stat_MceRenderMaterial_precisionNames*: array[3, string] = ["lowp", "mediump", "highp"]
  stat_MceRenderMaterial_vertexPrecision*: array[3, int32]
  stat_MceRenderMaterial_vertexPrecisionQueried*: bool
  stat_MceRenderMaterial_fragmentPrecision*: array[3, int32]
  stat_MceRenderMaterial_fragmentPrecisionQueried*: bool
  stat_MceRenderMaterialGroup_common*: MceRenderMaterialGroup = MceRenderMaterialGroup()
  stat_MceRenderMaterialGroup_switchable*: MceRenderMaterialGroup = MceRenderMaterialGroup()
  stat_MceShaderBase_builtinAttributeMap*: HashMap[string, MceVertexField] = block:
    var t = initHashMap[string, MceVertexField](6)
    t["POSITION"] = MceVertexField(0)
    t["COLOR"] = MceVertexField(1)
    t["NORMAL"] = MceVertexField(2)
    t["TEXCOORD_0"] = MceVertexField(3)
    t["TEXCOORD_1"] = MceVertexField(4)
    t["TEXCOORD_2"] = MceVertexField(5)
    t
  stat_MceShaderGroup_instance*: MceShaderGroup
  stat_MceTextureGroup_MISSING_TEXTURE_LOCATION*: ResourceLocation = ResourceLocation(path: "textures/misc/missing_texture")
  stat_MceTextureGroup_mCanLoadTextures*: bool
  stat_MceTexturePtr_NONE*: MceTexturePtr = MceTexturePtr()
  stat_MceRendererSettings_instance*: ref MceRendererSettings
  stat_MceRenderDevice_instance*: ref MceRenderDevice
  stat_MceGlobalConstantBuffers_instance*: ref MceGlobalConstantBuffers
  stat_MceGlobalConstantBufferManager_instance*: ref MceGlobalConstantBufferManager
  stat_MceConstantBufferMetaDataManager_instance*: ref MceConstantBufferMetaDataManager
  stat_MceUUID_EMPTY*: MceUUID
  stat_MceVertexFormat_FieldSize*: array[6, uint8] = [0'u8, 4, 4, 4, 4, 4]
  stat_MceVertexFormat_EMPTY*: MceVertexFormat = MceVertexFormat(fieldOffsets: [0xff'u8, 0xff, 0xff, 0xff, 0xff, 0xff], halfFloats: true)
  stat_GeometryPtr_NONE*: GeometryPtr
  stat_GuardianModel_SPIKE_ANGLES*: array[12, array[3, float32]] = [[1.75'f32, 0, 0], [0.25'f32, 0, 0], [0'f32, 0, 0.25], [0'f32, 0, 1.75], [0.5'f32, 0.25, 0], [0.5'f32, 1.75, 0], [0.5'f32, 1.25, 0], [0.5'f32, 0.75, 0], [1.25'f32, 0, 0], [0.75'f32, 0, 0], [0'f32, 0, 0.75], [0'f32, 0, 1.25]]
  stat_GuardianModel_SPIKE_POSITIONS*: array[12, array[3, float32]] = [[0'f32, -8, 8], [0'f32, -8, -8], [8'f32, -8, 0], [-8'f32, -8, 0], [-8'f32, 0, -8], [8'f32, 0, -8], [8'f32, 0, 8], [-8'f32, 0, 8], [0'f32, 8, 8], [0'f32, 8, -8], [8'f32, 8, 0], [-8'f32, 8, 0]]
  stat_HumanoidModel_OVERLAY_SCALE*: float32 = 0.25'f32
  stat_HumanoidModel_HAT_OVERLAY_SCALE*: float32 = 0.5'f32
  stat_RabbitModel_REAR_JUMP_ANGLE*: float32 = 50.0'f32
  stat_RabbitModel_FRONT_JUMP_ANGLE*: float32 = -40.0'f32
  stat_MiningFatigueParticle_mDummyGuardian*: Guardian
  stat_Particle_Off*: Vec3
  stat_Particle_CameraPos*: Vec3
  stat_Particle_MinDistSq*: float32
  stat_Particle_SharedRandom*: Random
  stat_Particle_PARTICLE_ATLAS*: MceTexturePtr = MceTexturePtr()
  stat_Particle_TERRAIN_ATLAS*: MceTexturePtr = MceTexturePtr()
  stat_Particle_ITEMS_ATLAS*: MceTexturePtr = MceTexturePtr()
  stat_Particle_FLAME_ATLAS*: MceTexturePtr = MceTexturePtr()
  stat_Particle_FORCEFIELD_ATLAS*: MceTexturePtr = MceTexturePtr()
  stat_Font_notFoundSheet*: string = "font/notfound"
  stat_Font_asciiGlyphs*: seq[int32] = block:
    var t = @[192'i32, 193, 194, 200, 202, 203, 205, 211, 212, 213, 218, 223, 227, 245, 287, 304, 305, 338, 339, 350,
      351, 372, 373, 382, 519, 167, 169, 0, 0, 0, 0, 0]
    for c in 32'i32 .. 126'i32:
      t.add c
    t.add [0'i32, 199, 252, 233, 226, 228, 224, 229, 231, 234, 235, 232, 239, 238, 236, 196, 197, 201, 230, 198,
      244, 246, 242, 251, 249, 255, 214, 220, 248, 163, 216, 215, 402, 225, 237, 243, 250, 241, 209, 170, 186, 191,
      174, 172, 189, 188, 161, 171, 187, 9617, 9618, 9619, 9474, 9508, 9569, 9570, 9558, 9557, 9571, 9553, 9559,
      9565, 9564, 9563, 9488, 9492, 9524, 9516, 9500, 9472, 9532, 9566, 9567, 9562, 9556, 9577, 9574, 9568, 9552,
      9580, 9575, 9576, 9572, 9573, 9561, 9560, 9554, 9555, 9579, 9578, 9496, 9484, 9608, 9604, 9612, 9616, 9600,
      945, 946, 915, 960, 931, 963, 956, 964, 934, 920, 937, 948, 8734, 8709, 8712, 8745, 8801, 177, 8805, 8804,
      8992, 8993, 247, 8776, 176, 8729, 183, 8730, 8319, 178, 9632, 0]
    t
  stat_Font_glyphLocations*: seq[ResourceLocation] = block:
    const hex = "0123456789ABCDEF"
    var t = @[ResourceLocation(path: "font/ascii_sga"), ResourceLocation(path: "font/default8"),
      ResourceLocation(path: "font/notfound")]
    for page in 0 .. 255:
      if page == 8 or (page > 0xd7 and page < 0xf9):
        continue
      t.add ResourceLocation(path: "font/glyph_" & hex[page shr 4] & hex[page and 15])
    for page in [0, 1, 2, 3, 4, 0x20]:
      t.add ResourceLocation(path: "font/smooth_" & hex[page shr 4] & hex[page and 15])
    t
  stat_Font_glyphQuadPages*: array[256, seq[FontGlyphQuad]]
  stat_Gl_hardwareOverideOpenGLES3*: bool
  stat_LightTexture_mLastUploadedData*: ptr UncheckedArray[uint32]
  stat_Palette_WHITE*: Color = Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32)
  stat_Palette_ORANGE*: Color = Color(r: 0.976470649'f32, g: 0.501960814'f32, b: 0.113725498'f32, a: 0'f32)
  stat_Palette_MAGENTA*: Color = Color(r: 0.78039223'f32, g: 0.305882365'f32, b: 0.741176486'f32, a: 0'f32)
  stat_Palette_LIGHT_BLUE*: Color = Color(r: 0.227450997'f32, g: 0.701960802'f32, b: 0.854902029'f32, a: 0'f32)
  stat_Palette_YELLOW*: Color = Color(r: 0.996078491'f32, g: 0.847058892'f32, b: 0.239215702'f32, a: 0'f32)
  stat_Palette_LIGHT_GREEN*: Color = Color(r: 0.501960814'f32, g: 0.78039223'f32, b: 0.121568635'f32, a: 0'f32)
  stat_Palette_PINK*: Color = Color(r: 0.952941239'f32, g: 0.545098066'f32, b: 0.666666687'f32, a: 0'f32)
  stat_Palette_GRAY*: Color = Color(r: 0.278431386'f32, g: 0.309803933'f32, b: 0.321568638'f32, a: 0'f32)
  stat_Palette_SILVER*: Color = Color(r: 0.615686297'f32, g: 0.615686297'f32, b: 0.592156887'f32, a: 0'f32)
  stat_Palette_CYAN*: Color = Color(r: 0.0862745121'f32, g: 0.611764729'f32, b: 0.611764729'f32, a: 0'f32)
  stat_Palette_PURPLE*: Color = Color(r: 0.53725493'f32, g: 0.196078449'f32, b: 0.721568644'f32, a: 0'f32)
  stat_Palette_BLUE*: Color = Color(r: 0.235294133'f32, g: 0.266666681'f32, b: 0.666666687'f32, a: 0'f32)
  stat_Palette_BROWN*: Color = Color(r: 0.513725519'f32, g: 0.329411775'f32, b: 0.196078449'f32, a: 0'f32)
  stat_Palette_GREEN*: Color = Color(r: 0.368627459'f32, g: 0.48627454'f32, b: 0.0862745121'f32, a: 0'f32)
  stat_Palette_RED*: Color = Color(r: 0.690196097'f32, g: 0.180392161'f32, b: 0.149019614'f32, a: 0'f32)
  stat_Palette_BLACK*: Color = Color(r: 0.113725498'f32, g: 0.113725498'f32, b: 0.129411772'f32, a: 0'f32)
  stat_PostprocessingManager_instance*: PostprocessingManager
  stat_ShaderColor_currentShaderColor*: ShaderColor
  stat_ShaderColor_currentShaderDarkColor*: ShaderColor
  stat_TextureAtlas_MIN_TILE_SIDE*: uint32 = 16
  stat_Leveldb_bytewiseOnce*: int32
  stat_Leveldb_bytewise*: LeveldbComparator
  stat_LeveldbEnv_once*: int32
  stat_LeveldbEnv_defaultEnv*: LeveldbEnv
  stat_RakNet_rakDebugLogCallback*: RakDebugLogProc
  stat_RakNet_rakMalloc*: RakMallocProc = proc (size: uint32): pointer {.nimcall, raises: [].} = allocShared(Natural(size))
  stat_RakNet_rakRealloc*: RakReallocProc = proc (p: pointer, size: uint32): pointer {.nimcall, raises: [].} = reallocShared(p, Natural(size))
  stat_RakNet_rakFree*: RakFreeProc = proc (p: pointer) {.nimcall, raises: [].} = deallocShared(p)
  stat_RakNet_rakMalloc_Ex*: RakMallocExProc = proc (size: uint32, file: cstring, line: uint32): pointer {.nimcall, raises: [].} = allocShared(Natural(size))
  stat_RakNet_rakRealloc_Ex*: RakReallocExProc = proc (p: pointer, size: uint32, file: cstring, line: uint32): pointer {.nimcall, raises: [].} = reallocShared(p, Natural(size))
  stat_RakNet_rakFree_Ex*: RakFreeExProc = proc (p: pointer, file: cstring, line: uint32) {.nimcall, raises: [].} = deallocShared(p)
  stat_RakNet_notifyOutOfMemory*: RakNotifyOomProc = proc (file: cstring, line: int32) {.nimcall, raises: [].} = discard
  stat_RakNet_dlMallocMMap*: RakMMapProc = proc (size: uint32): pointer {.nimcall, raises: [].} = nil
  stat_RakNet_dlMallocDirectMMap*: RakMMapProc = proc (size: uint32): pointer {.nimcall, raises: [].} = nil
  stat_RakNet_dlMallocMUnmap*: RakMUnmapProc = proc (p: pointer, size: uint32): int32 {.nimcall, raises: [].} = 0
  stat_RakNet_IPV6_LOOPBACK*: cstring = "::1"
  stat_RakNet_IPV4_LOOPBACK*: cstring = "127.0.0.1"
  stat_RakNet_englishCharacterFrequencies*: array[256, uint32] = [0'u32, 0, 0, 0, 0, 0, 0, 0, 0, 0, 722, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 11084, 58, 63, 1, 0, 31, 0, 317, 64, 64, 44, 0, 695, 62, 980, 266, 69, 67, 56, 7, 73, 3, 14, 2, 69, 1, 167, 9, 1, 2, 25, 94, 0, 195, 139, 34, 96, 48, 103, 56, 125, 653, 21, 5, 23, 64, 85, 44, 34, 7, 92, 76, 147, 12, 14, 57, 15, 39, 15, 1, 1, 1, 2, 3, 0, 3611, 845, 1077, 1884, 5870, 841, 1057, 2501, 3212, 164, 531, 2019, 1330, 3056, 4037, 848, 47, 2586, 2919, 4771, 1707, 535, 1106, 152, 1243, 100, 0, 2, 0, 10, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
  stat_RakNet_initialTime*: uint64
  stat_RakNet_initialTimeSet*: bool
  stat_RakNet_fakeMutex*: uint32
  stat_RakNet_fakeCond*: uint32
  stat_RakNetPluginInterface2_unassignedSystemAddress*: RakSystemAddress = block:
    var a: RakSystemAddress
    a.address[0] = 2
    a.systemIndex = 0xffff'u16
    a
  stat_RakNetPluginInterface2_unassignedRakNetGuid*: RakNetGuid = RakNetGuid(g: 0xffffffffffffffff'u64, systemIndex: 0xffff'u16)
  stat_RakNetGuid_toStringIndex*: uint8
  stat_RakNetGuid_toStringBuffers*: array[8, array[64, char]]
  stat_RakNetRakPeer_unassignedSystemAddress*: RakSystemAddress = block:
    var a: RakSystemAddress
    a.address[0] = 2
    a.systemIndex = 0xffff'u16
    a
  stat_RakNetRakPeer_unassignedRakNetGuid*: RakNetGuid = RakNetGuid(g: 0xffffffffffffffff'u64, systemIndex: 0xffff'u16)
  stat_RakNetRakPeer_rnr*: RakNetRakNetRandom
  stat_RakNetRakPeer_getLocalIPStr*: array[128, char]
  stat_RakNetRakPeer_staticStatistics*: RakNetStatistics
  stat_RakNetRakString_emptyString*: RakNetRakStringSharedString
  stat_RakNetRakString_freeList*: DataStructuresList[ptr RakNetRakStringSharedString]
  stat_RakNet_mtState*: array[625, uint32]
  stat_RakNet_mtNext*: ptr uint32
  stat_RakNet_mtLeft*: int32 = -1
  stat_RakNetStringCompressor_instance*: ptr RakNetStringCompressor
  stat_RakNetStringCompressor_referenceCount*: int32
  stat_RakNetStringTable_instance*: ptr RakNetStringTable
  stat_RakNetStringTable_referenceCount*: int32
  stat_RakSystemAddress_toStringIndex*: uint8
  stat_RakSystemAddress_toStringBuffers*: array[8, array[52, char]]
  stat_RakNetTCPInterface_unassignedSystemAddress*: RakSystemAddress = block:
    var a: RakSystemAddress
    a.address[0] = 2
    a.systemIndex = 0xffff'u16
    a
  stat_RakNetTCPInterface_unassignedRakNetGuid*: RakNetGuid = RakNetGuid(g: 0xffffffffffffffff'u64, systemIndex: 0xffff'u16)
  stat_ClientSkinInfoData_mTextures*: MceTextureGroup
  stat_ClientSkinInfoData_mSkinRepository*: SkinRepository
  stat_Crypto_initialized*: bool = false
  stat_CryptoAsymmetric_ecCurveNids*: array[7, int32] = [5'i32, 3, 4, 415, 714, 715, 716]
  stat_CryptoAsymmetric_RSA_1024*: string = "rsa-1024"
  stat_CryptoAsymmetric_RSA_2048*: string = "rsa-2048"
  stat_CryptoAsymmetric_RSA_4096*: string = "rsa-4096"
  stat_CryptoAsymmetric_EC_prime256v1*: string = "ec-prime256v1"
  stat_CryptoAsymmetric_EC_secp256k1*: string = "ec-secp256k1"
  stat_CryptoAsymmetric_EC_secp384r1*: string = "ec-secp384r1"
  stat_CryptoAsymmetric_EC_secp521r1*: string = "ec-secp521r1"
  stat_ResourcePackFileDownloaderManager_MAX_CHUNK_ATTEMPTS*: int32 = 3
  stat_TrustedKeys_AuthServicePublicKey*: string = "MHYwEAYHKoZIzj0CAQYFK4EEACIDYgAE8ELkixyLcwlZryUQcu1TvPOmI2B7vX83ndnWRUaXm74wFfa5f/lwQNTfrLVHa2PmenpGI6JhIMUJaWZrjmMj90NoKNFSNBuKdm8rYiXsfaz3K36x/1U26HpG0ZxK/V1V"
  stat_WebToken_algorithms*: array[6, WebTokenAlgorithm] = [WebTokenAlgorithm(system: CryptoAsymmetricSystem(0), name: "RS256", hashType: CryptoHashHashType(2), signatureSize: 0), WebTokenAlgorithm(system: CryptoAsymmetricSystem(1), name: "RS384", hashType: CryptoHashHashType(3), signatureSize: 0), WebTokenAlgorithm(system: CryptoAsymmetricSystem(2), name: "RS512", hashType: CryptoHashHashType(4), signatureSize: 0), WebTokenAlgorithm(system: CryptoAsymmetricSystem(3), name: "ES256", hashType: CryptoHashHashType(2), signatureSize: 64), WebTokenAlgorithm(system: CryptoAsymmetricSystem(5), name: "ES384", hashType: CryptoHashHashType(3), signatureSize: 96), WebTokenAlgorithm(system: CryptoAsymmetricSystem(6), name: "ES512", hashType: CryptoHashHashType(4), signatureSize: 132)]
  stat_LocalConnector_sLocalConnectivitySystem*: LocalConnectivitySystem
  stat_LocalConnector_emptyGameInfo*: SocialGameConnectionInfo = SocialGameConnectionInfo(connectionType: -1)
  stat_RakNetInstance_natServiceHost*: string = "mc-nat-t.cloudapp.net"
  stat_RakNetInstance_natPort*: uint16 = 19132
  stat_RakNetInstance_eventSequenceNumber*: int32
  stat_RakNetServerLocator_pingHeader*: string = "MCPE"
  stat_RakWebSocketClient_wsScheme*: string = "ws://"
  stat_RakWebSocketClient_wssScheme*: string = "wss://"
  stat_UPNPInterface_mappingDescriptor*: string = "MinecraftPE"
  stat_WSAStartupSingleton_refCount*: int32
  stat_AppPlatform_HOME_PATH*: string = "/games/com.mojang/"
  stat_AppPlatform_SETTINGS_PATH*: string = "minecraftpe/"
  stat_AppPlatform_mSingleton*: AppPlatform
  stat_AppPlatform_mPendingProtocolActivation*: ActivationUri
  stat_AppPlatform_mProtocolMutex*: int32
  stat_AppPlatform_android_gMainQueue*: MPMCQueue[proc () {.closure, raises: [].}]
  stat_AppPlatform_android_nativeCallQueue*: SPSCQueue[proc () {.closure, raises: [].}]
  stat_AppPlatform_android_ANDROID_APPDATA_PATH*: string = "/data/data/"
  stat_AppPlatform_android_activityClass*: pointer
  stat_AppPlatform_android_classContext*: pointer
  stat_AppPlatform_android_classInputManager*: pointer
  stat_AppPlatform_android_classView*: pointer
  stat_AppPlatform_android_classWindow*: pointer
  stat_AppPlatform_android_fieldINPUT_METHOD_SERVICE*: pointer
  stat_AppPlatform_android_launchIntent*: pointer
  stat_AppPlatform_android_methodTrackPurchaseEvent*: pointer
  stat_AppPlatform_android_gBuildClass*: pointer
  stat_AppPlatform_android_gHardwareInformationClass*: pointer
  stat_AppPlatform_android_gMethodCreateDeviceID*: pointer
  stat_AppPlatform_android_gMethodCreateUUID*: pointer
  stat_AppPlatform_android_gMethodGetAndroidVersion*: pointer
  stat_AppPlatform_android_gMethodGetCPUFeatures*: pointer
  stat_AppPlatform_android_gMethodGetCPUName*: pointer
  stat_AppPlatform_android_gMethodGetCPUType*: pointer
  stat_AppPlatform_android_gMethodGetDeviceModelName*: pointer
  stat_AppPlatform_android_gMethodGetNumCores*: pointer
  stat_AppPlatform_android_gVM*: pointer
  stat_AppPlatform_android_mGetImageData*: pointer
  stat_AppPlatform_android_mMethodBroadcastAddresses*: pointer
  stat_AppPlatform_android_mMethodBuyGame*: pointer
  stat_AppPlatform_android_mMethodCalculateAvailableDiskFreeSpace*: pointer
  stat_AppPlatform_android_mMethodCheckLicense*: pointer
  stat_AppPlatform_android_mMethodFinish*: pointer
  stat_AppPlatform_android_mMethodGetAccessToken*: pointer
  stat_AppPlatform_android_mMethodGetAvailableMemory*: pointer
  stat_AppPlatform_android_mMethodGetClientId*: pointer
  stat_AppPlatform_android_mMethodGetCursorPosition*: pointer
  stat_AppPlatform_android_mMethodGetDecorView*: pointer
  stat_AppPlatform_android_mMethodGetExternalStoragePath*: pointer
  stat_AppPlatform_android_mMethodGetFileTimestamp*: pointer
  stat_AppPlatform_android_mMethodGetFormattedDateString*: pointer
  stat_AppPlatform_android_mMethodGetIPAddresses*: pointer
  stat_AppPlatform_android_mMethodGetKeyFromKeyCode*: pointer
  stat_AppPlatform_android_mMethodGetLaunchIntent*: pointer
  stat_AppPlatform_android_mMethodGetPixelsPerMillimeter*: pointer
  stat_AppPlatform_android_mMethodGetPlatformStringVar*: pointer
  stat_AppPlatform_android_mMethodGetProfileId*: pointer
  stat_AppPlatform_android_mMethodGetProfileName*: pointer
  stat_AppPlatform_android_mMethodGetSystemService*: pointer
  stat_AppPlatform_android_mMethodGetTotalMemory*: pointer
  stat_AppPlatform_android_mMethodGetUsedMemory*: pointer
  stat_AppPlatform_android_mMethodGetWindow*: pointer
  stat_AppPlatform_android_mMethodGetWindowToken*: pointer
  stat_AppPlatform_android_mMethodHasBuyButton*: pointer
  stat_AppPlatform_android_mMethodHasWriteExternalStoragePermission*: pointer
  stat_AppPlatform_android_mMethodHideKeyboard*: pointer
  stat_AppPlatform_android_mMethodHideSoftInput*: pointer
  stat_AppPlatform_android_mMethodIsNetworkEnabled*: pointer
  stat_AppPlatform_android_mMethodIsTextToSpeechInProgress*: pointer
  stat_AppPlatform_android_mMethodKeyboardHeight*: pointer
  stat_AppPlatform_android_mMethodLaunchUri*: pointer
  stat_AppPlatform_android_mMethodPickImage*: pointer
  stat_AppPlatform_android_mMethodRequestStoragePermission*: pointer
  stat_AppPlatform_android_mMethodSaveScreenshot*: pointer
  stat_AppPlatform_android_mMethodSetClipboard*: pointer
  stat_AppPlatform_android_mMethodSetFileDialogCallback*: pointer
  stat_AppPlatform_android_mMethodSetIsPowerVR*: pointer
  stat_AppPlatform_android_mMethodSetTextToSpeechEnabled*: pointer
  stat_AppPlatform_android_mMethodShowKeyboard*: pointer
  stat_AppPlatform_android_mMethodShowSoftInput*: pointer
  stat_AppPlatform_android_mMethodStartTextToSpeech*: pointer
  stat_AppPlatform_android_mMethodStopTextToSpeech*: pointer
  stat_AppPlatform_android_mMethodTick*: pointer
  stat_AppPlatform_android_mMethodUpdateLocalization*: pointer
  stat_AppPlatform_android_mMethodUpdateTextboxText*: pointer
  stat_AppPlatform_android_mMethodUserInputInitiate*: pointer
  stat_AppPlatform_android_mMethodUserInputStatus*: pointer
  stat_AppPlatform_android_mMethodUserInputString*: pointer
  stat_AppPlatform_android_mMethodVibrate*: pointer
  stat_AppPlatform_android_mPostScreenshotToFacebook*: pointer
  stat_AppPlatform_android_mReadAssetFile*: pointer
  stat_AppPlatform_android_mShowDialog*: pointer
  stat_AppPlatform_android23_assetManager*: pointer
  stat_CustomRenderComponent_mInvalidCustomId*: int32 = -1
  stat_ScrollViewComponent_scrollDirectionSpeed*: float32
  stat_ScrollViewComponent_scrollDirectionSpeedReady*: bool
  stat_TextComponent_CARET_BLINK_TIME*: float32 = 0.30000001192092896'f32
  stat_AnvilContainerManagerModel_INPUT_SLOT*: int32 = 0
  stat_AnvilContainerManagerModel_MATERIAL_SLOT*: int32 = 1
  stat_AnvilContainerManagerModel_RESULT_SLOT*: int32 = 2
  stat_EnchantingContainerManagerModel_NUM_OPTIONS*: int32 = 3
  stat_ChatScreenController_mSentMessages*: seq[string]
  stat_ControlsSettingsScreenController_activeBindingPrefix*: string = "§e"
  stat_ControlsSettingsScreenController_activeBindingSuffix*: string = "§r"
  stat_EnchantingScreenController_levelColor*: Color = Color(r: 0.5'f32, g: 1.0'f32, b: 0.125'f32, a: 1.0'f32)
  stat_EnchantingScreenController_noLevelColor*: Color = Color(r: 0.54'f32, g: 0.37'f32, b: 0.36'f32, a: 1.0'f32)
  stat_GeneralSettingsScreenController_thirdPersonLabels*: HashMap[int32, string] = block:
    var m = initHashMap[int32, string](7)
    m[1] = "options.thirdperson.thirdpersonback"
    m[0] = "options.thirdperson.firstperson"
    m[2] = "options.thirdperson.thirdpersonfront"
    m
  stat_GeneralSettingsScreenController_uiProfileLabels*: HashMap[int32, string] = block:
    var m = initHashMap[int32, string](5)
    m[0] = "options.uiprofile.classic"
    m[1] = "options.uiprofile.pocket"
    m
  stat_GeneralSettingsScreenController_debugHudLabels*: HashMap[int32, string] = block:
    var m = initHashMap[int32, string](5)
    m[3] = "options.dev_enableDebugHudOverlay.renderchunks"
    m[2] = "options.dev_enableDebugHudOverlay.workerthreads"
    m[1] = "options.dev_enableDebugHudOverlay.basic"
    m[0] = "options.dev_enableDebugHudOverlay.off"
    m[4] = "options.dev_enableDebugHudOverlay.debugtextures"
    m
  stat_GeneralSettingsScreenController_fileStorageLocationLabels*: HashMap[int32, string] = block:
    var m = initHashMap[int32, string](5)
    m[1] = "options.filelocation.external"
    m[2] = "options.filelocation.appdata"
    m
  stat_ManifestValidationScreenController_colorInfo*: string = "§a"
  stat_ManifestValidationScreenController_colorError*: string = "§c"
  stat_ManifestValidationScreenController_colorWarning*: string = "§e"
  stat_ManifestValidationScreenController_colorReset*: string = "§r"
  stat_MinecraftScreenController_approvedLinks*: seq[string] = @["http://aka.ms/minecraftfb", "http://aka.ms/minecraftfbbeta", "http://aka.ms/minecraftedusupport", "https://minecraft.net/attribution", "https://aka.ms/blockxboxmessages", "http://education.minecraft.net/eula", "http://aka.ms/minecraftrealmsfb", "http://aka.ms/minecraftrealmsterms", "http://aka.ms/meestore"]
  stat_NpcInteractScreenController_mNameTextBox*: string = "npc_name_text_edit_box"
  stat_NpcInteractScreenController_mInteractTextBox*: string = "npc_interact_text_edit_box"
  stat_NpcInteractScreenController_mHyperLinkTextBox*: string = "npc_url_text_edit_box"
  stat_PauseScreenController_defaultGamerpic*: string = "textures/gui/newgui/gamerpic"
  stat_PlayScreenController_mFiveSecondInterval*: int64 = 5
  stat_PlayScreenModel_mRetryTimeout*: int32 = 15
  stat_PlayScreenModelLiveServer_LastFoundTimeMax*: float32 = 10.0'f32
  stat_ProgressScreenController_mHasShownVRControlScreen*: bool
  stat_ResourcePacksScreenController_ignoredDependency*: string = "5b67af6e-570c-4143-90ac-8be5ef2590e0"
  stat_ScreenController_getEventProperties*: HashMap[string, string]
  stat_SettingsScreenControllerBase_defaultProgressSliderOptionLabeller*: proc (a0: string, a1: float32, a2: bool): string {.closure, raises: [].}
  stat_SettingsScreenControllerBase_defaultOptionFormat*: string = "options.default.format"
  stat_TradeScreenController_colorGray*: string = "§7"
  stat_TradeScreenController_colorReset*: string = "§r"
  stat_WorldTemplatesScreenController_DEFAULT_WORLD_SCREENSHOT*: string = "textures/gui/newgui/WorldDemoScreen"
  stat_WorldTemplatesScreenController_INVALID_WORLD_SCREENSHOT*: string = "textures/gui/newgui/InvalidWorldDemoScreen"
  stat_WorldTemplatesScreenController_LOADING_WORLD_SCREENSHOT*: string = "textures/gui/newgui/LoadingWorldDemoScreen"
  stat_ScreenView_MAX_MOUSE_JITTER*: float32 = 5.0'f32
  stat_ScreenView_KEYBOARD_BUFFER_SPACE*: float32 = 2.0'f32
  stat_ScreenView_PIXEL_DELTA_PRECISION*: float32 = 0.10000000149011612'f32
  stat_ScreenView_sRenderDebugControls*: bool
  stat_UIResolvedDef_mNull*: UIResolvedDef
  stat_AbstractScreen_mEmptyRect*: RectangleArea
  stat_CubemapBackgroundScreen_spin*: float32
  stat_GuiData_DropTicks*: float32 = 40.0'f32
  stat_GuiData_BUTTONS_TRANSPARENCY*: float32 = 0.65'f32
  stat_GuiData_GuiScale*: float32 = 3.0'f32
  stat_GuiData_InvGuiScale*: float32 = 1.0'f32 / 3.0'f32
  stat_GuiData_isDroppingItem*: bool
  stat_GuiData_postedErrors*: SortedSet[int32]
  stat_InGameLivingRoomScreen_hintShown*: bool
  stat_InGameLivingRoomScreen_alignmentReset*: bool
  stat_InGamePlayScreen_shTicks*: int32 = -1
  stat_InGamePlayScreen_stutterLastDir*: int32
  stat_InGamePlayScreen_stutterAngle*: float32
  stat_InGamePlayScreen_stutterTime*: float32
  stat_InGamePlayScreen_stutterLastTime*: float64
  stat_InGamePlayScreen_stutterTurned*: bool
  stat_InGamePlayScreen_stepSoundLastTime*: float64
  stat_InGameRealityModeScreen_mRealityModeLSR_ZOffset*: float32 = -0.699999988079071'f32
  stat_InGameRealityModeScreen_lastStickTime*: float64
  stat_InventoryScreen_NUM_ARMORBUTTONS*: int32 = 5
  stat_InventoryScreen_mItems*: seq[ItemInstance]
  stat_InventoryScreen_mFilteredItems*: array[4, seq[ItemGroup]]
  stat_Screen_lastStickChangeTime*: int32
  stat_Screen_lastStickRepeatTime*: int32
  stat_ScrollingPane_grabOffset*: float32
  stat_HoverTextRenderer_HOVERBOX_PADSIZE*: float32 = 7.0'f32
  stat_HoverTextRenderer_DEFAULT_OFFSET*: GlmVec2 = GlmVec2(x: 10'f32, y: -10'f32)
  stat_HoverTextRenderer_GAMEPAD_OFFSET*: GlmVec2 = GlmVec2(x: 10'f32, y: 0'f32)
  stat_HudVignetteRenderer_smoothedBrightness*: float32
  stat_ProgressBarRenderer_durabilityBackground*: Color = Color(r: 0'f32, g: 0'f32, b: 0'f32, a: 1'f32)
  stat_SplashTextRenderer_mSplashes*: seq[string]
template MENU*(T: typedesc[MusicManager]): untyped = stat_MusicManager_MENU
template GAME*(T: typedesc[MusicManager]): untyped = stat_MusicManager_GAME
template CREATIVE*(T: typedesc[MusicManager]): untyped = stat_MusicManager_CREATIVE
template NETHER*(T: typedesc[MusicManager]): untyped = stat_MusicManager_NETHER
template `END`*(T: typedesc[MusicManager]): untyped = stat_MusicManager_END
template ENDBOSS*(T: typedesc[MusicManager]): untyped = stat_MusicManager_ENDBOSS
template CREDITS*(T: typedesc[MusicManager]): untyped = stat_MusicManager_CREDITS
template emptyWhitelist*(T: typedesc[ClientInstance]): untyped = stat_ClientInstance_emptyWhitelist
template emptyOpsList*(T: typedesc[ClientInstance]): untyped = stat_ClientInstance_emptyOpsList
template GLIDE_STOP_DELAY*(T: typedesc[LocalPlayer]): untyped = stat_LocalPlayer_GLIDE_STOP_DELAY
template ITEM_ACTIVATION_ANIMATION_LENGTH*(T: typedesc[LocalPlayer]): untyped = stat_LocalPlayer_ITEM_ACTIVATION_ANIMATION_LENGTH
template containerErrorPosted*(T: typedesc[LocalPlayer]): untyped = stat_LocalPlayer_containerErrorPosted
template paddleForceLeft*(T: typedesc[LocalPlayer]): untyped = stat_LocalPlayer_paddleForceLeft
template paddleForceRight*(T: typedesc[LocalPlayer]): untyped = stat_LocalPlayer_paddleForceRight
template lastHmdDelta*(T: typedesc[LocalPlayer]): untyped = stat_LocalPlayer_lastHmdDelta
template INTERACTION_FREQ_MS*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_INTERACTION_FREQ_MS
template GUI_SCALE_VALUES*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_GUI_SCALE_VALUES
template hasInitedStatics*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_hasInitedStatics
template WORLD_PATH*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_WORLD_PATH
template RESOURCE_PACKS_SAVE_FILENAME*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_RESOURCE_PACKS_SAVE_FILENAME
template profilerScopeTop*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_profilerScopeTop
template emptyThirdPartyInfo*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_emptyThirdPartyInfo
template noConnectionInfo*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_noConnectionInfo
template screenshotStampCounter*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_screenshotStampCounter
template screenshotNameCounter*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_screenshotNameCounter
template localServerWhitelist*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_localServerWhitelist
template localServerOps*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_localServerOps
template localServerOpsReady*(T: typedesc[MinecraftGame]): untyped = stat_MinecraftGame_localServerOpsReady
template sEventQueue*(T: typedesc[DeviceButtons]): untyped = stat_DeviceButtons_sEventQueue
template swipeLastX*(T: typedesc[GameControllerHandler_Android]): untyped = stat_GameControllerHandler_Android_swipeLastX
template swipeLastY*(T: typedesc[GameControllerHandler_Android]): untyped = stat_GameControllerHandler_Android_swipeLastY
template swipeX*(T: typedesc[GameControllerHandler_Android]): untyped = stat_GameControllerHandler_Android_swipeX
template swipeY*(T: typedesc[GameControllerHandler_Android]): untyped = stat_GameControllerHandler_Android_swipeY
template sGamePadManager*(T: typedesc[GameControllerManager]): untyped = stat_GameControllerManager_sGamePadManager
template sMotionControllerManager*(T: typedesc[GameControllerManager]): untyped = stat_GameControllerManager_sMotionControllerManager
template index*(T: typedesc[Keyboard]): untyped = stat_Keyboard_index
template textIndex*(T: typedesc[Keyboard]): untyped = stat_Keyboard_textIndex
template caretLocationIndex*(T: typedesc[Keyboard]): untyped = stat_Keyboard_caretLocationIndex
template lastTextId*(T: typedesc[Keyboard]): untyped = stat_Keyboard_lastTextId
template states*(T: typedesc[Keyboard]): untyped = stat_Keyboard_states
template inputs*(T: typedesc[Keyboard]): untyped = stat_Keyboard_inputs
template inputText*(T: typedesc[Keyboard]): untyped = stat_Keyboard_inputText
template inputCaretLocation*(T: typedesc[Keyboard]): untyped = stat_Keyboard_inputCaretLocation
template keyNames*(T: typedesc[Keyboard]): untyped = stat_Keyboard_keyNames
template DIRECTION_X_THRESHOLD*(T: typedesc[MenuGamePad]): untyped = stat_MenuGamePad_DIRECTION_X_THRESHOLD
template DIRECTION_Y_THRESHOLD*(T: typedesc[MenuGamePad]): untyped = stat_MenuGamePad_DIRECTION_Y_THRESHOLD
template mStickValuesX*(T: typedesc[MenuGamePad]): untyped = stat_MenuGamePad_mStickValuesX
template mStickValuesY*(T: typedesc[MenuGamePad]): untyped = stat_MenuGamePad_mStickValuesY
template mIsTouchedValues*(T: typedesc[MenuGamePad]): untyped = stat_MenuGamePad_mIsTouchedValues
template mX*(T: typedesc[MenuPointer]): untyped = stat_MenuPointer_mX
template mY*(T: typedesc[MenuPointer]): untyped = stat_MenuPointer_mY
template mPressed*(T: typedesc[MenuPointer]): untyped = stat_MenuPointer_mPressed
template instance*(T: typedesc[Mouse]): untyped = stat_Mouse_instance
template index*(T: typedesc[Multitouch]): untyped = stat_Multitouch_index
template activePointerList*(T: typedesc[Multitouch]): untyped = stat_Multitouch_activePointerList
template activePointerThisUpdateList*(T: typedesc[Multitouch]): untyped = stat_Multitouch_activePointerThisUpdateList
template activePointerCount*(T: typedesc[Multitouch]): untyped = stat_Multitouch_activePointerCount
template activePointerThisUpdateCount*(T: typedesc[Multitouch]): untyped = stat_Multitouch_activePointerThisUpdateCount
template wasPressed*(T: typedesc[Multitouch]): untyped = stat_Multitouch_wasPressed
template wasReleased*(T: typedesc[Multitouch]): untyped = stat_Multitouch_wasReleased
template wasEdgeTouch*(T: typedesc[Multitouch]): untyped = stat_Multitouch_wasEdgeTouch
template wasPressedThisUpdate*(T: typedesc[Multitouch]): untyped = stat_Multitouch_wasPressedThisUpdate
template wasReleasedThisUpdate*(T: typedesc[Multitouch]): untyped = stat_Multitouch_wasReleasedThisUpdate
template pointers*(T: typedesc[Multitouch]): untyped = stat_Multitouch_pointers
template inputs*(T: typedesc[Multitouch]): untyped = stat_Multitouch_inputs
template mPropertyFilePath*(T: typedesc[Options]): untyped = stat_Options_mPropertyFilePath
template not_available*(T: typedesc[Options]): untyped = stat_Options_not_available
template do_not_save*(T: typedesc[Options]): untyped = stat_Options_do_not_save
template mOptions*(T: typedesc[Options]): untyped = stat_Options_mOptions
template mGamePadRemappings*(T: typedesc[Options]): untyped = stat_Options_mGamePadRemappings
template mTouchRemapping*(T: typedesc[Options]): untyped = stat_Options_mTouchRemapping
template mMotionControllerRemapping*(T: typedesc[Options]): untyped = stat_Options_mMotionControllerRemapping
template mKeyboardRemapping*(T: typedesc[Options]): untyped = stat_Options_mKeyboardRemapping
template realmsEndpoint*(T: typedesc[Options]): untyped = stat_Options_realmsEndpoint
template realmsEndpointPayment*(T: typedesc[Options]): untyped = stat_Options_realmsEndpointPayment
template xboxLiveSandbox*(T: typedesc[Options]): untyped = stat_Options_xboxLiveSandbox
template sVoiceDevice*(T: typedesc[GGVDeviceManager]): untyped = stat_GGVDeviceManager_sVoiceDevice
template sGGDevices*(T: typedesc[GGVDeviceManager]): untyped = stat_GGVDeviceManager_sGGDevices
template uniquePathSeed*(T: typedesc[McFile]): untyped = stat_McFile_uniquePathSeed
template localtimeBuffer*(T: typedesc[McFile]): untyped = stat_McFile_localtimeBuffer
template TEMP_DIR*(T: typedesc[FilePathManager]): untyped = stat_FilePathManager_TEMP_DIR
template HOME_DIR*(T: typedesc[FilePathManager]): untyped = stat_FilePathManager_HOME_DIR
template WORLDS_DIR*(T: typedesc[FilePathManager]): untyped = stat_FilePathManager_WORLDS_DIR
template REALM_WORLDS_DIR*(T: typedesc[FilePathManager]): untyped = stat_FilePathManager_REALM_WORLDS_DIR
template RESOURCE_PACKS_DIR*(T: typedesc[FilePathManager]): untyped = stat_FilePathManager_RESOURCE_PACKS_DIR
template ARCHIVE_DIR*(T: typedesc[FilePathManager]): untyped = stat_FilePathManager_ARCHIVE_DIR
template jhead*(T: typedesc[JpegData]): untyped = stat_JpegData_jhead
template NullString*(T: typedesc[Tag]): untyped = stat_Tag_NullString
template TEMPLATE_PATH*(T: typedesc[ExternalContentManager]): untyped = stat_ExternalContentManager_TEMPLATE_PATH
template BOUNDARY*(T: typedesc[FileUploadManager]): untyped = stat_FileUploadManager_BOUNDARY
template mResourceInitLockPath*(T: typedesc[GlobalResourcesCrashRecovery]): untyped = stat_GlobalResourcesCrashRecovery_mResourceInitLockPath
template mMenuLoadLockPath*(T: typedesc[GlobalResourcesCrashRecovery]): untyped = stat_GlobalResourcesCrashRecovery_mMenuLoadLockPath
template mGlobalResourcesFilePath*(T: typedesc[GlobalResourcesCrashRecovery]): untyped = stat_GlobalResourcesCrashRecovery_mGlobalResourcesFilePath
template PACK_IMPORT_LOCK_FILE*(T: typedesc[PackAccessStrategy]): untyped = stat_PackAccessStrategy_PACK_IMPORT_LOCK_FILE
template sEventErrorMessages*(T: typedesc[PackDiscoveryError]): untyped = stat_PackDiscoveryError_sEventErrorMessages
template sLocErrorMessages*(T: typedesc[PackDiscoveryError]): untyped = stat_PackDiscoveryError_sLocErrorMessages
template DEFAULT_MANIFEST_VERSION*(T: typedesc[PackManifestFactory]): untyped = stat_PackManifestFactory_DEFAULT_MANIFEST_VERSION
template CURRENT_MANIFEST_VERSION*(T: typedesc[PackManifestFactory]): untyped = stat_PackManifestFactory_CURRENT_MANIFEST_VERSION
template mContentKeys*(T: typedesc[PackManifestFactory]): untyped = stat_PackManifestFactory_mContentKeys
template MANIFEST_PATH*(T: typedesc[PackManifestFactory]): untyped = stat_PackManifestFactory_MANIFEST_PATH
template MANIFEST_PATH_OLD*(T: typedesc[PackManifestFactory]): untyped = stat_PackManifestFactory_MANIFEST_PATH_OLD
template MANIFEST_PATH_OLD_BACKUP*(T: typedesc[PackManifestFactory]): untyped = stat_PackManifestFactory_MANIFEST_PATH_OLD_BACKUP
template MANIFEST_LOG_PATH*(T: typedesc[PackManifestFactory]): untyped = stat_PackManifestFactory_MANIFEST_LOG_PATH
template MANIFEST_PACK_UUID_UPGRADE_SALT*(T: typedesc[PackManifestFactory]): untyped = stat_PackManifestFactory_MANIFEST_PACK_UUID_UPGRADE_SALT
template packTypeNames*(T: typedesc[PackManifestFactory]): untyped = stat_PackManifestFactory_packTypeNames
template mLoaders*(T: typedesc[Resource]): untyped = stat_Resource_mLoaders
template sResourceTypeNames*(T: typedesc[ResourceInformation]): untyped = stat_ResourceInformation_sResourceTypeNames
template RESOURCE_PACK_ICON_PATH*(T: typedesc[ResourcePack]): untyped = stat_ResourcePack_RESOURCE_PACK_ICON_PATH
template TEXTURES_LIST_PATH*(T: typedesc[ResourcePack]): untyped = stat_ResourcePack_TEXTURES_LIST_PATH
template RESOURCE_PACKS_PATH*(T: typedesc[ResourcePackRepository]): untyped = stat_ResourcePackRepository_RESOURCE_PACKS_PATH
template BEHAVIOR_PACK_PATH*(T: typedesc[ResourcePackRepository]): untyped = stat_ResourcePackRepository_BEHAVIOR_PACK_PATH
template SKIN_PACKS_PATH*(T: typedesc[ResourcePackRepository]): untyped = stat_ResourcePackRepository_SKIN_PACKS_PATH
template TEMPLATE_PACK_PATH*(T: typedesc[ResourcePackRepository]): untyped = stat_ResourcePackRepository_TEMPLATE_PACK_PATH
template RESOURCE_PACK_DOWNLOAD_CACHE_PATH*(T: typedesc[ResourcePackRepository]): untyped = stat_ResourcePackRepository_RESOURCE_PACK_DOWNLOAD_CACHE_PATH
template KNOWN_VALID_PACKS_FILE_NAME*(T: typedesc[ResourcePackRepository]): untyped = stat_ResourcePackRepository_KNOWN_VALID_PACKS_FILE_NAME
template KNOWN_INVALID_PACKS_FILE_NAME*(T: typedesc[ResourcePackRepository]): untyped = stat_ResourcePackRepository_KNOWN_INVALID_PACKS_FILE_NAME
template EXPECTED_EXTENSIONS*(T: typedesc[ResourcePackRepository]): untyped = stat_ResourcePackRepository_EXPECTED_EXTENSIONS
template SKIN_PACKS_PATH*(T: typedesc[SkinRepository]): untyped = stat_SkinRepository_SKIN_PACKS_PATH
template GEOMETRY_CUSTOM*(T: typedesc[SkinRepository]): untyped = stat_SkinRepository_GEOMETRY_CUSTOM
template GEOMETRY_CUSTOM_SLIM*(T: typedesc[SkinRepository]): untyped = stat_SkinRepository_GEOMETRY_CUSTOM_SLIM
template READ_BUFFER_SIZE*(T: typedesc[StreamFileDownloader]): untyped = stat_StreamFileDownloader_READ_BUFFER_SIZE
template sLocErrorMessages*(T: typedesc[UIPackError]): untyped = stat_UIPackError_sLocErrorMessages
template sEventErrorMessages*(T: typedesc[UIPackError]): untyped = stat_UIPackError_sEventErrorMessages
template operationNames*(T: typedesc[UIResourcePackMergeStrategy]): untyped = stat_UIResourcePackMergeStrategy_operationNames
template CHUNK_UPLOAD_SIZE*(T: typedesc[WorldFileUploadManager]): untyped = stat_WorldFileUploadManager_CHUNK_UPLOAD_SIZE
template EMPTY*(T: typedesc[AABB]): untyped = stat_AABB_EMPTY
template FRAME_MISS_TOLERANCE*(T: typedesc[BackgroundWorker]): untyped = stat_BackgroundWorker_FRAME_MISS_TOLERANCE
template gLocalWorkerMapMutex*(T: typedesc[BackgroundWorker]): untyped = stat_BackgroundWorker_gLocalWorkerMapMutex
template gLocalWorkerMap*(T: typedesc[BackgroundWorker]): untyped = stat_BackgroundWorker_gLocalWorkerMap
template MIN*(T: typedesc[BlockPos]): untyped = stat_BlockPos_MIN
template MAX*(T: typedesc[BlockPos]): untyped = stat_BlockPos_MAX
template ONE*(T: typedesc[BlockPos]): untyped = stat_BlockPos_ONE
template ZERO*(T: typedesc[BlockPos]): untyped = stat_BlockPos_ZERO
template MAX*(T: typedesc[Brightness]): untyped = stat_Brightness_MAX
template MIN*(T: typedesc[Brightness]): untyped = stat_Brightness_MIN
template INVALID*(T: typedesc[Brightness]): untyped = stat_Brightness_INVALID
template INVALID*(T: typedesc[ChunkPos]): untyped = stat_ChunkPos_INVALID
template WHITE*(T: typedesc[Color]): untyped = stat_Color_WHITE
template GREY*(T: typedesc[Color]): untyped = stat_Color_GREY
template BLACK*(T: typedesc[Color]): untyped = stat_Color_BLACK
template RED*(T: typedesc[Color]): untyped = stat_Color_RED
template GREEN*(T: typedesc[Color]): untyped = stat_Color_GREEN
template BLUE*(T: typedesc[Color]): untyped = stat_Color_BLUE
template YELLOW*(T: typedesc[Color]): untyped = stat_Color_YELLOW
template ORANGE*(T: typedesc[Color]): untyped = stat_Color_ORANGE
template PURPLE*(T: typedesc[Color]): untyped = stat_Color_PURPLE
template CYAN*(T: typedesc[Color]): untyped = stat_Color_CYAN
template `NIL`*(T: typedesc[Color]): untyped = stat_Color_NIL
template SHADE_DOWN*(T: typedesc[Color]): untyped = stat_Color_SHADE_DOWN
template SHADE_UP*(T: typedesc[Color]): untyped = stat_Color_SHADE_UP
template SHADE_NORTH_SOUTH*(T: typedesc[Color]): untyped = stat_Color_SHADE_NORTH_SOUTH
template SHADE_WEST_EAST*(T: typedesc[Color]): untyped = stat_Color_SHADE_WEST_EAST
template ESCAPE*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_ESCAPE
template BLACK*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_BLACK
template DARK_BLUE*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_DARK_BLUE
template DARK_GREEN*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_DARK_GREEN
template DARK_AQUA*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_DARK_AQUA
template DARK_RED*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_DARK_RED
template DARK_PURPLE*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_DARK_PURPLE
template GOLD*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_GOLD
template GRAY*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_GRAY
template DARK_GRAY*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_DARK_GRAY
template BLUE*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_BLUE
template GREEN*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_GREEN
template AQUA*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_AQUA
template RED*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_RED
template LIGHT_PURPLE*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_LIGHT_PURPLE
template YELLOW*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_YELLOW
template WHITE*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_WHITE
template OBFUSCATED*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_OBFUSCATED
template BOLD*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_BOLD
template ITALIC*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_ITALIC
template RESET*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_RESET
template COLORS*(T: typedesc[ColorFormat]): untyped = stat_ColorFormat_COLORS
template priorityFilter*(T: typedesc[DebugLog]): untyped = stat_DebugLog_priorityFilter
template areaFilter*(T: typedesc[DebugLog]): untyped = stat_DebugLog_areaFilter
template logFileName*(T: typedesc[DebugLog]): untyped = stat_DebugLog_logFileName
template logFile*(T: typedesc[DebugLog]): untyped = stat_DebugLog_logFile
template flushImmediate*(T: typedesc[DebugLog]): untyped = stat_DebugLog_flushImmediate
template timestamp*(T: typedesc[DebugLog]): untyped = stat_DebugLog_timestamp
template trace*(T: typedesc[DebugLog]): untyped = stat_DebugLog_trace
template append*(T: typedesc[DebugLog]): untyped = stat_DebugLog_append
template areaFilterMap*(T: typedesc[DebugLog]): untyped = stat_DebugLog_areaFilterMap
template priorityFilterMap*(T: typedesc[DebugLog]): untyped = stat_DebugLog_priorityFilterMap
template DIRECTION_FACING*(T: typedesc[Direction]): untyped = stat_Direction_DIRECTION_FACING
template FACING_DIRECTION*(T: typedesc[Direction]): untyped = stat_Direction_FACING_DIRECTION
template DIRECTION_OPPOSITE*(T: typedesc[Direction]): untyped = stat_Direction_DIRECTION_OPPOSITE
template DIRECTION_CLOCKWISE*(T: typedesc[Direction]): untyped = stat_Direction_DIRECTION_CLOCKWISE
template DIRECTION_COUNTER_CLOCKWISE*(T: typedesc[Direction]): untyped = stat_Direction_DIRECTION_COUNTER_CLOCKWISE
template RELATIVE_DIRECTION_FACING*(T: typedesc[Direction]): untyped = stat_Direction_RELATIVE_DIRECTION_FACING
template STEP_X*(T: typedesc[Direction]): untyped = stat_Direction_STEP_X
template STEP_Z*(T: typedesc[Direction]): untyped = stat_Direction_STEP_Z
template mEasingFuncs*(T: typedesc[Easing]): untyped = stat_Easing_mEasingFuncs
template OPPOSITE_FACING*(T: typedesc[Facing]): untyped = stat_Facing_OPPOSITE_FACING
template STEP_X*(T: typedesc[Facing]): untyped = stat_Facing_STEP_X
template STEP_Y*(T: typedesc[Facing]): untyped = stat_Facing_STEP_Y
template STEP_Z*(T: typedesc[Facing]): untyped = stat_Facing_STEP_Z
template DIRECTIONS*(T: typedesc[Facing]): untyped = stat_Facing_DIRECTIONS
template BY2DDATA*(T: typedesc[Facing]): untyped = stat_Facing_BY2DDATA
template ALL_FACES*(T: typedesc[Facing]): untyped = stat_Facing_ALL_FACES
template ALL_EXCEPT*(T: typedesc[Facing]): untyped = stat_Facing_ALL_EXCEPT
template ALL_EXCEPT_AXIS_Y*(T: typedesc[Facing]): untyped = stat_Facing_ALL_EXCEPT_AXIS_Y
template dIRECTION*(T: typedesc[Facing]): untyped = stat_Facing_DIRECTION
template NORMAL*(T: typedesc[Facing]): untyped = stat_Facing_NORMAL
template HORIZONTAL*(T: typedesc[FacingPlane]): untyped = stat_FacingPlane_HORIZONTAL
template mFrustum*(T: typedesc[Frustum]): untyped = stat_Frustum_mFrustum
template once_control*(T: typedesc[GUIDGenerator]): untyped = stat_GUIDGenerator_once_control
template mLanguageSupportsHypenSplitting*(T: typedesc[I18n]): untyped = stat_I18n_mLanguageSupportsHypenSplitting
template mCurrentLanguage*(T: typedesc[I18n]): untyped = stat_I18n_mCurrentLanguage
template mCurrentPackMetaLanguage*(T: typedesc[I18n]): untyped = stat_I18n_mCurrentPackMetaLanguage
template mSkinRepository*(T: typedesc[I18n]): untyped = stat_I18n_mSkinRepository
template mResourcePackManager*(T: typedesc[I18n]): untyped = stat_I18n_mResourcePackManager
template mLanguages*(T: typedesc[I18n]): untyped = stat_I18n_mLanguages
template mLanguageCodes*(T: typedesc[I18n]): untyped = stat_I18n_mLanguageCodes
template mLanguageNames*(T: typedesc[I18n]): untyped = stat_I18n_mLanguageNames
template mAdditionalTranslationsBackup*(T: typedesc[I18n]): untyped = stat_I18n_mAdditionalTranslationsBackup
template mPackKeywordLanguages*(T: typedesc[I18n]): untyped = stat_I18n_mPackKeywordLanguages
template mPackReservedKeys*(T: typedesc[I18n]): untyped = stat_I18n_mPackReservedKeys
template mFormatDictionary*(T: typedesc[I18n]): untyped = stat_I18n_mFormatDictionary
template crashLogWriter*(T: typedesc[Logger]): untyped = stat_Logger_crashLogWriter
template crashLogWriterReady*(T: typedesc[Logger]): untyped = stat_Logger_crashLogWriterReady
template PI*(T: typedesc[Math]): untyped = stat_Math_PI
template TAU*(T: typedesc[Math]): untyped = stat_Math_TAU
template DEGRAD*(T: typedesc[Math]): untyped = stat_Math_DEGRAD
template RADDEG*(T: typedesc[Math]): untyped = stat_Math_RADDEG
template mSinScale*(T: typedesc[Math]): untyped = stat_Math_mSinScale
template fastRandom*(T: typedesc[Math]): untyped = stat_Math_fastRandom
template fastRandom2*(T: typedesc[Math]): untyped = stat_Math_fastRandom2
template fastRandom3*(T: typedesc[Math]): untyped = stat_Math_fastRandom3
template fastRandom4*(T: typedesc[Math]): untyped = stat_Math_fastRandom4
template mRandom*(T: typedesc[Math]): untyped = stat_Math_mRandom
template mSin*(T: typedesc[Math]): untyped = stat_Math_mSin
template IDENTITY*(T: typedesc[Matrix]): untyped = stat_Matrix_IDENTITY
template camera*(T: typedesc[MatrixStack]): untyped = stat_MatrixStack_camera
template root*(T: typedesc[MemoryTracker]): untyped = stat_MemoryTracker_root
template instance*(T: typedesc[NullLogger]): untyped = stat_NullLogger_instance
template MultiplyDeBruijnBitPosition*(T: typedesc[PerfTimer]): untyped = stat_PerfTimer_MultiplyDeBruijnBitPosition
template mPath*(T: typedesc[PerfTimer]): untyped = stat_PerfTimer_mPath
template test*(T: typedesc[PerfTimer]): untyped = stat_PerfTimer_test
template mEnabled*(T: typedesc[PerfTimer]): untyped = stat_PerfTimer_mEnabled
template gProfilerLiteInstance*(T: typedesc[ProfilerLite]): untyped = stat_ProfilerLite_gProfilerLiteInstance
template scopeNames*(T: typedesc[ProfilerLite]): untyped = stat_ProfilerLite_scopeNames
template genrand_int32*(T: typedesc[Random]): untyped = stat_Random_genrand_int32
template random*(T: typedesc[Random]): untyped = stat_Random_Random
template MAX_FRAMES_BEFORE_STARVING*(T: typedesc[Scheduler]): untyped = stat_Scheduler_MAX_FRAMES_BEFORE_STARVING
template MAX_FRAMES_BEFORE_NORMAL*(T: typedesc[Scheduler]): untyped = stat_Scheduler_MAX_FRAMES_BEFORE_NORMAL
template AVERAGE_TASK_TOLERANCE*(T: typedesc[Scheduler]): untyped = stat_Scheduler_AVERAGE_TASK_TOLERANCE
template mInstance*(T: typedesc[Scheduler]): untyped = stat_Scheduler_mInstance
template MajorVersion*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_MajorVersion
template MinorVersion*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_MinorVersion
template PatchVersion*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_PatchVersion
template RevisionVersion*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_RevisionVersion
template IsBeta*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_IsBeta
template NetworkProtocolVersion*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_NetworkProtocolVersion
template AutomationProtocolVersion*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_AutomationProtocolVersion
template CompanionAppProtocolVersion*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_CompanionAppProtocolVersion
template MaxChatLength*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_MaxChatLength
template LevelDBCompressorID*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_LevelDBCompressorID
template CurrentStorageVersion*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_CurrentStorageVersion
template CurrentLevelChunkFormat*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_CurrentLevelChunkFormat
template CurrentSubLevelChunkFormat*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_CurrentSubLevelChunkFormat
template NetworkDefaultGamePort*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_NetworkDefaultGamePort
template NetworkDefaultGamePortv6*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_NetworkDefaultGamePortv6
template NetworkDefaultMaxConnections*(T: typedesc[SharedConstants]): untyped = stat_SharedConstants_NetworkDefaultMaxConnections
template GRAD3*(T: typedesc[SimplexNoise]): untyped = stat_SimplexNoise_GRAD3
template SQRT3*(T: typedesc[SimplexNoise]): untyped = stat_SimplexNoise_SQRT3
template F2*(T: typedesc[SimplexNoise]): untyped = stat_SimplexNoise_F2
template G2*(T: typedesc[SimplexNoise]): untyped = stat_SimplexNoise_G2
template DISK*(T: typedesc[TaskGroup]): untyped = stat_TaskGroup_DISK
template MAX*(T: typedesc[Tick]): untyped = stat_Tick_MAX
template EMPTY_STRING*(T: typedesc[Util]): untyped = stat_Util_EMPTY_STRING
template NEW_LINE*(T: typedesc[Util]): untyped = stat_Util_NEW_LINE
template EMPTY_GUID*(T: typedesc[Util]): untyped = stat_Util_EMPTY_GUID
template ZERO*(T: typedesc[Vec2]): untyped = stat_Vec2_ZERO
template ONE*(T: typedesc[Vec2]): untyped = stat_Vec2_ONE
template UNIT_X*(T: typedesc[Vec2]): untyped = stat_Vec2_UNIT_X
template NEG_UNIT_X*(T: typedesc[Vec2]): untyped = stat_Vec2_NEG_UNIT_X
template UNIT_Y*(T: typedesc[Vec2]): untyped = stat_Vec2_UNIT_Y
template NEG_UNIT_Y*(T: typedesc[Vec2]): untyped = stat_Vec2_NEG_UNIT_Y
template MAX*(T: typedesc[Vec2]): untyped = stat_Vec2_MAX
template MIN*(T: typedesc[Vec2]): untyped = stat_Vec2_MIN
template ZERO*(T: typedesc[Vec3]): untyped = stat_Vec3_ZERO
template ONE*(T: typedesc[Vec3]): untyped = stat_Vec3_ONE
template UNIT_X*(T: typedesc[Vec3]): untyped = stat_Vec3_UNIT_X
template NEG_UNIT_X*(T: typedesc[Vec3]): untyped = stat_Vec3_NEG_UNIT_X
template UNIT_Y*(T: typedesc[Vec3]): untyped = stat_Vec3_UNIT_Y
template NEG_UNIT_Y*(T: typedesc[Vec3]): untyped = stat_Vec3_NEG_UNIT_Y
template UNIT_Z*(T: typedesc[Vec3]): untyped = stat_Vec3_UNIT_Z
template NEG_UNIT_Z*(T: typedesc[Vec3]): untyped = stat_Vec3_NEG_UNIT_Z
template MAX*(T: typedesc[Vec3]): untyped = stat_Vec3_MAX
template MIN*(T: typedesc[Vec3]): untyped = stat_Vec3_MIN
template MAIN_THREAD*(T: typedesc[WorkerPool]): untyped = stat_WorkerPool_MAIN_THREAD
template ASYNC*(T: typedesc[WorkerPool]): untyped = stat_WorkerPool_ASYNC
template DISK*(T: typedesc[WorkerPool]): untyped = stat_WorkerPool_DISK
template NETWORK*(T: typedesc[WorkerPool]): untyped = stat_WorkerPool_NETWORK
template sBaseYMax*(T: typedesc[AgentLookControl]): untyped = stat_AgentLookControl_sBaseYMax
template MAX_CLAMP_ANGLE*(T: typedesc[BodyControl]): untyped = stat_BodyControl_MAX_CLAMP_ANGLE
template CHARGE_RECOVERY_TIME*(T: typedesc[DragonChargePlayerGoal]): untyped = stat_DragonChargePlayerGoal_CHARGE_RECOVERY_TIME
template SITTING_CHARGE_VIEW_RANGE*(T: typedesc[DragonChargePlayerGoal]): untyped = stat_DragonChargePlayerGoal_SITTING_CHARGE_VIEW_RANGE
template ROAR_DURATION*(T: typedesc[DragonFlamingGoal]): untyped = stat_DragonFlamingGoal_ROAR_DURATION
template FLAME_DURATION*(T: typedesc[DragonFlamingGoal]): untyped = stat_DragonFlamingGoal_FLAME_DURATION
template SITTING_FLAME_ATTACK_COUNT*(T: typedesc[DragonFlamingGoal]): untyped = stat_DragonFlamingGoal_SITTING_FLAME_ATTACK_COUNT
template WARMUP_TIME*(T: typedesc[DragonFlamingGoal]): untyped = stat_DragonFlamingGoal_WARMUP_TIME
template SITTING_SCANNING_IDLE_TICKS*(T: typedesc[DragonScanningGoal]): untyped = stat_DragonScanningGoal_SITTING_SCANNING_IDLE_TICKS
template SITTING_ATTACK_VIEW_RANGE*(T: typedesc[DragonScanningGoal]): untyped = stat_DragonScanningGoal_SITTING_ATTACK_VIEW_RANGE
template SITTING_CHARGE_VIEW_RANGE*(T: typedesc[DragonScanningGoal]): untyped = stat_DragonScanningGoal_SITTING_CHARGE_VIEW_RANGE
template FIREBALL_CHARGE_AMOUNT*(T: typedesc[DragonStrafePlayerGoal]): untyped = stat_DragonStrafePlayerGoal_FIREBALL_CHARGE_AMOUNT
template MIN_SPEED*(T: typedesc[MoveControl]): untyped = stat_MoveControl_MIN_SPEED
template MIN_SPEED_SQR*(T: typedesc[MoveControl]): untyped = stat_MoveControl_MIN_SPEED_SQR
template DEBUG_DRAWING*(T: typedesc[Village]): untyped = stat_Village_DEBUG_DRAWING
template MAX_DOOR_DIST*(T: typedesc[Villages]): untyped = stat_Villages_MAX_DOOR_DIST
template VILLAGE_FILE_ID*(T: typedesc[Villages]): untyped = stat_Villages_VILLAGE_FILE_ID
template NONE*(T: typedesc[BehaviorTreeDefinitionPtr]): untyped = stat_BehaviorTreeDefinitionPtr_NONE
template effectList*(T: typedesc[BeaconBlockEntity]): untyped = stat_BeaconBlockEntity_effectList
template tierEffectList*(T: typedesc[BeaconBlockEntity]): untyped = stat_BeaconBlockEntity_tierEffectList
template idClassMap*(T: typedesc[BlockEntity]): untyped = stat_BlockEntity_idClassMap
template classIdMap*(T: typedesc[BlockEntity]): untyped = stat_BlockEntity_classIdMap
template runningIdImpl*(T: typedesc[BlockEntity]): untyped = stat_BlockEntity_runningIdImpl
template WATER_COLOR*(T: typedesc[CauldronBlockEntity]): untyped = stat_CauldronBlockEntity_WATER_COLOR
template ITEMS_SIZE*(T: typedesc[ChestBlockEntity]): untyped = stat_ChestBlockEntity_ITEMS_SIZE
template ITEMS_SIZE*(T: typedesc[EnderChestBlockEntity]): untyped = stat_EnderChestBlockEntity_ITEMS_SIZE
template SPAWN_TIME*(T: typedesc[EndGatewayBlockEntity]): untyped = stat_EndGatewayBlockEntity_SPAWN_TIME
template COOLDOWN_TIME*(T: typedesc[EndGatewayBlockEntity]): untyped = stat_EndGatewayBlockEntity_COOLDOWN_TIME
template EVENT_COOLDOWN*(T: typedesc[EndGatewayBlockEntity]): untyped = stat_EndGatewayBlockEntity_EVENT_COOLDOWN
template ARM_ANIMATION_SPEED*(T: typedesc[PistonBlockEntity]): untyped = stat_PistonBlockEntity_ARM_ANIMATION_SPEED
template ITEMS_SIZE*(T: typedesc[ShulkerBoxBlockEntity]): untyped = stat_ShulkerBoxBlockEntity_ITEMS_SIZE
template DEFAULT_STRUCTURE_TYPE*(T: typedesc[StructureBlockEntity]): untyped = stat_StructureBlockEntity_DEFAULT_STRUCTURE_TYPE
template SCAN_CORNER_BLOCKS_RANGE*(T: typedesc[StructureBlockEntity]): untyped = stat_StructureBlockEntity_SCAN_CORNER_BLOCKS_RANGE
template STRUCTURE_ASSET_FILE_PREFIX*(T: typedesc[StructureBlockEntity]): untyped = stat_StructureBlockEntity_STRUCTURE_ASSET_FILE_PREFIX
template STRUCTURE_FILE_PREFIX*(T: typedesc[StructureBlockEntity]): untyped = stat_StructureBlockEntity_STRUCTURE_FILE_PREFIX
template STRUCTURE_FILE_POSTFIX*(T: typedesc[StructureBlockEntity]): untyped = stat_StructureBlockEntity_STRUCTURE_FILE_POSTFIX
template DEFAULT_STRUCTURE_SIZE*(T: typedesc[StructureBlockEntity]): untyped = stat_StructureBlockEntity_DEFAULT_STRUCTURE_SIZE
template DEFAULT_STRUCTURE_OFFSET*(T: typedesc[StructureBlockEntity]): untyped = stat_StructureBlockEntity_DEFAULT_STRUCTURE_OFFSET
template MIN_STRUCTURE_SIZE*(T: typedesc[StructureBlockEntity]): untyped = stat_StructureBlockEntity_MIN_STRUCTURE_SIZE
template MAX_STRUCTURE_SIZE*(T: typedesc[StructureBlockEntity]): untyped = stat_StructureBlockEntity_MAX_STRUCTURE_SIZE
template MIN_STRUCTURE_OFFSET*(T: typedesc[StructureBlockEntity]): untyped = stat_StructureBlockEntity_MIN_STRUCTURE_OFFSET
template MAX_STRUCTURE_OFFSET*(T: typedesc[StructureBlockEntity]): untyped = stat_StructureBlockEntity_MAX_STRUCTURE_OFFSET
template DIR_FLAT_Z*(T: typedesc[BaseRailBlock]): untyped = stat_BaseRailBlock_DIR_FLAT_Z
template DIR_FLAT_X*(T: typedesc[BaseRailBlock]): untyped = stat_BaseRailBlock_DIR_FLAT_X
template HEAD_DIRECTION_OFFSETS*(T: typedesc[BedBlock]): untyped = stat_BedBlock_HEAD_DIRECTION_OFFSETS
template HEAD_PIECE_DATA*(T: typedesc[BedBlock]): untyped = stat_BedBlock_HEAD_PIECE_DATA
template OCCUPIED_DATA*(T: typedesc[BedBlock]): untyped = stat_BedBlock_OCCUPIED_DATA
template messagePrefix*(T: typedesc[BedBlock]): untyped = stat_BedBlock_messagePrefix
template mPushesOutItems*(T: typedesc[Block]): untyped = stat_Block_mPushesOutItems
template BLOCK_DESCRIPTION_PREFIX*(T: typedesc[Block]): untyped = stat_Block_BLOCK_DESCRIPTION_PREFIX
template mBlocks*(T: typedesc[Block]): untyped = stat_Block_mBlocks
template mOwnedBlocks*(T: typedesc[Block]): untyped = stat_Block_mOwnedBlocks
template mBlockLookupMap*(T: typedesc[Block]): untyped = stat_Block_mBlockLookupMap
template mLightBlock*(T: typedesc[Block]): untyped = stat_Block_mLightBlock
template mLightEmission*(T: typedesc[Block]): untyped = stat_Block_mLightEmission
template mSolid*(T: typedesc[Block]): untyped = stat_Block_mSolid
template mTranslucency*(T: typedesc[Block]): untyped = stat_Block_mTranslucency
template mShouldTick*(T: typedesc[Block]): untyped = stat_Block_mShouldTick
template mAir*(T: typedesc[Block]): untyped = stat_Block_mAir
template mStone*(T: typedesc[Block]): untyped = stat_Block_mStone
template mGrass*(T: typedesc[Block]): untyped = stat_Block_mGrass
template mDirt*(T: typedesc[Block]): untyped = stat_Block_mDirt
template mCobblestone*(T: typedesc[Block]): untyped = stat_Block_mCobblestone
template mWoodPlanks*(T: typedesc[Block]): untyped = stat_Block_mWoodPlanks
template mSapling*(T: typedesc[Block]): untyped = stat_Block_mSapling
template mBedrock*(T: typedesc[Block]): untyped = stat_Block_mBedrock
template mFlowingWater*(T: typedesc[Block]): untyped = stat_Block_mFlowingWater
template mStillWater*(T: typedesc[Block]): untyped = stat_Block_mStillWater
template mFlowingLava*(T: typedesc[Block]): untyped = stat_Block_mFlowingLava
template mStillLava*(T: typedesc[Block]): untyped = stat_Block_mStillLava
template mSand*(T: typedesc[Block]): untyped = stat_Block_mSand
template mGravel*(T: typedesc[Block]): untyped = stat_Block_mGravel
template mGoldOre*(T: typedesc[Block]): untyped = stat_Block_mGoldOre
template mIronOre*(T: typedesc[Block]): untyped = stat_Block_mIronOre
template mCoalOre*(T: typedesc[Block]): untyped = stat_Block_mCoalOre
template mLog*(T: typedesc[Block]): untyped = stat_Block_mLog
template mLeaves*(T: typedesc[Block]): untyped = stat_Block_mLeaves
template mBorder*(T: typedesc[Block]): untyped = stat_Block_mBorder
template mAllow*(T: typedesc[Block]): untyped = stat_Block_mAllow
template mDeny*(T: typedesc[Block]): untyped = stat_Block_mDeny
template mSponge*(T: typedesc[Block]): untyped = stat_Block_mSponge
template mGlass*(T: typedesc[Block]): untyped = stat_Block_mGlass
template mLapisOre*(T: typedesc[Block]): untyped = stat_Block_mLapisOre
template mLapisBlock*(T: typedesc[Block]): untyped = stat_Block_mLapisBlock
template mDispenser*(T: typedesc[Block]): untyped = stat_Block_mDispenser
template mSandStone*(T: typedesc[Block]): untyped = stat_Block_mSandStone
template mNote*(T: typedesc[Block]): untyped = stat_Block_mNote
template mBed*(T: typedesc[Block]): untyped = stat_Block_mBed
template mGoldenRail*(T: typedesc[Block]): untyped = stat_Block_mGoldenRail
template mDetectorRail*(T: typedesc[Block]): untyped = stat_Block_mDetectorRail
template mWeb*(T: typedesc[Block]): untyped = stat_Block_mWeb
template mTallgrass*(T: typedesc[Block]): untyped = stat_Block_mTallgrass
template mDeadBush*(T: typedesc[Block]): untyped = stat_Block_mDeadBush
template mPiston*(T: typedesc[Block]): untyped = stat_Block_mPiston
template mStickyPiston*(T: typedesc[Block]): untyped = stat_Block_mStickyPiston
template mPistonArm*(T: typedesc[Block]): untyped = stat_Block_mPistonArm
template mMovingBlock*(T: typedesc[Block]): untyped = stat_Block_mMovingBlock
template mObserver*(T: typedesc[Block]): untyped = stat_Block_mObserver
template mWool*(T: typedesc[Block]): untyped = stat_Block_mWool
template mYellowFlower*(T: typedesc[Block]): untyped = stat_Block_mYellowFlower
template mRedFlower*(T: typedesc[Block]): untyped = stat_Block_mRedFlower
template mBrownMushroom*(T: typedesc[Block]): untyped = stat_Block_mBrownMushroom
template mRedMushroom*(T: typedesc[Block]): untyped = stat_Block_mRedMushroom
template mGoldBlock*(T: typedesc[Block]): untyped = stat_Block_mGoldBlock
template mIronBlock*(T: typedesc[Block]): untyped = stat_Block_mIronBlock
template mDoubleStoneSlab*(T: typedesc[Block]): untyped = stat_Block_mDoubleStoneSlab
template mStoneSlab*(T: typedesc[Block]): untyped = stat_Block_mStoneSlab
template mBrick*(T: typedesc[Block]): untyped = stat_Block_mBrick
template mTNT*(T: typedesc[Block]): untyped = stat_Block_mTNT
template mBookshelf*(T: typedesc[Block]): untyped = stat_Block_mBookshelf
template mMossyCobblestone*(T: typedesc[Block]): untyped = stat_Block_mMossyCobblestone
template mObsidian*(T: typedesc[Block]): untyped = stat_Block_mObsidian
template mTorch*(T: typedesc[Block]): untyped = stat_Block_mTorch
template mMobSpawner*(T: typedesc[Block]): untyped = stat_Block_mMobSpawner
template mOakStairs*(T: typedesc[Block]): untyped = stat_Block_mOakStairs
template mChest*(T: typedesc[Block]): untyped = stat_Block_mChest
template mRedStoneDust*(T: typedesc[Block]): untyped = stat_Block_mRedStoneDust
template mDiamondOre*(T: typedesc[Block]): untyped = stat_Block_mDiamondOre
template mDiamondBlock*(T: typedesc[Block]): untyped = stat_Block_mDiamondBlock
template mWorkBench*(T: typedesc[Block]): untyped = stat_Block_mWorkBench
template mWheatCrop*(T: typedesc[Block]): untyped = stat_Block_mWheatCrop
template mFarmland*(T: typedesc[Block]): untyped = stat_Block_mFarmland
template mFurnace*(T: typedesc[Block]): untyped = stat_Block_mFurnace
template mLitFurnace*(T: typedesc[Block]): untyped = stat_Block_mLitFurnace
template mSign*(T: typedesc[Block]): untyped = stat_Block_mSign
template mWoodenDoor*(T: typedesc[Block]): untyped = stat_Block_mWoodenDoor
template mLadder*(T: typedesc[Block]): untyped = stat_Block_mLadder
template mRail*(T: typedesc[Block]): untyped = stat_Block_mRail
template mStoneStairs*(T: typedesc[Block]): untyped = stat_Block_mStoneStairs
template mWallSign*(T: typedesc[Block]): untyped = stat_Block_mWallSign
template mLever*(T: typedesc[Block]): untyped = stat_Block_mLever
template mStonePressurePlate*(T: typedesc[Block]): untyped = stat_Block_mStonePressurePlate
template mIronDoor*(T: typedesc[Block]): untyped = stat_Block_mIronDoor
template mWoodPressurePlate*(T: typedesc[Block]): untyped = stat_Block_mWoodPressurePlate
template mRedStoneOre*(T: typedesc[Block]): untyped = stat_Block_mRedStoneOre
template mLitRedStoneOre*(T: typedesc[Block]): untyped = stat_Block_mLitRedStoneOre
template mUnlitRedStoneTorch*(T: typedesc[Block]): untyped = stat_Block_mUnlitRedStoneTorch
template mLitRedStoneTorch*(T: typedesc[Block]): untyped = stat_Block_mLitRedStoneTorch
template mStoneButton*(T: typedesc[Block]): untyped = stat_Block_mStoneButton
template mTopSnow*(T: typedesc[Block]): untyped = stat_Block_mTopSnow
template mIce*(T: typedesc[Block]): untyped = stat_Block_mIce
template mSnow*(T: typedesc[Block]): untyped = stat_Block_mSnow
template mCactus*(T: typedesc[Block]): untyped = stat_Block_mCactus
template mClay*(T: typedesc[Block]): untyped = stat_Block_mClay
template mReeds*(T: typedesc[Block]): untyped = stat_Block_mReeds
template mFence*(T: typedesc[Block]): untyped = stat_Block_mFence
template mNetherFence*(T: typedesc[Block]): untyped = stat_Block_mNetherFence
template mPumpkin*(T: typedesc[Block]): untyped = stat_Block_mPumpkin
template mNetherrack*(T: typedesc[Block]): untyped = stat_Block_mNetherrack
template mSoulSand*(T: typedesc[Block]): untyped = stat_Block_mSoulSand
template mGlowStone*(T: typedesc[Block]): untyped = stat_Block_mGlowStone
template mPortal*(T: typedesc[Block]): untyped = stat_Block_mPortal
template mLitPumpkin*(T: typedesc[Block]): untyped = stat_Block_mLitPumpkin
template mCake*(T: typedesc[Block]): untyped = stat_Block_mCake
template mUnpoweredRepeater*(T: typedesc[Block]): untyped = stat_Block_mUnpoweredRepeater
template mPoweredRepeater*(T: typedesc[Block]): untyped = stat_Block_mPoweredRepeater
template mInvisibleBedrock*(T: typedesc[Block]): untyped = stat_Block_mInvisibleBedrock
template mTrapdoor*(T: typedesc[Block]): untyped = stat_Block_mTrapdoor
template mMonsterStoneEgg*(T: typedesc[Block]): untyped = stat_Block_mMonsterStoneEgg
template mStoneBrick*(T: typedesc[Block]): untyped = stat_Block_mStoneBrick
template mBrownMushroomBlock*(T: typedesc[Block]): untyped = stat_Block_mBrownMushroomBlock
template mRedMushroomBlock*(T: typedesc[Block]): untyped = stat_Block_mRedMushroomBlock
template mIronFence*(T: typedesc[Block]): untyped = stat_Block_mIronFence
template mGlassPane*(T: typedesc[Block]): untyped = stat_Block_mGlassPane
template mMelon*(T: typedesc[Block]): untyped = stat_Block_mMelon
template mPumpkinStem*(T: typedesc[Block]): untyped = stat_Block_mPumpkinStem
template mMelonStem*(T: typedesc[Block]): untyped = stat_Block_mMelonStem
template mVine*(T: typedesc[Block]): untyped = stat_Block_mVine
template mFenceGateOak*(T: typedesc[Block]): untyped = stat_Block_mFenceGateOak
template mBrickStairs*(T: typedesc[Block]): untyped = stat_Block_mBrickStairs
template mMycelium*(T: typedesc[Block]): untyped = stat_Block_mMycelium
template mWaterlily*(T: typedesc[Block]): untyped = stat_Block_mWaterlily
template mBrewingStand*(T: typedesc[Block]): untyped = stat_Block_mBrewingStand
template mCauldron*(T: typedesc[Block]): untyped = stat_Block_mCauldron
template mEndPortal*(T: typedesc[Block]): untyped = stat_Block_mEndPortal
template mEndPortalFrame*(T: typedesc[Block]): untyped = stat_Block_mEndPortalFrame
template mEndBrick*(T: typedesc[Block]): untyped = stat_Block_mEndBrick
template mEndStone*(T: typedesc[Block]): untyped = stat_Block_mEndStone
template mEndRod*(T: typedesc[Block]): untyped = stat_Block_mEndRod
template mUnlitRedStoneLamp*(T: typedesc[Block]): untyped = stat_Block_mUnlitRedStoneLamp
template mLitRedStoneLamp*(T: typedesc[Block]): untyped = stat_Block_mLitRedStoneLamp
template mCocoa*(T: typedesc[Block]): untyped = stat_Block_mCocoa
template mEmeraldOre*(T: typedesc[Block]): untyped = stat_Block_mEmeraldOre
template mEmeraldBlock*(T: typedesc[Block]): untyped = stat_Block_mEmeraldBlock
template mSpruceStairs*(T: typedesc[Block]): untyped = stat_Block_mSpruceStairs
template mBirchStairs*(T: typedesc[Block]): untyped = stat_Block_mBirchStairs
template mJungleStairs*(T: typedesc[Block]): untyped = stat_Block_mJungleStairs
template mBeacon*(T: typedesc[Block]): untyped = stat_Block_mBeacon
template mWoodButton*(T: typedesc[Block]): untyped = stat_Block_mWoodButton
template mAcaciaStairs*(T: typedesc[Block]): untyped = stat_Block_mAcaciaStairs
template mDarkOakStairs*(T: typedesc[Block]): untyped = stat_Block_mDarkOakStairs
template mStoneBrickStairs*(T: typedesc[Block]): untyped = stat_Block_mStoneBrickStairs
template mNetherBrick*(T: typedesc[Block]): untyped = stat_Block_mNetherBrick
template mNetherBrickStairs*(T: typedesc[Block]): untyped = stat_Block_mNetherBrickStairs
template mRedNetherBrick*(T: typedesc[Block]): untyped = stat_Block_mRedNetherBrick
template mNetherWart*(T: typedesc[Block]): untyped = stat_Block_mNetherWart
template mNetherWartBlock*(T: typedesc[Block]): untyped = stat_Block_mNetherWartBlock
template mEnchantingTable*(T: typedesc[Block]): untyped = stat_Block_mEnchantingTable
template mDropper*(T: typedesc[Block]): untyped = stat_Block_mDropper
template mActivatorRail*(T: typedesc[Block]): untyped = stat_Block_mActivatorRail
template mSandstoneStairs*(T: typedesc[Block]): untyped = stat_Block_mSandstoneStairs
template mTripwireHook*(T: typedesc[Block]): untyped = stat_Block_mTripwireHook
template mTripwire*(T: typedesc[Block]): untyped = stat_Block_mTripwire
template mCobblestoneWall*(T: typedesc[Block]): untyped = stat_Block_mCobblestoneWall
template mFlowerPot*(T: typedesc[Block]): untyped = stat_Block_mFlowerPot
template mCarrotCrop*(T: typedesc[Block]): untyped = stat_Block_mCarrotCrop
template mPotatoCrop*(T: typedesc[Block]): untyped = stat_Block_mPotatoCrop
template mSkull*(T: typedesc[Block]): untyped = stat_Block_mSkull
template mAnvil*(T: typedesc[Block]): untyped = stat_Block_mAnvil
template mTrappedChest*(T: typedesc[Block]): untyped = stat_Block_mTrappedChest
template mLightWeightedPressurePlate*(T: typedesc[Block]): untyped = stat_Block_mLightWeightedPressurePlate
template mHeavyWeightedPressurePlate*(T: typedesc[Block]): untyped = stat_Block_mHeavyWeightedPressurePlate
template mUnpoweredComparator*(T: typedesc[Block]): untyped = stat_Block_mUnpoweredComparator
template mPoweredComparator*(T: typedesc[Block]): untyped = stat_Block_mPoweredComparator
template mCommandBlock*(T: typedesc[Block]): untyped = stat_Block_mCommandBlock
template mRepeatingCommandBlock*(T: typedesc[Block]): untyped = stat_Block_mRepeatingCommandBlock
template mChainCommandBlock*(T: typedesc[Block]): untyped = stat_Block_mChainCommandBlock
template mDaylightDetector*(T: typedesc[Block]): untyped = stat_Block_mDaylightDetector
template mRedstoneBlock*(T: typedesc[Block]): untyped = stat_Block_mRedstoneBlock
template mQuartzOre*(T: typedesc[Block]): untyped = stat_Block_mQuartzOre
template mHopper*(T: typedesc[Block]): untyped = stat_Block_mHopper
template mBoneBlock*(T: typedesc[Block]): untyped = stat_Block_mBoneBlock
template mQuartzBlock*(T: typedesc[Block]): untyped = stat_Block_mQuartzBlock
template mQuartzStairs*(T: typedesc[Block]): untyped = stat_Block_mQuartzStairs
template mPurpurBlock*(T: typedesc[Block]): untyped = stat_Block_mPurpurBlock
template mPurpurStairs*(T: typedesc[Block]): untyped = stat_Block_mPurpurStairs
template mChorusPlantBlock*(T: typedesc[Block]): untyped = stat_Block_mChorusPlantBlock
template mChorusFlowerBlock*(T: typedesc[Block]): untyped = stat_Block_mChorusFlowerBlock
template mWoodenDoorSpruce*(T: typedesc[Block]): untyped = stat_Block_mWoodenDoorSpruce
template mWoodenDoorBirch*(T: typedesc[Block]): untyped = stat_Block_mWoodenDoorBirch
template mWoodenDoorJungle*(T: typedesc[Block]): untyped = stat_Block_mWoodenDoorJungle
template mWoodenDoorAcacia*(T: typedesc[Block]): untyped = stat_Block_mWoodenDoorAcacia
template mWoodenDoorDarkOak*(T: typedesc[Block]): untyped = stat_Block_mWoodenDoorDarkOak
template mDoubleWoodenSlab*(T: typedesc[Block]): untyped = stat_Block_mDoubleWoodenSlab
template mWoodenSlab*(T: typedesc[Block]): untyped = stat_Block_mWoodenSlab
template mStainedClay*(T: typedesc[Block]): untyped = stat_Block_mStainedClay
template mLeaves2*(T: typedesc[Block]): untyped = stat_Block_mLeaves2
template mLog2*(T: typedesc[Block]): untyped = stat_Block_mLog2
template mSlimeBlock*(T: typedesc[Block]): untyped = stat_Block_mSlimeBlock
template mMagmaBlock*(T: typedesc[Block]): untyped = stat_Block_mMagmaBlock
template mIronTrapdoor*(T: typedesc[Block]): untyped = stat_Block_mIronTrapdoor
template mHayBlock*(T: typedesc[Block]): untyped = stat_Block_mHayBlock
template mWoolCarpet*(T: typedesc[Block]): untyped = stat_Block_mWoolCarpet
template mCoalBlock*(T: typedesc[Block]): untyped = stat_Block_mCoalBlock
template mHardenedClay*(T: typedesc[Block]): untyped = stat_Block_mHardenedClay
template mPackedIce*(T: typedesc[Block]): untyped = stat_Block_mPackedIce
template mDoublePlant*(T: typedesc[Block]): untyped = stat_Block_mDoublePlant
template mDaylightDetectorInverted*(T: typedesc[Block]): untyped = stat_Block_mDaylightDetectorInverted
template mRedSandstone*(T: typedesc[Block]): untyped = stat_Block_mRedSandstone
template mRedSandstoneStairs*(T: typedesc[Block]): untyped = stat_Block_mRedSandstoneStairs
template mDoubleStoneSlab2*(T: typedesc[Block]): untyped = stat_Block_mDoubleStoneSlab2
template mStoneSlab2*(T: typedesc[Block]): untyped = stat_Block_mStoneSlab2
template mSpuceFenceGate*(T: typedesc[Block]): untyped = stat_Block_mSpuceFenceGate
template mBirchFenceGate*(T: typedesc[Block]): untyped = stat_Block_mBirchFenceGate
template mJungleFenceGate*(T: typedesc[Block]): untyped = stat_Block_mJungleFenceGate
template mDarkOakFenceGate*(T: typedesc[Block]): untyped = stat_Block_mDarkOakFenceGate
template mAcaciaFenceGate*(T: typedesc[Block]): untyped = stat_Block_mAcaciaFenceGate
template mDragonEgg*(T: typedesc[Block]): untyped = stat_Block_mDragonEgg
template mGrassPathBlock*(T: typedesc[Block]): untyped = stat_Block_mGrassPathBlock
template mItemFrame*(T: typedesc[Block]): untyped = stat_Block_mItemFrame
template mStructureBlock*(T: typedesc[Block]): untyped = stat_Block_mStructureBlock
template mStructureVoid*(T: typedesc[Block]): untyped = stat_Block_mStructureVoid
template mPodzol*(T: typedesc[Block]): untyped = stat_Block_mPodzol
template mBeetrootCrop*(T: typedesc[Block]): untyped = stat_Block_mBeetrootCrop
template mStonecutterBench*(T: typedesc[Block]): untyped = stat_Block_mStonecutterBench
template mGlowingObsidian*(T: typedesc[Block]): untyped = stat_Block_mGlowingObsidian
template mNetherReactor*(T: typedesc[Block]): untyped = stat_Block_mNetherReactor
template mInfoUpdateGame1*(T: typedesc[Block]): untyped = stat_Block_mInfoUpdateGame1
template mInfoUpdateGame2*(T: typedesc[Block]): untyped = stat_Block_mInfoUpdateGame2
template mInfoReserved6*(T: typedesc[Block]): untyped = stat_Block_mInfoReserved6
template mFire*(T: typedesc[Block]): untyped = stat_Block_mFire
template mEnderChest*(T: typedesc[Block]): untyped = stat_Block_mEnderChest
template mEndGateway*(T: typedesc[Block]): untyped = stat_Block_mEndGateway
template mStainedGlass*(T: typedesc[Block]): untyped = stat_Block_mStainedGlass
template mStainedGlassPane*(T: typedesc[Block]): untyped = stat_Block_mStainedGlassPane
template mPrismarine*(T: typedesc[Block]): untyped = stat_Block_mPrismarine
template mSeaLantern*(T: typedesc[Block]): untyped = stat_Block_mSeaLantern
template mCameraBlock*(T: typedesc[Block]): untyped = stat_Block_mCameraBlock
template mChalkboard*(T: typedesc[Block]): untyped = stat_Block_mChalkboard
template mShulkerBox*(T: typedesc[Block]): untyped = stat_Block_mShulkerBox
template mFrostedIce*(T: typedesc[Block]): untyped = stat_Block_mFrostedIce
template mGlazedTerracottaWhite*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaWhite
template mGlazedTerracottaOrange*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaOrange
template mGlazedTerracottaMagenta*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaMagenta
template mGlazedTerracottaLightBlue*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaLightBlue
template mGlazedTerracottaYellow*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaYellow
template mGlazedTerracottaLime*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaLime
template mGlazedTerracottaPink*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaPink
template mGlazedTerracottaGray*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaGray
template mGlazedTerracottaSilver*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaSilver
template mGlazedTerracottaCyan*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaCyan
template mGlazedTerracottaPurple*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaPurple
template mGlazedTerracottaBlue*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaBlue
template mGlazedTerracottaBrown*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaBrown
template mGlazedTerracottaGreen*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaGreen
template mGlazedTerracottaRed*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaRed
template mGlazedTerracottaBlack*(T: typedesc[Block]): untyped = stat_Block_mGlazedTerracottaBlack
template mConcrete*(T: typedesc[Block]): untyped = stat_Block_mConcrete
template mConcretePowder*(T: typedesc[Block]): untyped = stat_Block_mConcretePowder
template SIZE_OFFSET*(T: typedesc[Block]): untyped = stat_Block_SIZE_OFFSET
template mNoDrop*(T: typedesc[BrewingStandBlock]): untyped = stat_BrewingStandBlock_mNoDrop
template MAX_GROWTH*(T: typedesc[BushBlock]): untyped = stat_BushBlock_MAX_GROWTH
template MAX_FILL_LEVEL*(T: typedesc[CauldronBlock]): untyped = stat_CauldronBlock_MAX_FILL_LEVEL
template BASE_WATER_PIXEL*(T: typedesc[CauldronBlock]): untyped = stat_CauldronBlock_BASE_WATER_PIXEL
template PIXEL_PER_LEVEL*(T: typedesc[CauldronBlock]): untyped = stat_CauldronBlock_PIXEL_PER_LEVEL
template MIN_FILL_LEVEL*(T: typedesc[CauldronBlock]): untyped = stat_CauldronBlock_MIN_FILL_LEVEL
template DEAD_AGE*(T: typedesc[ChorusFlowerBlock]): untyped = stat_ChorusFlowerBlock_DEAD_AGE
template GROW_RATE*(T: typedesc[ChorusFlowerBlock]): untyped = stat_ChorusFlowerBlock_GROW_RATE
template BRANCH_DIRECTIONS*(T: typedesc[ChorusFlowerBlock]): untyped = stat_ChorusFlowerBlock_BRANCH_DIRECTIONS
template PLANT_WIDTH*(T: typedesc[ChorusPlantBlock]): untyped = stat_ChorusPlantBlock_PLANT_WIDTH
template PLANT_HEIGHT*(T: typedesc[ChorusPlantBlock]): untyped = stat_ChorusPlantBlock_PLANT_HEIGHT
template PLANT_ITEM_DIMENSION*(T: typedesc[ChorusPlantBlock]): untyped = stat_ChorusPlantBlock_PLANT_ITEM_DIMENSION
template mCBModeMap*(T: typedesc[CommandBlock]): untyped = stat_CommandBlock_mCBModeMap
template AGE_MASK*(T: typedesc[FrostedIceBlock]): untyped = stat_FrostedIceBlock_AGE_MASK
template MIN_NEIGHBORS*(T: typedesc[FrostedIceBlock]): untyped = stat_FrostedIceBlock_MIN_NEIGHBORS
template MAX_AGE*(T: typedesc[FrostedIceBlock]): untyped = stat_FrostedIceBlock_MAX_AGE
template mNoDrop*(T: typedesc[FurnaceBlock]): untyped = stat_FurnaceBlock_mNoDrop
template MIN_BRIGHTNESS*(T: typedesc[GrassBlock]): untyped = stat_GrassBlock_MIN_BRIGHTNESS
template seasonsNoise*(T: typedesc[LeafBlock]): untyped = stat_LeafBlock_seasonsNoise
template seasonsNoiseInit*(T: typedesc[LeafBlock]): untyped = stat_LeafBlock_seasonsNoiseInit
template mobToSpawn*(T: typedesc[LeafBlock]): untyped = stat_LeafBlock_mobToSpawn
template mobToSpawnInit*(T: typedesc[LeafBlock]): untyped = stat_LeafBlock_mobToSpawnInit
template MIN_BRIGHTNESS*(T: typedesc[MyceliumBlock]): untyped = stat_MyceliumBlock_MIN_BRIGHTNESS
template MAX_AGE*(T: typedesc[NetherWartBlock]): untyped = stat_NetherWartBlock_MAX_AGE
template soundNames*(T: typedesc[NoteBlock]): untyped = stat_NoteBlock_soundNames
template ARM_DIRECTION_OFFSETS*(T: typedesc[PistonBlock]): untyped = stat_PistonBlock_ARM_DIRECTION_OFFSETS
template DELAY_RENDER_OFFSETS*(T: typedesc[RepeaterBlock]): untyped = stat_RepeaterBlock_DELAY_RENDER_OFFSETS
template DELAYS*(T: typedesc[RepeaterBlock]): untyped = stat_RepeaterBlock_DELAYS
template mRotatedX*(T: typedesc[RotatedPillarBlock]): untyped = stat_RotatedPillarBlock_mRotatedX
template mRotatedZ*(T: typedesc[RotatedPillarBlock]): untyped = stat_RotatedPillarBlock_mRotatedZ
template TYPE_DEFAULT*(T: typedesc[Sapling]): untyped = stat_Sapling_TYPE_DEFAULT
template TYPE_EVERGREEN*(T: typedesc[Sapling]): untyped = stat_Sapling_TYPE_EVERGREEN
template TYPE_BIRCH*(T: typedesc[Sapling]): untyped = stat_Sapling_TYPE_BIRCH
template TYPE_JUNGLE*(T: typedesc[Sapling]): untyped = stat_Sapling_TYPE_JUNGLE
template TYPE_ACACIA*(T: typedesc[Sapling]): untyped = stat_Sapling_TYPE_ACACIA
template TYPE_ROOFED_OAK*(T: typedesc[Sapling]): untyped = stat_Sapling_TYPE_ROOFED_OAK
template DEAD_SPACES*(T: typedesc[StairBlock]): untyped = stat_StairBlock_DEAD_SPACES
template SLAB_NAMES_COUNT*(T: typedesc[StoneSlabBlock]): untyped = stat_StoneSlabBlock_SLAB_NAMES_COUNT
template SLAB_NAMES*(T: typedesc[StoneSlabBlock]): untyped = stat_StoneSlabBlock_SLAB_NAMES
template SLAB_NAMES_COUNT*(T: typedesc[StoneSlabBlock2]): untyped = stat_StoneSlabBlock2_SLAB_NAMES_COUNT
template SLAB_NAMES*(T: typedesc[StoneSlabBlock2]): untyped = stat_StoneSlabBlock2_SLAB_NAMES
template MAX_HEIGHT*(T: typedesc[TopSnowBlock]): untyped = stat_TopSnowBlock_MAX_HEIGHT
template HEIGHT_IMPASSABLE*(T: typedesc[TopSnowBlock]): untyped = stat_TopSnowBlock_HEIGHT_IMPASSABLE
template HEIGHT_MASK*(T: typedesc[TopSnowBlock]): untyped = stat_TopSnowBlock_HEIGHT_MASK
template HAS_COVERED_MASK*(T: typedesc[TopSnowBlock]): untyped = stat_TopSnowBlock_HAS_COVERED_MASK
template mRecoverableLookupSet*(T: typedesc[TopSnowBlock]): untyped = stat_TopSnowBlock_mRecoverableLookupSet
template DATA_FROM_FACING*(T: typedesc[TorchBlock]): untyped = stat_TorchBlock_DATA_FROM_FACING
template FACING_FROM_DATA*(T: typedesc[TorchBlock]): untyped = stat_TorchBlock_FACING_FROM_DATA
template VINE_SOUTH*(T: typedesc[VineBlock]): untyped = stat_VineBlock_VINE_SOUTH
template VINE_NORTH*(T: typedesc[VineBlock]): untyped = stat_VineBlock_VINE_NORTH
template VINE_EAST*(T: typedesc[VineBlock]): untyped = stat_VineBlock_VINE_EAST
template VINE_WEST*(T: typedesc[VineBlock]): untyped = stat_VineBlock_VINE_WEST
template VINE_ALL*(T: typedesc[VineBlock]): untyped = stat_VineBlock_VINE_ALL
template WALL_WIDTH*(T: typedesc[WallBlock]): untyped = stat_WallBlock_WALL_WIDTH
template WALL_HEIGHT*(T: typedesc[WallBlock]): untyped = stat_WallBlock_WALL_HEIGHT
template POST_WIDTH*(T: typedesc[WallBlock]): untyped = stat_WallBlock_POST_WIDTH
template POST_HEIGHT*(T: typedesc[WallBlock]): untyped = stat_WallBlock_POST_HEIGHT
template COBBLE_NAMES*(T: typedesc[WallBlock]): untyped = stat_WallBlock_COBBLE_NAMES
template MAX_WEIGHT_LIGHT*(T: typedesc[WeightedPressurePlateBlock]): untyped = stat_WeightedPressurePlateBlock_MAX_WEIGHT_LIGHT
template MAX_WEIGHT_HEAVY*(T: typedesc[WeightedPressurePlateBlock]): untyped = stat_WeightedPressurePlateBlock_MAX_WEIGHT_HEAVY
template WOOD_NAMES*(T: typedesc[WoodBlock]): untyped = stat_WoodBlock_WOOD_NAMES
template InspectKey*(T: typedesc[AgentCommandsCommand]): untyped = stat_AgentCommandsCommand_InspectKey
template InspectDataKey*(T: typedesc[AgentCommandsCommand]): untyped = stat_AgentCommandsCommand_InspectDataKey
template GetItemCountKey*(T: typedesc[AgentCommandsCommand]): untyped = stat_AgentCommandsCommand_GetItemCountKey
template GetItemSpaceKey*(T: typedesc[AgentCommandsCommand]): untyped = stat_AgentCommandsCommand_GetItemSpaceKey
template GetItemDetailKey*(T: typedesc[AgentCommandsCommand]): untyped = stat_AgentCommandsCommand_GetItemDetailKey
template agentNameSuffix*(T: typedesc[AgentServerCommands]): untyped = stat_AgentServerCommands_agentNameSuffix
template HeaderData*(T: typedesc[Automation]): untyped = stat_Automation_HeaderData
template BodyData*(T: typedesc[Automation]): untyped = stat_Automation_BodyData
template RequestId*(T: typedesc[Automation]): untyped = stat_Automation_RequestId
template MsgPurpose*(T: typedesc[Automation]): untyped = stat_Automation_MsgPurpose
template VersionData*(T: typedesc[Automation]): untyped = stat_Automation_VersionData
template Header*(T: typedesc[Automation]): untyped = stat_Automation_Header
template Body*(T: typedesc[Automation]): untyped = stat_Automation_Body
template StatusCode*(T: typedesc[Automation]): untyped = stat_Automation_StatusCode
template StatusMsg*(T: typedesc[Automation]): untyped = stat_Automation_StatusMsg
template encryptionProtocol*(T: typedesc[AutomationAutomationClient]): untyped = stat_AutomationAutomationClient_encryptionProtocol
template DefaultCommandBlockName*(T: typedesc[BaseCommandBlock]): untyped = stat_BaseCommandBlock_DefaultCommandBlockName
template itemTypeEnum*(T: typedesc[CommandParser]): untyped = stat_CommandParser_itemTypeEnum
template itemTypeEnumReady*(T: typedesc[CommandParser]): untyped = stat_CommandParser_itemTypeEnumReady
template blockTypeEnum*(T: typedesc[CommandParser]): untyped = stat_CommandParser_blockTypeEnum
template blockTypeEnumReady*(T: typedesc[CommandParser]): untyped = stat_CommandParser_blockTypeEnumReady
template gameRuleEnum*(T: typedesc[CommandParser]): untyped = stat_CommandParser_gameRuleEnum
template gameRuleEnumReady*(T: typedesc[CommandParser]): untyped = stat_CommandParser_gameRuleEnumReady
template abilityEnum*(T: typedesc[CommandParser]): untyped = stat_CommandParser_abilityEnum
template abilityEnumReady*(T: typedesc[CommandParser]): untyped = stat_CommandParser_abilityEnumReady
template enchantmentEnum*(T: typedesc[CommandParser]): untyped = stat_CommandParser_enchantmentEnum
template enchantmentEnumReady*(T: typedesc[CommandParser]): untyped = stat_CommandParser_enchantmentEnumReady
template featureEnum*(T: typedesc[CommandParser]): untyped = stat_CommandParser_featureEnum
template featureEnumReady*(T: typedesc[CommandParser]): untyped = stat_CommandParser_featureEnumReady
template effectEnum*(T: typedesc[CommandParser]): untyped = stat_CommandParser_effectEnum
template effectEnumReady*(T: typedesc[CommandParser]): untyped = stat_CommandParser_effectEnumReady
template CommandNameKey*(T: typedesc[CommandPayloadParser]): untyped = stat_CommandPayloadParser_CommandNameKey
template CommandVersionKey*(T: typedesc[CommandPayloadParser]): untyped = stat_CommandPayloadParser_CommandVersionKey
template CommandOverloadKey*(T: typedesc[CommandPayloadParser]): untyped = stat_CommandPayloadParser_CommandOverloadKey
template CommandParametersKey*(T: typedesc[CommandPayloadParser]): untyped = stat_CommandPayloadParser_CommandParametersKey
template argName*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argName
template argValue*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argValue
template argX*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argX
template argY*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argY
template argZ*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argZ
template argR*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argR
template argRM*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argRM
template argNameFilter*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argNameFilter
template argTypeFilter*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argTypeFilter
template argM*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argM
template argGameType*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argGameType
template argEntityType*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argEntityType
template argInverted*(T: typedesc[CommandTarget]): untyped = stat_CommandTarget_argInverted
template sInvalidIndex*(T: typedesc[CommandTargetIterator]): untyped = stat_CommandTargetIterator_sInvalidIndex
template parser*(T: typedesc[ParserInterface]): untyped = stat_ParserInterface_parser
template compareLimit*(T: typedesc[ServerCommands]): untyped = stat_ServerCommands_compareLimit
template compareLimitReady*(T: typedesc[ServerCommands]): untyped = stat_ServerCommands_compareLimitReady
template cloneLimit*(T: typedesc[ServerCommands]): untyped = stat_ServerCommands_cloneLimit
template cloneLimitReady*(T: typedesc[ServerCommands]): untyped = stat_ServerCommands_cloneLimitReady
template entityClassId*(T: typedesc[VariantParameterList]): untyped = stat_VariantParameterList_entityClassId
template entityClassIdSet*(T: typedesc[VariantParameterList]): untyped = stat_VariantParameterList_entityClassIdSet
template playerClassId*(T: typedesc[VariantParameterList]): untyped = stat_VariantParameterList_playerClassId
template playerClassIdSet*(T: typedesc[VariantParameterList]): untyped = stat_VariantParameterList_playerClassIdSet
template mobClassId*(T: typedesc[VariantParameterList]): untyped = stat_VariantParameterList_mobClassId
template mobClassIdSet*(T: typedesc[VariantParameterList]): untyped = stat_VariantParameterList_mobClassIdSet
template villagerClassId*(T: typedesc[VariantParameterList]): untyped = stat_VariantParameterList_villagerClassId
template villagerClassIdSet*(T: typedesc[VariantParameterList]): untyped = stat_VariantParameterList_villagerClassIdSet
template FORCED_AGE_PARTICLE_TICKS*(T: typedesc[AgeableComponent]): untyped = stat_AgeableComponent_FORCED_AGE_PARTICLE_TICKS
template COMMAND_INTERVAL*(T: typedesc[AgentCommandComponent]): untyped = stat_AgentCommandComponent_COMMAND_INTERVAL
template SPEED_MODIFIER_BOOSTING_UUID*(T: typedesc[BoostableComponent]): untyped = stat_BoostableComponent_SPEED_MODIFIER_BOOSTING_UUID
template SPEED_MODIFIER_BOOSTING*(T: typedesc[BoostableComponent]): untyped = stat_BoostableComponent_SPEED_MODIFIER_BOOSTING
template NAMESPACE_SEPARATOR*(T: typedesc[EntityDefinitionIdentifier]): untyped = stat_EntityDefinitionIdentifier_NAMESPACE_SEPARATOR
template EVENT_BEGIN*(T: typedesc[EntityDefinitionIdentifier]): untyped = stat_EntityDefinitionIdentifier_EVENT_BEGIN
template EVENT_END*(T: typedesc[EntityDefinitionIdentifier]): untyped = stat_EntityDefinitionIdentifier_EVENT_END
template NONE*(T: typedesc[EntityDefinitionPtr]): untyped = stat_EntityDefinitionPtr_NONE
template conditions*(T: typedesc[EnvironmentFilter]): untyped = stat_EnvironmentFilter_conditions
template biomeNames*(T: typedesc[EnvironmentFilter]): untyped = stat_EnvironmentFilter_biomeNames
template mGoalMap*(T: typedesc[GoalDefinition]): untyped = stat_GoalDefinition_mGoalMap
template NAME_TAG*(T: typedesc[NpcComponent]): untyped = stat_NpcComponent_NAME_TAG
template INTERACTIVE_TAG*(T: typedesc[NpcComponent]): untyped = stat_NpcComponent_INTERACTIVE_TAG
template URL_TAG*(T: typedesc[NpcComponent]): untyped = stat_NpcComponent_URL_TAG
template DELAY_ON_HIT*(T: typedesc[ProjectileComponent]): untyped = stat_ProjectileComponent_DELAY_ON_HIT
template mSubcomponentMap*(T: typedesc[ProjectileFactory]): untyped = stat_ProjectileFactory_mSubcomponentMap
template TIME_BETWEEN_APPLICATIONS*(T: typedesc[AreaEffectCloud]): untyped = stat_AreaEffectCloud_TIME_BETWEEN_APPLICATIONS
template ARROW_BASE_DAMAGE*(T: typedesc[Arrow]): untyped = stat_Arrow_ARROW_BASE_DAMAGE
template mInstance*(T: typedesc[AttributeCollection]): untyped = stat_AttributeCollection_mInstance
template mInstanceInit*(T: typedesc[AttributeCollection]): untyped = stat_AttributeCollection_mInstanceInit
template mInvalidUUID*(T: typedesc[AttributeModifier]): untyped = stat_AttributeModifier_mInvalidUUID
template mInvalidInstance*(T: typedesc[BaseAttributeMap]): untyped = stat_BaseAttributeMap_mInvalidInstance
template TOTAL_AIR_SUPPLY*(T: typedesc[Entity]): untyped = stat_Entity_TOTAL_AIR_SUPPLY
template mEntityCounter*(T: typedesc[Entity]): untyped = stat_Entity_mEntityCounter
template RIDING_TAG*(T: typedesc[Entity]): untyped = stat_Entity_RIDING_TAG
template dustParticleCount*(T: typedesc[Entity]): untyped = stat_Entity_dustParticleCount
template dustParticleCountInit*(T: typedesc[Entity]): untyped = stat_Entity_dustParticleCountInit
template instance*(T: typedesc[EntityBlockRenderer]): untyped = stat_EntityBlockRenderer_instance
template mFactories*(T: typedesc[EntityFactory]): untyped = stat_EntityFactory_mFactories
template mDefinitions*(T: typedesc[EntityFactory]): untyped = stat_EntityFactory_mDefinitions
template mRefCount*(T: typedesc[EntityFactory]): untyped = stat_EntityFactory_mRefCount
template LIFETIME*(T: typedesc[ExperienceOrb]): untyped = stat_ExperienceOrb_LIFETIME
template MAX_WEARING_ARMOR_CHANCE*(T: typedesc[HumanoidMonster]): untyped = stat_HumanoidMonster_MAX_WEARING_ARMOR_CHANCE
template MAX_PICKUP_LOOT_CHANCE*(T: typedesc[HumanoidMonster]): untyped = stat_HumanoidMonster_MAX_PICKUP_LOOT_CHANCE
template MAX_ENCHANTED_ARMOR_CHANCE*(T: typedesc[HumanoidMonster]): untyped = stat_HumanoidMonster_MAX_ENCHANTED_ARMOR_CHANCE
template MAX_ENCHANTED_WEAPON_CHANCE*(T: typedesc[HumanoidMonster]): untyped = stat_HumanoidMonster_MAX_ENCHANTED_WEAPON_CHANCE
template LIFETIME*(T: typedesc[ItemEntity]): untyped = stat_ItemEntity_LIFETIME
template PLAYER_HURT_EXPERIENCE_TIME*(T: typedesc[Mob]): untyped = stat_Mob_PLAYER_HURT_EXPERIENCE_TIME
template DEFAULT_COLOR*(T: typedesc[MobEffect]): untyped = stat_MobEffect_DEFAULT_COLOR
template MOVEMENT_SPEED*(T: typedesc[MobEffect]): untyped = stat_MobEffect_MOVEMENT_SPEED
template MOVEMENT_SLOWDOWN*(T: typedesc[MobEffect]): untyped = stat_MobEffect_MOVEMENT_SLOWDOWN
template DIG_SPEED*(T: typedesc[MobEffect]): untyped = stat_MobEffect_DIG_SPEED
template DIG_SLOWDOWN*(T: typedesc[MobEffect]): untyped = stat_MobEffect_DIG_SLOWDOWN
template DAMAGE_BOOST*(T: typedesc[MobEffect]): untyped = stat_MobEffect_DAMAGE_BOOST
template HEAL*(T: typedesc[MobEffect]): untyped = stat_MobEffect_HEAL
template HARM*(T: typedesc[MobEffect]): untyped = stat_MobEffect_HARM
template JUMP*(T: typedesc[MobEffect]): untyped = stat_MobEffect_JUMP
template CONFUSION*(T: typedesc[MobEffect]): untyped = stat_MobEffect_CONFUSION
template REGENERATION*(T: typedesc[MobEffect]): untyped = stat_MobEffect_REGENERATION
template DAMAGE_RESISTANCE*(T: typedesc[MobEffect]): untyped = stat_MobEffect_DAMAGE_RESISTANCE
template FIRE_RESISTANCE*(T: typedesc[MobEffect]): untyped = stat_MobEffect_FIRE_RESISTANCE
template WATER_BREATHING*(T: typedesc[MobEffect]): untyped = stat_MobEffect_WATER_BREATHING
template INVISIBILITY*(T: typedesc[MobEffect]): untyped = stat_MobEffect_INVISIBILITY
template BLINDNESS*(T: typedesc[MobEffect]): untyped = stat_MobEffect_BLINDNESS
template NIGHT_VISION*(T: typedesc[MobEffect]): untyped = stat_MobEffect_NIGHT_VISION
template HUNGER*(T: typedesc[MobEffect]): untyped = stat_MobEffect_HUNGER
template WEAKNESS*(T: typedesc[MobEffect]): untyped = stat_MobEffect_WEAKNESS
template POISON*(T: typedesc[MobEffect]): untyped = stat_MobEffect_POISON
template WITHER*(T: typedesc[MobEffect]): untyped = stat_MobEffect_WITHER
template HEALTH_BOOST*(T: typedesc[MobEffect]): untyped = stat_MobEffect_HEALTH_BOOST
template ABSORPTION*(T: typedesc[MobEffect]): untyped = stat_MobEffect_ABSORPTION
template SATURATION*(T: typedesc[MobEffect]): untyped = stat_MobEffect_SATURATION
template LEVITATION*(T: typedesc[MobEffect]): untyped = stat_MobEffect_LEVITATION
template mMobEffects*(T: typedesc[MobEffect]): untyped = stat_MobEffect_mMobEffects
template mEffectsByName*(T: typedesc[MobEffect]): untyped = stat_MobEffect_mEffectsByName
template NO_EFFECT*(T: typedesc[MobEffectInstance]): untyped = stat_MobEffectInstance_NO_EFFECT
template DEFAULT_PLAYER_HEIGHT_OFFSET*(T: typedesc[Player]): untyped = stat_Player_DEFAULT_PLAYER_HEIGHT_OFFSET
template PLAYER_GLIDING_CAMERA_OFFSET*(T: typedesc[Player]): untyped = stat_Player_PLAYER_GLIDING_CAMERA_OFFSET
template DEFAULT_WALK_SPEED*(T: typedesc[Player]): untyped = stat_Player_DEFAULT_WALK_SPEED
template DEFAULT_FLY_SPEED*(T: typedesc[Player]): untyped = stat_Player_DEFAULT_FLY_SPEED
template DEFAULT_BB_WIDTH*(T: typedesc[Player]): untyped = stat_Player_DEFAULT_BB_WIDTH
template DEFAULT_BB_HEIGHT*(T: typedesc[Player]): untyped = stat_Player_DEFAULT_BB_HEIGHT
template DISTANCE_TO_TRAVELLED_EVENT*(T: typedesc[Player]): untyped = stat_Player_DISTANCE_TO_TRAVELLED_EVENT
template DISTANCE_TO_TRANSFORM_EVENT*(T: typedesc[Player]): untyped = stat_Player_DISTANCE_TO_TRANSFORM_EVENT
template HUNGER*(T: typedesc[Player]): untyped = stat_Player_HUNGER
template SATURATION*(T: typedesc[Player]): untyped = stat_Player_SATURATION
template EXHAUSTION*(T: typedesc[Player]): untyped = stat_Player_EXHAUSTION
template lEVEL*(T: typedesc[Player]): untyped = stat_Player_LEVEL
template EXPERIENCE*(T: typedesc[Player]): untyped = stat_Player_EXPERIENCE
template EXITS*(T: typedesc[RailMovement]): untyped = stat_RailMovement_EXITS
template sEpsilon*(T: typedesc[RopeSystem]): untyped = stat_RopeSystem_sEpsilon
template sBucketLength*(T: typedesc[RopeSystem]): untyped = stat_RopeSystem_sBucketLength
template sEnabled*(T: typedesc[RopeSystem]): untyped = stat_RopeSystem_sEnabled
template HEAL*(T: typedesc[SharedAmplifiers]): untyped = stat_SharedAmplifiers_HEAL
template HARM*(T: typedesc[SharedAmplifiers]): untyped = stat_SharedAmplifiers_HARM
template HUNGER_VALUE*(T: typedesc[SharedAmplifiers]): untyped = stat_SharedAmplifiers_HUNGER_VALUE
template SATURATION*(T: typedesc[SharedAmplifiers]): untyped = stat_SharedAmplifiers_SATURATION
template ABSORPTION*(T: typedesc[SharedAmplifiers]): untyped = stat_SharedAmplifiers_ABSORPTION
template REGENERATION*(T: typedesc[SharedAmplifiers]): untyped = stat_SharedAmplifiers_REGENERATION
template POISON*(T: typedesc[SharedAmplifiers]): untyped = stat_SharedAmplifiers_POISON
template WITHER*(T: typedesc[SharedAmplifiers]): untyped = stat_SharedAmplifiers_WITHER
template HUNGER_DURATION*(T: typedesc[SharedAmplifiers]): untyped = stat_SharedAmplifiers_HUNGER_DURATION
template HEALTH*(T: typedesc[SharedAttributes]): untyped = stat_SharedAttributes_HEALTH
template FOLLOW_RANGE*(T: typedesc[SharedAttributes]): untyped = stat_SharedAttributes_FOLLOW_RANGE
template KNOCKBACK_RESISTANCE*(T: typedesc[SharedAttributes]): untyped = stat_SharedAttributes_KNOCKBACK_RESISTANCE
template MOVEMENT_SPEED*(T: typedesc[SharedAttributes]): untyped = stat_SharedAttributes_MOVEMENT_SPEED
template ATTACK_DAMAGE*(T: typedesc[SharedAttributes]): untyped = stat_SharedAttributes_ATTACK_DAMAGE
template ABSORPTION*(T: typedesc[SharedAttributes]): untyped = stat_SharedAttributes_ABSORPTION
template LUCK*(T: typedesc[SharedAttributes]): untyped = stat_SharedAttributes_LUCK
template FALL_DAMAGE*(T: typedesc[SharedAttributes]): untyped = stat_SharedAttributes_FALL_DAMAGE
template JUMP_STRENGTH*(T: typedesc[SharedAttributes]): untyped = stat_SharedAttributes_JUMP_STRENGTH
template FOOD_POSIONING*(T: typedesc[SharedBuffs]): untyped = stat_SharedBuffs_FOOD_POSIONING
template PUFFER_POSIONING*(T: typedesc[SharedBuffs]): untyped = stat_SharedBuffs_PUFFER_POSIONING
template HARM*(T: typedesc[SharedBuffs]): untyped = stat_SharedBuffs_HARM
template HEAL*(T: typedesc[SharedBuffs]): untyped = stat_SharedBuffs_HEAL
template SATURATION*(T: typedesc[SharedBuffs]): untyped = stat_SharedBuffs_SATURATION
template ABSORPTION*(T: typedesc[SharedBuffs]): untyped = stat_SharedBuffs_ABSORPTION
template WITHER*(T: typedesc[SharedBuffs]): untyped = stat_SharedBuffs_WITHER
template POISON*(T: typedesc[SharedBuffs]): untyped = stat_SharedBuffs_POISON
template REGENERATION*(T: typedesc[SharedBuffs]): untyped = stat_SharedBuffs_REGENERATION
template DAMAGE_BOOST*(T: typedesc[SharedModifiers]): untyped = stat_SharedModifiers_DAMAGE_BOOST
template MOVEMENT_SPEED*(T: typedesc[SharedModifiers]): untyped = stat_SharedModifiers_MOVEMENT_SPEED
template MOVEMENT_SLOWDOWN*(T: typedesc[SharedModifiers]): untyped = stat_SharedModifiers_MOVEMENT_SLOWDOWN
template WEAKNESS*(T: typedesc[SharedModifiers]): untyped = stat_SharedModifiers_WEAKNESS
template HEALTH_BOOST*(T: typedesc[SharedModifiers]): untyped = stat_SharedModifiers_HEALTH_BOOST
template SPRINTING_BOOST*(T: typedesc[SharedModifiers]): untyped = stat_SharedModifiers_SPRINTING_BOOST
template ITEMS_SIZE*(T: typedesc[EnderChestContainer]): untyped = stat_EnderChestContainer_ITEMS_SIZE
template mHealthPerSlot*(T: typedesc[ArmorItem]): untyped = stat_ArmorItem_mHealthPerSlot
template LEATHER*(T: typedesc[ArmorItem]): untyped = stat_ArmorItem_LEATHER
template CHAIN*(T: typedesc[ArmorItem]): untyped = stat_ArmorItem_CHAIN
template IRON*(T: typedesc[ArmorItem]): untyped = stat_ArmorItem_IRON
template GOLD*(T: typedesc[ArmorItem]): untyped = stat_ArmorItem_GOLD
template DIAMOND*(T: typedesc[ArmorItem]): untyped = stat_ArmorItem_DIAMOND
template ELYTRA*(T: typedesc[ArmorItem]): untyped = stat_ArmorItem_ELYTRA
template DRINK_DURATION*(T: typedesc[BucketItem]): untyped = stat_BucketItem_DRINK_DURATION
template BUCKET_MILK*(T: typedesc[BucketItem]): untyped = stat_BucketItem_BUCKET_MILK
template BUCKET_EMPTY*(T: typedesc[BucketItem]): untyped = stat_BucketItem_BUCKET_EMPTY
template shared*(T: typedesc[ClockItemSpriteCalculator]): untyped = stat_ClockItemSpriteCalculator_shared
template shared*(T: typedesc[CompassItemSpriteCalculator]): untyped = stat_CompassItemSpriteCalculator_shared
template COLOR_RGB*(T: typedesc[DyePowderItem]): untyped = stat_DyePowderItem_COLOR_RGB
template COLOR_DESCS*(T: typedesc[DyePowderItem]): untyped = stat_DyePowderItem_COLOR_DESCS
template COLOR_DESCS_MIXED_CASE*(T: typedesc[DyePowderItem]): untyped = stat_DyePowderItem_COLOR_DESCS_MIXED_CASE
template mEnchants*(T: typedesc[Enchant]): untyped = stat_Enchant_mEnchants
template PROTECTIONFACTOR_PRIMARYCAP*(T: typedesc[EnchantUtils]): untyped = stat_EnchantUtils_PROTECTIONFACTOR_PRIMARYCAP
template PROTECTIONFACTOR_SECONDARYCAP*(T: typedesc[EnchantUtils]): untyped = stat_EnchantUtils_PROTECTIONFACTOR_SECONDARYCAP
template mSharedRandom*(T: typedesc[EnchantUtils]): untyped = stat_EnchantUtils_mSharedRandom
template mEnchantmentNames*(T: typedesc[EnchantUtils]): untyped = stat_EnchantUtils_mEnchantmentNames
template MAX_FOOD*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_MAX_FOOD
template HEALTH_TICK_COUNT*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_HEALTH_TICK_COUNT
template HEAL_LEVEL*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_HEAL_LEVEL
template MAX_SATURATION*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_MAX_SATURATION
template START_SATURATION*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_START_SATURATION
template FOOD_SPRINT_LEVEL*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_FOOD_SPRINT_LEVEL
template MAX_EXHAUSTION*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_MAX_EXHAUSTION
template STARVE_LEVEL*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_STARVE_LEVEL
template FOOD_SATURATION_POOR*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_FOOD_SATURATION_POOR
template FOOD_SATURATION_LOW*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_FOOD_SATURATION_LOW
template FOOD_SATURATION_NORMAL*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_FOOD_SATURATION_NORMAL
template FOOD_SATURATION_GOOD*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_FOOD_SATURATION_GOOD
template FOOD_SATURATION_MAX*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_FOOD_SATURATION_MAX
template FOOD_SATURATION_SUPERNATURAL*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_FOOD_SATURATION_SUPERNATURAL
template EXHAUSTION_HEAL*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_EXHAUSTION_HEAL
template EXHAUSTION_JUMP*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_EXHAUSTION_JUMP
template EXHAUSTION_SPRINT_JUMP*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_EXHAUSTION_SPRINT_JUMP
template EXHAUSTION_MINE*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_EXHAUSTION_MINE
template EXHAUSTION_ATTACK*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_EXHAUSTION_ATTACK
template EXHAUSTION_DAMAGE*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_EXHAUSTION_DAMAGE
template EXHAUSTION_WALK*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_EXHAUSTION_WALK
template EXHAUSTION_SPRINT*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_EXHAUSTION_SPRINT
template EXHAUSTION_SWIM*(T: typedesc[FoodConstants]): untyped = stat_FoodConstants_EXHAUSTION_SWIM
template mInstance*(T: typedesc[FurnaceRecipes]): untyped = stat_FurnaceRecipes_mInstance
template mHealthPerTier*(T: typedesc[HorseArmorItem]): untyped = stat_HorseArmorItem_mHealthPerTier
template mGenerateDenyParticleEffect*(T: typedesc[Item]): untyped = stat_Item_mGenerateDenyParticleEffect
template ICON_DESCRIPTION_PREFIX*(T: typedesc[Item]): untyped = stat_Item_ICON_DESCRIPTION_PREFIX
template mRandom*(T: typedesc[Item]): untyped = stat_Item_mRandom
template mItemTextureAtlas*(T: typedesc[Item]): untyped = stat_Item_mItemTextureAtlas
template mItemLookupMap*(T: typedesc[Item]): untyped = stat_Item_mItemLookupMap
template mItems*(T: typedesc[Item]): untyped = stat_Item_mItems
template mCreativeList*(T: typedesc[Item]): untyped = stat_Item_mCreativeList
template mGoldIngot*(T: typedesc[Item]): untyped = stat_Item_mGoldIngot
template mIronIngot*(T: typedesc[Item]): untyped = stat_Item_mIronIngot
template mDiamond*(T: typedesc[Item]): untyped = stat_Item_mDiamond
template mShovel_iron*(T: typedesc[Item]): untyped = stat_Item_mShovel_iron
template mPickAxe_iron*(T: typedesc[Item]): untyped = stat_Item_mPickAxe_iron
template mHatchet_iron*(T: typedesc[Item]): untyped = stat_Item_mHatchet_iron
template mFlintAndSteel*(T: typedesc[Item]): untyped = stat_Item_mFlintAndSteel
template mApple*(T: typedesc[Item]): untyped = stat_Item_mApple
template mBow*(T: typedesc[Item]): untyped = stat_Item_mBow
template mArrow*(T: typedesc[Item]): untyped = stat_Item_mArrow
template mCoal*(T: typedesc[Item]): untyped = stat_Item_mCoal
template mSword_iron*(T: typedesc[Item]): untyped = stat_Item_mSword_iron
template mSword_wood*(T: typedesc[Item]): untyped = stat_Item_mSword_wood
template mShovel_wood*(T: typedesc[Item]): untyped = stat_Item_mShovel_wood
template mPickAxe_wood*(T: typedesc[Item]): untyped = stat_Item_mPickAxe_wood
template mHatchet_wood*(T: typedesc[Item]): untyped = stat_Item_mHatchet_wood
template mSword_stone*(T: typedesc[Item]): untyped = stat_Item_mSword_stone
template mShovel_stone*(T: typedesc[Item]): untyped = stat_Item_mShovel_stone
template mPickAxe_stone*(T: typedesc[Item]): untyped = stat_Item_mPickAxe_stone
template mHatchet_stone*(T: typedesc[Item]): untyped = stat_Item_mHatchet_stone
template mSword_diamond*(T: typedesc[Item]): untyped = stat_Item_mSword_diamond
template mShovel_diamond*(T: typedesc[Item]): untyped = stat_Item_mShovel_diamond
template mPickAxe_diamond*(T: typedesc[Item]): untyped = stat_Item_mPickAxe_diamond
template mHatchet_diamond*(T: typedesc[Item]): untyped = stat_Item_mHatchet_diamond
template mStick*(T: typedesc[Item]): untyped = stat_Item_mStick
template mBowl*(T: typedesc[Item]): untyped = stat_Item_mBowl
template mMushroomStew*(T: typedesc[Item]): untyped = stat_Item_mMushroomStew
template mSword_gold*(T: typedesc[Item]): untyped = stat_Item_mSword_gold
template mShovel_gold*(T: typedesc[Item]): untyped = stat_Item_mShovel_gold
template mPickAxe_gold*(T: typedesc[Item]): untyped = stat_Item_mPickAxe_gold
template mHatchet_gold*(T: typedesc[Item]): untyped = stat_Item_mHatchet_gold
template mString*(T: typedesc[Item]): untyped = stat_Item_mString
template mFeather*(T: typedesc[Item]): untyped = stat_Item_mFeather
template mSulphur*(T: typedesc[Item]): untyped = stat_Item_mSulphur
template mHoe_wood*(T: typedesc[Item]): untyped = stat_Item_mHoe_wood
template mHoe_stone*(T: typedesc[Item]): untyped = stat_Item_mHoe_stone
template mHoe_iron*(T: typedesc[Item]): untyped = stat_Item_mHoe_iron
template mHoe_diamond*(T: typedesc[Item]): untyped = stat_Item_mHoe_diamond
template mHoe_gold*(T: typedesc[Item]): untyped = stat_Item_mHoe_gold
template mSeeds_wheat*(T: typedesc[Item]): untyped = stat_Item_mSeeds_wheat
template mWheat*(T: typedesc[Item]): untyped = stat_Item_mWheat
template mBread*(T: typedesc[Item]): untyped = stat_Item_mBread
template mHelmet_leather*(T: typedesc[Item]): untyped = stat_Item_mHelmet_leather
template mChestplate_leather*(T: typedesc[Item]): untyped = stat_Item_mChestplate_leather
template mLeggings_leather*(T: typedesc[Item]): untyped = stat_Item_mLeggings_leather
template mBoots_leather*(T: typedesc[Item]): untyped = stat_Item_mBoots_leather
template mElytra*(T: typedesc[Item]): untyped = stat_Item_mElytra
template mHelmet_chain*(T: typedesc[Item]): untyped = stat_Item_mHelmet_chain
template mChestplate_chain*(T: typedesc[Item]): untyped = stat_Item_mChestplate_chain
template mLeggings_chain*(T: typedesc[Item]): untyped = stat_Item_mLeggings_chain
template mBoots_chain*(T: typedesc[Item]): untyped = stat_Item_mBoots_chain
template mHelmet_iron*(T: typedesc[Item]): untyped = stat_Item_mHelmet_iron
template mChestplate_iron*(T: typedesc[Item]): untyped = stat_Item_mChestplate_iron
template mLeggings_iron*(T: typedesc[Item]): untyped = stat_Item_mLeggings_iron
template mBoots_iron*(T: typedesc[Item]): untyped = stat_Item_mBoots_iron
template mHelmet_diamond*(T: typedesc[Item]): untyped = stat_Item_mHelmet_diamond
template mChestplate_diamond*(T: typedesc[Item]): untyped = stat_Item_mChestplate_diamond
template mLeggings_diamond*(T: typedesc[Item]): untyped = stat_Item_mLeggings_diamond
template mBoots_diamond*(T: typedesc[Item]): untyped = stat_Item_mBoots_diamond
template mHelmet_gold*(T: typedesc[Item]): untyped = stat_Item_mHelmet_gold
template mChestplate_gold*(T: typedesc[Item]): untyped = stat_Item_mChestplate_gold
template mLeggings_gold*(T: typedesc[Item]): untyped = stat_Item_mLeggings_gold
template mBoots_gold*(T: typedesc[Item]): untyped = stat_Item_mBoots_gold
template mFlint*(T: typedesc[Item]): untyped = stat_Item_mFlint
template mPorkChop_raw*(T: typedesc[Item]): untyped = stat_Item_mPorkChop_raw
template mPorkChop_cooked*(T: typedesc[Item]): untyped = stat_Item_mPorkChop_cooked
template mPainting*(T: typedesc[Item]): untyped = stat_Item_mPainting
template mChorusFruit*(T: typedesc[Item]): untyped = stat_Item_mChorusFruit
template mChorusFruitPopped*(T: typedesc[Item]): untyped = stat_Item_mChorusFruitPopped
template mApple_gold*(T: typedesc[Item]): untyped = stat_Item_mApple_gold
template mApple_enchanted*(T: typedesc[Item]): untyped = stat_Item_mApple_enchanted
template mSign*(T: typedesc[Item]): untyped = stat_Item_mSign
template mDoor_wood*(T: typedesc[Item]): untyped = stat_Item_mDoor_wood
template mBucket*(T: typedesc[Item]): untyped = stat_Item_mBucket
template mMinecart*(T: typedesc[Item]): untyped = stat_Item_mMinecart
template mSaddle*(T: typedesc[Item]): untyped = stat_Item_mSaddle
template mDoor_iron*(T: typedesc[Item]): untyped = stat_Item_mDoor_iron
template mRedStone*(T: typedesc[Item]): untyped = stat_Item_mRedStone
template mSnowBall*(T: typedesc[Item]): untyped = stat_Item_mSnowBall
template mBoat*(T: typedesc[Item]): untyped = stat_Item_mBoat
template mMobPlacer*(T: typedesc[Item]): untyped = stat_Item_mMobPlacer
template mExperiencePotionItem*(T: typedesc[Item]): untyped = stat_Item_mExperiencePotionItem
template mFireCharge*(T: typedesc[Item]): untyped = stat_Item_mFireCharge
template mPumpkinPie*(T: typedesc[Item]): untyped = stat_Item_mPumpkinPie
template mLeatherHorseArmor*(T: typedesc[Item]): untyped = stat_Item_mLeatherHorseArmor
template mIronHorseArmor*(T: typedesc[Item]): untyped = stat_Item_mIronHorseArmor
template mGoldHorseArmor*(T: typedesc[Item]): untyped = stat_Item_mGoldHorseArmor
template mDiamondHorseArmor*(T: typedesc[Item]): untyped = stat_Item_mDiamondHorseArmor
template mLead*(T: typedesc[Item]): untyped = stat_Item_mLead
template mLeather*(T: typedesc[Item]): untyped = stat_Item_mLeather
template mRabbitHide*(T: typedesc[Item]): untyped = stat_Item_mRabbitHide
template mBrick*(T: typedesc[Item]): untyped = stat_Item_mBrick
template mClay*(T: typedesc[Item]): untyped = stat_Item_mClay
template mReeds*(T: typedesc[Item]): untyped = stat_Item_mReeds
template mPaper*(T: typedesc[Item]): untyped = stat_Item_mPaper
template mBook*(T: typedesc[Item]): untyped = stat_Item_mBook
template mSlimeBall*(T: typedesc[Item]): untyped = stat_Item_mSlimeBall
template mChestMinecart*(T: typedesc[Item]): untyped = stat_Item_mChestMinecart
template mEgg*(T: typedesc[Item]): untyped = stat_Item_mEgg
template mCompass*(T: typedesc[Item]): untyped = stat_Item_mCompass
template mFishingRod*(T: typedesc[Item]): untyped = stat_Item_mFishingRod
template mClock*(T: typedesc[Item]): untyped = stat_Item_mClock
template mYellowDust*(T: typedesc[Item]): untyped = stat_Item_mYellowDust
template mCarrotOnAStick*(T: typedesc[Item]): untyped = stat_Item_mCarrotOnAStick
template mFish_raw_cod*(T: typedesc[Item]): untyped = stat_Item_mFish_raw_cod
template mFish_raw_salmon*(T: typedesc[Item]): untyped = stat_Item_mFish_raw_salmon
template mFish_raw_clownfish*(T: typedesc[Item]): untyped = stat_Item_mFish_raw_clownfish
template mFish_raw_pufferfish*(T: typedesc[Item]): untyped = stat_Item_mFish_raw_pufferfish
template mFish_cooked_cod*(T: typedesc[Item]): untyped = stat_Item_mFish_cooked_cod
template mFish_cooked_salmon*(T: typedesc[Item]): untyped = stat_Item_mFish_cooked_salmon
template mMelonSlice*(T: typedesc[Item]): untyped = stat_Item_mMelonSlice
template mSpeckled_melon*(T: typedesc[Item]): untyped = stat_Item_mSpeckled_melon
template mSeeds_pumpkin*(T: typedesc[Item]): untyped = stat_Item_mSeeds_pumpkin
template mSeeds_melon*(T: typedesc[Item]): untyped = stat_Item_mSeeds_melon
template mDye_powder*(T: typedesc[Item]): untyped = stat_Item_mDye_powder
template mBone*(T: typedesc[Item]): untyped = stat_Item_mBone
template mSugar*(T: typedesc[Item]): untyped = stat_Item_mSugar
template mCake*(T: typedesc[Item]): untyped = stat_Item_mCake
template mBed*(T: typedesc[Item]): untyped = stat_Item_mBed
template mRepeater*(T: typedesc[Item]): untyped = stat_Item_mRepeater
template mCookie*(T: typedesc[Item]): untyped = stat_Item_mCookie
template mPotato*(T: typedesc[Item]): untyped = stat_Item_mPotato
template mPotatoBaked*(T: typedesc[Item]): untyped = stat_Item_mPotatoBaked
template mCarrot*(T: typedesc[Item]): untyped = stat_Item_mCarrot
template mGoldenCarrot*(T: typedesc[Item]): untyped = stat_Item_mGoldenCarrot
template mBeetroot*(T: typedesc[Item]): untyped = stat_Item_mBeetroot
template mSeeds_beetroot*(T: typedesc[Item]): untyped = stat_Item_mSeeds_beetroot
template mBeetrootSoup*(T: typedesc[Item]): untyped = stat_Item_mBeetrootSoup
template mSpider_eye*(T: typedesc[Item]): untyped = stat_Item_mSpider_eye
template mFermented_spider_eye*(T: typedesc[Item]): untyped = stat_Item_mFermented_spider_eye
template mPoisonous_potato*(T: typedesc[Item]): untyped = stat_Item_mPoisonous_potato
template mSkull*(T: typedesc[Item]): untyped = stat_Item_mSkull
template mEnderpearl*(T: typedesc[Item]): untyped = stat_Item_mEnderpearl
template mEnderEye*(T: typedesc[Item]): untyped = stat_Item_mEnderEye
template mEndCrystal*(T: typedesc[Item]): untyped = stat_Item_mEndCrystal
template mBlazeRod*(T: typedesc[Item]): untyped = stat_Item_mBlazeRod
template mNether_wart*(T: typedesc[Item]): untyped = stat_Item_mNether_wart
template mGold_nugget*(T: typedesc[Item]): untyped = stat_Item_mGold_nugget
template mIron_nugget*(T: typedesc[Item]): untyped = stat_Item_mIron_nugget
template mBlazePowder*(T: typedesc[Item]): untyped = stat_Item_mBlazePowder
template mNetherStar*(T: typedesc[Item]): untyped = stat_Item_mNetherStar
template mShears*(T: typedesc[Item]): untyped = stat_Item_mShears
template mBeef_raw*(T: typedesc[Item]): untyped = stat_Item_mBeef_raw
template mBeef_cooked*(T: typedesc[Item]): untyped = stat_Item_mBeef_cooked
template mChicken_raw*(T: typedesc[Item]): untyped = stat_Item_mChicken_raw
template mChicken_cooked*(T: typedesc[Item]): untyped = stat_Item_mChicken_cooked
template mMutton_raw*(T: typedesc[Item]): untyped = stat_Item_mMutton_raw
template mMutton_cooked*(T: typedesc[Item]): untyped = stat_Item_mMutton_cooked
template mRotten_flesh*(T: typedesc[Item]): untyped = stat_Item_mRotten_flesh
template mRabbitRaw*(T: typedesc[Item]): untyped = stat_Item_mRabbitRaw
template mRabbitCooked*(T: typedesc[Item]): untyped = stat_Item_mRabbitCooked
template mRabbitStew*(T: typedesc[Item]): untyped = stat_Item_mRabbitStew
template mRabbitFoot*(T: typedesc[Item]): untyped = stat_Item_mRabbitFoot
template mNameTag*(T: typedesc[Item]): untyped = stat_Item_mNameTag
template mDoor_spruce*(T: typedesc[Item]): untyped = stat_Item_mDoor_spruce
template mDoor_birch*(T: typedesc[Item]): untyped = stat_Item_mDoor_birch
template mDoor_jungle*(T: typedesc[Item]): untyped = stat_Item_mDoor_jungle
template mDoor_acacia*(T: typedesc[Item]): untyped = stat_Item_mDoor_acacia
template mDoor_darkoak*(T: typedesc[Item]): untyped = stat_Item_mDoor_darkoak
template mGhast_tear*(T: typedesc[Item]): untyped = stat_Item_mGhast_tear
template mMagma_cream*(T: typedesc[Item]): untyped = stat_Item_mMagma_cream
template mBrewing_stand*(T: typedesc[Item]): untyped = stat_Item_mBrewing_stand
template mCauldron*(T: typedesc[Item]): untyped = stat_Item_mCauldron
template mEnchanted_book*(T: typedesc[Item]): untyped = stat_Item_mEnchanted_book
template mComparator*(T: typedesc[Item]): untyped = stat_Item_mComparator
template mNetherbrick*(T: typedesc[Item]): untyped = stat_Item_mNetherbrick
template mNetherQuartz*(T: typedesc[Item]): untyped = stat_Item_mNetherQuartz
template mTNTMinecart*(T: typedesc[Item]): untyped = stat_Item_mTNTMinecart
template mCommandBlockMinecart*(T: typedesc[Item]): untyped = stat_Item_mCommandBlockMinecart
template mPrismarineShard*(T: typedesc[Item]): untyped = stat_Item_mPrismarineShard
template mPrismarineCrystals*(T: typedesc[Item]): untyped = stat_Item_mPrismarineCrystals
template mEmerald*(T: typedesc[Item]): untyped = stat_Item_mEmerald
template mItemFrame*(T: typedesc[Item]): untyped = stat_Item_mItemFrame
template mFlowerPot*(T: typedesc[Item]): untyped = stat_Item_mFlowerPot
template mPotion*(T: typedesc[Item]): untyped = stat_Item_mPotion
template mSplash_potion*(T: typedesc[Item]): untyped = stat_Item_mSplash_potion
template mLingering_potion*(T: typedesc[Item]): untyped = stat_Item_mLingering_potion
template mGlass_bottle*(T: typedesc[Item]): untyped = stat_Item_mGlass_bottle
template mDragon_breath*(T: typedesc[Item]): untyped = stat_Item_mDragon_breath
template mHopperMinecart*(T: typedesc[Item]): untyped = stat_Item_mHopperMinecart
template mHopper*(T: typedesc[Item]): untyped = stat_Item_mHopper
template mFilledMap*(T: typedesc[Item]): untyped = stat_Item_mFilledMap
template mEmptyMap*(T: typedesc[Item]): untyped = stat_Item_mEmptyMap
template mPortfolioBook*(T: typedesc[Item]): untyped = stat_Item_mPortfolioBook
template mChalkboard*(T: typedesc[Item]): untyped = stat_Item_mChalkboard
template mCamera*(T: typedesc[Item]): untyped = stat_Item_mCamera
template mShulkerShell*(T: typedesc[Item]): untyped = stat_Item_mShulkerShell
template mTotem*(T: typedesc[Item]): untyped = stat_Item_mTotem
template WOOD*(T: typedesc[ItemTier]): untyped = stat_ItemTier_WOOD
template STONE*(T: typedesc[ItemTier]): untyped = stat_ItemTier_STONE
template IRON*(T: typedesc[ItemTier]): untyped = stat_ItemTier_IRON
template DIAMOND*(T: typedesc[ItemTier]): untyped = stat_ItemTier_DIAMOND
template GOLD*(T: typedesc[ItemTier]): untyped = stat_ItemTier_GOLD
template MAX_STACK_SIZE*(T: typedesc[ItemInstance]): untyped = stat_ItemInstance_MAX_STACK_SIZE
template TAG_DISPLAY*(T: typedesc[ItemInstance]): untyped = stat_ItemInstance_TAG_DISPLAY
template TAG_DISPLAY_NAME*(T: typedesc[ItemInstance]): untyped = stat_ItemInstance_TAG_DISPLAY_NAME
template TAG_LORE*(T: typedesc[ItemInstance]): untyped = stat_ItemInstance_TAG_LORE
template TAG_REPAIR_COST*(T: typedesc[ItemInstance]): untyped = stat_ItemInstance_TAG_REPAIR_COST
template TAG_ENCHANTS*(T: typedesc[ItemInstance]): untyped = stat_ItemInstance_TAG_ENCHANTS
template TAG_CAN_PLACE_ON*(T: typedesc[ItemInstance]): untyped = stat_ItemInstance_TAG_CAN_PLACE_ON
template TAG_CAN_DESTROY*(T: typedesc[ItemInstance]): untyped = stat_ItemInstance_TAG_CAN_DESTROY
template TAG_STORE_CAN_PLACE_ON*(T: typedesc[ItemInstance]): untyped = stat_ItemInstance_TAG_STORE_CAN_PLACE_ON
template TAG_STORE_CAN_DESTROY*(T: typedesc[ItemInstance]): untyped = stat_ItemInstance_TAG_STORE_CAN_DESTROY
template EMPTY_ITEM*(T: typedesc[ItemInstance]): untyped = stat_ItemInstance_EMPTY_ITEM
template ID*(T: typedesc[MapCloningRecipe]): untyped = stat_MapCloningRecipe_ID
template ID*(T: typedesc[MapExtendingRecipe]): untyped = stat_MapExtendingRecipe_ID
template TAG_MAP_SCALING*(T: typedesc[MapItem]): untyped = stat_MapItem_TAG_MAP_SCALING
template TAG_MAP_PLAYER_DISPLAY*(T: typedesc[MapItem]): untyped = stat_MapItem_TAG_MAP_PLAYER_DISPLAY
template TAG_MAP_UUID*(T: typedesc[MapItem]): untyped = stat_MapItem_TAG_MAP_UUID
template TAG_MAP_NAME_INDEX*(T: typedesc[MapItem]): untyped = stat_MapItem_TAG_MAP_NAME_INDEX
template ID*(T: typedesc[MapUpgradingRecipe]): untyped = stat_MapUpgradingRecipe_ID
template mKebab*(T: typedesc[Motive]): untyped = stat_Motive_mKebab
template mDefaultImage*(T: typedesc[Motive]): untyped = stat_Motive_mDefaultImage
template mAztec*(T: typedesc[Motive]): untyped = stat_Motive_mAztec
template mAlban*(T: typedesc[Motive]): untyped = stat_Motive_mAlban
template mAztec2*(T: typedesc[Motive]): untyped = stat_Motive_mAztec2
template mBomb*(T: typedesc[Motive]): untyped = stat_Motive_mBomb
template mPlant*(T: typedesc[Motive]): untyped = stat_Motive_mPlant
template mWasteland*(T: typedesc[Motive]): untyped = stat_Motive_mWasteland
template mPool*(T: typedesc[Motive]): untyped = stat_Motive_mPool
template mCourbet*(T: typedesc[Motive]): untyped = stat_Motive_mCourbet
template mSea*(T: typedesc[Motive]): untyped = stat_Motive_mSea
template mSunset*(T: typedesc[Motive]): untyped = stat_Motive_mSunset
template mCreebet*(T: typedesc[Motive]): untyped = stat_Motive_mCreebet
template mWanderer*(T: typedesc[Motive]): untyped = stat_Motive_mWanderer
template mGraham*(T: typedesc[Motive]): untyped = stat_Motive_mGraham
template mMatch*(T: typedesc[Motive]): untyped = stat_Motive_mMatch
template mBust*(T: typedesc[Motive]): untyped = stat_Motive_mBust
template mStage*(T: typedesc[Motive]): untyped = stat_Motive_mStage
template mVoid*(T: typedesc[Motive]): untyped = stat_Motive_mVoid
template mSkullAndRoses*(T: typedesc[Motive]): untyped = stat_Motive_mSkullAndRoses
template mWither*(T: typedesc[Motive]): untyped = stat_Motive_mWither
template mFighters*(T: typedesc[Motive]): untyped = stat_Motive_mFighters
template mPointer*(T: typedesc[Motive]): untyped = stat_Motive_mPointer
template mPigscene*(T: typedesc[Motive]): untyped = stat_Motive_mPigscene
template mBurningSkull*(T: typedesc[Motive]): untyped = stat_Motive_mBurningSkull
template mSkeleton*(T: typedesc[Motive]): untyped = stat_Motive_mSkeleton
template mDonkeyKong*(T: typedesc[Motive]): untyped = stat_Motive_mDonkeyKong
template mEarth*(T: typedesc[Motive]): untyped = stat_Motive_mEarth
template mWind*(T: typedesc[Motive]): untyped = stat_Motive_mWind
template mFire*(T: typedesc[Motive]): untyped = stat_Motive_mFire
template mWater*(T: typedesc[Motive]): untyped = stat_Motive_mWater
template mPotions*(T: typedesc[Potion]): untyped = stat_Potion_mPotions
template Water*(T: typedesc[Potion]): untyped = stat_Potion_Water
template Mundane*(T: typedesc[Potion]): untyped = stat_Potion_Mundane
template LongMundane*(T: typedesc[Potion]): untyped = stat_Potion_LongMundane
template Thick*(T: typedesc[Potion]): untyped = stat_Potion_Thick
template Awkward*(T: typedesc[Potion]): untyped = stat_Potion_Awkward
template Nightvision*(T: typedesc[Potion]): untyped = stat_Potion_Nightvision
template LongNightvision*(T: typedesc[Potion]): untyped = stat_Potion_LongNightvision
template Invisibility*(T: typedesc[Potion]): untyped = stat_Potion_Invisibility
template LongInvisibility*(T: typedesc[Potion]): untyped = stat_Potion_LongInvisibility
template Leaping*(T: typedesc[Potion]): untyped = stat_Potion_Leaping
template LongLeaping*(T: typedesc[Potion]): untyped = stat_Potion_LongLeaping
template StrongLeaping*(T: typedesc[Potion]): untyped = stat_Potion_StrongLeaping
template FireResistance*(T: typedesc[Potion]): untyped = stat_Potion_FireResistance
template LongFireResistance*(T: typedesc[Potion]): untyped = stat_Potion_LongFireResistance
template Swiftness*(T: typedesc[Potion]): untyped = stat_Potion_Swiftness
template LongSwiftness*(T: typedesc[Potion]): untyped = stat_Potion_LongSwiftness
template StrongSwiftness*(T: typedesc[Potion]): untyped = stat_Potion_StrongSwiftness
template Slowness*(T: typedesc[Potion]): untyped = stat_Potion_Slowness
template LongSlowness*(T: typedesc[Potion]): untyped = stat_Potion_LongSlowness
template WaterBreathing*(T: typedesc[Potion]): untyped = stat_Potion_WaterBreathing
template LongWaterBreathing*(T: typedesc[Potion]): untyped = stat_Potion_LongWaterBreathing
template Healing*(T: typedesc[Potion]): untyped = stat_Potion_Healing
template StrongHealing*(T: typedesc[Potion]): untyped = stat_Potion_StrongHealing
template Harming*(T: typedesc[Potion]): untyped = stat_Potion_Harming
template StrongHarming*(T: typedesc[Potion]): untyped = stat_Potion_StrongHarming
template Poison*(T: typedesc[Potion]): untyped = stat_Potion_Poison
template LongPoison*(T: typedesc[Potion]): untyped = stat_Potion_LongPoison
template StrongPoison*(T: typedesc[Potion]): untyped = stat_Potion_StrongPoison
template Regeneration*(T: typedesc[Potion]): untyped = stat_Potion_Regeneration
template LongRegeneration*(T: typedesc[Potion]): untyped = stat_Potion_LongRegeneration
template StrongRegeneration*(T: typedesc[Potion]): untyped = stat_Potion_StrongRegeneration
template Strength*(T: typedesc[Potion]): untyped = stat_Potion_Strength
template LongStrength*(T: typedesc[Potion]): untyped = stat_Potion_LongStrength
template StrongStrength*(T: typedesc[Potion]): untyped = stat_Potion_StrongStrength
template Weakness*(T: typedesc[Potion]): untyped = stat_Potion_Weakness
template LongWeakness*(T: typedesc[Potion]): untyped = stat_Potion_LongWeakness
template Wither*(T: typedesc[Potion]): untyped = stat_Potion_Wither
template mLastId*(T: typedesc[Potion]): untyped = stat_Potion_mLastId
template mPotionMixes*(T: typedesc[PotionBrewing]): untyped = stat_PotionBrewing_mPotionMixes
template mContainerMixes*(T: typedesc[PotionBrewing]): untyped = stat_PotionBrewing_mContainerMixes
template mValidIngredients*(T: typedesc[PotionBrewing]): untyped = stat_PotionBrewing_mValidIngredients
template mValidContainers*(T: typedesc[PotionBrewing]): untyped = stat_PotionBrewing_mValidContainers
template THORNS_CHANCE_PER_LEVEL*(T: typedesc[ProtectionEnchant]): untyped = stat_ProtectionEnchant_THORNS_CHANCE_PER_LEVEL
template mInstance*(T: typedesc[Recipes]): untyped = stat_Recipes_mInstance
template ID*(T: typedesc[RepairItemRecipe]): untyped = stat_RepairItemRecipe_ID
template ID*(T: typedesc[ShulkerBoxRecipe]): untyped = stat_ShulkerBoxRecipe_ID
template SPLASH_RANGE*(T: typedesc[DragonFireball]): untyped = stat_DragonFireball_SPLASH_RANGE
template HEAL_DISTANCE*(T: typedesc[EnderCrystal]): untyped = stat_EnderCrystal_HEAL_DISTANCE
template GROWL_INTERVAL_MIN*(T: typedesc[EnderDragon]): untyped = stat_EnderDragon_GROWL_INTERVAL_MIN
template GROWL_INTERVAL_MAX*(T: typedesc[EnderDragon]): untyped = stat_EnderDragon_GROWL_INTERVAL_MAX
template SITTING_ALLOWED_DAMAGE_PERCENTAGE*(T: typedesc[EnderDragon]): untyped = stat_EnderDragon_SITTING_ALLOWED_DAMAGE_PERCENTAGE
template mMayTake*(T: typedesc[EnderMan]): untyped = stat_EnderMan_mMayTake
template mMayTakeIsSetup*(T: typedesc[EnderMan]): untyped = stat_EnderMan_mMayTakeIsSetup
template SPEED_MODIFIER_ATTACKING_UUID*(T: typedesc[EnderMan]): untyped = stat_EnderMan_SPEED_MODIFIER_ATTACKING_UUID
template SPEED_MODIFIER_ATTACKING*(T: typedesc[EnderMan]): untyped = stat_EnderMan_SPEED_MODIFIER_ATTACKING
template ATTACK_TIME*(T: typedesc[Guardian]): untyped = stat_Guardian_ATTACK_TIME
template FIRST_DAMAGE_TIME*(T: typedesc[Guardian]): untyped = stat_Guardian_FIRST_DAMAGE_TIME
template DATA_AGE*(T: typedesc[Horse]): untyped = stat_Horse_DATA_AGE
template DONKEY_CHEST_COUNT*(T: typedesc[Horse]): untyped = stat_Horse_DONKEY_CHEST_COUNT
template ITEMS_SIZE*(T: typedesc[MinecartChest]): untyped = stat_MinecartChest_ITEMS_SIZE
template DEFAULT_FUSE_LENGTH*(T: typedesc[MinecartTNT]): untyped = stat_MinecartTNT_DEFAULT_FUSE_LENGTH
template SKIN_ID_TAG*(T: typedesc[Npc]): untyped = stat_Npc_SKIN_ID_TAG
template Skins*(T: typedesc[Npc]): untyped = stat_Npc_Skins
template SNEAK_SPEED_MOD*(T: typedesc[Ocelot]): untyped = stat_Ocelot_SNEAK_SPEED_MOD
template WALK_SPEED_MOD*(T: typedesc[Ocelot]): untyped = stat_Ocelot_WALK_SPEED_MOD
template FOLLOW_SPEED_MOD*(T: typedesc[Ocelot]): untyped = stat_Ocelot_FOLLOW_SPEED_MOD
template SPRINT_SPEED_MOD*(T: typedesc[Ocelot]): untyped = stat_Ocelot_SPRINT_SPEED_MOD
template SPEED_MODIFIER_ATTACK_UUID*(T: typedesc[PigZombie]): untyped = stat_PigZombie_SPEED_MODIFIER_ATTACK_UUID
template STAND_ANIMATION_TICKS*(T: typedesc[PolarBear]): untyped = stat_PolarBear_STAND_ANIMATION_TICKS
template EAT_ANIMATION_TICKS*(T: typedesc[Sheep]): untyped = stat_Sheep_EAT_ANIMATION_TICKS
template COVERED_ARMOR_MODIFIER_UUID*(T: typedesc[Shulker]): untyped = stat_Shulker_COVERED_ARMOR_MODIFIER_UUID
template COVERED_ARMOR_MODIFIER*(T: typedesc[Shulker]): untyped = stat_Shulker_COVERED_ARMOR_MODIFIER
template SPEED_MODIFIER_ATTACK_UUID*(T: typedesc[Skeleton]): untyped = stat_Skeleton_SPEED_MODIFIER_ATTACK_UUID
template SPLASH_RANGE*(T: typedesc[ThrownPotion]): untyped = stat_ThrownPotion_SPLASH_RANGE
template DATA_USING_ITEM*(T: typedesc[Witch]): untyped = stat_Witch_DATA_USING_ITEM
template SPEED_MODIFIER_DRINKING_UUID*(T: typedesc[Witch]): untyped = stat_Witch_SPEED_MODIFIER_DRINKING_UUID
template SPEED_MODIFIER_DRINKING*(T: typedesc[Witch]): untyped = stat_Witch_SPEED_MODIFIER_DRINKING
template TIME_BEFORE_MOVING*(T: typedesc[WitherBoss]): untyped = stat_WitherBoss_TIME_BEFORE_MOVING
template MAX_HEALTH_CAP_UUID*(T: typedesc[WitherBoss]): untyped = stat_WitherBoss_MAX_HEALTH_CAP_UUID
template SPAWN_BONUS_UUID*(T: typedesc[Zombie]): untyped = stat_Zombie_SPAWN_BONUS_UUID
template SPAWN_REINFORCEMENTS_CHANCE*(T: typedesc[Zombie]): untyped = stat_Zombie_SPAWN_REINFORCEMENTS_CHANCE
template SIGNAL_NONE*(T: typedesc[Redstone]): untyped = stat_Redstone_SIGNAL_NONE
template SIGNAL_MIN*(T: typedesc[Redstone]): untyped = stat_Redstone_SIGNAL_MIN
template SIGNAL_MAX*(T: typedesc[Redstone]): untyped = stat_Redstone_SIGNAL_MAX
template levelStorageName*(T: typedesc[ExternalFileLevelStorageSource]): untyped = stat_ExternalFileLevelStorageSource_levelStorageName
template LOCAL_PLAYER_TAG*(T: typedesc[LevelStorage]): untyped = stat_LevelStorage_LOCAL_PLAYER_TAG
template mOverwriteSettings*(T: typedesc[EndCityPieces]): untyped = stat_EndCityPieces_mOverwriteSettings
template mInsertSettings*(T: typedesc[EndCityPieces]): untyped = stat_EndCityPieces_mInsertSettings
template towerBridges*(T: typedesc[EndCityPieces]): untyped = stat_EndCityPieces_towerBridges
template fatTowerBridges*(T: typedesc[EndCityPieces]): untyped = stat_EndCityPieces_fatTowerBridges
template MAX_TICKS_BEFORE_DRAGON_RESPAWN*(T: typedesc[EndDragonFight]): untyped = stat_EndDragonFight_MAX_TICKS_BEFORE_DRAGON_RESPAWN
template TIME_BETWEEN_CRYSTAL_SCANS*(T: typedesc[EndDragonFight]): untyped = stat_EndDragonFight_TIME_BETWEEN_CRYSTAL_SCANS
template TIME_BETWEEN_PORTAL_SCANS*(T: typedesc[EndDragonFight]): untyped = stat_EndDragonFight_TIME_BETWEEN_PORTAL_SCANS
template TIME_BETWEEN_PLAYER_SCANS*(T: typedesc[EndDragonFight]): untyped = stat_EndDragonFight_TIME_BETWEEN_PLAYER_SCANS
template ARENA_SIZE_CHUNKS*(T: typedesc[EndDragonFight]): untyped = stat_EndDragonFight_ARENA_SIZE_CHUNKS
template GATEWAY_COUNT*(T: typedesc[EndDragonFight]): untyped = stat_EndDragonFight_GATEWAY_COUNT
template GATEWAY_DISTANCE*(T: typedesc[EndDragonFight]): untyped = stat_EndDragonFight_GATEWAY_DISTANCE
template RESPAWN_PILLAR_INTERVAl*(T: typedesc[EndDragonFight]): untyped = stat_EndDragonFight_RESPAWN_PILLAR_INTERVAl
template mPortalPattern*(T: typedesc[EndPortalShape]): untyped = stat_EndPortalShape_mPortalPattern
template STRUCTURE_LOCATION_IGLOO_TRAPDOOR*(T: typedesc[Igloo]): untyped = stat_Igloo_STRUCTURE_LOCATION_IGLOO_TRAPDOOR
template STRUCTURE_LOCATION_IGLOO_NO_TRAPDOOR*(T: typedesc[Igloo]): untyped = stat_Igloo_STRUCTURE_LOCATION_IGLOO_NO_TRAPDOOR
template STRUCTURE_LOCATION_LADDER*(T: typedesc[Igloo]): untyped = stat_Igloo_STRUCTURE_LOCATION_LADDER
template STRUCTURE_LOCATION_LABORATORY*(T: typedesc[Igloo]): untyped = stat_Igloo_STRUCTURE_LOCATION_LABORATORY
template stoneSelector*(T: typedesc[JunglePyramidPiece]): untyped = stat_JunglePyramidPiece_stoneSelector
template mLeftWingIndex*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mLeftWingIndex
template mRightWingIndex*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mRightWingIndex
template mPenthouseIndex*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mPenthouseIndex
template mBaseGray*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mBaseGray
template mBaseLight*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mBaseLight
template mBaseBlack*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mBaseBlack
template mDotDeco*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mDotDeco
template mLampBlock*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mLampBlock
template mFillBlock*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mFillBlock
template mGridroomSourceIndex*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mGridroomSourceIndex
template mGridroomTopConnectIndex*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mGridroomTopConnectIndex
template mGridroomLeftWingConnectIndex*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mGridroomLeftWingConnectIndex
template mGridroomRightWingConnectIndex*(T: typedesc[OceanMonumentPiece]): untyped = stat_OceanMonumentPiece_mGridroomRightWingConnectIndex
template PORTAL_FILE_ID*(T: typedesc[PortalForcer]): untyped = stat_PortalForcer_PORTAL_FILE_ID
template smoothStoneSelector*(T: typedesc[StrongholdPiece]): untyped = stat_StrongholdPiece_smoothStoneSelector
template INTEGRITY_MAX*(T: typedesc[StructureSettings]): untyped = stat_StructureSettings_INTEGRITY_MAX
template INTEGRITY_MIN*(T: typedesc[StructureSettings]): untyped = stat_StructureSettings_INTEGRITY_MIN
template MAX_STRUCTURE_SIZE*(T: typedesc[StructureSettings]): untyped = stat_StructureSettings_MAX_STRUCTURE_SIZE
template STRUCTURE_VERSION*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_STRUCTURE_VERSION
template CHUNK_SIZE*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_CHUNK_SIZE
template SIZE_TAG*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_SIZE_TAG
template AUTHOR_TAG*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_AUTHOR_TAG
template VERSION_TAG*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_VERSION_TAG
template PALETTE_TAG*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_PALETTE_TAG
template BLOCKS_TAG*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_BLOCKS_TAG
template BLOCK_TAG_POS*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_BLOCK_TAG_POS
template BLOCK_TAG_STATE*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_BLOCK_TAG_STATE
template BLOCK_TAG_NBT*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_BLOCK_TAG_NBT
template ENTITIES_TAG*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_ENTITIES_TAG
template ENTITY_TAG_POS*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_ENTITY_TAG_POS
template ENTITY_TAG_BLOCKPOS*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_ENTITY_TAG_BLOCKPOS
template ENTITY_TAG_NBT*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_ENTITY_TAG_NBT
template MINECRAFT_PREFIX*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_MINECRAFT_PREFIX
template defaultSettings*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_defaultSettings
template rotatableBlocks*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_rotatableBlocks
template rotatableBlocksReady*(T: typedesc[StructureTemplate]): untyped = stat_StructureTemplate_rotatableBlocksReady
template mossyStoneSelector*(T: typedesc[VillagePiece]): untyped = stat_VillagePiece_mossyStoneSelector
template INVULNERABLE*(T: typedesc[Abilities]): untyped = stat_Abilities_INVULNERABLE
template FLYING*(T: typedesc[Abilities]): untyped = stat_Abilities_FLYING
template INSTABUILD*(T: typedesc[Abilities]): untyped = stat_Abilities_INSTABUILD
template LIGHTNING*(T: typedesc[Abilities]): untyped = stat_Abilities_LIGHTNING
template FLYSPEED*(T: typedesc[Abilities]): untyped = stat_Abilities_FLYSPEED
template WALKSPEED*(T: typedesc[Abilities]): untyped = stat_Abilities_WALKSPEED
template NOCLIP*(T: typedesc[Abilities]): untyped = stat_Abilities_NOCLIP
template MAYFLY*(T: typedesc[Abilities]): untyped = stat_Abilities_MAYFLY
template WORLDBUILDER*(T: typedesc[Abilities]): untyped = stat_Abilities_WORLDBUILDER
template MUTED*(T: typedesc[Abilities]): untyped = stat_Abilities_MUTED
template tAG*(T: typedesc[Abilities]): untyped = stat_Abilities_TAG
template AIR*(T: typedesc[BlockID]): untyped = stat_BlockID_AIR
template mFeatureNames*(T: typedesc[ChunkSource]): untyped = stat_ChunkSource_mFeatureNames
template mFeatureIds*(T: typedesc[ChunkSource]): untyped = stat_ChunkSource_mFeatureIds
template threadBatch*(T: typedesc[DBChunkStorage]): untyped = stat_DBChunkStorage_threadBatch
template threadBuffer*(T: typedesc[DBChunkStorage]): untyped = stat_DBChunkStorage_threadBuffer
template MOON_BRIGHTNESS_PER_PHASE*(T: typedesc[Dimension]): untyped = stat_Dimension_MOON_BRIGHTNESS_PER_PHASE
template g_fishRewardMgr*(T: typedesc[FishRewardMgr]): untyped = stat_FishRewardMgr_g_fishRewardMgr
template AIR*(T: typedesc[FullBlock]): untyped = stat_FullBlock_AIR
template PICKRANGE_VR_SURVIVAL*(T: typedesc[GameMode]): untyped = stat_GameMode_PICKRANGE_VR_SURVIVAL
template PICKRANGE_VR_CREATIVE*(T: typedesc[GameMode]): untyped = stat_GameMode_PICKRANGE_VR_CREATIVE
template PICKRANGE_MOUSE*(T: typedesc[GameMode]): untyped = stat_GameMode_PICKRANGE_MOUSE
template PICKRANGE_GAMEPAD*(T: typedesc[GameMode]): untyped = stat_GameMode_PICKRANGE_GAMEPAD
template PICKRANGE_TOUCH_CREATIVE*(T: typedesc[GameMode]): untyped = stat_GameMode_PICKRANGE_TOUCH_CREATIVE
template PICKRANGE_TOUCH_SURVIVAL*(T: typedesc[GameMode]): untyped = stat_GameMode_PICKRANGE_TOUCH_SURVIVAL
template PICKRANGE_SERVER_MAXIMUM*(T: typedesc[GameMode]): untyped = stat_GameMode_PICKRANGE_SERVER_MAXIMUM
template COMMAND_BLOCK_OUTPUT*(T: typedesc[GameRules]): untyped = stat_GameRules_COMMAND_BLOCK_OUTPUT
template DO_DAYLIGHT_CYCLE*(T: typedesc[GameRules]): untyped = stat_GameRules_DO_DAYLIGHT_CYCLE
template DO_ENTITY_DROPS*(T: typedesc[GameRules]): untyped = stat_GameRules_DO_ENTITY_DROPS
template DO_FIRE_TICK*(T: typedesc[GameRules]): untyped = stat_GameRules_DO_FIRE_TICK
template DO_MOB_LOOT*(T: typedesc[GameRules]): untyped = stat_GameRules_DO_MOB_LOOT
template DO_MOB_SPAWNING*(T: typedesc[GameRules]): untyped = stat_GameRules_DO_MOB_SPAWNING
template DO_TILE_DROPS*(T: typedesc[GameRules]): untyped = stat_GameRules_DO_TILE_DROPS
template DO_WEATHER_CYCLE*(T: typedesc[GameRules]): untyped = stat_GameRules_DO_WEATHER_CYCLE
template DROWNING_DAMAGE*(T: typedesc[GameRules]): untyped = stat_GameRules_DROWNING_DAMAGE
template FALL_DAMAGE*(T: typedesc[GameRules]): untyped = stat_GameRules_FALL_DAMAGE
template FIRE_DAMAGE*(T: typedesc[GameRules]): untyped = stat_GameRules_FIRE_DAMAGE
template KEEP_INVENTORY*(T: typedesc[GameRules]): untyped = stat_GameRules_KEEP_INVENTORY
template MOB_GRIEFING*(T: typedesc[GameRules]): untyped = stat_GameRules_MOB_GRIEFING
template PVP*(T: typedesc[GameRules]): untyped = stat_GameRules_PVP
template SEND_COMMAND_FEEDBACK*(T: typedesc[GameRules]): untyped = stat_GameRules_SEND_COMMAND_FEEDBACK
template GLOBAL_MUTE*(T: typedesc[GameRules]): untyped = stat_GameRules_GLOBAL_MUTE
template ALLOW_DESTRUCTIVE_OBJECTS*(T: typedesc[GameRules]): untyped = stat_GameRules_ALLOW_DESTRUCTIVE_OBJECTS
template ALLOW_MOBS*(T: typedesc[GameRules]): untyped = stat_GameRules_ALLOW_MOBS
template tickingChunksOffset*(T: typedesc[Level]): untyped = stat_Level_tickingChunksOffset
template playerColors*(T: typedesc[Level]): untyped = stat_Level_playerColors
template playerColorsReady*(T: typedesc[Level]): untyped = stat_Level_playerColorsReady
template EXTENSION_VANILLA*(T: typedesc[LevelArchiver]): untyped = stat_LevelArchiver_EXTENSION_VANILLA
template EXTENSION_TEMPLATE*(T: typedesc[LevelArchiver]): untyped = stat_LevelArchiver_EXTENSION_TEMPLATE
template EXTENSION_RESOURCEPACK*(T: typedesc[LevelArchiver]): untyped = stat_LevelArchiver_EXTENSION_RESOURCEPACK
template IMPORT_LOCK_FILE*(T: typedesc[LevelArchiver]): untyped = stat_LevelArchiver_IMPORT_LOCK_FILE
template UPDATE_MAP_BIT_SHIFT*(T: typedesc[LevelChunk]): untyped = stat_LevelChunk_UPDATE_MAP_BIT_SHIFT
template mPool*(T: typedesc[LevelChunk]): untyped = stat_LevelChunk_mPool
template mTickRandom*(T: typedesc[LevelChunk]): untyped = stat_LevelChunk_mTickRandom
template MAP_SIZE*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_SIZE
template HALF_MAP_SIZE*(T: typedesc[MapConstants]): untyped = stat_MapConstants_HALF_MAP_SIZE
template MAX_SCALE*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAX_SCALE
template DEFAULT_SCALE*(T: typedesc[MapConstants]): untyped = stat_MapConstants_DEFAULT_SCALE
template MAP_HANDS_HEIGHT_SCALE*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_HANDS_HEIGHT_SCALE
template MAP_HANDS_TILT_SCALE*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_HANDS_TILT_SCALE
template MAP_PLAYER_PITCH_SCALE*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_PLAYER_PITCH_SCALE
template MAP_PRE_ROT_SCALE*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_PRE_ROT_SCALE
template MAP_FINAL_SCALE*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_FINAL_SCALE
template MAP_BORDER*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_BORDER
template MAP_HEIGHT*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_HEIGHT
template MAP_WIDTH*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_WIDTH
template MAP_SWING_POS_SCALE*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_SWING_POS_SCALE
template MAP_HANDS_POS*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_HANDS_POS
template MAP_HANDS_ROT*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_HANDS_ROT
template MAP_RIGHTHAND_ROT*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_RIGHTHAND_ROT
template MAP_RIGHTHAND_POS*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_RIGHTHAND_POS
template MAP_LEFTHAND_ROT*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_LEFTHAND_ROT
template MAP_LEFTHAND_POS*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_LEFTHAND_POS
template MAP_SWING_ROT*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_SWING_ROT
template MAP_GLOBAL_ROT*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_GLOBAL_ROT
template MAP_GLOBAL_POS*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_GLOBAL_POS
template MAP_NORMAL*(T: typedesc[MapConstants]): untyped = stat_MapConstants_MAP_NORMAL
template mMaterials*(T: typedesc[Material]): untyped = stat_Material_mMaterials
template mInitialized*(T: typedesc[Material]): untyped = stat_Material_mInitialized
template initialized*(T: typedesc[Minecraft]): untyped = stat_Minecraft_initialized
template nullGameCallbacks*(T: typedesc[ServerInstance]): untyped = stat_ServerInstance_nullGameCallbacks
template nullSoundPlayer*(T: typedesc[ServerInstance]): untyped = stat_ServerInstance_nullSoundPlayer
template nullSkinInfoFactory*(T: typedesc[ServerInstance]): untyped = stat_ServerInstance_nullSkinInfoFactory
template SPAWN_RING_OFFSETS*(T: typedesc[Spawner]): untyped = stat_Spawner_SPAWN_RING_OFFSETS
template mPool*(T: typedesc[SubChunk]): untyped = stat_SubChunk_mPool
template mDarkSubChunk*(T: typedesc[SubChunkRelighter]): untyped = stat_SubChunkRelighter_mDarkSubChunk
template mLitSubChunk*(T: typedesc[SubChunkRelighter]): untyped = stat_SubChunkRelighter_mLitSubChunk
template mStaticsReady*(T: typedesc[SubChunkRelighter]): untyped = stat_SubChunkRelighter_mStaticsReady
template AMBIENT_MULTIPLIER*(T: typedesc[TheEndDimension]): untyped = stat_TheEndDimension_AMBIENT_MULTIPLIER
template RAIN_TEMP_THRESHOLD*(T: typedesc[Biome]): untyped = stat_Biome_RAIN_TEMP_THRESHOLD
template DEFAULT_WATER_COLOR*(T: typedesc[Biome]): untyped = stat_Biome_DEFAULT_WATER_COLOR
template DEFAULT_UNDERWATER_COLOR*(T: typedesc[Biome]): untyped = stat_Biome_DEFAULT_UNDERWATER_COLOR
template HEIGHTS_DEFAULT*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_DEFAULT
template HEIGHTS_RIVER*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_RIVER
template HEIGHTS_OCEAN*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_OCEAN
template HEIGHTS_DEEP_OCEAN*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_DEEP_OCEAN
template HEIGHTS_LOWLANDS*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_LOWLANDS
template HEIGHTS_TAIGA*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_TAIGA
template HEIGHTS_MOUNTAINS*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_MOUNTAINS
template HEIGHTS_HIGHLANDS*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_HIGHLANDS
template HEIGHTS_EXTREME*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_EXTREME
template HEIGHTS_BEACH*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_BEACH
template HEIGHTS_STONE_BEACH*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_STONE_BEACH
template HEIGHTS_MUSHROOM*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_MUSHROOM
template HEIGHTS_SWAMPLAND*(T: typedesc[Biome]): untyped = stat_Biome_HEIGHTS_SWAMPLAND
template ocean*(T: typedesc[Biome]): untyped = stat_Biome_ocean
template plains*(T: typedesc[Biome]): untyped = stat_Biome_plains
template desert*(T: typedesc[Biome]): untyped = stat_Biome_desert
template extremeHills*(T: typedesc[Biome]): untyped = stat_Biome_extremeHills
template forest*(T: typedesc[Biome]): untyped = stat_Biome_forest
template taiga*(T: typedesc[Biome]): untyped = stat_Biome_taiga
template swampland*(T: typedesc[Biome]): untyped = stat_Biome_swampland
template river*(T: typedesc[Biome]): untyped = stat_Biome_river
template hell*(T: typedesc[Biome]): untyped = stat_Biome_hell
template sky*(T: typedesc[Biome]): untyped = stat_Biome_sky
template frozenOcean*(T: typedesc[Biome]): untyped = stat_Biome_frozenOcean
template frozenRiver*(T: typedesc[Biome]): untyped = stat_Biome_frozenRiver
template iceFlats*(T: typedesc[Biome]): untyped = stat_Biome_iceFlats
template iceMountains*(T: typedesc[Biome]): untyped = stat_Biome_iceMountains
template mushroomIsland*(T: typedesc[Biome]): untyped = stat_Biome_mushroomIsland
template mushroomIslandShore*(T: typedesc[Biome]): untyped = stat_Biome_mushroomIslandShore
template beaches*(T: typedesc[Biome]): untyped = stat_Biome_beaches
template desertHills*(T: typedesc[Biome]): untyped = stat_Biome_desertHills
template forestHills*(T: typedesc[Biome]): untyped = stat_Biome_forestHills
template taigaHills*(T: typedesc[Biome]): untyped = stat_Biome_taigaHills
template smallerExtremeHills*(T: typedesc[Biome]): untyped = stat_Biome_smallerExtremeHills
template jungle*(T: typedesc[Biome]): untyped = stat_Biome_jungle
template jungleHills*(T: typedesc[Biome]): untyped = stat_Biome_jungleHills
template jungleEdge*(T: typedesc[Biome]): untyped = stat_Biome_jungleEdge
template deepOcean*(T: typedesc[Biome]): untyped = stat_Biome_deepOcean
template stoneBeach*(T: typedesc[Biome]): untyped = stat_Biome_stoneBeach
template coldBeach*(T: typedesc[Biome]): untyped = stat_Biome_coldBeach
template birchForest*(T: typedesc[Biome]): untyped = stat_Biome_birchForest
template birchForestHills*(T: typedesc[Biome]): untyped = stat_Biome_birchForestHills
template roofedForest*(T: typedesc[Biome]): untyped = stat_Biome_roofedForest
template taigaCold*(T: typedesc[Biome]): untyped = stat_Biome_taigaCold
template taigaColdHills*(T: typedesc[Biome]): untyped = stat_Biome_taigaColdHills
template redwoodTaiga*(T: typedesc[Biome]): untyped = stat_Biome_redwoodTaiga
template redwoodTaigaHills*(T: typedesc[Biome]): untyped = stat_Biome_redwoodTaigaHills
template extremeHillsWithTrees*(T: typedesc[Biome]): untyped = stat_Biome_extremeHillsWithTrees
template savanna*(T: typedesc[Biome]): untyped = stat_Biome_savanna
template savannaRock*(T: typedesc[Biome]): untyped = stat_Biome_savannaRock
template mesa*(T: typedesc[Biome]): untyped = stat_Biome_mesa
template mesaRock*(T: typedesc[Biome]): untyped = stat_Biome_mesaRock
template mesaClearRock*(T: typedesc[Biome]): untyped = stat_Biome_mesaClearRock
template plainsMutated*(T: typedesc[Biome]): untyped = stat_Biome_plainsMutated
template desertMutated*(T: typedesc[Biome]): untyped = stat_Biome_desertMutated
template forestMutated*(T: typedesc[Biome]): untyped = stat_Biome_forestMutated
template taigaMutated*(T: typedesc[Biome]): untyped = stat_Biome_taigaMutated
template swamplandMutated*(T: typedesc[Biome]): untyped = stat_Biome_swamplandMutated
template iceFlatsMutated*(T: typedesc[Biome]): untyped = stat_Biome_iceFlatsMutated
template jungleMutated*(T: typedesc[Biome]): untyped = stat_Biome_jungleMutated
template jungleEdgeMutated*(T: typedesc[Biome]): untyped = stat_Biome_jungleEdgeMutated
template taigaColdMutated*(T: typedesc[Biome]): untyped = stat_Biome_taigaColdMutated
template savannaMutated*(T: typedesc[Biome]): untyped = stat_Biome_savannaMutated
template savannaRockMutated*(T: typedesc[Biome]): untyped = stat_Biome_savannaRockMutated
template mesaMutated*(T: typedesc[Biome]): untyped = stat_Biome_mesaMutated
template mesaRockMutated*(T: typedesc[Biome]): untyped = stat_Biome_mesaRockMutated
template mesaClearRockMutated*(T: typedesc[Biome]): untyped = stat_Biome_mesaClearRockMutated
template birchForestMutated*(T: typedesc[Biome]): untyped = stat_Biome_birchForestMutated
template birchForestHillsMutated*(T: typedesc[Biome]): untyped = stat_Biome_birchForestHillsMutated
template roofedForestMutated*(T: typedesc[Biome]): untyped = stat_Biome_roofedForestMutated
template redwoodTaigaMutated*(T: typedesc[Biome]): untyped = stat_Biome_redwoodTaigaMutated
template extremeHillsMutated*(T: typedesc[Biome]): untyped = stat_Biome_extremeHillsMutated
template extremeHillsWithTreesMutated*(T: typedesc[Biome]): untyped = stat_Biome_extremeHillsWithTreesMutated
template redwoodTaigaHillsMutated*(T: typedesc[Biome]): untyped = stat_Biome_redwoodTaigaHillsMutated
template DEFAULT*(T: typedesc[Biome]): untyped = stat_Biome_DEFAULT
template emptyMobList*(T: typedesc[Biome]): untyped = stat_Biome_emptyMobList
template defaultTotalEnemyWeight*(T: typedesc[Biome]): untyped = stat_Biome_defaultTotalEnemyWeight
template defaultTotalFriendlyWeight*(T: typedesc[Biome]): untyped = stat_Biome_defaultTotalFriendlyWeight
template EMPTY_MOBLIST2*(T: typedesc[Biome]): untyped = stat_Biome_EMPTY_MOBLIST2
template mBiomes*(T: typedesc[Biome]): untyped = stat_Biome_mBiomes
template MIN_DEPTH*(T: typedesc[BiomeBiomeHeight]): untyped = stat_BiomeBiomeHeight_MIN_DEPTH
template SNOW_CUTOFF*(T: typedesc[BiomeDecorator]): untyped = stat_BiomeDecorator_SNOW_CUTOFF
template SNOW_SCALE*(T: typedesc[BiomeDecorator]): untyped = stat_BiomeDecorator_SNOW_SCALE
template gaussianKernel*(T: typedesc[BiomeDecorator]): untyped = stat_BiomeDecorator_gaussianKernel
template PODIUM_RADIUS*(T: typedesc[EndPodiumFeature]): untyped = stat_EndPodiumFeature_PODIUM_RADIUS
template PODIUM_PILLAR_HEIGHT*(T: typedesc[EndPodiumFeature]): untyped = stat_EndPodiumFeature_PODIUM_PILLAR_HEIGHT
template RIM_RADIUS*(T: typedesc[EndPodiumFeature]): untyped = stat_EndPodiumFeature_RIM_RADIUS
template CORNER_ROUNDING*(T: typedesc[EndPodiumFeature]): untyped = stat_EndPodiumFeature_CORNER_ROUNDING
template END_PODIUM_LOCATION*(T: typedesc[EndPodiumFeature]): untyped = stat_EndPodiumFeature_END_PODIUM_LOCATION
template END_PODIUM_CHUNK_POSITION*(T: typedesc[EndPodiumFeature]): untyped = stat_EndPodiumFeature_END_PODIUM_CHUNK_POSITION
template GENERATE_EMERALD_ORE*(T: typedesc[ExtremeHillsBiome]): untyped = stat_ExtremeHillsBiome_GENERATE_EMERALD_ORE
template DEFAULT_LAYERS*(T: typedesc[FlatLevelSource]): untyped = stat_FlatLevelSource_DEFAULT_LAYERS
template GRASS_TOP_LEFT*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_GRASS_TOP_LEFT
template GRASS_TOP_RIGHT*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_GRASS_TOP_RIGHT
template GRASS_BOTTOM_LEFT*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_GRASS_BOTTOM_LEFT
template GRASS_BOTTOM_RIGHT*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_GRASS_BOTTOM_RIGHT
template FOLIAGE_TOP_LEFT*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_FOLIAGE_TOP_LEFT
template FOLIAGE_TOP_RIGHT*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_FOLIAGE_TOP_RIGHT
template FOLIAGE_BOTTOM_LEFT*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_FOLIAGE_BOTTOM_LEFT
template FOLIAGE_BOTTOM_RIGHT*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_FOLIAGE_BOTTOM_RIGHT
template foliageColors*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_foliageColors
template foliageBirchColors*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_foliageBirchColors
template foliageEvergreenColors*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_foliageEvergreenColors
template foliageSwampColors*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_foliageSwampColors
template swampGrassColors*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_swampGrassColors
template grassColors*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_grassColors
template GRASS_NOISE*(T: typedesc[FoliageColor]): untyped = stat_FoliageColor_GRASS_NOISE
template STRUCTURE_LOCATION_FOSSIL*(T: typedesc[FossilFeature]): untyped = stat_FossilFeature_STRUCTURE_LOCATION_FOSSIL
template STRUCTURE_LOCATION_FOSSIL_COAL*(T: typedesc[FossilFeature]): untyped = stat_FossilFeature_STRUCTURE_LOCATION_FOSSIL_COAL
template SNOW_CUTOFF*(T: typedesc[RandomLevelSource]): untyped = stat_RandomLevelSource_SNOW_CUTOFF
template SNOW_SCALE*(T: typedesc[RandomLevelSource]): untyped = stat_RandomLevelSource_SNOW_SCALE
template NAME_TAG_COLOR*(T: typedesc[BaseEntityRenderer]): untyped = stat_BaseEntityRenderer_NAME_TAG_COLOR
template SOLID_BEAM_RADIUS*(T: typedesc[BeaconRenderer]): untyped = stat_BeaconRenderer_SOLID_BEAM_RADIUS
template BEAM_GLOW_RADIUS*(T: typedesc[BeaconRenderer]): untyped = stat_BeaconRenderer_BEAM_GLOW_RADIUS
template ROTATION_SPEED*(T: typedesc[BeaconRenderer]): untyped = stat_BeaconRenderer_ROTATION_SPEED
template SCROLL_SPEED*(T: typedesc[BeaconRenderer]): untyped = stat_BeaconRenderer_SCROLL_SPEED
template instance*(T: typedesc[BlockEntityRenderDispatcher]): untyped = stat_BlockEntityRenderDispatcher_instance
template playerPosition*(T: typedesc[BlockEntityRenderDispatcher]): untyped = stat_BlockEntityRenderDispatcher_playerPosition
template cameraPos*(T: typedesc[BlockEntityRenderDispatcher]): untyped = stat_BlockEntityRenderDispatcher_cameraPos
template sInstance*(T: typedesc[DebugRenderer]): untyped = stat_DebugRenderer_sInstance
template sDebugEntity*(T: typedesc[DebugRenderer]): untyped = stat_DebugRenderer_sDebugEntity
template sDebugBlockPos*(T: typedesc[DebugRenderer]): untyped = stat_DebugRenderer_sDebugBlockPos
template sDebugBlockEntity*(T: typedesc[DebugRenderer]): untyped = stat_DebugRenderer_sDebugBlockEntity
template sDebugBlock*(T: typedesc[DebugRenderer]): untyped = stat_DebugRenderer_sDebugBlock
template offset*(T: typedesc[EntityRenderDispatcher]): untyped = stat_EntityRenderDispatcher_offset
template cameraPos*(T: typedesc[EntityRenderDispatcher]): untyped = stat_EntityRenderDispatcher_cameraPos
template instance*(T: typedesc[EntityRenderDispatcher]): untyped = stat_EntityRenderDispatcher_instance
template GLINT_TEXTURE_LOCATION*(T: typedesc[EntityShaderManager]): untyped = stat_EntityShaderManager_GLINT_TEXTURE_LOCATION
template glintColor*(T: typedesc[EntityShaderManager]): untyped = stat_EntityShaderManager_glintColor
template GLINT_SCROLL_SCALE_L1*(T: typedesc[EntityShaderManager]): untyped = stat_EntityShaderManager_GLINT_SCROLL_SCALE_L1
template GLINT_SCROLL_SCALE_L2*(T: typedesc[EntityShaderManager]): untyped = stat_EntityShaderManager_GLINT_SCROLL_SCALE_L2
template BOBBER_SIZE*(T: typedesc[FishHookRenderer]): untyped = stat_FishHookRenderer_BOBBER_SIZE
template incompleteCamera*(T: typedesc[GameRenderer]): untyped = stat_GameRenderer_incompleteCamera
template incompleteCameraReady*(T: typedesc[GameRenderer]): untyped = stat_GameRenderer_incompleteCameraReady
template incompleteClock*(T: typedesc[GameRenderer]): untyped = stat_GameRenderer_incompleteClock
template incompleteClockReady*(T: typedesc[GameRenderer]): untyped = stat_GameRenderer_incompleteClockReady
template debugUsedMemory*(T: typedesc[GameRenderer]): untyped = stat_GameRenderer_debugUsedMemory
template debugFrameCounter*(T: typedesc[GameRenderer]): untyped = stat_GameRenderer_debugFrameCounter
template tvIconMesh*(T: typedesc[HolosceneRenderer]): untyped = stat_HolosceneRenderer_tvIconMesh
template tvIconMeshReady*(T: typedesc[HolosceneRenderer]): untyped = stat_HolosceneRenderer_tvIconMeshReady
template tvIconLoaded*(T: typedesc[HolosceneRenderer]): untyped = stat_HolosceneRenderer_tvIconLoaded
template atlasTexture*(T: typedesc[ItemFrameRenderer]): untyped = stat_ItemFrameRenderer_atlasTexture
template vrBowHandOffset*(T: typedesc[ItemInHandRenderer]): untyped = stat_ItemInHandRenderer_vrBowHandOffset
template instance*(T: typedesc[ItemRenderer]): untyped = stat_ItemRenderer_instance
template mItemGraphics*(T: typedesc[ItemRenderer]): untyped = stat_ItemRenderer_mItemGraphics
template skinPtr*(T: typedesc[PlayerRenderer]): untyped = stat_PlayerRenderer_skinPtr
template singletonPtr*(T: typedesc[ScreenRenderer]): untyped = stat_ScreenRenderer_singletonPtr
template mScreenMaterials*(T: typedesc[ScreenRenderer]): untyped = stat_ScreenRenderer_mScreenMaterials
template guiTex*(T: typedesc[ScreenRenderer]): untyped = stat_ScreenRenderer_guiTex
template touchguiTex*(T: typedesc[ScreenRenderer]): untyped = stat_ScreenRenderer_touchguiTex
template touchGui2Tex*(T: typedesc[ScreenRenderer]): untyped = stat_ScreenRenderer_touchGui2Tex
template spritesheetTex*(T: typedesc[ScreenRenderer]): untyped = stat_ScreenRenderer_spritesheetTex
template spritesheetTex2*(T: typedesc[ScreenRenderer]): untyped = stat_ScreenRenderer_spritesheetTex2
template professionColors*(T: typedesc[VillagerZombieRenderer]): untyped = stat_VillagerZombieRenderer_professionColors
template mTerrainTextureAtlas*(T: typedesc[BlockGraphics]): untyped = stat_BlockGraphics_mTerrainTextureAtlas
template mBlocks*(T: typedesc[BlockGraphics]): untyped = stat_BlockGraphics_mBlocks
template mOwnedBlocks*(T: typedesc[BlockGraphics]): untyped = stat_BlockGraphics_mOwnedBlocks
template mBlockLookupMap*(T: typedesc[BlockGraphics]): untyped = stat_BlockGraphics_mBlockLookupMap
template SIZE_OFFSET*(T: typedesc[BlockGraphics]): untyped = stat_BlockGraphics_SIZE_OFFSET
template tEXTURE_OFFSET*(T: typedesc[BlockTessellator]): untyped = stat_BlockTessellator_TEXTURE_OFFSET
template mUnsetBlockValue*(T: typedesc[BlockTessellatorCache]): untyped = stat_BlockTessellatorCache_mUnsetBlockValue
template tEXTURE_OFFSET*(T: typedesc[BlockTextureTessellator]): untyped = stat_BlockTextureTessellator_TEXTURE_OFFSET
template mTessellatedTextures*(T: typedesc[BlockTextureTessellator]): untyped = stat_BlockTextureTessellator_mTessellatedTextures
template Z_NEAR*(T: typedesc[LevelRenderer]): untyped = stat_LevelRenderer_Z_NEAR
template Z_FAR_MIN*(T: typedesc[LevelRenderer]): untyped = stat_LevelRenderer_Z_FAR_MIN
template emptyChunk*(T: typedesc[LevelRendererCamera]): untyped = stat_LevelRendererCamera_emptyChunk
template sFadingChunksMaterial*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_sFadingChunksMaterial
template sFadingSeasonsChunksMaterial*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_sFadingSeasonsChunksMaterial
template sFadingSeasonsAlphaChunkMaterial*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_sFadingSeasonsAlphaChunkMaterial
template sBelowWaterStencilMaterial*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_sBelowWaterStencilMaterial
template sMaterialMap*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_sMaterialMap
template sFogMaterialMap*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_sFogMaterialMap
template sLitMaterialMap*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_sLitMaterialMap
template endPortalTexture*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_endPortalTexture
template endPortalColorTexture*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_endPortalColorTexture
template atlasTexture*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_atlasTexture
template foliageTexture*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_foliageTexture
template brightnessTexture*(T: typedesc[RenderChunk]): untyped = stat_RenderChunk_brightnessTexture
template queuePool*(T: typedesc[RenderChunkBuilder]): untyped = stat_RenderChunkBuilder_queuePool
template instance*(T: typedesc[Tessellator]): untyped = stat_Tessellator_instance
template pool*(T: typedesc[VisibilityExtimator]): untyped = stat_VisibilityExtimator_pool
template paramsRain*(T: typedesc[WeatherRenderer]): untyped = stat_WeatherRenderer_paramsRain
template paramsSnow*(T: typedesc[WeatherRenderer]): untyped = stat_WeatherRenderer_paramsSnow
template biomeOffsets*(T: typedesc[WeatherRenderer]): untyped = stat_WeatherRenderer_biomeOffsets
template defaultChipset*(T: typedesc[Mce]): untyped = stat_Mce_defaultChipset
template chipsets*(T: typedesc[Mce]): untyped = stat_Mce_chipsets
template mScissorTestEnabled*(T: typedesc[MceEnableScissorTest]): untyped = stat_MceEnableScissorTest_mScissorTestEnabled
template mActiveScissorBox*(T: typedesc[MceEnableScissorTest]): untyped = stat_MceEnableScissorTest_mActiveScissorBox
template wideNames*(T: typedesc[MceMaterialPtr]): untyped = stat_MceMaterialPtr_wideNames
template NONE*(T: typedesc[MceMaterialPtr]): untyped = stat_MceMaterialPtr_NONE
template instance*(T: typedesc[MceQuadIndexBuffer]): untyped = stat_MceQuadIndexBuffer_instance
template lastUsed*(T: typedesc[MceRenderMaterial]): untyped = stat_MceRenderMaterial_lastUsed
template precisionNames*(T: typedesc[MceRenderMaterial]): untyped = stat_MceRenderMaterial_precisionNames
template vertexPrecision*(T: typedesc[MceRenderMaterial]): untyped = stat_MceRenderMaterial_vertexPrecision
template vertexPrecisionQueried*(T: typedesc[MceRenderMaterial]): untyped = stat_MceRenderMaterial_vertexPrecisionQueried
template fragmentPrecision*(T: typedesc[MceRenderMaterial]): untyped = stat_MceRenderMaterial_fragmentPrecision
template fragmentPrecisionQueried*(T: typedesc[MceRenderMaterial]): untyped = stat_MceRenderMaterial_fragmentPrecisionQueried
template common*(T: typedesc[MceRenderMaterialGroup]): untyped = stat_MceRenderMaterialGroup_common
template switchable*(T: typedesc[MceRenderMaterialGroup]): untyped = stat_MceRenderMaterialGroup_switchable
template builtinAttributeMap*(T: typedesc[MceShaderBase]): untyped = stat_MceShaderBase_builtinAttributeMap
template instance*(T: typedesc[MceShaderGroup]): untyped = stat_MceShaderGroup_instance
template MISSING_TEXTURE_LOCATION*(T: typedesc[MceTextureGroup]): untyped = stat_MceTextureGroup_MISSING_TEXTURE_LOCATION
template mCanLoadTextures*(T: typedesc[MceTextureGroup]): untyped = stat_MceTextureGroup_mCanLoadTextures
template NONE*(T: typedesc[MceTexturePtr]): untyped = stat_MceTexturePtr_NONE
template instance*(T: typedesc[MceRendererSettings]): untyped = stat_MceRendererSettings_instance
template instance*(T: typedesc[MceRenderDevice]): untyped = stat_MceRenderDevice_instance
template instance*(T: typedesc[MceGlobalConstantBuffers]): untyped = stat_MceGlobalConstantBuffers_instance
template instance*(T: typedesc[MceGlobalConstantBufferManager]): untyped = stat_MceGlobalConstantBufferManager_instance
template instance*(T: typedesc[MceConstantBufferMetaDataManager]): untyped = stat_MceConstantBufferMetaDataManager_instance
template EMPTY*(T: typedesc[MceUUID]): untyped = stat_MceUUID_EMPTY
template FieldSize*(T: typedesc[MceVertexFormat]): untyped = stat_MceVertexFormat_FieldSize
template EMPTY*(T: typedesc[MceVertexFormat]): untyped = stat_MceVertexFormat_EMPTY
template NONE*(T: typedesc[GeometryPtr]): untyped = stat_GeometryPtr_NONE
template SPIKE_ANGLES*(T: typedesc[GuardianModel]): untyped = stat_GuardianModel_SPIKE_ANGLES
template SPIKE_POSITIONS*(T: typedesc[GuardianModel]): untyped = stat_GuardianModel_SPIKE_POSITIONS
template OVERLAY_SCALE*(T: typedesc[HumanoidModel]): untyped = stat_HumanoidModel_OVERLAY_SCALE
template HAT_OVERLAY_SCALE*(T: typedesc[HumanoidModel]): untyped = stat_HumanoidModel_HAT_OVERLAY_SCALE
template ARM_ANGLE_X_USE_ITEM_STARTUP*(T: typedesc[HumanoidModel]): untyped = stat_HumanoidModel_ARM_ANGLE_X_USE_ITEM_STARTUP
template ARM_ANGLE_Y_USE_ITEM_STARTUP*(T: typedesc[HumanoidModel]): untyped = stat_HumanoidModel_ARM_ANGLE_Y_USE_ITEM_STARTUP
template ARM_ANGLE_Z_USE_ITEM_STARTUP*(T: typedesc[HumanoidModel]): untyped = stat_HumanoidModel_ARM_ANGLE_Z_USE_ITEM_STARTUP
template ARM_ANGLE_X_USE_ITEM_INTERVAL*(T: typedesc[HumanoidModel]): untyped = stat_HumanoidModel_ARM_ANGLE_X_USE_ITEM_INTERVAL
template REAR_JUMP_ANGLE*(T: typedesc[RabbitModel]): untyped = stat_RabbitModel_REAR_JUMP_ANGLE
template FRONT_JUMP_ANGLE*(T: typedesc[RabbitModel]): untyped = stat_RabbitModel_FRONT_JUMP_ANGLE
template mDummyGuardian*(T: typedesc[MiningFatigueParticle]): untyped = stat_MiningFatigueParticle_mDummyGuardian
template Off*(T: typedesc[Particle]): untyped = stat_Particle_Off
template CameraPos*(T: typedesc[Particle]): untyped = stat_Particle_CameraPos
template MinDistSq*(T: typedesc[Particle]): untyped = stat_Particle_MinDistSq
template SharedRandom*(T: typedesc[Particle]): untyped = stat_Particle_SharedRandom
template PARTICLE_ATLAS*(T: typedesc[Particle]): untyped = stat_Particle_PARTICLE_ATLAS
template TERRAIN_ATLAS*(T: typedesc[Particle]): untyped = stat_Particle_TERRAIN_ATLAS
template ITEMS_ATLAS*(T: typedesc[Particle]): untyped = stat_Particle_ITEMS_ATLAS
template FLAME_ATLAS*(T: typedesc[Particle]): untyped = stat_Particle_FLAME_ATLAS
template FORCEFIELD_ATLAS*(T: typedesc[Particle]): untyped = stat_Particle_FORCEFIELD_ATLAS
template notFoundSheet*(T: typedesc[Font]): untyped = stat_Font_notFoundSheet
template asciiGlyphs*(T: typedesc[Font]): untyped = stat_Font_asciiGlyphs
template glyphLocations*(T: typedesc[Font]): untyped = stat_Font_glyphLocations
template glyphQuadPages*(T: typedesc[Font]): untyped = stat_Font_glyphQuadPages
template hardwareOverideOpenGLES3*(T: typedesc[Gl]): untyped = stat_Gl_hardwareOverideOpenGLES3
template mLastUploadedData*(T: typedesc[LightTexture]): untyped = stat_LightTexture_mLastUploadedData
template WHITE*(T: typedesc[Palette]): untyped = stat_Palette_WHITE
template ORANGE*(T: typedesc[Palette]): untyped = stat_Palette_ORANGE
template MAGENTA*(T: typedesc[Palette]): untyped = stat_Palette_MAGENTA
template LIGHT_BLUE*(T: typedesc[Palette]): untyped = stat_Palette_LIGHT_BLUE
template YELLOW*(T: typedesc[Palette]): untyped = stat_Palette_YELLOW
template LIGHT_GREEN*(T: typedesc[Palette]): untyped = stat_Palette_LIGHT_GREEN
template PINK*(T: typedesc[Palette]): untyped = stat_Palette_PINK
template GRAY*(T: typedesc[Palette]): untyped = stat_Palette_GRAY
template SILVER*(T: typedesc[Palette]): untyped = stat_Palette_SILVER
template CYAN*(T: typedesc[Palette]): untyped = stat_Palette_CYAN
template PURPLE*(T: typedesc[Palette]): untyped = stat_Palette_PURPLE
template BLUE*(T: typedesc[Palette]): untyped = stat_Palette_BLUE
template BROWN*(T: typedesc[Palette]): untyped = stat_Palette_BROWN
template GREEN*(T: typedesc[Palette]): untyped = stat_Palette_GREEN
template RED*(T: typedesc[Palette]): untyped = stat_Palette_RED
template BLACK*(T: typedesc[Palette]): untyped = stat_Palette_BLACK
template instance*(T: typedesc[PostprocessingManager]): untyped = stat_PostprocessingManager_instance
template currentShaderColor*(T: typedesc[ShaderColor]): untyped = stat_ShaderColor_currentShaderColor
template currentShaderDarkColor*(T: typedesc[ShaderColor]): untyped = stat_ShaderColor_currentShaderDarkColor
template MIN_TILE_SIDE*(T: typedesc[TextureAtlas]): untyped = stat_TextureAtlas_MIN_TILE_SIDE
template bytewiseOnce*(T: typedesc[Leveldb]): untyped = stat_Leveldb_bytewiseOnce
template bytewise*(T: typedesc[Leveldb]): untyped = stat_Leveldb_bytewise
template once*(T: typedesc[LeveldbEnv]): untyped = stat_LeveldbEnv_once
template defaultEnv*(T: typedesc[LeveldbEnv]): untyped = stat_LeveldbEnv_defaultEnv
template rakDebugLogCallback*(T: typedesc[RakNet]): untyped = stat_RakNet_rakDebugLogCallback
template rakMalloc*(T: typedesc[RakNet]): untyped = stat_RakNet_rakMalloc
template rakRealloc*(T: typedesc[RakNet]): untyped = stat_RakNet_rakRealloc
template rakFree*(T: typedesc[RakNet]): untyped = stat_RakNet_rakFree
template rakMalloc_Ex*(T: typedesc[RakNet]): untyped = stat_RakNet_rakMalloc_Ex
template rakRealloc_Ex*(T: typedesc[RakNet]): untyped = stat_RakNet_rakRealloc_Ex
template rakFree_Ex*(T: typedesc[RakNet]): untyped = stat_RakNet_rakFree_Ex
template notifyOutOfMemory*(T: typedesc[RakNet]): untyped = stat_RakNet_notifyOutOfMemory
template dlMallocMMap*(T: typedesc[RakNet]): untyped = stat_RakNet_dlMallocMMap
template dlMallocDirectMMap*(T: typedesc[RakNet]): untyped = stat_RakNet_dlMallocDirectMMap
template dlMallocMUnmap*(T: typedesc[RakNet]): untyped = stat_RakNet_dlMallocMUnmap
template IPV6_LOOPBACK*(T: typedesc[RakNet]): untyped = stat_RakNet_IPV6_LOOPBACK
template IPV4_LOOPBACK*(T: typedesc[RakNet]): untyped = stat_RakNet_IPV4_LOOPBACK
template englishCharacterFrequencies*(T: typedesc[RakNet]): untyped = stat_RakNet_englishCharacterFrequencies
template initialTime*(T: typedesc[RakNet]): untyped = stat_RakNet_initialTime
template initialTimeSet*(T: typedesc[RakNet]): untyped = stat_RakNet_initialTimeSet
template fakeMutex*(T: typedesc[RakNet]): untyped = stat_RakNet_fakeMutex
template fakeCond*(T: typedesc[RakNet]): untyped = stat_RakNet_fakeCond
template unassignedSystemAddress*(T: typedesc[RakNetPluginInterface2]): untyped = stat_RakNetPluginInterface2_unassignedSystemAddress
template unassignedRakNetGuid*(T: typedesc[RakNetPluginInterface2]): untyped = stat_RakNetPluginInterface2_unassignedRakNetGuid
template toStringIndex*(T: typedesc[RakNetGuid]): untyped = stat_RakNetGuid_toStringIndex
template toStringBuffers*(T: typedesc[RakNetGuid]): untyped = stat_RakNetGuid_toStringBuffers
template unassignedSystemAddress*(T: typedesc[RakNetRakPeer]): untyped = stat_RakNetRakPeer_unassignedSystemAddress
template unassignedRakNetGuid*(T: typedesc[RakNetRakPeer]): untyped = stat_RakNetRakPeer_unassignedRakNetGuid
template rnr*(T: typedesc[RakNetRakPeer]): untyped = stat_RakNetRakPeer_rnr
template getLocalIPStr*(T: typedesc[RakNetRakPeer]): untyped = stat_RakNetRakPeer_getLocalIPStr
template staticStatistics*(T: typedesc[RakNetRakPeer]): untyped = stat_RakNetRakPeer_staticStatistics
template emptyString*(T: typedesc[RakNetRakString]): untyped = stat_RakNetRakString_emptyString
template freeList*(T: typedesc[RakNetRakString]): untyped = stat_RakNetRakString_freeList
template mtState*(T: typedesc[RakNet]): untyped = stat_RakNet_mtState
template mtNext*(T: typedesc[RakNet]): untyped = stat_RakNet_mtNext
template mtLeft*(T: typedesc[RakNet]): untyped = stat_RakNet_mtLeft
template instance*(T: typedesc[RakNetStringCompressor]): untyped = stat_RakNetStringCompressor_instance
template referenceCount*(T: typedesc[RakNetStringCompressor]): untyped = stat_RakNetStringCompressor_referenceCount
template instance*(T: typedesc[RakNetStringTable]): untyped = stat_RakNetStringTable_instance
template referenceCount*(T: typedesc[RakNetStringTable]): untyped = stat_RakNetStringTable_referenceCount
template toStringIndex*(T: typedesc[RakSystemAddress]): untyped = stat_RakSystemAddress_toStringIndex
template toStringBuffers*(T: typedesc[RakSystemAddress]): untyped = stat_RakSystemAddress_toStringBuffers
template unassignedSystemAddress*(T: typedesc[RakNetTCPInterface]): untyped = stat_RakNetTCPInterface_unassignedSystemAddress
template unassignedRakNetGuid*(T: typedesc[RakNetTCPInterface]): untyped = stat_RakNetTCPInterface_unassignedRakNetGuid
template mTextures*(T: typedesc[ClientSkinInfoData]): untyped = stat_ClientSkinInfoData_mTextures
template mSkinRepository*(T: typedesc[ClientSkinInfoData]): untyped = stat_ClientSkinInfoData_mSkinRepository
template initialized*(T: typedesc[Crypto]): untyped = stat_Crypto_initialized
template ecCurveNids*(T: typedesc[CryptoAsymmetric]): untyped = stat_CryptoAsymmetric_ecCurveNids
template RSA_1024*(T: typedesc[CryptoAsymmetric]): untyped = stat_CryptoAsymmetric_RSA_1024
template RSA_2048*(T: typedesc[CryptoAsymmetric]): untyped = stat_CryptoAsymmetric_RSA_2048
template RSA_4096*(T: typedesc[CryptoAsymmetric]): untyped = stat_CryptoAsymmetric_RSA_4096
template EC_prime256v1*(T: typedesc[CryptoAsymmetric]): untyped = stat_CryptoAsymmetric_EC_prime256v1
template EC_secp256k1*(T: typedesc[CryptoAsymmetric]): untyped = stat_CryptoAsymmetric_EC_secp256k1
template EC_secp384r1*(T: typedesc[CryptoAsymmetric]): untyped = stat_CryptoAsymmetric_EC_secp384r1
template EC_secp521r1*(T: typedesc[CryptoAsymmetric]): untyped = stat_CryptoAsymmetric_EC_secp521r1
template MAX_CHUNK_ATTEMPTS*(T: typedesc[ResourcePackFileDownloaderManager]): untyped = stat_ResourcePackFileDownloaderManager_MAX_CHUNK_ATTEMPTS
template AuthServicePublicKey*(T: typedesc[TrustedKeys]): untyped = stat_TrustedKeys_AuthServicePublicKey
template algorithms*(T: typedesc[WebToken]): untyped = stat_WebToken_algorithms
template sLocalConnectivitySystem*(T: typedesc[LocalConnector]): untyped = stat_LocalConnector_sLocalConnectivitySystem
template emptyGameInfo*(T: typedesc[LocalConnector]): untyped = stat_LocalConnector_emptyGameInfo
template natServiceHost*(T: typedesc[RakNetInstance]): untyped = stat_RakNetInstance_natServiceHost
template natPort*(T: typedesc[RakNetInstance]): untyped = stat_RakNetInstance_natPort
template eventSequenceNumber*(T: typedesc[RakNetInstance]): untyped = stat_RakNetInstance_eventSequenceNumber
template pingHeader*(T: typedesc[RakNetServerLocator]): untyped = stat_RakNetServerLocator_pingHeader
template wsScheme*(T: typedesc[RakWebSocketClient]): untyped = stat_RakWebSocketClient_wsScheme
template wssScheme*(T: typedesc[RakWebSocketClient]): untyped = stat_RakWebSocketClient_wssScheme
template mappingDescriptor*(T: typedesc[UPNPInterface]): untyped = stat_UPNPInterface_mappingDescriptor
template refCount*(T: typedesc[WSAStartupSingleton]): untyped = stat_WSAStartupSingleton_refCount
template HOME_PATH*(T: typedesc[AppPlatform]): untyped = stat_AppPlatform_HOME_PATH
template SETTINGS_PATH*(T: typedesc[AppPlatform]): untyped = stat_AppPlatform_SETTINGS_PATH
template mSingleton*(T: typedesc[AppPlatform]): untyped = stat_AppPlatform_mSingleton
template mPendingProtocolActivation*(T: typedesc[AppPlatform]): untyped = stat_AppPlatform_mPendingProtocolActivation
template mProtocolMutex*(T: typedesc[AppPlatform]): untyped = stat_AppPlatform_mProtocolMutex
template gMainQueue*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gMainQueue
template nativeCallQueue*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_nativeCallQueue
template ANDROID_APPDATA_PATH*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_ANDROID_APPDATA_PATH
template activityClass*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_activityClass
template classContext*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_classContext
template classInputManager*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_classInputManager
template classView*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_classView
template classWindow*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_classWindow
template fieldINPUT_METHOD_SERVICE*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_fieldINPUT_METHOD_SERVICE
template launchIntent*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_launchIntent
template methodTrackPurchaseEvent*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_methodTrackPurchaseEvent
template gBuildClass*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gBuildClass
template gHardwareInformationClass*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gHardwareInformationClass
template gMethodCreateDeviceID*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gMethodCreateDeviceID
template gMethodCreateUUID*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gMethodCreateUUID
template gMethodGetAndroidVersion*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gMethodGetAndroidVersion
template gMethodGetCPUFeatures*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gMethodGetCPUFeatures
template gMethodGetCPUName*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gMethodGetCPUName
template gMethodGetCPUType*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gMethodGetCPUType
template gMethodGetDeviceModelName*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gMethodGetDeviceModelName
template gMethodGetNumCores*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gMethodGetNumCores
template gVM*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_gVM
template mGetImageData*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mGetImageData
template mMethodBroadcastAddresses*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodBroadcastAddresses
template mMethodBuyGame*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodBuyGame
template mMethodCalculateAvailableDiskFreeSpace*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodCalculateAvailableDiskFreeSpace
template mMethodCheckLicense*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodCheckLicense
template mMethodFinish*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodFinish
template mMethodGetAccessToken*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetAccessToken
template mMethodGetAvailableMemory*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetAvailableMemory
template mMethodGetClientId*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetClientId
template mMethodGetCursorPosition*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetCursorPosition
template mMethodGetDecorView*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetDecorView
template mMethodGetExternalStoragePath*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetExternalStoragePath
template mMethodGetFileTimestamp*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetFileTimestamp
template mMethodGetFormattedDateString*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetFormattedDateString
template mMethodGetIPAddresses*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetIPAddresses
template mMethodGetKeyFromKeyCode*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetKeyFromKeyCode
template mMethodGetLaunchIntent*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetLaunchIntent
template mMethodGetPixelsPerMillimeter*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetPixelsPerMillimeter
template mMethodGetPlatformStringVar*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetPlatformStringVar
template mMethodGetProfileId*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetProfileId
template mMethodGetProfileName*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetProfileName
template mMethodGetSystemService*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetSystemService
template mMethodGetTotalMemory*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetTotalMemory
template mMethodGetUsedMemory*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetUsedMemory
template mMethodGetWindow*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetWindow
template mMethodGetWindowToken*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodGetWindowToken
template mMethodHasBuyButton*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodHasBuyButton
template mMethodHasWriteExternalStoragePermission*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodHasWriteExternalStoragePermission
template mMethodHideKeyboard*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodHideKeyboard
template mMethodHideSoftInput*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodHideSoftInput
template mMethodIsNetworkEnabled*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodIsNetworkEnabled
template mMethodIsTextToSpeechInProgress*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodIsTextToSpeechInProgress
template mMethodKeyboardHeight*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodKeyboardHeight
template mMethodLaunchUri*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodLaunchUri
template mMethodPickImage*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodPickImage
template mMethodRequestStoragePermission*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodRequestStoragePermission
template mMethodSaveScreenshot*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodSaveScreenshot
template mMethodSetClipboard*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodSetClipboard
template mMethodSetFileDialogCallback*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodSetFileDialogCallback
template mMethodSetIsPowerVR*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodSetIsPowerVR
template mMethodSetTextToSpeechEnabled*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodSetTextToSpeechEnabled
template mMethodShowKeyboard*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodShowKeyboard
template mMethodShowSoftInput*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodShowSoftInput
template mMethodStartTextToSpeech*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodStartTextToSpeech
template mMethodStopTextToSpeech*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodStopTextToSpeech
template mMethodTick*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodTick
template mMethodUpdateLocalization*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodUpdateLocalization
template mMethodUpdateTextboxText*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodUpdateTextboxText
template mMethodUserInputInitiate*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodUserInputInitiate
template mMethodUserInputStatus*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodUserInputStatus
template mMethodUserInputString*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodUserInputString
template mMethodVibrate*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mMethodVibrate
template mPostScreenshotToFacebook*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mPostScreenshotToFacebook
template mReadAssetFile*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mReadAssetFile
template mShowDialog*(T: typedesc[AppPlatform_android]): untyped = stat_AppPlatform_android_mShowDialog
template assetManager*(T: typedesc[AppPlatform_android23]): untyped = stat_AppPlatform_android23_assetManager
template mInvalidCustomId*(T: typedesc[CustomRenderComponent]): untyped = stat_CustomRenderComponent_mInvalidCustomId
template scrollDirectionSpeed*(T: typedesc[ScrollViewComponent]): untyped = stat_ScrollViewComponent_scrollDirectionSpeed
template scrollDirectionSpeedReady*(T: typedesc[ScrollViewComponent]): untyped = stat_ScrollViewComponent_scrollDirectionSpeedReady
template CARET_BLINK_TIME*(T: typedesc[TextComponent]): untyped = stat_TextComponent_CARET_BLINK_TIME
template INPUT_SLOT*(T: typedesc[AnvilContainerManagerModel]): untyped = stat_AnvilContainerManagerModel_INPUT_SLOT
template MATERIAL_SLOT*(T: typedesc[AnvilContainerManagerModel]): untyped = stat_AnvilContainerManagerModel_MATERIAL_SLOT
template RESULT_SLOT*(T: typedesc[AnvilContainerManagerModel]): untyped = stat_AnvilContainerManagerModel_RESULT_SLOT
template ContainerEnumNameMap*(T: typedesc[ContainerModel]): untyped = stat_ContainerModel_ContainerEnumNameMap
template NUM_OPTIONS*(T: typedesc[EnchantingContainerManagerModel]): untyped = stat_EnchantingContainerManagerModel_NUM_OPTIONS
template mSentMessages*(T: typedesc[ChatScreenController]): untyped = stat_ChatScreenController_mSentMessages
template activeBindingPrefix*(T: typedesc[ControlsSettingsScreenController]): untyped = stat_ControlsSettingsScreenController_activeBindingPrefix
template activeBindingSuffix*(T: typedesc[ControlsSettingsScreenController]): untyped = stat_ControlsSettingsScreenController_activeBindingSuffix
template levelColor*(T: typedesc[EnchantingScreenController]): untyped = stat_EnchantingScreenController_levelColor
template noLevelColor*(T: typedesc[EnchantingScreenController]): untyped = stat_EnchantingScreenController_noLevelColor
template thirdPersonLabels*(T: typedesc[GeneralSettingsScreenController]): untyped = stat_GeneralSettingsScreenController_thirdPersonLabels
template uiProfileLabels*(T: typedesc[GeneralSettingsScreenController]): untyped = stat_GeneralSettingsScreenController_uiProfileLabels
template debugHudLabels*(T: typedesc[GeneralSettingsScreenController]): untyped = stat_GeneralSettingsScreenController_debugHudLabels
template fileStorageLocationLabels*(T: typedesc[GeneralSettingsScreenController]): untyped = stat_GeneralSettingsScreenController_fileStorageLocationLabels
template colorInfo*(T: typedesc[ManifestValidationScreenController]): untyped = stat_ManifestValidationScreenController_colorInfo
template colorError*(T: typedesc[ManifestValidationScreenController]): untyped = stat_ManifestValidationScreenController_colorError
template colorWarning*(T: typedesc[ManifestValidationScreenController]): untyped = stat_ManifestValidationScreenController_colorWarning
template colorReset*(T: typedesc[ManifestValidationScreenController]): untyped = stat_ManifestValidationScreenController_colorReset
template approvedLinks*(T: typedesc[MinecraftScreenController]): untyped = stat_MinecraftScreenController_approvedLinks
template mNameTextBox*(T: typedesc[NpcInteractScreenController]): untyped = stat_NpcInteractScreenController_mNameTextBox
template mInteractTextBox*(T: typedesc[NpcInteractScreenController]): untyped = stat_NpcInteractScreenController_mInteractTextBox
template mHyperLinkTextBox*(T: typedesc[NpcInteractScreenController]): untyped = stat_NpcInteractScreenController_mHyperLinkTextBox
template defaultGamerpic*(T: typedesc[PauseScreenController]): untyped = stat_PauseScreenController_defaultGamerpic
template mFiveSecondInterval*(T: typedesc[PlayScreenController]): untyped = stat_PlayScreenController_mFiveSecondInterval
template mRetryTimeout*(T: typedesc[PlayScreenModel]): untyped = stat_PlayScreenModel_mRetryTimeout
template LastFoundTimeMax*(T: typedesc[PlayScreenModelLiveServer]): untyped = stat_PlayScreenModelLiveServer_LastFoundTimeMax
template mHasShownVRControlScreen*(T: typedesc[ProgressScreenController]): untyped = stat_ProgressScreenController_mHasShownVRControlScreen
template ignoredDependency*(T: typedesc[ResourcePacksScreenController]): untyped = stat_ResourcePacksScreenController_ignoredDependency
template getEventProperties*(T: typedesc[ScreenController]): untyped = stat_ScreenController_getEventProperties
template defaultProgressSliderOptionLabeller*(T: typedesc[SettingsScreenControllerBase]): untyped = stat_SettingsScreenControllerBase_defaultProgressSliderOptionLabeller
template defaultOptionFormat*(T: typedesc[SettingsScreenControllerBase]): untyped = stat_SettingsScreenControllerBase_defaultOptionFormat
template MAX_SKINS_PER_ROW*(T: typedesc[SkinPickerScreenController]): untyped = stat_SkinPickerScreenController_MAX_SKINS_PER_ROW
template MAX_RECENT_SKINS*(T: typedesc[SkinPickerScreenController]): untyped = stat_SkinPickerScreenController_MAX_RECENT_SKINS
template SKINS_UNDO_SIZE*(T: typedesc[SkinPickerScreenController]): untyped = stat_SkinPickerScreenController_SKINS_UNDO_SIZE
template standardPackName*(T: typedesc[SkinPickerScreenController]): untyped = stat_SkinPickerScreenController_standardPackName
template DisplaySeconds*(T: typedesc[ToastMessage]): untyped = stat_ToastMessage_DisplaySeconds
template TransitionInSeconds*(T: typedesc[ToastMessage]): untyped = stat_ToastMessage_TransitionInSeconds
template TransitionOutSeconds*(T: typedesc[ToastMessage]): untyped = stat_ToastMessage_TransitionOutSeconds
template ToastHeight*(T: typedesc[ToastMessage]): untyped = stat_ToastMessage_ToastHeight
template colorGray*(T: typedesc[TradeScreenController]): untyped = stat_TradeScreenController_colorGray
template colorReset*(T: typedesc[TradeScreenController]): untyped = stat_TradeScreenController_colorReset
template DEFAULT_WORLD_SCREENSHOT*(T: typedesc[WorldTemplatesScreenController]): untyped = stat_WorldTemplatesScreenController_DEFAULT_WORLD_SCREENSHOT
template INVALID_WORLD_SCREENSHOT*(T: typedesc[WorldTemplatesScreenController]): untyped = stat_WorldTemplatesScreenController_INVALID_WORLD_SCREENSHOT
template LOADING_WORLD_SCREENSHOT*(T: typedesc[WorldTemplatesScreenController]): untyped = stat_WorldTemplatesScreenController_LOADING_WORLD_SCREENSHOT
template MAX_MOUSE_JITTER*(T: typedesc[ScreenView]): untyped = stat_ScreenView_MAX_MOUSE_JITTER
template KEYBOARD_BUFFER_SPACE*(T: typedesc[ScreenView]): untyped = stat_ScreenView_KEYBOARD_BUFFER_SPACE
template PIXEL_DELTA_PRECISION*(T: typedesc[ScreenView]): untyped = stat_ScreenView_PIXEL_DELTA_PRECISION
template sRenderDebugControls*(T: typedesc[ScreenView]): untyped = stat_ScreenView_sRenderDebugControls
template mNull*(T: typedesc[UIResolvedDef]): untyped = stat_UIResolvedDef_mNull
template mEmptyRect*(T: typedesc[AbstractScreen]): untyped = stat_AbstractScreen_mEmptyRect
template spin*(T: typedesc[CubemapBackgroundScreen]): untyped = stat_CubemapBackgroundScreen_spin
template DropTicks*(T: typedesc[GuiData]): untyped = stat_GuiData_DropTicks
template BUTTONS_TRANSPARENCY*(T: typedesc[GuiData]): untyped = stat_GuiData_BUTTONS_TRANSPARENCY
template GuiScale*(T: typedesc[GuiData]): untyped = stat_GuiData_GuiScale
template InvGuiScale*(T: typedesc[GuiData]): untyped = stat_GuiData_InvGuiScale
template isDroppingItem*(T: typedesc[GuiData]): untyped = stat_GuiData_isDroppingItem
template postedErrors*(T: typedesc[GuiData]): untyped = stat_GuiData_postedErrors
template hintShown*(T: typedesc[InGameLivingRoomScreen]): untyped = stat_InGameLivingRoomScreen_hintShown
template alignmentReset*(T: typedesc[InGameLivingRoomScreen]): untyped = stat_InGameLivingRoomScreen_alignmentReset
template shTicks*(T: typedesc[InGamePlayScreen]): untyped = stat_InGamePlayScreen_shTicks
template stutterLastDir*(T: typedesc[InGamePlayScreen]): untyped = stat_InGamePlayScreen_stutterLastDir
template stutterAngle*(T: typedesc[InGamePlayScreen]): untyped = stat_InGamePlayScreen_stutterAngle
template stutterTime*(T: typedesc[InGamePlayScreen]): untyped = stat_InGamePlayScreen_stutterTime
template stutterLastTime*(T: typedesc[InGamePlayScreen]): untyped = stat_InGamePlayScreen_stutterLastTime
template stutterTurned*(T: typedesc[InGamePlayScreen]): untyped = stat_InGamePlayScreen_stutterTurned
template stepSoundLastTime*(T: typedesc[InGamePlayScreen]): untyped = stat_InGamePlayScreen_stepSoundLastTime
template mRealityModeLSR_ZOffset*(T: typedesc[InGameRealityModeScreen]): untyped = stat_InGameRealityModeScreen_mRealityModeLSR_ZOffset
template lastStickTime*(T: typedesc[InGameRealityModeScreen]): untyped = stat_InGameRealityModeScreen_lastStickTime
template NUM_ARMORBUTTONS*(T: typedesc[InventoryScreen]): untyped = stat_InventoryScreen_NUM_ARMORBUTTONS
template mItems*(T: typedesc[InventoryScreen]): untyped = stat_InventoryScreen_mItems
template mFilteredItems*(T: typedesc[InventoryScreen]): untyped = stat_InventoryScreen_mFilteredItems
template tabAbove*(T: typedesc[InventoryScreen]): untyped = stat_InventoryScreen_tabAbove
template tabBelow*(T: typedesc[InventoryScreen]): untyped = stat_InventoryScreen_tabBelow
template tabAcross*(T: typedesc[InventoryScreen]): untyped = stat_InventoryScreen_tabAcross
template tabDimColor*(T: typedesc[InventoryScreen]): untyped = stat_InventoryScreen_tabDimColor
template lastStickChangeTime*(T: typedesc[Screen]): untyped = stat_Screen_lastStickChangeTime
template lastStickRepeatTime*(T: typedesc[Screen]): untyped = stat_Screen_lastStickRepeatTime
template grabOffset*(T: typedesc[ScrollingPane]): untyped = stat_ScrollingPane_grabOffset
template HOVERBOX_PADSIZE*(T: typedesc[HoverTextRenderer]): untyped = stat_HoverTextRenderer_HOVERBOX_PADSIZE
template DEFAULT_OFFSET*(T: typedesc[HoverTextRenderer]): untyped = stat_HoverTextRenderer_DEFAULT_OFFSET
template GAMEPAD_OFFSET*(T: typedesc[HoverTextRenderer]): untyped = stat_HoverTextRenderer_GAMEPAD_OFFSET
template smoothedBrightness*(T: typedesc[HudVignetteRenderer]): untyped = stat_HudVignetteRenderer_smoothedBrightness
template durabilityBackground*(T: typedesc[ProgressBarRenderer]): untyped = stat_ProgressBarRenderer_durabilityBackground
template mSplashes*(T: typedesc[SplashTextRenderer]): untyped = stat_SplashTextRenderer_mSplashes
