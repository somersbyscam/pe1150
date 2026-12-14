import api

proc createPacket(T: typedesc[MinecraftPackets], id: int32): Packet {.impl: "minecraftpackets_createPacket".} =
  case id
  of 1:
    result = LoginPacket(unk4: 2, unk8: 1, connectionType: 2, protocolVersion: -1)
  of 2:
    result = PlayStatusPacket(unk4: 2, unk8: 1)
  of 3:
    result = ServerToClientHandshakePacket(unk4: 2, unk8: 1)
  of 4:
    result = ClientToServerHandshakePacket(unk4: 2, unk8: 1)
  of 5:
    result = DisconnectPacket(unk4: 2, unk8: 1)
  of 6:
    result = ResourcePacksInfoPacket(unk4: 2, unk8: 1)
  of 7:
    result = ResourcePackStackPacket(unk4: 2, unk8: 1)
  of 8:
    result = ResourcePackClientResponsePacket(unk4: 2, unk8: 1, response: 1)
  of 9:
    result = TextPacket(unk4: 2, unk8: 1)
  of 10:
    result = SetTimePacket(unk4: 2, unk8: 1)
  of 11:
    result = StartGamePacket(unk4: 2, unk8: 1, settings: initLevelSettings(), uniqueId: EntityUniqueID(id: -1))
  of 12:
    result = AddPlayerPacket(unk4: 2, unk8: 1, carriedItem: initItemInstance(), uniqueId: EntityUniqueID(id: -1))
  of 13:
    result = AddEntityPacket(unk4: 2, unk8: 1, uniqueId: EntityUniqueID(id: -1))
  of 14:
    result = RemoveEntityPacket(unk4: 2, unk8: 1, entityId: EntityUniqueID(id: -1))
  of 15:
    result = AddItemEntityPacket(unk4: 2, unk8: 1, uniqueId: EntityUniqueID(id: -1), item: initItemInstance())
  of 17:
    result = TakeItemEntityPacket(unk4: 2, unk8: 1)
  of 18:
    result = MoveEntityPacket(unk4: 2, unk8: 1)
  of 19:
    result = MovePlayerPacket(unk4: 2, unk8: 1)
  of 20:
    result = RiderJumpPacket(unk4: 2, unk8: 1)
  of 21:
    result = RemoveBlockPacket(unk4: 2, unk8: 1)
  of 22:
    result = UpdateBlockPacket(unk4: 2, unk8: 1)
  of 23:
    result = AddPaintingPacket(unk4: 2, unk8: 1, direction: -1)
  of 24:
    result = ExplodePacket(unk4: 2, unk8: 1)
  of 25:
    result = LevelSoundEventPacket(unk4: 2, unk8: 1)
  of 26:
    result = LevelEventPacket(unk4: 2, unk8: 1)
  of 27:
    result = BlockEventPacket(unk4: 2, unk8: 1)
  of 28:
    result = EntityEventPacket(unk4: 2, unk8: 1)
  of 29:
    result = MobEffectPacket(unk4: 2, unk8: 1)
  of 30:
    result = newUpdateAttributesPacket()
  of 31:
    result = MobEquipmentPacket(unk4: 2, unk8: 1, item: initItemInstance())
  of 32:
    result = newMobArmorEquipmentPacket()
  of 33:
    result = InteractPacket(unk4: 2, unk8: 1)
  of 34:
    result = BlockPickRequestPacket(unk4: 2, unk8: 1)
  of 35:
    result = UseItemPacket(unk4: 2, unk8: 1, item: initItemInstance(), slot: -1)
  of 36:
    result = PlayerActionPacket(unk4: 2, unk8: 1, action: -1)
  of 37:
    result = EntityFallPacket(unk4: 2, unk8: 1)
  of 38:
    result = HurtArmorPacket(unk4: 2, unk8: 1)
  of 39:
    result = SetEntityDataPacket(unk4: 2, unk8: 1)
  of 40:
    result = SetEntityMotionPacket(unk4: 2, unk8: 1)
  of 41:
    result = SetEntityLinkPacket(unk4: 2, unk8: 1)
    SetEntityLinkPacket(result).link.a.id = -1
    SetEntityLinkPacket(result).link.b.id = -1
  of 42:
    result = SetHealthPacket(unk4: 2, unk8: 1)
  of 43:
    result = SetSpawnPositionPacket(unk4: 2, unk8: 1)
  of 44:
    result = AnimatePacket(unk4: 2, unk8: 1)
  of 45:
    result = RespawnPacket(unk4: 2, unk8: 1)
  of 46:
    result = DropItemPacket(unk4: 2, unk8: 1, item: initItemInstance())
  of 47:
    result = newInventoryActionPacket()
  of 48:
    result = ContainerOpenPacket(unk4: 2, unk8: 1, entityId: EntityUniqueID(id: -1))
  of 49:
    result = ContainerClosePacket(unk4: 2, unk8: 1)
  of 50:
    result = ContainerSetSlotPacket(unk4: 2, unk8: 1, item: initItemInstance())
  of 51:
    result = ContainerSetDataPacket(unk4: 2, unk8: 1)
  of 52:
    result = ContainerSetContentPacket(unk4: 2, unk8: 1, targetId: EntityUniqueID(id: -1))
  of 53:
    result = CraftingDataPacket(unk4: 2, unk8: 1)
  of 54:
    result = CraftingEventPacket(unk4: 2, unk8: 1)
  of 55:
    result = AdventureSettingsPacket(unk4: 2, unk8: 1)
  of 56:
    result = BlockEntityDataPacket(unk4: 2, unk8: 1, data: newCompoundTag())
  of 57:
    result = PlayerInputPacket(unk4: 2, unk8: 1)
  of 58:
    result = FullChunkDataPacket(unk4: 2, unk8: 1)
  of 59:
    result = SetCommandsEnabledPacket(unk4: 2, unk8: 1)
  of 60:
    result = SetDifficultyPacket(unk4: 2, unk8: 1)
  of 61:
    result = ChangeDimensionPacket(unk4: 2, unk8: 1)
  of 62:
    result = SetPlayerGameTypePacket(unk4: 2, unk8: 1)
  of 63:
    result = PlayerListPacket(unk4: 2, unk8: 1)
  of 64:
    result = SimpleEventPacket(unk4: 2, unk8: 1)
  of 65:
    result = newEventPacket()
  of 66:
    result = SpawnExperienceOrbPacket(unk4: 2, unk8: 1)
  of 67:
    result = newClientboundMapItemDataPacket()
  of 68:
    result = MapInfoRequestPacket(unk4: 2, unk8: 1, mapId: EntityUniqueID(id: -1))
  of 69:
    result = RequestChunkRadiusPacket(unk4: 2, unk8: 1)
  of 70:
    result = ChunkRadiusUpdatedPacket(unk4: 2, unk8: 1)
  of 71:
    result = ItemFrameDropItemPacket(unk4: 2, unk8: 1)
  of 72:
    result = ReplaceItemInSlotPacket(unk4: 2, unk8: 1, item: initItemInstance(), slot: -1)
  of 73:
    result = GameRulesChangedPacket(unk4: 2, unk8: 1)
  of 74:
    result = CameraPacket(unk4: 2, unk8: 1, cameraId: EntityUniqueID(id: -1), targetPlayerId: EntityUniqueID(id: -1))
  of 75:
    result = AddItemPacket(unk4: 2, unk8: 1, item: initItemInstance())
  of 76:
    result = BossEventPacket(unk4: 2, unk8: 1, unkc: 0x200000001'i64, bossId: EntityUniqueID(id: -1), playerId: EntityUniqueID(id: -1))
  of 77:
    result = ShowCreditsPacket(unk4: 2, unk8: 1)
  of 78:
    result = AvailableCommandsPacket(unk4: 2, unk8: 1)
  of 79:
    result = newCommandStepPacket()
  of 80:
    result = CommandBlockUpdatePacket(unk4: 2, unk8: 1, redstoneMode: true, trackOutput: true, isBlock: true)
  of 81:
    result = UpdateTradePacket(unk4: 2, unk8: 1, entityId: EntityUniqueID(id: -1), playerId: EntityUniqueID(id: -1), data: newCompoundTag())
  of 82:
    result = UpdateEquipPacket(unk4: 2, unk8: 1, entityId: EntityUniqueID(id: -1), data: newCompoundTag())
  of 83:
    result = ResourcePackDataInfoPacket(unk4: 2, unk8: 1)
  of 84:
    result = ResourcePackChunkDataPacket(unk4: 2, unk8: 1)
  of 85:
    result = ResourcePackChunkRequestPacket(unk4: 2, unk8: 1)
  of 86:
    result = TransferPacket(unk4: 2, unk8: 1)
  of 87:
    result = PlaySoundPacket(unk4: 2, unk8: 1)
  of 88:
    result = StopSoundPacket(unk4: 2, unk8: 1)
  of 89:
    result = SetTitlePacket(unk4: 2, unk8: 1)
  of 90:
    result = AddBehaviorTreePacket(unk4: 2, unk8: 1)
  of 91:
    result = StructureBlockUpdatePacket(unk4: 2, unk8: 1, structureType: 4, data: initStructureEditorData())
  of 92, 93:
    discard
  else:
    discard
