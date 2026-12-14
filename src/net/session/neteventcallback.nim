import api

proc onPlayerReady(self: NetEventCallback, player: Player) {.impl: "neteventcallback_onPlayerReady".} =
  discard

proc onConnect(self: NetEventCallback, id: NetworkIdentifier) {.impl: "neteventcallback_onConnect".} =
  discard

proc onUnableToConnect(self: NetEventCallback) {.impl: "neteventcallback_onUnableToConnect".} =
  discard

proc onWebsocketRequest(self: NetEventCallback, a0: string, a1: string, a2: proc () {.closure, raises: [].}) {.impl: "neteventcallback_onWebsocketRequest".} =
  discard

proc onTransferRequest(self: NetEventCallback, id: NetworkIdentifier, address: string, port: int32) {.impl: "neteventcallback_onTransferRequest".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: DisconnectPacket) {.impl: "neteventcallback_handle".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: LoginPacket) {.impl: "neteventcallback_handleV2".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ClientToServerHandshakePacket) {.impl: "neteventcallback_handleV3".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ResourcePackClientResponsePacket) {.impl: "neteventcallback_handleV4".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SetTimePacket) {.impl: "neteventcallback_handleV5".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: StartGamePacket) {.impl: "neteventcallback_handleV6".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: AddItemEntityPacket) {.impl: "neteventcallback_handleV7".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: AddPaintingPacket) {.impl: "neteventcallback_handleV8".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: AddEntityPacket) {.impl: "neteventcallback_handleV9".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: AddMobPacket) {.impl: "neteventcallback_handleV10".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: AddPlayerPacket) {.impl: "neteventcallback_handleV11".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: RemoveEntityPacket) {.impl: "neteventcallback_handleV12".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: MoveEntityPacket) {.impl: "neteventcallback_handleV13".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: MovePlayerPacket) {.impl: "neteventcallback_handleV14".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: RiderJumpPacket) {.impl: "neteventcallback_handleV15".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: RemoveBlockPacket) {.impl: "neteventcallback_handleV16".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: UpdateBlockPacket) {.impl: "neteventcallback_handleV17".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ExplodePacket) {.impl: "neteventcallback_handleV18".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: BlockEventPacket) {.impl: "neteventcallback_handleV19".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: BlockPickRequestPacket) {.impl: "neteventcallback_handleV20".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: MobEffectPacket) {.impl: "neteventcallback_handleV21".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: MobEquipmentPacket) {.impl: "neteventcallback_handleV22".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: MobArmorEquipmentPacket) {.impl: "neteventcallback_handleV23".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SetEntityDataPacket) {.impl: "neteventcallback_handleV24".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SetEntityMotionPacket) {.impl: "neteventcallback_handleV25".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SetHealthPacket) {.impl: "neteventcallback_handleV26".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SetEntityLinkPacket) {.impl: "neteventcallback_handleV27".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SetSpawnPositionPacket) {.impl: "neteventcallback_handleV28".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: InteractPacket) {.impl: "neteventcallback_handleV29".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: PlayerActionPacket) {.impl: "neteventcallback_handleV30".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: EntityFallPacket) {.impl: "neteventcallback_handleV31".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: HurtArmorPacket) {.impl: "neteventcallback_handleV32".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: DropItemPacket) {.impl: "neteventcallback_handleV33".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ItemFrameDropItemPacket) {.impl: "neteventcallback_handleV34".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ContainerOpenPacket) {.impl: "neteventcallback_handleV35".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ContainerClosePacket) {.impl: "neteventcallback_handleV36".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ContainerSetDataPacket) {.impl: "neteventcallback_handleV37".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ContainerSetSlotPacket) {.impl: "neteventcallback_handleV38".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ContainerSetContentPacket) {.impl: "neteventcallback_handleV39".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: CraftingEventPacket) {.impl: "neteventcallback_handleV40".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: AdventureSettingsPacket) {.impl: "neteventcallback_handleV41".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: AnimatePacket) {.impl: "neteventcallback_handleV42".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: BlockEntityDataPacket) {.impl: "neteventcallback_handleV43".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: PlayerInputPacket) {.impl: "neteventcallback_handleV44".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: FullChunkDataPacket) {.impl: "neteventcallback_handleV45".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SetCommandsEnabledPacket) {.impl: "neteventcallback_handleV46".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SetDifficultyPacket) {.impl: "neteventcallback_handleV47".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SimpleEventPacket) {.impl: "neteventcallback_handleV48".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ChangeDimensionPacket) {.impl: "neteventcallback_handleV49".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: PlayerListPacket) {.impl: "neteventcallback_handleV50".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SpawnExperienceOrbPacket) {.impl: "neteventcallback_handleV51".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: RequestChunkRadiusPacket) {.impl: "neteventcallback_handleV52".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: MapInfoRequestPacket) {.impl: "neteventcallback_handleV53".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: CommandBlockUpdatePacket) {.impl: "neteventcallback_handleV54".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: GameRulesChangedPacket) {.impl: "neteventcallback_handleV55".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ResourcePackChunkRequestPacket) {.impl: "neteventcallback_handleV56".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: StructureBlockUpdatePacket) {.impl: "neteventcallback_handleV57".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: PurchaseReceiptPacket) {.impl: "neteventcallback_handleV58".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ServerToClientHandshakePacket) {.impl: "neteventcallback_handleV59".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ResourcePacksInfoPacket) {.impl: "neteventcallback_handleV60".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ResourcePackStackPacket) {.impl: "neteventcallback_handleV61".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: PlayStatusPacket) {.impl: "neteventcallback_handleV62".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: TakeItemEntityPacket) {.impl: "neteventcallback_handleV63".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: LevelEventPacket) {.impl: "neteventcallback_handleV64".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: CraftingDataPacket) {.impl: "neteventcallback_handleV65".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: UpdateAttributesPacket) {.impl: "neteventcallback_handleV66".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: EventPacket) {.impl: "neteventcallback_handleV67".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ClientboundMapItemDataPacket) {.impl: "neteventcallback_handleV68".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ChunkRadiusUpdatedPacket) {.impl: "neteventcallback_handleV69".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ReplaceItemInSlotPacket) {.impl: "neteventcallback_handleV70".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: AddItemPacket) {.impl: "neteventcallback_handleV71".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: AvailableCommandsPacket) {.impl: "neteventcallback_handleV72".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: CameraPacket) {.impl: "neteventcallback_handleV73".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: InventoryActionPacket) {.impl: "neteventcallback_handleV74".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ResourcePackDataInfoPacket) {.impl: "neteventcallback_handleV75".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ResourcePackChunkDataPacket) {.impl: "neteventcallback_handleV76".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: TransferPacket) {.impl: "neteventcallback_handleV77".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: PlaySoundPacket) {.impl: "neteventcallback_handleV78".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: StopSoundPacket) {.impl: "neteventcallback_handleV79".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SetTitlePacket) {.impl: "neteventcallback_handleV80".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: AddBehaviorTreePacket) {.impl: "neteventcallback_handleV81".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ShowStoreOfferPacket) {.impl: "neteventcallback_handleV82".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: RespawnPacket) {.impl: "neteventcallback_handleV83".} =
  discard

proc onDisconnect(self: NetEventCallback, id: NetworkIdentifier, message: string, skipMessage: bool) {.impl: "neteventcallback_onDisconnect".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: TextPacket) {.impl: "neteventcallback_handleV84".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: SetPlayerGameTypePacket) {.impl: "neteventcallback_handleV85".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: LevelSoundEventPacket) {.impl: "neteventcallback_handleV86".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: EntityEventPacket) {.impl: "neteventcallback_handleV87".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: UseItemPacket) {.impl: "neteventcallback_handleV88".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: BossEventPacket) {.impl: "neteventcallback_handleV89".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: UpdateTradePacket) {.impl: "neteventcallback_handleV90".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: UpdateEquipPacket) {.impl: "neteventcallback_handleV91".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: CommandStepPacket) {.impl: "neteventcallback_handleV92".} =
  discard

proc handle(self: NetEventCallback, source: NetworkIdentifier, packet: ShowCreditsPacket) {.impl: "neteventcallback_handleV93".} =
  discard

proc destruct(self: NetEventCallback) {.impl: "neteventcallback_destruct".} =
  discard
