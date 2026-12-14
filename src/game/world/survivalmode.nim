import std/strutils
import api
import game/world/worldtypes

proc construct(self: SurvivalMode, packetSender: PacketSender, level: Level) {.impl: "survivalmode_construct".} =
  construct(GameMode(self), packetSender, level)
  self.trialMode = false
  self.unk5d = false
  self.unk5e = false
  self.unk60 = 0
  self.upsellScreenCallback = nil

proc destroyBlock(self: SurvivalMode, player: Player, pos: BlockPos, face: int8): bool {.impl: "survivalmode_destroyBlock".} =
  if not self.trialMode or not self.unk5e:
    GameMode_destroyBlock(self, player, pos, face)
  else:
    false

proc startDestroyBlock(self: SurvivalMode, player: Player, pos: BlockPos, face: int8, hasDestroyedBlock: var bool): bool {.impl: "survivalmode_startDestroyBlock".} =
  if not self.trialMode or not self.unk5e:
    GameMode_startDestroyBlock(self, player, pos, face, hasDestroyedBlock)
  else:
    self.showTrialReminder(false)
    false

proc showTrialReminder(self: SurvivalMode, a0: bool) {.impl: "survivalmode_showTrialReminder".} =
  if self.unk60 > 100 or a0:
    self.unk60 = 0
    sendPacket(self.packetSender, TextPacket.createSystemMessage(I18n.get("demo.reminder")))

proc useItem(self: SurvivalMode, player: Player, item: var ItemInstance): bool {.impl: "survivalmode_useItem".} =
  if not self.trialMode or not self.unk5e:
    GameMode_useItem(self, player, item)
  else:
    self.showTrialReminder(false)
    false

proc useItemOn(self: SurvivalMode, player: Player, item: var ItemInstance, pos: BlockPos, face: int8, clickPos: Vec3): bool {.impl: "survivalmode_useItemOn".} =
  if not self.trialMode or not self.unk5e:
    GameMode_useItemOn(self, player, item, pos, face, clickPos)
  else:
    self.showTrialReminder(false)
    false

proc tick(self: SurvivalMode) {.impl: "survivalmode_tick".} =
  GameMode_tick(self)
  if self.trialMode and self.upsellScreenCallback != nil:
    let tick = self.level.getCurrentTick().t
    if tick >= 0x1a5e0'u64 and not self.unk5e:
      self.unk5e = true
      self.showTrialReminder(true)
      self.upsellScreenCallback(true)
    if not self.unk5e:
      if not self.unk5d:
        self.unk5d = true
        self.upsellScreenCallback(false)
      let clientSide = self.level.isClientSide()
      if tick mod 12000'u64 == 0 and not clientSide:
        let format = I18n.get("trial.survival.remainingTime")
        let minutes = int32(cast[uint32](((0x1a5e0'u64 - tick) div 0x4b0'u64) and 0xffffffff'u64))
        sendPacket(self.packetSender, TextPacket.createSystemMessage(format.replace("%d", $minutes)))
    else:
      inc self.unk60

proc messagePlayers(self: SurvivalMode, message: string) {.impl: "survivalmode_messagePlayers".} =
  sendPacket(self.packetSender, TextPacket.createSystemMessage(message))

proc setTrialMode(self: SurvivalMode, trialMode: bool) {.impl: "survivalmode_setTrialMode".} =
  self.trialMode = trialMode

proc isInTrialMode(self: SurvivalMode): bool {.impl: "survivalmode_isInTrialMode".} =
  self.trialMode

proc registerUpsellScreenCallback(self: SurvivalMode, callback: proc (a0: bool) {.closure, raises: [].}) {.impl: "survivalmode_registerUpsellScreenCallback".} =
  self.upsellScreenCallback = callback

proc destruct(self: SurvivalMode) {.impl: "survivalmode_destruct".} =
  self.upsellScreenCallback = nil
  GameMode_destruct(self)
