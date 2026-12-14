import api
from gamemath import sqrt
import game/commands/commandstypes
import game/components/componentstypes
import game/entity/entitytypes
import core/util/jsontext
import core/util/coreutiltext

func fmodf(x, y: float32): float32 {.importc: "fmodf", header: "<math.h>".}

template bind1(fn, a: untyped): CommandCallback =
  (proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
    fn(a, origin, input, output))

template bind2(fn, a, b: untyped): CommandCallback =
  (proc (origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.closure, raises: [].} =
    fn(a, b, origin, input, output))

proc intArg(json: JsonValue, name: string, default: int32 = 0): int32 =
  result = default
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isInt() or value.isUInt():
      result = value.asInt(0)

proc boolArg(json: JsonValue, name: string, default: bool = false): bool =
  result = default
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isBool():
      result = value.asBool(false)

proc stringArg(json: JsonValue, name: string, default: string = ""): string =
  result = default
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isString():
      result = value.asString("")

proc floatArg(json: JsonValue, name: string, default: float32 = 0): float32 =
  result = default
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isNumeric():
      result = value.asFloat(0)

proc setOutput(output: CommandPropertyBag, name: string, value: JsonValue) =
  output.bag.json.mget(name) = value

proc sendTimePacket(level: Level) =
  let sender = level.getPacketSender()
  sender.send(SetTimePacket(unk4: 2, unk8: 1, time: level.getTime()))

proc sendTitle(origin: CommandOrigin, input: CommandPropertyBag, titleType: int32, text: string, fadeIn, stay, fadeOut: int32): MCRESULT =
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  let packet = SetTitlePacket(unk4: 2, unk8: 1, titleType: titleType, text: text, fadeInTime: fadeIn, stayTime: stay,
    fadeOutTime: fadeOut)
  entity.getLevel().getPacketSender().send(Player(entity).clientId, packet)
  mcSuccess

iterator targetEntities(target: var CommandTarget): Entity =
  var it = target.begin()
  let last = target.`end`()
  while it != last:
    yield `*`(it)
    it.incr()

proc floorToInt32(v: float32): int32 =
  result = ftoi(v)
  if float32(result) > v:
    result = result -% 1

proc sendAdventureSettings(level: Level, player: Player) =
  let sender = level.getPacketSender()
  let settings = level.getAdventureSettings()
  var flags = uint32(settings.immutableWorld)
  if settings.noPvM: flags = flags or 2
  if settings.noMvP: flags = flags or 4
  if settings.showNameTags: flags = flags or 0x10
  if settings.autoJump: flags = flags or 0x20
  if player.abilities.getBool(Abilities.MAYFLY): flags = flags or 0x40
  if player.abilities.getBool(Abilities.NOCLIP): flags = flags or 0x80
  if player.abilities.getBool(Abilities.WORLDBUILDER): flags = flags or 0x100
  if player.abilities.getBool(Abilities.FLYING): flags = flags or 0x200
  if player.abilities.getBool(Abilities.MUTED): flags = flags or 0x400
  let permissions = uint8(int32(player.abilities.getCommandPermissions()) and 0xff)
  sender.send(player.clientId, AdventureSettingsPacket(unk4: 2, unk8: 1, flags: flags, userPermissions: permissions))

func dimensionFromName(name: string): int32 =
  case name
  of "overworld": 0
  of "nether": 1
  of "the_end": 2
  else: 3

func blockSlotFromString(name: string): int32 =
  if Util.toLower(name) == "slot.container": 0 else: -1

proc blockEntityContainer(blockEntity: BlockEntity): Container =
  case blockEntity.getType()
  of betFurnace: FurnaceBlockEntity(blockEntity).container
  of betChest, betShulkerBox: ChestBlockEntity(blockEntity).container
  of betBrewingStand: BrewingStandBlockEntity(blockEntity).container
  of betDispenser, betDropper: DispenserBlockEntity(blockEntity).container
  of betHopper: HopperBlockEntity(blockEntity).container
  of betBeacon: BeaconBlockEntity(blockEntity).container
  else: nil

proc jsonArg(json: JsonValue, name: string): JsonValue =
  result = jsonNull()
  if not json.isNull() and json.isObject():
    result = json[name]

proc giveByName(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  let name = stringArg(input.bag.json, "itemName", Util.EMPTY_STRING)
  var amount = intArg(input.bag.json, "amount", 1)
  if not CommandUtils.validRange(amount, 1, 0x7fff, output):
    return mcAllTargetsWillFail
  let data = intArg(input.bag.json, "data")
  var item = CommandUtils.createItemInstance(name, amount, data)
  if not CommandUtils.validItemInstance(name, item, output):
    return mcAllTargetsWillFail
  if input.bag.has("components"):
    let components = jsonArg(input.bag.json, "components")
    var error = ""
    if not CommandUtils.addItemInstanceComponents(item, components, error):
      CommandUtils.errorMessage(output, error, @[])
      return mcAllTargetsWillFail
  var given = 0'i32
  let stacks = CommandUtils.createItemStacks(item, amount, given)
  for stack in stacks:
    let packet = newInventoryActionPacket(InventoryAction(0), stack)
    entity.getLevel().getPacketSender().send(Player(entity).clientId, packet)
  CommandUtils.displayLocalizableMessage(true, Player(entity), "commands.give.successRecipient",
    @[item.getName(), $given], false)
  setOutput(output, "itemName", toJson(item.getName()))
  setOutput(output, "itemAmount", toJson(given))
  output.addToResultList("playerName", entity.getNameTag())
  mcSuccess

proc blockPosArg(json: JsonValue, name: string, default: BlockPos = BlockPos()): BlockPos =
  result = default
  if not json.isNull() and json.isObject():
    let value = json[name]
    if value.isObject() and value["x"].isNumeric() and value["y"].isNumeric() and value["z"].isNumeric():
      result = BlockPos(x: value["x"].asInt(0), y: value["y"].asInt(0), z: value["z"].asInt(0))

proc fillShared(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT =
  let handling = stringArg(input.bag.json, "oldBlockHandling", Util.EMPTY_STRING)
  let region = origin.getRegion()
  if region == nil:
    return mcSuccess
  let fromPos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "from")
  let toPos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "to")
  var lo = BlockPos(x: min(toPos.x, fromPos.x), y: min(toPos.y, fromPos.y), z: min(toPos.z, fromPos.z))
  var hi = BlockPos(x: max(fromPos.x, toPos.x), y: max(fromPos.y, toPos.y), z: max(fromPos.z, toPos.z))

  let volume = ((1 -% hi.z +% lo.z) *% (1 -% hi.x +% lo.x)) *% (lo.y +% 1 -% hi.y)
  if volume >= 0x8001:
    CommandUtils.errorMessage(output, "commands.fill.tooManyBlocks", @[$volume, "32768"])
    return mcExecutionFail
  if lo.y < 0 or hi.y >= int32(region.maxHeight):
    CommandUtils.errorMessage(output, "commands.fill.outOfWorld", @[])
    return mcExecutionFail
  let tileName = stringArg(input.bag.json, "tileName", Util.EMPTY_STRING)
  let blk = Block.lookupByName(tileName, true)
  if blk == nil:
    CommandUtils.errorMessage(output, "commands.give.block.notFound", @[tileName])
    return mcExecutionFail
  var data = 0'u8
  if not CommandUtils.validData(intArg(input.bag.json, "tileData"), data, output):
    return mcExecutionFail
  let replaceName = stringArg(input.bag.json, "replaceTileName", Util.EMPTY_STRING)
  let replaceBlock = Block.lookupByName(replaceName, true)
  let replaceData = intArg(input.bag.json, "replaceDataValue")
  if replaceBlock == nil and replaceName.len != 0:
    CommandUtils.errorMessage(output, "commands.give.block.notFound", @[replaceName])
    return mcExecutionFail
  let anyReplaceData = not input.bag.has("replaceDataValue")

  if output.bag.has("from"):
    lo = blockPosArg(output.bag.json, "from")
  if output.bag.has("to"):
    hi = blockPosArg(output.bag.json, "to")
  var x = lo.x
  var y = lo.y
  var z = lo.z
  var lastFilled = 0'i32
  if output.bag.has("lastPos"):
    let lastPos = blockPosArg(output.bag.json, "lastPos")
    x = lastPos.x
    y = lastPos.y
    lastFilled = intArg(output.bag.json, "lastFilled")
    z = lastPos.z +% 1
  var placed: seq[BlockPos]
  var filled = 0'i32
  var stop = false
  if x <= hi.x:
    while true:
      if y <= hi.y and not stop:
        while true:
          if y >= int32(region.maxHeight):
            break
          if z <= hi.z and not stop:
            while true:
              let pos = BlockPos(x: x, y: y, z: z)
              let current = MinecraftObjectLayer().getBlock(region, pos)
              var setId = blk.blockId
              var setData = data
              var place = true
              if handling.len != 0:
                if handling == "outline" or handling == "hollow":
                  if not (pos.x == lo.x or pos.x == hi.x or pos.y == lo.y or pos.y == hi.y or pos.z == lo.z or pos.z == hi.z):
                    if handling != "hollow":
                      place = false
                    else:
                      setId = BlockID.AIR
                      setData = 0
                elif handling == "destroy":
                  discard MinecraftObjectLayer().destroyBlock(region, pos, true)
                elif handling == "keep":
                  if current != FullBlock.AIR:
                    place = false
                elif replaceBlock != nil and handling == "replace":
                  if replaceBlock.blockId.value != current.id.value:
                    place = false
                  elif not (replaceData == int32(current.data) or anyReplaceData):
                    place = false
              if place and MinecraftObjectLayer().setBlock(region, pos, setId, setData):
                placed.add pos
                filled = filled +% 1
                if filled > 999:
                  output.set("from", lo)
                  output.set("to", hi)
                  output.set("lastPos", pos)
                  setOutput(output, "lastFilled", toJson(lastFilled +% filled))
                  stop = true
              if z >= hi.z:
                break
              z = z +% 1
              if stop:
                break
          z = lo.z
          if y >= hi.y:
            break
          y = y +% 1
          if stop:
            break
      if x >= hi.x:
        break
      y = lo.y
      x = x +% 1
      if stop:
        break
  for pos in placed:
    region.updateNeighborsAt(pos)
  if stop:
    return mcCommandExecIncomplete
  setOutput(output, "blockName", toJson(blk.buildDescriptionName(data)))
  let total = filled +% lastFilled
  setOutput(output, "fillCount", toJson(total))
  if total == 0:
    if max(lo.y, hi.y) < 0 or min(lo.y, hi.y) >= int32(origin.getRegion().maxHeight):
      CommandUtils.errorMessage(output, "commands.fill.outOfWorld", @[])
      return mcExecutionFail
  if placed.len != 0:
    let eventing = origin.getLevel().getEventing()
    eventing.fireEventBlockPlacedByCommand(MinecraftObjectLayer().getBlock(region, placed[0]), total)
  mcSuccess

proc fillByName(minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  fillShared(origin, input, output)

proc fillReplace(minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  fillShared(origin, input, output)

proc tpMovePlayer(victim: Entity, pos: Vec3, message: string) =
  if int32(victim.getEntityTypeId()) != 0x13f:
    return
  var ridingId: EntityRuntimeID
  if victim.ride != nil:
    ridingId = victim.ride.getRuntimeID()

  let packet = MovePlayerPacket(unk4: 2, unk8: 1, runtimeId: victim.getRuntimeID(), pos: pos, rot: victim.rot,
    yHeadRot: Player(victim).yHeadRot, mode: 2, onGround: victim.onGround, ridingId: ridingId)
  victim.getLevel().getPacketSender().send(packet)
  CommandUtils.displayLocalizableMessage(true, Player(victim), "commands.tp.successVictim", @[message], false)

proc tpFinishToPos(victim: Entity, pos: BlockPos, rotation: Vec2, message: string, output: CommandPropertyBag): MCRESULT =
  victim.setRot(rotation)
  var target = initVec3(pos)
  target.x = target.x + 0.5'f32
  target.z = target.z + 0.5'f32
  victim.teleportTo(target, 3, 1)
  tpMovePlayer(victim, target, message)
  output.set("destination", pos)
  output.addToResultList("victim", MinecraftObjectLayer().getEntityName(victim))
  mcSuccess

proc tpToPosV1(input: CommandPropertyBag, victim: Entity, pos: BlockPos, output: CommandPropertyBag): MCRESULT =
  let message = Util.format("%d, %d, %d", [fmtArg(pos.x), fmtArg(pos.y), fmtArg(pos.z)])
  let hasXRot = input.bag.has("x-rot")
  let hasYRot = input.bag.has("y-rot")
  var rotation = Vec2(x: floatArg(input.bag.json, "x-rot"), y: floatArg(input.bag.json, "y-rot"))
  if not hasXRot:
    rotation.x = victim.getRotation().x
  if not hasYRot:
    rotation.y = victim.getRotation().y
  tpFinishToPos(victim, pos, rotation, message, output)

proc tpToPosV2(input: CommandPropertyBag, victim: Entity, pos: BlockPos, output: CommandPropertyBag): MCRESULT =
  let message = Util.format("%d, %d, %d", [fmtArg(pos.x), fmtArg(pos.y), fmtArg(pos.z)])
  var rotation = MinecraftObjectLayer().convertArgToRotation(victim, input, "x-rot", "y-rot")
  rotation.x = if 90'f32 < rotation.x: 90'f32 elif rotation.x > -90'f32: rotation.x else: -90'f32
  var yaw = fmodf(rotation.y, 360'f32)
  if not (yaw < 180'f32):
    yaw = yaw + -360'f32
  if yaw < -180'f32:
    yaw = yaw + 360'f32
  rotation.y = yaw
  tpFinishToPos(victim, pos, rotation, message, output)

proc tpSelfToPosV1(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let pos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "destination")
  var selfTarget = CommandTarget.getCommandTarget(origin, origin.getEntity())
  let victim = selfTarget.get(0)
  if victim == nil:
    return mcExecutionFail
  tpToPosV1(input, victim, pos, output)

proc tpSelfToPosV2(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let pos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "destination")
  var selfTarget = CommandTarget.getCommandTarget(origin, origin.getEntity())
  let victim = selfTarget.get(0)
  if victim == nil:
    return mcExecutionFail
  tpToPosV2(input, victim, pos, output)

proc tpTargetToPosV1(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let pos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "destination")
  let victim = MinecraftObjectLayer().convertArgToEntity(origin, input, "victim")
  if victim == nil:
    return mcExecutionFail
  tpToPosV1(input, victim, pos, output)

proc tpTargetToPosV2(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let pos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "destination")
  let victim = MinecraftObjectLayer().convertArgToEntity(origin, input, "victim")
  if victim == nil:
    return mcExecutionFail
  tpToPosV2(input, victim, pos, output)

proc tpToTarget(victim: Entity, destination: var CommandTarget, output: CommandPropertyBag): MCRESULT =
  if not CommandUtils.validTargetsCount(destination, output):
    return mcAllTargetsWillFail
  var it = destination.begin()
  let dest = `*`(it)
  let destName = MinecraftObjectLayer().getEntityName(dest)
  if int32(dest.getDimensionId()) != int32(victim.getDimensionId()):
    return mcExecutionFail
  var pos = dest.getPos()
  pos.y = dest.aabb.min.y
  let pitch = dest.getRotation().x
  let yaw = dest.getRotation().y
  victim.setRot(Vec2(x: pitch, y: yaw))
  victim.teleportTo(pos, 3, 0)
  tpMovePlayer(victim, pos, destName)
  setOutput(output, "destination", toJson(destName))
  output.addToResultList("victim", MinecraftObjectLayer().getEntityName(victim))
  mcSuccess

proc tpSelfToTarget(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  var destination = MinecraftObjectLayer().convertArgToTarget(origin, input, "destination")
  var selfTarget = CommandTarget.getCommandTarget(origin, origin.getEntity())
  let victim = selfTarget.get(0)
  if victim == nil:
    return mcExecutionFail
  tpToTarget(victim, destination, output)

proc tpTargetToTarget(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  var destination = MinecraftObjectLayer().convertArgToTarget(origin, input, "destination")
  let victim = MinecraftObjectLayer().convertArgToEntity(origin, input, "victim")
  if victim == nil:
    return mcExecutionFail
  tpToTarget(victim, destination, output)

proc timeAddDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let amount = intArg(input.bag.json, "amount")
  level.setTime(level.getTime() +% amount)
  sendTimePacket(level)
  setOutput(output, "time", toJson(amount))
  setOutput(output, "message_format", toJson("commands.time.added"))
  mcSuccess

proc timeQueryDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let what = Util.toLower(stringArg(input.bag.json, "time"))
  var value: int32
  var key: string
  if what == "daytime":
    value = level.getTime() mod 24000
    key = "commands.time.query.daytime"
  elif what == "gametime":
    value = level.getTime()
    key = "commands.time.query.gametime"
  elif what == "day":
    value = level.getTime() div 24000
    key = "commands.time.query.day"
  else:
    return mcInvalidOverloadSyntax
  setOutput(output, "body", toJson(I18n.get(key, @[$value])))
  mcSuccess

proc timeSetByName(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let name = Util.toLower(stringArg(input.bag.json, "time"))
  let now = level.getTime()
  var value = 1000'i32
  if name != "day":
    value = 13000
    if name != "night":
      return mcInvalidOverloadSyntax
  level.setTime((now div 24000) *% 24000 +% value)
  sendTimePacket(level)
  setOutput(output, "time", toJson(value))
  mcSuccess

proc timeSetByNumber(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  var value = intArg(input.bag.json, "time")
  value = (level.getTime() div 24000) *% 24000 +% value
  level.setTime(value)
  sendTimePacket(level)
  setOutput(output, "time", toJson(value))
  mcSuccess

proc querytargetDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  var target = MinecraftObjectLayer().convertArgToTarget(origin, input, "victim")
  if not CommandUtils.validTargetsCount(target, output):
    return mcExecutionFail
  var details = JsonValue(kind: jvArray)
  for entity in targetEntities(target):
    var item = jsonNull()
    if int32(entity.getEntityTypeId()) == 0x13f:
      item.mget("uniqueId") = toJson(Player(entity).uuid.asString())
    else:
      item.mget("uniqueId") = toJson($entity.getUniqueID().id)
    item.mget("yRot") = toJson(float64(entity.getMapDecorationRotation()))
    var position = jsonNull()
    position.mget("x") = toJson(float64(entity.pos.x))
    position.mget("y") = toJson(float64(entity.pos.y))
    position.mget("z") = toJson(float64(entity.pos.z))
    item.mget("position") = position
    item.mget("dimension") = toJson(int32(entity.getDimensionId()))
    details.append(item)
  setOutput(output, "details", toJson(details.toStyledString()))
  mcSuccess

proc listdDefault(level: Level, minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let details = stringArg(input.bag.json, "details", Util.EMPTY_STRING)
  let showIds = details == "ids"
  let showUuids = details == "uuids"
  let showStats = details == "stats"
  var count = 0'i32
  var names = ""
  var list = JsonValue(kind: jvArray)
  let countPtr = addr count
  let namesPtr = addr names
  let listPtr = addr list

  level.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if countPtr[] > 0:
      namesPtr[].add ", "
    var entry = jsonNull()
    entry.mget("name") = toJson(player.unkfb0)
    entry.mget("uuid") = toJson(player.uuid.asString())
    let randomId = uint64(cast[uint32](player.unk1068)) or (uint64(cast[uint32](player.unk106c)) shl 32)
    entry.mget("randomId") = toJson(randomId)
    let color = cast[uint32](player.getLevel().getPlayerColor(player).toARGB())
    var hex = ""
    var rest = color
    while true:
      hex = "0123456789abcdef"[int(rest and 0xf)] & hex
      rest = rest shr 4
      if rest == 0:
        break
    entry.mget("color") = toJson(hex)
    if showStats:
      let peer = minecraft.getNetworkHandler().getPeerForUser(player.getClientId())
      if peer != nil:

        let status = peer.getNetworkStatus()
        entry.mget("maxbps") = toJson(cast[int32](uint32(status.unk8 shr 32)))
        entry.mget("ping") = toJson(cast[int32](uint32(status.unk0 shr 32)))
        entry.mget("avgping") = toJson(cast[int32](uint32(status.unk8 and 0xffffffff'u64)))
        entry.mget("packetloss") = toJson(float64(cast[float32](uint32(status.unk10 and 0xffffffff'u64))))
        entry.mget("avgpacketloss") = toJson(float64(cast[float32](uint32(status.unk10 shr 32))))
    listPtr[].append(entry)
    namesPtr[].add player.unkfb0
    if showUuids:
      namesPtr[].add " (" & player.uuid.asString() & ")"
    elif showIds:
      namesPtr[].add " (" & $randomId & ")"
    countPtr[] = countPtr[] +% 1
    true)
  setOutput(output, "currentPlayerCount", toJson(level.getUserCount()))
  setOutput(output, "maxPlayerCount", toJson(minecraft.getServerNetworkHandler().maxNumPlayers))
  setOutput(output, "players", toJson(names))
  var report = jsonNull()
  report.mget("command") = toJson("listd")
  report.mget("result") = list
  setOutput(output, "details", toJson("###* " & jsonWriteFast(report) & " *###"))
  mcSuccess

proc listDefault(level: Level, minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  var names = ""
  level.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    CommandUtils.addtoCSVList(names, MinecraftObjectLayer().getEntityName(player))
    true)
  let count = level.getUserCount()
  let maxCount = minecraft.getServerNetworkHandler().maxNumPlayers
  setOutput(output, "players", toJson(names))
  setOutput(output, "currentPlayerCount", toJson(count))
  setOutput(output, "maxPlayerCount", toJson(maxCount))
  mcSuccess

proc killDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let source = newEntityDamageSource(EntityDamageCause(13))
  let victim = if input.bag.has("target"): MinecraftObjectLayer().convertArgToEntity(origin, input, "target")
               else: origin.getEntity()
  if victim == nil:
    return mcExecutionFail
  discard victim.hurt(source, 0x7fff, true, false)
  output.addToResultList("targetname", MinecraftObjectLayer().getEntityName(victim))
  mcSuccess

proc gamemodeApply(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag, gameType: GameType): MCRESULT =
  let mode = "%" & GameTypeConv.gameTypeToString(gameType)
  setOutput(output, "gameMode", toJson(mode))
  if not input.bag.has("player"):
    let entity = origin.getEntity()
    if entity != nil and entity.hasCategory(EntityCategory(1)):
      Player(entity).setPlayerGameType(gameType)
      setOutput(output, "result", toJson("%commands.gamemode.success.self"))
      output.addToResultList("player", MinecraftObjectLayer().getEntityName(entity))
      return mcSuccess
    CommandUtils.errorMessage(output, "commands.gamemode.fail.invalidtarget", @[])
    return mcExecutionFail
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  setOutput(output, "result", toJson("%commands.gamemode.success.other"))
  if not entity.hasCategory(EntityCategory(1)):
    return mcExecutionFail
  Player(entity).setPlayerGameType(gameType)
  CommandUtils.displayLocalizableMessage(true, Player(entity), "gameMode.changed", @[mode], false)
  output.addToResultList("player", entity.getNameTag())
  mcSuccess

proc gamemodeByName(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let name = stringArg(input.bag.json, "gameMode")
  let gameType = GameTypeConv.stringToIndividualGameType(name)
  if int32(gameType) == -1:
    CommandUtils.errorMessage(output, "commands.gamemode.fail.invalid", @[name])
    return mcAllTargetsWillFail
  gamemodeApply(origin, input, output, gameType)

proc gamemodeById(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let id = intArg(input.bag.json, "gameMode", -1)
  let gameType = GameTypeConv.intToGameType(id)
  if int32(gameType) == -1:
    CommandUtils.errorMessage(output, "commands.gamemode.fail.invalid", @[$id])
    return mcAllTargetsWillFail
  gamemodeApply(origin, input, output, gameType)

proc toggledownfallDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let data = level.getLevelData()
  let rain = data.getRainLevel()
  let region = origin.getRegion()
  if region == nil:
    CommandUtils.errorMessage(output, "commands.generic.dimension.notFound", @[])
    return mcExecutionFail
  let weather = region.getDimension().getWeather()
  let raining = rain < 0'f32 or rain > 0'f32
  let percent = if raining: 0'i32 else: 100'i32
  let time = if raining: weather.calcRainCycleTime() else: weather.calcRainDuration()
  var newRain = float32(percent) * 0.01'f32
  newRain = if 1'f32 < newRain: 1'f32 elif newRain > 0'f32: newRain else: 0'f32
  data.setRainLevel(newRain)
  data.setRainTime(time)
  weather.setRainLevel(newRain)
  if raining:
    data.setLightningLevel(0'f32)
    data.setLightningTime(weather.calcLightningCycleTime())
    weather.setLightningLevel(0'f32)
    level.broadcastLevelEvent(LevelEvent(0xbbb), Vec3(), 0, nil)
    level.broadcastLevelEvent(LevelEvent(0xbbc), Vec3(), 0, nil)
  else:
    level.broadcastLevelEvent(LevelEvent(0xbb9), Vec3(), floorToInt32(newRain * 65535'f32), nil)
  setOutput(output, "rainLevel", toJson(percent))
  mcSuccess

proc setworldspawnDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let region = origin.getRegion()
  if region == nil:
    CommandUtils.errorMessage(output, "commands.setblock.outOfWorld", @[])
    return mcExecutionFail
  if int32(region.getDimensionId()) != 0:
    CommandUtils.errorMessage(output, "commands.setworldspawn.wrongDimension", @[])
    return mcExecutionFail
  var pos = origin.getBlockPosition()
  if input.bag.has("spawnPoint"):
    pos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "spawnPoint")
  pos.y = int32(region.getAboveTopSolidBlock(pos, false, false))
  level.getLevelData().setSpawn(pos)
  region.getDimension().sendBroadcast(SetSpawnPositionPacket(unk4: 2, unk8: 1, pos: pos, spawnType: 1, forced: false), nil)
  output.set("spawnPoint", pos)
  mcSuccess

proc sayDefault(level: Level, minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let message = stringArg(input.bag.json, "message", Util.EMPTY_STRING)
  let name = origin.getName()
  var text = ""
  for part in Util.split(message, @[" "], true):
    if part.len != 0 and part[0] != '@':
      text.add part
      continue
    let names = CommandTarget.tryExpandTargetNames(origin, Util.stringTrim(part))
    if names.len == 0:
      text.add part
      continue
    var list = ""
    if names.len > 1:
      for i in 0 ..< names.len - 1:
        CommandUtils.addtoCSVList(list, names[i])
      list.add " and "
    text.add(list & names[^1])
  let announcement = I18n.get("chat.type.announcement", @[name, text])
  level.getPacketSender().send(newTextPacket(TextPacketType(7), name, announcement, @[]))
  minecraft.getEventing().fireEventPlayerMessageSay(name, announcement)
  setOutput(output, "message", toJson(message))
  mcSuccess

proc setblockDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let pos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "position")
  let blk = MinecraftObjectLayer().convertArgToBlock(origin, input, "tileName")
  if blk == nil:
    CommandUtils.errorMessage(output, "commands.give.block.notFound",
      @[stringArg(input.bag.json, "tileName", Util.EMPTY_STRING)])
    return mcExecutionFail
  let region = origin.getRegion()
  if region == nil or not region.hasBlock(pos):
    CommandUtils.errorMessage(output, "commands.setblock.outOfWorld", @[])
    return mcExecutionFail
  var data = 0'u8
  if not CommandUtils.validData(intArg(input.bag.json, "tileData"), data, output):
    return mcExecutionFail
  let handling = Util.toLower(stringArg(input.bag.json, "oldBlockHandling", "replace"))
  if handling == "destroy":
    discard MinecraftObjectLayer().destroyBlock(region, pos, true)
    if blk.blockId.value == Block.mAir.blockId.value:
      return mcSuccess
  elif handling == "keep" and not region.isEmptyBlock(pos):
    CommandUtils.errorMessage(output, "commands.setblock.noChange", @[])
    return mcExecutionFail
  if MinecraftObjectLayer().setBlock(region, pos, blk.blockId, data):
    return mcSuccess
  CommandUtils.errorMessage(output, "commands.setblock.noChange", @[])
  mcExecutionFail

proc weatherDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let kind = Util.toLower(stringArg(input.bag.json, "type"))
  var random = initRandom()
  let roll = random.genrand_int32()
  let duration = intArg(input.bag.json, "duration", int32(roll mod 600'u32) * 20 + 6000)
  if not CommandUtils.validRange(duration, 1, 1000000, output):
    return mcExecutionFail
  let data = level.getLevelData()
  var rain = 0'f32
  var lightning = 0'f32
  if kind == "clear":
    setOutput(output, "format", toJson("commands.weather.clear"))
  elif kind == "rain":
    setOutput(output, "format", toJson("commands.weather.rain"))
    rain = 1'f32
  elif kind == "thunder":
    setOutput(output, "format", toJson("commands.weather.thunder"))
    rain = 1'f32
    lightning = 1'f32
  else:
    return mcInvalidOverloadSyntax
  data.setRainLevel(rain)
  data.setRainTime(duration)
  data.setLightningTime(duration)
  data.setLightningLevel(lightning)
  let region = origin.getRegion()
  if region != nil:
    let weather = region.getDimension().getWeather()
    weather.setRainLevel(rain)
    weather.setLightningLevel(lightning)
  if rain > 0'f32:
    level.broadcastLevelEvent(LevelEvent(0xbb9), Vec3(), floorToInt32(rain * 65535'f32), nil)
  else:
    level.broadcastLevelEvent(LevelEvent(0xbbb), Vec3(), 0, nil)
  if lightning > 0'f32:
    level.broadcastLevelEvent(LevelEvent(0xbba), Vec3(), floorToInt32(lightning * 65535'f32), nil)
  else:
    level.broadcastLevelEvent(LevelEvent(0xbbc), Vec3(), 0, nil)
  mcSuccess

proc testforblockDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let pos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "position")
  let dataValue = intArg(input.bag.json, "dataValue", -1)
  setOutput(output, "matches", toJson(false))
  let region = origin.getRegion()
  if region == nil or not region.hasBlock(pos):
    CommandUtils.errorMessage(output, "commands.testforblock.outOfWorld", @[])
    return mcExecutionFail
  let tileName = stringArg(input.bag.json, "tileName", Util.EMPTY_STRING)
  let blk = Block.lookupByName(tileName, true)
  if blk == nil:
    CommandUtils.errorMessage(output, "commands.setblock.notFound", @[tileName])
    return mcExecutionFail
  output.set("position", pos)
  let wanted = FullBlock(id: blk.blockId, data: uint8(dataValue and 0xff))
  let found = region.getBlockAndData(pos)
  let wantedName = wanted.getBlock().buildDescriptionName(wanted.data)
  let foundName = found.getBlock().buildDescriptionName(found.data)
  if found.id.value != wanted.id.value:
    CommandUtils.errorMessage(output, "commands.testforblock.failed.tile",
      @[$pos.x, $pos.y, $pos.z, foundName, wantedName])
    return mcExecutionFail
  if dataValue >= 0 and found.data != wanted.data:
    CommandUtils.errorMessage(output, "commands.testforblock.failed.data",
      @[$pos.x, $pos.y, $pos.z, $int32(found.data), $int32(wanted.data)])
    return mcExecutionFail
  setOutput(output, "matches", toJson(true))
  mcSuccess

proc testforblocksDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  if not ServerCommands.compareLimitReady:
    ServerCommands.compareLimit = int32(origin.getRegion().maxHeight) shl 11
    ServerCommands.compareLimitReady = true
  setOutput(output, "matches", toJson(false))
  let region = origin.getRegion()
  if region == nil:
    CommandUtils.errorMessage(output, "commands.compare.outOfWorld", @[])
    return mcExecutionFail
  let beginPos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "begin")
  let endPos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "end")
  let dest = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "destination")
  let lo = BlockPos(x: min(endPos.x, beginPos.x), y: min(endPos.y, beginPos.y), z: min(endPos.z, beginPos.z))
  let hi = BlockPos(x: max(beginPos.x, endPos.x), y: max(beginPos.y, endPos.y), z: max(beginPos.z, endPos.z))
  let source = initAABB(initVec3(lo), initVec3(hi))
  let bounds = source.getBounds()
  let destMin = initVec3(dest)
  let destOrigin = initVec3(dest)
  let target = initAABB(destMin, Vec3(x: bounds.x + destOrigin.x, y: bounds.y + destOrigin.y, z: bounds.z + destOrigin.z))
  let masked = Util.toLower(stringArg(input.bag.json, "mode", "all")) == "masked"
  let volume = ftoi((bounds.y * bounds.x) * bounds.z)
  if volume > ServerCommands.compareLimit:
    CommandUtils.errorMessage(output, "commands.compare.tooManyBlocks", @[$volume, $ServerCommands.compareLimit])
    return mcExecutionFail
  let height = float32(int32(region.maxHeight))
  if 0'f32 > source.min.y or not (height > source.max.y) or 0'f32 > target.min.y or not (height > target.max.y):
    CommandUtils.errorMessage(output, "commands.compare.outOfWorld", @[])
    return mcExecutionFail
  if not region.hasBlock(lo) or not region.hasBlock(hi) or not region.hasBlock(dest):
    CommandUtils.errorMessage(output, "commands.compare.outOfWorld", @[])
    return mcExecutionFail
  let offset = initBlockPos(target.min.x - source.min.x, target.min.y - source.min.y, target.min.z - source.min.z)
  let box = source.flooredCopy(0'f32, 0'f32)
  var compared = 0'i32
  var z = ftoi(box.min.z)
  if z <= ftoi(box.max.z):
    while true:
      var y = ftoi(box.min.y)
      if y <= ftoi(box.max.y):
        while true:
          var x = ftoi(box.min.x)
          if x <= ftoi(box.max.x):
            while true:
              let src = BlockPos(x: x, y: y, z: z)
              let dst = BlockPos(x: offset.x +% x, y: offset.y +% y, z: offset.z +% z)
              let a = region.getBlockAndData(src)
              let b = region.getBlockAndData(dst)
              if not (masked and a.getBlock().blockId.value == Block.mAir.blockId.value):
                var differs = a != b
                if not differs:
                  let ea = region.getBlockEntity(src)
                  let eb = region.getBlockEntity(dst)
                  if ea == nil or eb == nil:
                    differs = ea != nil
                  else:
                    let ta = newCompoundTag()
                    discard ea.save(ta)
                    ta.remove("x")
                    ta.remove("y")
                    ta.remove("z")
                    let tb = newCompoundTag()
                    discard eb.save(tb)
                    tb.remove("x")
                    tb.remove("y")
                    tb.remove("z")
                    differs = not CompoundTag_equals(ta, tb)
                if differs:
                  CommandUtils.errorMessage(output, "commands.compare.failed", @[])
                  return mcExecutionFail
                compared = compared +% 1
              if x >= ftoi(box.max.x):
                break
              x = x +% 1
          if y >= ftoi(box.max.y):
            break
          y = y +% 1
      if z >= ftoi(box.max.z):
        break
      z = z +% 1
  setOutput(output, "compareCount", toJson(compared))
  setOutput(output, "matches", toJson(true))
  mcSuccess

proc tellDefault(minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "recipient")
  if entity == nil:
    return mcExecutionFail
  let message = stringArg(input.bag.json, "message")
  let sender = origin.getName()
  Player(entity).displayWhisperMessage(sender, message)
  minecraft.getEventing().fireEventPlayerMessageTell(sender, MinecraftObjectLayer().getEntityName(entity), message)
  setOutput(output, "message", toJson(message))
  output.addToResultList("recipient", MinecraftObjectLayer().getEntityName(entity))
  mcSuccess

proc changeOperators(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag, remove: bool): MCRESULT =
  var target = MinecraftObjectLayer().convertArgToTarget(origin, input, "player")
  target.addPlayerFilter(true, false)
  if not CommandUtils.validTargetsCount(target, output):
    return mcExecutionFail
  var success = ""
  var failed = ""
  for entity in targetEntities(target):
    let player = Player(entity)
    let permissions = int32(player.getPermissions()) and 0xff
    let change = if remove: permissions == 2 else: permissions < 2
    if change:
      player.setPermissions(CommandPermissionLevel(if remove: 0 else: 2))
      CommandUtils.displayLocalizableMessage(false, player,
        if remove: "commands.deop.message" else: "commands.op.message", @[], false)
      CommandUtils.addtoCSVList(success, MinecraftObjectLayer().getEntityName(player))
    else:
      CommandUtils.addtoCSVList(failed, MinecraftObjectLayer().getEntityName(player))
  setOutput(output, "playersSuccess", toJson(success))
  setOutput(output, "playersFailed", toJson(failed))
  mcSuccess

proc opDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  changeOperators(origin, input, output, false)

proc deopDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  changeOperators(origin, input, output, true)

proc summonDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entityType = MinecraftObjectLayer().convertArgToEntityType(origin, input, "entityType")
  var pos = BlockPos()
  if input.bag.has("spawnPos"):
    pos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "spawnPos")
  else:
    if origin.getBlockPosition() == BlockPos.ZERO:
      CommandUtils.errorMessage(output, "commands.summon.failed", @[])
      return mcExecutionFail
    let own = origin.getBlockPosition()
    pos = BlockPos(x: own.x, y: own.y +% 1, z: own.z)
  setOutput(output, "wasSpawned", toJson(false))
  if entityType == 1:
    CommandUtils.errorMessage(output, "commands.summon.failed", @[])
    return mcExecutionFail
  let region = origin.getRegion()
  if region == nil or not region.hasBlock(pos):
    CommandUtils.errorMessage(output, "commands.summon.failed", @[])
    return mcExecutionFail
  var id = EntityUniqueID(id: -1)
  let spawned = MinecraftObjectLayer().spawnEntityAt(region, pos, EntityType(entityType), id)
  if spawned == nil:
    CommandUtils.errorMessage(output, "commands.summon.failed", @[])
    return mcExecutionFail
  setOutput(output, "wasSpawned", toJson(true))
  setOutput(output, "entityType", toJson(GlobalScope.entityTypeToString(EntityType(entityType), EntityTypeNamespaceRules(0))))
  output.set("spawnPos", pos)
  let summoner = origin.getEntity()
  if summoner != nil and summoner.hasType(EntityType(0x13f)):
    if EntityClassTree.isMob(EntityType(spawned.getEntityTypeId())) or
        EntityClassTree.isMobLegacy(EntityType(spawned.getEntityTypeId())):
      Mob(spawned).setSpawnMethod(MobSpawnMethod(2))

  mcSuccess

proc xpByLevel(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let amount = intArg(input.bag.json, "amount")
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  Player(entity).addLevels(amount)
  if amount >= 0:
    setOutput(output, "message", toJson("commands.xp.success.levels"))
  else:
    setOutput(output, "message", toJson("commands.xp.success.negative.levels"))
  setOutput(output, "amount", toJson(amount))
  output.addToResultList("player", entity.getNameTag())
  mcSuccess

proc xpByXp(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let amount = intArg(input.bag.json, "amount")
  if amount < 0:
    CommandUtils.errorMessage(output, "commands.xp.failure.widthdrawXp", @[])
    return mcAllTargetsWillFail
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  Player(entity).addExperience(amount)
  setOutput(output, "amount", toJson(amount))
  output.addToResultList("player", entity.getNameTag())
  mcSuccess

proc getspawnpointDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  var target = MinecraftObjectLayer().convertArgToTarget(origin, input, "player")
  if not CommandUtils.validTargetsCount(target, output):
    return mcExecutionFail
  var details = JsonValue(kind: jvArray)
  for entity in targetEntities(target):
    if int32(entity.getEntityTypeId()) == 0x13f:
      let player = Player(entity)
      var item = jsonNull()
      item.mget("playerId") = toJson(player.uuid.asString())
      let spawn = player.getSpawnPosition()
      var position = jsonNull()
      position.mget("x") = toJson(spawn.x)
      position.mget("y") = toJson(spawn.y)
      position.mget("z") = toJson(spawn.z)
      item.mget("position") = position
      details.append(item)
  setOutput(output, "details", toJson(details.toStyledString()))
  mcSuccess

proc spawnpointApply(player: Player, pos: BlockPos, output: CommandPropertyBag) =
  player.setRespawnPosition(pos, true)
  player.setRespawnDimensionId(player.getDimensionId())
  output.addToResultList("player", MinecraftObjectLayer().getEntityName(player))

proc spawnpointDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let hasPos = input.bag.has("spawnPos")
  let pos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "spawnPos")
  if input.bag.has("player"):
    let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
    if entity == nil:
      return mcExecutionFail
    let player = Player(entity)
    spawnpointApply(player, if hasPos: pos else: initBlockPos(player.getPos()), output)
    output.set("spawnPos", pos)
    if hasPos:
      setOutput(output, "format", toJson("commands.spawnpoint.success.multiple.specific"))
    else:
      setOutput(output, "format", toJson("commands.spawnpoint.success.multiple.generic"))
    return mcSuccess
  let entity = origin.getEntity()
  if entity == nil or not entity.hasCategory(EntityCategory(1)):
    CommandUtils.errorMessage(output, "commands.generic.player.notFound", @[])
    return mcExecutionFail
  let player = Player(entity)
  spawnpointApply(player, if hasPos: pos else: initBlockPos(player.getPos()), output)
  output.set("spawnPos", initBlockPos(player.getPos()))
  setOutput(output, "format", toJson("commands.spawnpoint.success.single"))
  mcSuccess

proc getchunkdataDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  if origin.getRegion() == nil:
    return mcExecutionFail
  let dim = dimensionFromName(stringArg(input.bag.json, "dimension", Util.EMPTY_STRING))
  let chunkX = intArg(input.bag.json, "chunkX")
  let chunkZ = intArg(input.bag.json, "chunkZ")
  let height = intArg(input.bag.json, "height", int32(origin.getRegion().maxHeight))
  var pos = initBlockPos(ChunkPos(x: chunkX, z: chunkZ), height)
  pos.x = pos.x +% 8
  pos.z = pos.z +% 8
  let dimension = level.getDimension(DimensionId(dim))
  if dimension == nil:
    CommandUtils.errorMessage(output, "commands.generic.dimension.notFound", @[])
    return mcExecutionFail
  if dimension.getChunkSource().getAvailableChunkAt(pos) == nil:
    CommandUtils.errorMessage(output, "commands.generic.chunk.notFound", @[])
    return mcExecutionFail
  let top = cast[uint16](origin.getRegion().maxHeight)
  var samples = newSeq[MapSample](256)
  for sample in samples.mitems:
    sample = MapSample(color: Color.PURPLE, blockId: FullBlock.AIR.id.value, blockData: FullBlock.AIR.data, height: top)
  MapItem.sampleMapData(dimension.getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD(), 1, pos, pos, 0x10, 0x10,
    addr samples, nil, nil)
  var text = ""
  MapItem.serializeMapData(samples, text)
  setOutput(output, "data", toJson(text))
  mcSuccess

proc getchunksDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let dim = dimensionFromName(stringArg(input.bag.json, "dimension", Util.EMPTY_STRING))
  let dimension = level.getDimension(DimensionId(dim))
  if dimension == nil:
    CommandUtils.errorMessage(output, "commands.generic.dimension.notFound", @[])
    return mcExecutionFail
  let source = dimension.getChunkSource()
  let stored = source.getStoredChunks2()
  var list = JsonValue(kind: jvArray)
  var item = JsonValue(kind: jvArray)
  item.resize(2)
  for key in stored[].keys:
    if source.getAvailableChunk(key) != nil:
      item.mget(0) = toJson(key.x)
      item.mget(1) = toJson(key.z)
      list.append(item)
  setOutput(output, "data", toJson(list.toStyledString()))
  mcSuccess

type CloneInfo = object
  pos: BlockPos
  blk: FullBlock
  tag: CompoundTag

proc cloneShared(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT =
  let region = origin.getRegion()
  if region == nil:
    CommandUtils.errorMessage(output, "commands.clone.outOfWorld", @[])
    return mcExecutionFail
  if not ServerCommands.cloneLimitReady:
    ServerCommands.cloneLimit = int32(region.maxHeight) shl 11
    ServerCommands.cloneLimitReady = true
  let beginPos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "begin")
  let endPos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "end")
  let lo = BlockPos(x: min(endPos.x, beginPos.x), y: min(endPos.y, beginPos.y), z: min(endPos.z, beginPos.z))
  let hi = BlockPos(x: max(beginPos.x, endPos.x), y: max(beginPos.y, endPos.y), z: max(beginPos.z, endPos.z))
  let dest = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "destination")
  let maskMode = Util.toLower(stringArg(input.bag.json, "maskMode", "replace"))
  let cloneMode = Util.toLower(stringArg(input.bag.json, "cloneMode", "normal"))
  var data = 0'u8
  if not CommandUtils.validData(intArg(input.bag.json, "tileData"), data, output):
    return mcExecutionFail
  let source = initAABB(initVec3(lo), initVec3(hi))
  let bounds = source.getBounds()
  let destMin = initVec3(dest)
  let destOrigin = initVec3(dest)
  let target = initAABB(destMin, Vec3(x: bounds.x + destOrigin.x, y: bounds.y + destOrigin.y, z: bounds.z + destOrigin.z))
  let volume = ftoi((bounds.y * bounds.x) * bounds.z)
  if volume > ServerCommands.cloneLimit:
    CommandUtils.errorMessage(output, "commands.clone.tooManyBlocks", @[$volume, $ServerCommands.cloneLimit])
    return mcExecutionFail
  if cloneMode != "force" and maskMode == "replace" and source.intersects(target):
    CommandUtils.errorMessage(output, "commands.clone.noOverlap", @[])
    return mcExecutionFail
  let moving = cloneMode == "move"
  let height = float32(int32(region.maxHeight))
  if 0'f32 > source.min.y or not (height > source.max.y) or 0'f32 > target.min.y or not (height > target.max.y):
    CommandUtils.errorMessage(output, "commands.clone.outOfWorld", @[])
    return mcExecutionFail
  if not region.hasChunksAt(source) or not region.hasChunksAt(target):
    CommandUtils.errorMessage(output, "commands.clone.outOfWorld", @[])
    return mcExecutionFail
  var masked = false
  var filterBlock: Block = nil
  if maskMode == "masked":
    masked = true
  elif maskMode == "filtered":
    filterBlock = MinecraftObjectLayer().convertArgToBlock(origin, input, "tileName")
    if filterBlock == nil:
      CommandUtils.errorMessage(output, "commands.clone.filtered.error", @[])
      return mcExecutionFail
  var solids: seq[CloneInfo]
  var withEntities: seq[CloneInfo]
  var others: seq[CloneInfo]
  var sources: seq[BlockPos]
  let offset = initBlockPos(target.min.x - source.min.x, target.min.y - source.min.y, target.min.z - source.min.z)
  var z = ftoi(source.min.z)
  if z <= ftoi(source.max.z):
    while true:
      var y = ftoi(source.min.y)
      if y <= ftoi(source.max.y):
        while true:
          var x = ftoi(source.min.x)
          if x <= ftoi(source.max.x):
            while true:
              let src = BlockPos(x: x, y: y, z: z)
              let dst = BlockPos(x: offset.x +% x, y: offset.y +% y, z: offset.z +% z)
              let blk = region.getBlockAndData(src)
              var take = not (masked and blk == FullBlock.AIR)
              if take and filterBlock != nil:
                take = blk.getBlock().blockId.value == filterBlock.blockId.value and blk.data == data
              if take:
                let entity = region.getBlockEntity(src)
                if entity != nil:
                  let tag = newCompoundTag()
                  discard entity.save(tag)
                  withEntities.add CloneInfo(pos: dst, blk: blk, tag: tag.clone())
                  sources.add src
                elif blk.getBlock().isSolid() or blk.getBlock().hasProperty(BlockProperty(0x200000)):
                  solids.add CloneInfo(pos: dst, blk: blk)
                  sources.add src
                else:
                  others.add CloneInfo(pos: dst, blk: blk)
                  sources.insert(src, 0)
              if x >= ftoi(source.max.x):
                break
              x = x +% 1
          if y >= ftoi(source.max.y):
            break
          y = y +% 1
      if z >= ftoi(source.max.z):
        break
      z = z +% 1
  if moving:
    for pos in sources:
      discard MinecraftObjectLayer().setBlock(region, pos, FullBlock(id: BlockID.AIR, data: 0))
  var count = 0'i32
  for info in solids & withEntities & others:
    count = count +% int32(MinecraftObjectLayer().setBlock(region, info.pos, info.blk))
  for info in withEntities:
    let entity = region.getBlockEntity(info.pos)
    if entity != nil and info.tag != nil:
      info.tag.putInt("x", info.pos.x)
      info.tag.putInt("y", info.pos.y)
      info.tag.putInt("z", info.pos.z)
      entity.load(info.tag)
      entity.setChanged()
    discard MinecraftObjectLayer().setBlock(region, info.pos, info.blk)
  if count > 0:
    setOutput(output, "count", toJson(count))
    return mcSuccess
  CommandUtils.errorMessage(output, "commands.clone.failed", @[])
  mcExecutionFail

proc cloneDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  cloneShared(origin, input, output)

proc immutableworldDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  if not input.bag.has("value"):
    setOutput(output, "value", toJson(level.getAdventureSettings().immutableWorld))
    return mcSuccess
  let value = boolArg(input.bag.json, "value")
  setOutput(output, "value", toJson(value))
  level.getAdventureSettings().immutableWorld = value
  level.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    sendAdventureSettings(level, player)
    true)
  let params = @["immutableworld", Util.boolToString(value)]
  level.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    CommandUtils.displayLocalizableMessage(true, player, "commands.gamerule.success", params, false)
    true)
  mcSuccess

proc gameruleSet(kind: int32, level: Level, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT =
  let name = stringArg(input.bag.json, "rule")
  let lower = Util.toLower(name)
  setOutput(output, "name", toJson(name))
  let rule = level.getGameRules().getRule(lower)
  if rule == nil:
    CommandUtils.errorMessage(output, "commands.gamerule.norule", @[name])
    return mcExecutionFail
  if int32(rule[].getType()) != kind:
    CommandUtils.errorMessage(output, "commands.gamerule.type.invalid", @[name])
    return mcExecutionFail
  var text = ""
  var changed: GameRulesChangedPacket
  if kind == 2:
    let value = intArg(input.bag.json, "value")
    text = $value
    setOutput(output, "value", toJson(value))
    if not CommandUtils.validRange(value, 0, 0x7fff, output):
      return mcExecutionFail
    changed = level.getGameRules().setRule(lower, value, true)
  elif kind == 1:
    let value = boolArg(input.bag.json, "value")
    text = Util.boolToString(value)
    setOutput(output, "value", toJson(value))
    changed = level.getGameRules().setRule(lower, value, true)
  else:
    return mcExecutionFail
  if changed != nil:
    level.getPacketSender().send(changed)
  let params = @[name, text]
  level.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    CommandUtils.displayLocalizableMessage(true, player, "commands.gamerule.success", params, false)
    true)
  mcSuccess

proc gameruleSetter(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  gameruleSet(1, level, input, output)

proc gameruleSetint(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  gameruleSet(2, level, input, output)

proc gameruleValue(rule: GameRule, name: string, details: var JsonValue): string =
  case int32(rule.getType())
  of 1:
    details.mget(name) = toJson(rule.getBool())
    result = Util.boolToString(rule.getBool())
  of 2:
    details.mget(name) = toJson(rule.getInt())
    result = $rule.getInt()
  of 3:
    details.mget(name) = toJson(float64(rule.getFloat()))
    result = streamFloat(rule.getFloat())
  else:
    discard

proc gameruleGetter(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let name = stringArg(input.bag.json, "rule")
  let lower = Util.toLower(name)
  var details = jsonNull()
  var text = ""
  if input.bag.has("rule"):
    let rule = level.getGameRules().getRule(lower)
    if rule == nil:
      CommandUtils.errorMessage(output, "commands.gamerule.norule", @[name])
      return mcExecutionFail
    text = lower & " = " & gameruleValue(rule[], lower, details)
  else:
    let rules = level.getGameRules().getRules()
    for key, rule in rules[].pairs:
      discard gameruleValue(rule, key, details)
      if text.len != 0:
        text.add(", ")
      text.add(key)
  setOutput(output, "displayString", toJson(text))
  setOutput(output, "details", toJson(details.toStyledString()))
  mcSuccess

proc executeasselfDefault(minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let command = stringArg(input.bag.json, "command", Util.EMPTY_STRING)
  let line = "/" & command
  var error = ""
  let receiver = origin.getOutputReceiver()
  let virtual = newVirtualCommandOrigin(receiver, origin, origin.getBlockPosition())
  if minecraft.getCommands()[].requestCommandExecution(virtual, line, error) != mcSuccess:
    CommandUtils.errorMessage(output, "commands.execute.failed", @[command, origin.getName()])
    return mcExecutionFail
  mcSuccess

proc executeLine(minecraft: Minecraft, origin: CommandOrigin, line: string): MCRESULT =
  var error = ""
  minecraft.getCommands()[].requestCommandExecution(origin, line, error)

proc executeAsOther(minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let command = stringArg(input.bag.json, "command", Util.EMPTY_STRING)
  setOutput(output, "command", toJson(command))
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "origin")
  if entity == nil:
    return mcExecutionFail
  let pos = MinecraftObjectLayer().convertArgToBlockPos(entity, input, "position")
  let virtual = newVirtualCommandOrigin(origin.getOutputReceiver(), entity, pos)
  let name = virtual.getName()
  if executeLine(minecraft, virtual, "/" & command).isSuccess():
    return mcSuccess
  output.addToResultList("failedEntities", name)
  mcFailWithoutFailMsg

proc executeDetect(minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  if origin.getRegion() == nil:
    return mcExecutionFail
  let blk = Block.lookupByName(stringArg(input.bag.json, "detectBlock", Util.EMPTY_STRING), true)
  if blk == nil:
    return mcAllTargetsWillFail
  let detectData = intArg(input.bag.json, "detectData", -1)
  let command = stringArg(input.bag.json, "command", Util.EMPTY_STRING)
  setOutput(output, "command", toJson("detect"))
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "origin")
  if entity == nil:
    return mcExecutionFail
  let pos = MinecraftObjectLayer().convertArgToBlockPos(entity, input, "position")
  let detectPos = MinecraftObjectLayer().convertArgToBlockPos(pos, input, "detectPos")
  if detectPos.y < 0 or detectPos.y >= int32(origin.getRegion().maxHeight):
    output.addToResultList("failedEntities", MinecraftObjectLayer().getEntityName(entity))
    return mcFailWithoutFailMsg
  let found = entity.getRegion().getBlockAndData(detectPos.x, detectPos.y, detectPos.z)
  if found.id.value != blk.blockId.value or (detectData != -1 and int32(found.data) != detectData):
    output.addToResultList("failedEntities", MinecraftObjectLayer().getEntityName(entity))
    return mcFailWithoutFailMsg
  let virtual = newVirtualCommandOrigin(origin.getOutputReceiver(), entity, pos)
  if executeLine(minecraft, virtual, "/" & command).isSuccess():
    return mcSuccess
  output.addToResultList("failedEntities", MinecraftObjectLayer().getEntityName(entity))
  mcFailWithoutFailMsg

proc abilityDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let ability = Util.toLower(stringArg(input.bag.json, "ability", Util.EMPTY_STRING))
  let value = boolArg(input.bag.json, "value")
  setOutput(output, "value", toJson(value))
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  let player = Player(entity)
  player.abilities.setAbility(ability, value)
  sendAdventureSettings(level, player)
  CommandUtils.displayLocalizableMessage(false, player,
    if value: "commands.ability.granted" else: "commands.ability.revoked", @[ability], false)
  output.addToResultList("player", MinecraftObjectLayer().getEntityName(entity))
  mcSuccess

proc abilityGetter(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let ability = Util.toLower(stringArg(input.bag.json, "ability", Util.EMPTY_STRING))
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  let player = Player(entity)
  var details = jsonNull()
  var text = ""
  if ability == Util.EMPTY_STRING:
    for name, item in player.abilities.getAbilities()[].pairs:
      if not item.hasOption(AbilityOptions(2)):
        continue
      case int32(item.getType())
      of 2: details.mget(name) = toJson(float64(item.getFloat()))
      of 1: details.mget(name) = toJson(item.getBool())
      else: discard
      if text.len != 0:
        text.add ", "
      text.add name
  else:
    let value = player.abilities.getAbility(ability)[].getBool()
    details.mget(ability) = toJson(value)
    text = ability & " = " & Util.boolToString(value)
  setOutput(output, "displayString", toJson(text))
  setOutput(output, "details", toJson(details.toStyledString()))
  mcSuccess

proc worldbuilderDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entity = origin.getEntity()
  if entity == nil or not entity.hasType(EntityType(0x13f)):
    return mcExecutionFail
  let player = Player(entity)
  let ability = player.abilities.getAbility(Abilities.WORLDBUILDER)
  ability[].setBool(not ability[].getBool())
  let sender = level.getPacketSender()
  let settings = level.getAdventureSettings()
  var flags = uint32(settings.immutableWorld)
  if settings.noPvM: flags = flags or 2
  if settings.noMvP: flags = flags or 4
  if settings.showNameTags: flags = flags or 0x10
  if settings.autoJump: flags = flags or 0x20
  if player.abilities.getBool(Abilities.MAYFLY): flags = flags or 0x40
  if player.abilities.getBool(Abilities.NOCLIP): flags = flags or 0x80
  if player.abilities.getBool(Abilities.WORLDBUILDER): flags = flags or 0x100
  if player.abilities.getBool(Abilities.FLYING): flags = flags or 0x200
  if player.abilities.getBool(Abilities.MUTED): flags = flags or 0x400
  let permissions = uint8(int32(player.abilities.getCommandPermissions()) and 0xff)
  sender.send(player.clientId, AdventureSettingsPacket(unk4: 2, unk8: 1, flags: flags, userPermissions: permissions))
  setOutput(output, "newValueString", toJson(Util.boolToString(ability[].getBool())))
  mcSuccess

proc wsserverDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  if stringArg(input.bag.json, "serverUri").len == 0:
    CommandUtils.errorMessage(output, "commands.wsserver.invalid.url", @[])
    return mcExecutionFail
  mcCommandStepDone

proc clearfixedinvDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  level.setFixedInventorySlotCount(0)
  level.sendFixedInventoryUpdatePacket()
  mcSuccess

proc wsserverDefaultStep2(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  mcSuccess

proc setfixedinvslotDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let name = stringArg(input.bag.json, "itemName")
  let data = intArg(input.bag.json, "data")
  let slot = intArg(input.bag.json, "fixedinvslotnum")
  let item = CommandUtils.createItemInstance(name, 1, data)
  if not CommandUtils.validItemInstance(name, item, output):
    return mcExecutionFail
  if not CommandUtils.validRange(slot, 1, 3, output):
    return mcExecutionFail
  if slot > level.getFixedInventorySlotCount():
    let count = level.getFixedInventorySlotCount()
    level.setFixedInventorySlotCount(count +% 1)
    level.setFixedInventorySlot(count, item)
  else:
    level.setFixedInventorySlot(slot -% 1, item)
  level.sendFixedInventoryUpdatePacket()
  setOutput(output, "fixedinvslotnum", toJson(slot))
  setOutput(output, "itemName", toJson(item.getName()))
  mcSuccess

proc globalpauseSetter(minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let paused = boolArg(input.bag.json, "isPaused")
  let pos = origin.getWorldPosition()
  let packet = LevelEventPacket(unk4: 2, unk8: 1, eventId: 0xbbd, pos: pos, data: int32(paused))
  minecraft.getLevel().getPacketSender().sendBroadcast(packet)
  minecraft.setSimTimePause(paused)
  mcSuccess

proc globalpauseGetter(minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  setOutput(output, "isPaused", toJson(minecraft.getSimPaused()))
  mcSuccess

proc enchantApply(player: Entity, id: int32, level: int32, output: CommandPropertyBag): MCRESULT =
  if cast[uint32](id) > 0x1a'u32:
    CommandUtils.errorMessage(output, "commands.enchant.notFound", @[$id])
    return mcAllTargetsWillFail
  if not CommandUtils.validRange(level, 1, Enchant.mEnchants[id].getMaxLevel(), output):
    return mcAllTargetsWillFail
  let item = Player(player).getSelectedItem()
  if not item[].valid or item[].item == nil or item[].isNull():
    output.addToResultList("noItemNames", MinecraftObjectLayer().getEntityName(player))
  else:
    let check = EnchantUtils.canEnchant(item[], id, level)
    if (check.kind and 0xfe) == 2:
      let packet = newInventoryActionPacket(item[], id, level)
      player.getLevel().getPacketSender().send(Player(player).clientId, packet)
      output.addToResultList("playerNames", MinecraftObjectLayer().getEntityName(player))
      return mcSuccess
    output.addToResultList("failedNames", MinecraftObjectLayer().getEntityName(player))
  mcFailWithoutFailMsg

proc enchantById(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  let id = intArg(input.bag.json, "enchantmentId", 0x1b)
  let level = intArg(input.bag.json, "level", 1)
  enchantApply(entity, id, level, output)

proc enchantByName(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  let id = EnchantUtils.getEnchantmentId(stringArg(input.bag.json, "enchantmentName"))
  let level = intArg(input.bag.json, "level", 1)
  enchantApply(entity, id, level, output)

proc locateDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let region = origin.getRegion()
  if region == nil:
    return mcExecutionFail
  let feature = stringArg(input.bag.json, "feature")
  let kind = ChunkSource.getFeatureId(feature)
  var found = BlockPos()
  let source = region.getDimension().getChunkSource()
  if not source.findNearestFeature(kind, region, origin.getBlockPosition(), found):
    CommandUtils.errorMessage(output, "commands.locate.fail.nostructurefound", @[])
    return mcExecutionFail
  setOutput(output, "feature", toJson("%feature." & feature))
  output.set("destination", found)
  mcSuccess

proc transferserverDefault(minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entity = origin.getEntity()
  if entity == nil or not entity.hasType(EntityType(0x13f)):
    CommandUtils.errorMessage(output, "commands.generic.player.notFound", @[])
    return mcExecutionFail
  if not input.bag.has("server") or not input.bag.has("port"):
    return mcExecutionFail
  let server = stringArg(input.bag.json, "server")
  if server.len == 0:
    CommandUtils.errorMessage(output, "commands.wsserver.invalid.url", @[])
    return mcExecutionFail
  let port = intArg(input.bag.json, "port", 0x4abc)
  if cast[uint32](port) >= 0x10000'u32:
    CommandUtils.errorMessage(output, "commands.transferserver.invalid.port", @[])
    return mcExecutionFail
  minecraft.getServerNetworkHandler().onTransferRequest(Player(entity).clientId, server, port)
  mcSuccess

proc daylockDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let locked = boolArg(input.bag.json, "lock", true)
  if locked:
    level.setTime(5000)
  let changed = level.getGameRules().setRule(GameRules.DO_DAYLIGHT_CYCLE, not locked, true)
  if changed != nil:
    level.getPacketSender().send(changed)
  sendTimePacket(level)
  level.forEachPlayer(proc (player: Player): bool {.closure, raises: [].} =
    if locked:
      CommandUtils.displayLocalizableMessage(true, player, "commands.always.day.locked", @[], false)
    else:
      CommandUtils.displayLocalizableMessage(true, player, "commands.always.day.unlocked", @[], false)
    true)
  mcSuccess

proc clearDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  var targetName = ""
  var removed = 0'i32
  if input.bag.has("player"):
    let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
    if entity == nil:
      return mcExecutionFail
    targetName = MinecraftObjectLayer().getEntityName(entity)
    let itemName = stringArg(input.bag.json, "itemName", Util.EMPTY_STRING)
    let data = intArg(input.bag.json, "data", -1)
    if data < -1:
      CommandUtils.errorMessage(output, "commands.generic.num.tooSmall", @[$data, "-1"])
      return mcAllTargetsWillFail
    let maxCount = intArg(input.bag.json, "maxCount", -1)
    let player = Player(entity)
    if itemName == Util.EMPTY_STRING:
      let cleared = player.getSupplies().clearInventory(-1)
      removed = player.clearEquipment() +% cleared
      player.sendInventory()
    else:
      var item = CommandUtils.createItemInstance(itemName, if maxCount != -1: maxCount else: 1, data)
      if data == -1:
        item.setAuxValue(0x7fff)
      if not CommandUtils.validItemInstance(itemName, item, output):
        return mcAllTargetsWillFail
      let supplies = player.getSupplies()
      let have = supplies.getItemCount(item.getId(), int32(item.getAuxValue()))
      if maxCount == 0:
        output.addToResultList("playerTest", targetName & " (" & $have & ")")
        if have > 0:
          return mcSuccess
        CommandUtils.errorMessage(output, "commands.clear.failure.no.items", @[targetName])
        return mcExecutionFail
      if have <= 0:
        CommandUtils.errorMessage(output, "commands.clear.failure.no.items", @[targetName])
        return mcExecutionFail
      let wanted = if maxCount != -1: maxCount else: have
      removed = wanted -% supplies.removeResource(item, data != -1, wanted)
      if removed == 0:
        CommandUtils.errorMessage(output, "commands.clear.failure", @[targetName])
        return mcExecutionFail
      player.sendInventory()
  else:
    let entity = origin.getEntity()
    if entity == nil:
      CommandUtils.errorMessage(output, "commands.clear.failure", @["null"])
      return mcExecutionFail
    if not entity.hasType(EntityType(0x13f)):
      CommandUtils.errorMessage(output, "commands.clear.failure", @[MinecraftObjectLayer().getEntityName(entity)])
      return mcExecutionFail
    let player = Player(entity)
    let cleared = player.getSupplies().clearInventory(-1)
    removed = player.clearEquipment() +% cleared
    player.sendInventory()
    targetName = entity.getNameTag()
  output.addToResultList("player", targetName)
  output.addToResultList("itemsRemoved", $removed)
  mcSuccess

func difficultyName(id: int32): string =
  case id
  of 0: "PEACEFUL"
  of 1: "EASY"
  of 2: "NORMAL"
  of 3: "HARD"
  else: "UNKNOWN"

proc difficultyByName(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let name = stringArg(input.bag.json, "difficulty")
  var upper = name
  for c in upper.mitems:
    if c in {'a' .. 'z'}:
      c = char(ord(c) - 32)
  let id = if upper == "PEACEFUL" or upper == "P": 0'i32
           elif upper == "EASY" or upper == "E": 1'i32
           elif upper == "NORMAL" or upper == "N": 2'i32
           elif upper == "HARD" or upper == "H": 3'i32
           else: 5'i32
  if id == 5:
    CommandUtils.errorMessage(output, "commands.generic.parameter.invalid", @[name])
    return mcExecutionFail
  level.setDifficulty(Difficulty(id))
  setOutput(output, "difficulty", toJson(difficultyName(id)))
  mcSuccess

proc difficultyById(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let id = intArg(input.bag.json, "difficulty", -1)
  if cast[uint32](id) > 3'u32:
    CommandUtils.errorMessage(output, "commands.generic.parameter.invalid", @[$id])
    return mcExecutionFail
  level.setDifficulty(Difficulty(id))
  setOutput(output, "difficulty", toJson(difficultyName(id)))
  mcSuccess

proc effectRemoveEffects(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  if not EntityClassTree.isMob(EntityType(entity.getEntityTypeId())):
    return mcExecutionFail
  let mob = Mob(entity)
  if not mob.hasAnyEffects():
    CommandUtils.errorMessage(output, "commands.effect.failure.notActive.all", @[MinecraftObjectLayer().getEntityName(entity)])
    return mcExecutionFail
  mob.removeAllEffects()
  output.addToResultList("player", MinecraftObjectLayer().getEntityName(entity))
  mcSuccess

proc effectAddEffect(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  if not EntityClassTree.isMob(EntityType(entity.getEntityTypeId())):
    return mcExecutionFail
  let json = input.bag.json
  let name = stringArg(json, "effect")
  let effect = MobEffect.getByName(name)
  if effect == nil:
    CommandUtils.errorMessage(output, "commands.effect.notFound", @[name])
    return mcAllTargetsWillFail
  let id = effect.getId()
  let seconds = intArg(json, "seconds", 30)
  if seconds < 0:
    CommandUtils.errorMessage(output, "commands.generic.num.tooSmall", @[$seconds, "0"])
    return mcAllTargetsWillFail
  let amplifier = intArg(json, "amplifier")
  if amplifier < 0:
    CommandUtils.errorMessage(output, "commands.generic.num.tooSmall", @[$amplifier, "0"])
    return mcAllTargetsWillFail
  if amplifier >= 0x100:
    CommandUtils.errorMessage(output, "commands.generic.num.tooBig", @[$amplifier, "255"])
    return mcAllTargetsWillFail
  let showParticles = not boolArg(json, "hideParticles")
  let mob = Mob(entity)
  let instance = initMobEffectInstance(id, seconds *% 20, amplifier, false, showParticles)
  if seconds > 0:
    mob.addEffect(instance)
  elif mob.hasEffect(effect):
    mob.removeEffect(id)
  setOutput(output, "effect", toJson(name))
  setOutput(output, "amplifier", toJson(amplifier))
  output.addToResultList("player", MinecraftObjectLayer().getEntityName(entity))
  setOutput(output, "seconds", toJson(seconds))
  mcSuccess

proc meDefault(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let action = stringArg(input.bag.json, "action")
  let message = "* " & origin.getName() & " " & action
  level.getPacketSender().sendBroadcast(newTextPacket(TextPacketType(1), "", message, @[]))
  mcSuccess

proc playsoundDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let sound = stringArg(input.bag.json, "sound", Util.EMPTY_STRING)
  if sound == Util.EMPTY_STRING:
    return mcExecutionFail
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  if not EntityClassTree.isInstanceOf(entity, EntityType(0x13f)):
    return mcExecutionFail
  var pos: Vec3
  if input.bag.has("position"):
    pos = initVec3(MinecraftObjectLayer().convertArgToBlockPos(origin, input, "position"))
  else:
    pos = entity.getPos()
  var volume = floatArg(input.bag.json, "volume", 1'f32)
  let pitch = floatArg(input.bag.json, "pitch", 1'f32)
  let minimumVolume = floatArg(input.bag.json, "minimumVolume", 0'f32)
  let distance = entity.distanceTo(pos)
  let audible = if 1'f32 < volume: volume * 16'f32 else: 16'f32
  if distance > audible:
    if not (minimumVolume > 0'f32):
      return mcExecutionFail
    let own = entity.getPos()
    let dx = pos.x - own.x
    let dy = pos.y - own.y
    let dz = pos.z - own.z
    let length = sqrt((dz * dz + dx * dx) + dy * dy)
    if length > 0'f32:
      let inv = 1'f32 / length
      let sx = dx * inv
      let sy = dy * inv
      let sz = dz * inv
      pos.x = (sx + sx) + own.x
      pos.y = (sy + sy) + own.y
      pos.z = (sz + sz) + own.z
    volume = minimumVolume
  setOutput(output, "sound", toJson(sound))
  output.addToResultList("player", MinecraftObjectLayer().getEntityName(entity))
  let packet = PlaySoundPacket(unk4: 2, unk8: 1, name: sound,
    pos: BlockPos(x: ftoi(pos.x * 8'f32), y: ftoi(pos.y * 8'f32), z: ftoi(pos.z * 8'f32)),
    volume: volume, pitch: pitch)
  entity.getLevel().getPacketSender().send(Player(entity).clientId, packet)
  mcSuccess

proc stopsoundDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "player")
  if entity == nil:
    return mcExecutionFail
  let sound = stringArg(input.bag.json, "sound")
  if not EntityClassTree.isInstanceOf(entity, EntityType(0x13f)):
    return mcExecutionFail
  setOutput(output, "sound", toJson(sound))
  if sound.len != 0:
    setOutput(output, "all_sounds", toJson(false))
    setOutput(output, "one_sound", toJson(true))
  else:
    setOutput(output, "one_sound", toJson(false))
    setOutput(output, "all_sounds", toJson(true))
  output.addToResultList("player", MinecraftObjectLayer().getEntityName(entity))
  let packet = StopSoundPacket(unk4: 2, unk8: 1, name: sound, stopAll: sound.len == 0)
  entity.getLevel().getPacketSender().send(Player(entity).clientId, packet)
  mcSuccess

proc testforDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let victim = MinecraftObjectLayer().convertArgToEntity(origin, input, "victim")
  if victim == nil:
    return mcExecutionFail
  output.addToResultList("victim", MinecraftObjectLayer().getEntityName(victim))
  mcSuccess

proc spreadplayersDefault(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  if not (input.bag.has("x") and input.bag.has("z")):
    return mcExecutionFail
  let around = initVec3(origin.getBlockPosition())
  let center = MinecraftObjectLayer().convertArgToRotation(Vec2(x: around.x, y: around.z), input, "x", "z")
  if not input.bag.has("spreadDistance"):
    return mcExecutionFail
  let spread = floatArg(input.bag.json, "spreadDistance")
  if not (spread >= 0'f32):
    CommandUtils.errorMessage(output, "commands.generic.num.tooSmall", @[Util.toString(spread), Util.toString(0'f32)])
    return mcExecutionFail
  if not input.bag.has("maxRange"):
    return mcExecutionFail
  let maxRange = floatArg(input.bag.json, "maxRange")
  let least = 1'f32 + spread
  if not (maxRange >= least):
    CommandUtils.errorMessage(output, "commands.generic.num.tooSmall", @[Util.toString(maxRange), Util.toString(least)])
    return mcExecutionFail
  var target = MinecraftObjectLayer().convertArgToTarget(origin, input, "victim")
  if not CommandUtils.validTargetsCount(target, output):
    return mcExecutionFail
  var names = ""
  for entity in targetEntities(target):
    CommandUtils.addtoCSVList(names, MinecraftObjectLayer().getEntityName(entity))
  setOutput(output, "victims", toJson(names))
  let region = origin.getRegion()
  if region == nil:
    return mcExecutionFail
  var random = initRandom()
  let count = target.getMatchCount()
  let minX = center.x - maxRange
  let minZ = center.y - maxRange
  let span = maxRange + maxRange
  let unit = 2.3283064365386963e-10
  template roll(base: float32): float32 =
    float32(float64(random.genrand_int32()) * unit) * span + base
  var spots: seq[Vec2]
  for i in 0 ..< count:
    let x = roll(minX)
    let z = roll(minZ)
    spots.add Vec2(x: x, y: z)
  let maxX = center.x + maxRange
  let maxZ = center.y + maxRange
  var nearest = cast[float32](0x7f7fffff'u32)
  var iteration = 0'i32
  while true:
    var moved = false
    nearest = cast[float32](0x7f7fffff'u32)
    for i in 0 ..< spots.len:
      let own = spots[i]
      var x = own.x
      var z = own.y
      var shifted = moved
      var close = 0'i32
      var sumX = 0'f32
      var sumZ = 0'f32
      for j in 0 ..< spots.len:
        if j == i:
          continue
        let dx = spots[j].x - own.x
        let dz = spots[j].y - own.y
        let distance = sqrt(dz * dz + dx * dx)
        if not (nearest < distance):
          nearest = distance
        if not (distance >= spread):
          close = close +% 1
          sumX = dx + sumX
          sumZ = dz + sumZ
      if close > 0:
        let inv = 1'f32 / float32(close)
        let ax = sumX * inv
        let az = sumZ * inv
        let length = sqrt(az * az + ax * ax)
        if not (length > 0'f32):
          x = roll(minX)
          z = roll(minZ)
        elif length >= cast[float32](0x38d1b717'u32):
          let scale = 1'f32 / length
          x = own.x - ax * scale
          z = own.y - az * scale
        shifted = true

      let clampedZ = if maxZ < z: maxZ elif z > minZ: z else: minZ
      let clampedX = if maxX < x: maxX elif x > minX: x else: minX
      if zfNe(clampedZ, z):
        shifted = true
      if zfNe(clampedX, x):
        shifted = true
      moved = shifted
    if not moved:
      for spot in spots.mitems:
        let top = region.getTopRainBlockPos(initBlockPos(spot.x, 0'f32, spot.y))
        let id = region.getBlockID(top)
        if region.getMaterial(BlockPos(x: top.x, y: top.y -% 1, z: top.z)).isLiquid() or
            id.value == Block.mFire.blockId.value:
          let x = roll(minX)
          let z = roll(minZ)
          spot = Vec2(x: x, y: z)
          moved = true
    if iteration +% 1 > 9999 or not moved:
      break
    iteration = iteration +% 1
  if iteration >= 9999:
    CommandUtils.errorMessage(output, "commands.spreadplayers.failure.players",
      @[$spots.len, Util.toString(center.x), Util.toString(center.y), Util.format("%.2f", [fmtArg(nearest)])])
    return mcExecutionFail
  var index = 0
  for entity in targetEntities(target):
    let spot = spots[index]
    inc index
    let ground = region.getAboveTopSolidBlock(
      initBlockPos(spot.x, float32(int32(region.maxHeight) -% 1), spot.y), false, false)
    let pos = Vec3(x: float32(floorToInt32(spot.x)) + 0.5'f32, y: float32(int32(ground)) + 1'f32,
      z: float32(floorToInt32(spot.y)) + 0.5'f32)
    entity.teleportTo(pos, 3, 0)
    if int32(entity.getEntityTypeId()) == 0x13f:
      var ridingId: EntityRuntimeID
      if entity.ride != nil:
        ridingId = entity.ride.getRuntimeID()
      let packet = MovePlayerPacket(unk4: 2, unk8: 1, runtimeId: entity.getRuntimeID(), pos: pos, rot: entity.rot,
        yHeadRot: Player(entity).yHeadRot, mode: 2, onGround: entity.onGround, ridingId: ridingId)
      entity.getLevel().getPacketSender().send(packet)
  discard target.getMatchCount()
  setOutput(output, "count", toJson(int32(spots.len)))
  setOutput(output, "x", toJson(float64(center.x)))
  setOutput(output, "z", toJson(float64(center.y)))
  mcSuccess

proc replaceitemBlock(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  let pos = MinecraftObjectLayer().convertArgToBlockPos(origin, input, "position")
  let blockEntity = origin.getRegion().getBlockEntity(pos)
  if blockEntity == nil:
    CommandUtils.errorMessage(output, "commands.replaceitem.noContainer", @[pos.toString()])
    return mcExecutionFail
  let slotType = stringArg(input.bag.json, "slotType", Util.EMPTY_STRING)
  let slot = blockSlotFromString(slotType)
  if slot == -1:
    return mcExecutionFail
  let kind = uint32(ord(blockEntity.getType()))
  if slot != 0 or kind > 0x19'u32 or ((0x220e106'u32 shr kind) and 1) == 0:
    CommandUtils.errorMessage(output, "commands.replaceitem.noContainer", @[pos.toString()])
    return mcExecutionFail
  let slotId = intArg(input.bag.json, "slotId")
  let itemName = stringArg(input.bag.json, "itemName", Util.EMPTY_STRING)
  let amount = intArg(input.bag.json, "amount", 1)
  let data = intArg(input.bag.json, "data")
  var item = CommandUtils.createItemInstance(itemName, amount, data)
  if not CommandUtils.validItemInstance(itemName, item, output):
    return mcExecutionFail
  if input.bag.has("components"):
    var error = ""
    if not CommandUtils.addItemInstanceComponents(item, jsonArg(input.bag.json, "components"), error):
      CommandUtils.errorMessage(output, error, @[])
      return mcExecutionFail
  let container = blockEntityContainer(blockEntity)
  if slotId < 0 or slotId >= container.getContainerSize():
    CommandUtils.errorMessage(output, "commands.replaceitem.failed", @[slotType, $slotId, $amount, itemName])
    return mcExecutionFail
  container.setItem(slotId, item)
  setOutput(output, "slotType", toJson(slotType))
  setOutput(output, "slotId", toJson(slotId))
  setOutput(output, "count", toJson(amount))
  setOutput(output, "itemName", toJson(item.getName()))
  mcSuccess

func equipmentSlotFromString(name: string): int32 =
  case Util.toLower(name)
  of "slot.weapon.mainhand": 0
  of "slot.weapon.offhand": 1
  of "slot.armor.head": 2
  of "slot.armor.chest": 3
  of "slot.armor.legs": 4
  of "slot.armor.feet": 5
  of "slot.hotbar": 6
  of "slot.inventory": 7
  of "slot.enderchest": 8
  of "slot.saddle": 9
  of "slot.armor": 10
  of "slot.chest": 11
  else: -1

proc hotbarInventorySlot(supplies: PlayerInventoryProxy, hotbarSlot: int32): int32 =
  result = supplies.getLinkedSlot(hotbarSlot)
  if result == -1:
    var i = 9'i32
    while true:
      if i >= supplies.getContainerSize(ContainerID(0)):
        return -1
      if supplies.getItem(i, ContainerID(0)).isNull():
        discard supplies.linkSlot(hotbarSlot, i)
        return i
      i = i +% 1

proc replaceitemEntityShared(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT =
  let entity = MinecraftObjectLayer().convertArgToEntity(origin, input, "target")
  if entity == nil:
    return mcExecutionFail
  let slotType = stringArg(input.bag.json, "slotType", Util.EMPTY_STRING)
  let slot = equipmentSlotFromString(slotType)
  if slot == -1:
    return mcExecutionFail
  if not input.bag.has("slotId"):
    return mcExecutionFail
  let slotId = intArg(input.bag.json, "slotId")
  let itemName = stringArg(input.bag.json, "itemName", Util.EMPTY_STRING)
  let amount = intArg(input.bag.json, "amount", 1)
  if not CommandUtils.validRange(amount, 1, 0x40, output):
    return mcAllTargetsWillFail
  let data = intArg(input.bag.json, "data")
  var item = CommandUtils.createItemInstance(itemName, amount, data)
  if not CommandUtils.validItemInstance(itemName, item, output):
    return mcAllTargetsWillFail
  if input.bag.has("components"):
    var error = ""
    if not CommandUtils.addItemInstanceComponents(item, jsonArg(input.bag.json, "components"), error):
      CommandUtils.errorMessage(output, error, @[])
      return mcAllTargetsWillFail
  template failed(code: MCRESULT) =
    CommandUtils.errorMessage(output, "commands.replaceitem.failed", @[slotType, $slotId, $amount, itemName])
    return code
  template badSlot(limit: string, code: MCRESULT) =
    CommandUtils.errorMessage(output, "commands.replaceitem.badSlotNumber", @[$slotId, "0", limit])
    return code
  case slot
  of 0:
    if EntityClassTree.isInstanceOf(entity, EntityType(0x13f)):
      let supplies = Player(entity).getSupplies()
      let selected = supplies.getSelectedSlot()
      supplies.setItem(hotbarInventorySlot(supplies, selected.slot), item, ContainerID(0))
      Player(entity).sendInventory()
    else:
      if not EntityClassTree.isInstanceOf(entity, EntityType(0x100)):
        failed(mcExecutionFail)
      Mob(entity).setCarriedItem(item)
      level.getPacketSender().send(MobEquipmentPacket(unk4: 2, unk8: 1, runtimeId: entity.getRuntimeID(), item: initItemInstance(item)))
  of 1:
    if not item.item.allowOffhand():
      failed(mcExecutionFail)
    if not EntityClassTree.isInstanceOf(entity, EntityType(0x100)):
      failed(mcExecutionFail)
    Mob(entity).setOffhandSlot(item)
    level.getPacketSender().send(ContainerSetSlotPacket(unk4: 2, unk8: 1, containerId: 0x77, slot: 1, hotbarSlot: 0,
      item: initItemInstance(item), selectSlot: 0))
  of 2, 3, 4, 5:
    if not EntityClassTree.isInstanceOf(entity, EntityType(0x100)):
      failed(mcExecutionFail)
    if not Mob(entity).setItemSlot(EquipmentSlot(slot), item):
      failed(mcAllTargetsWillFail)
    level.getPacketSender().send(newMobArmorEquipmentPacket(Mob(entity)))
  of 6:
    if not EntityClassTree.isInstanceOf(entity, EntityType(0x13f)):
      failed(mcExecutionFail)
    let supplies = Player(entity).getSupplies()
    if cast[uint32](slotId) > 8'u32:
      badSlot("9", mcExecutionFail)
    supplies.setItem(hotbarInventorySlot(supplies, slotId), item, ContainerID(0))
    Player(entity).sendInventory()
  of 7:
    if EntityClassTree.isInstanceOf(entity, EntityType(0x13f)):
      let supplies = Player(entity).getSupplies()
      if cast[uint32](slotId) > 0x1a'u32:
        badSlot("27", mcAllTargetsWillFail)
      supplies.setItem(slotId +% 0x12, item, ContainerID(0))
      Player(entity).sendInventory()
    else:
      let component = entity.getContainerComponent()
      if component == nil:
        failed(mcExecutionFail)
      let size = component.container.getContainerSize()
      if slotId < 0 or slotId >= size:
        badSlot($size, mcExecutionFail)
      discard component.setItem(item, slotId)
  of 8:
    if not EntityClassTree.isInstanceOf(entity, EntityType(0x13f)):
      failed(mcExecutionFail)
    let chest = Player(entity).enderChestInventory
    if slotId < 0 or slotId >= chest.getContainerSize():
      failed(mcExecutionFail)
    chest.setItem(slotId, item)
  of 9:
    if not EntityClassTree.isInstanceOf(entity, EntityType(0x205300)):
      failed(mcExecutionFail)
    if item.item != Item.mSaddle:
      failed(mcAllTargetsWillFail)
    let component = entity.getContainerComponent()
    if component != nil:
      if slotId < 0 or slotId >= component.container.getContainerSize():
        failed(mcExecutionFail)
      discard component.setItem(item, 0)
  of 10:
    if not EntityClassTree.isInstanceOf(entity, EntityType(0x205317)):
      failed(mcExecutionFail)
    if not item.isHorseArmorItem():
      failed(mcAllTargetsWillFail)
    let component = entity.getContainerComponent()
    if component != nil:
      if slotId < 0 or slotId >= component.container.getContainerSize():
        failed(mcExecutionFail)
      discard component.setItem(item, 1)
  of 11:
    if not EntityClassTree.isInstanceOf(entity, EntityType(0x205318)) and
        not EntityClassTree.isInstanceOf(entity, EntityType(0x205319)):
      failed(mcExecutionFail)
    let component = entity.getContainerComponent()
    if component != nil:
      let size = component.container.getContainerSize()
      if slotId < 0 or slotId >= size -% 1:
        badSlot($size, mcExecutionFail)
      discard component.setItem(item, slotId +% 1)
  else:
    failed(mcExecutionFail)
  setOutput(output, "slotType", toJson(slotType))
  setOutput(output, "slotId", toJson(slotId))
  setOutput(output, "count", toJson(amount))
  setOutput(output, "itemName", toJson(item.getName()))
  mcSuccess

proc replaceitemEntity(level: Level, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  replaceitemEntityShared(level, origin, input, output)

proc titleClear(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  sendTitle(origin, input, 0, "", -1, -1, -1)

proc titleReset(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  sendTitle(origin, input, 1, "", -1, -1, -1)

proc titleTitle(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  sendTitle(origin, input, 2, stringArg(input.bag.json, "titleText"), -1, -1, -1)

proc titleSubtitle(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  sendTitle(origin, input, 3, stringArg(input.bag.json, "titleText"), -1, -1, -1)

proc titleActionbar(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  sendTitle(origin, input, 4, stringArg(input.bag.json, "titleText"), -1, -1, -1)

proc titleTimes(origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  if not input.bag.has("fadeIn") or not input.bag.has("stay") or not input.bag.has("fadeOut"):
    return mcExecutionFail
  let json = input.bag.json
  sendTitle(origin, input, 5, "", intArg(json, "fadeIn", 10), intArg(json, "stay", 70), intArg(json, "fadeOut", 20))

proc setmaxplayersDefault(minecraft: Minecraft, origin: CommandOrigin, input: CommandPropertyBag, output: CommandPropertyBag): MCRESULT {.raises: [].} =
  if not input.bag.has("maxPlayers"):
    return mcExecutionFail
  if minecraft.getServerNetworkHandler() == nil:
    return mcExecutionFail
  let value = intArg(input.bag.json, "maxPlayers", minecraft.getServerNetworkHandler().maxNumPlayers)
  let bound = minecraft.getServerNetworkHandler().setMaxNumPlayers(value)
  setOutput(output, "count", toJson(minecraft.getServerNetworkHandler().maxNumPlayers))
  var note = ""
  if bound > 0:
    note = "commands.setmaxplayers.success.upperbound"
  elif bound < 0:
    note = "commands.setmaxplayers.success.lowerbound"
  setOutput(output, "boundNote", toJson(note))
  mcSuccess

proc setupStandardServer(T: typedesc[ServerCommands], minecraft: Minecraft, description: string, a2: string) {.impl: "servercommands_setupStandardServer".} =
  let commands = minecraft.getCommands()
  let level = minecraft.getLevel()
  if description == Util.EMPTY_STRING:
    commands[].loadCommandsFromFile("standard", false, true)
    commands[].loadCommandsFromFile("education", false, false)
    commands[].loadCommandsFromFile("agent", false, false)
  else:
    commands[].loadCommandsFromString(description, false, true)
  AgentServerCommands.setupStandardServer(minecraft, description)
  commands[].registerSingleStepCommand("give", 1, "byName", CommandType(3), giveByName)
  commands[].registerSingleStepCommand("fill", 1, "byName", CommandType(3), bind1(fillByName, minecraft))
  commands[].registerSingleStepCommand("fill", 1, "replace", CommandType(3), bind1(fillReplace, minecraft))
  commands[].registerSingleStepCommand("tp", 1, "selfToPos", CommandType(3), tpSelfToPosV1)
  commands[].registerSingleStepCommand("tp", 2, "selfToPos", CommandType(3), tpSelfToPosV2)
  commands[].registerSingleStepCommand("tp", 1, "targetToPos", CommandType(3), tpTargetToPosV1)
  commands[].registerSingleStepCommand("tp", 2, "targetToPos", CommandType(3), tpTargetToPosV2)
  commands[].registerSingleStepCommand("tp", 1, "selfToTarget", CommandType(3), tpSelfToTarget)
  commands[].registerSingleStepCommand("tp", 2, "selfToTarget", CommandType(3), tpSelfToTarget)
  commands[].registerSingleStepCommand("tp", 1, "targetToTarget", CommandType(3), tpTargetToTarget)
  commands[].registerSingleStepCommand("tp", 2, "targetToTarget", CommandType(3), tpTargetToTarget)
  commands[].registerSingleStepCommand("time add", 1, "default", CommandType(3), bind1(timeAddDefault, level))
  commands[].registerSingleStepCommand("time query", 1, "default", CommandType(3), bind1(timeQueryDefault, level))
  commands[].registerSingleStepCommand("time set", 1, "byName", CommandType(3), bind1(timeSetByName, level))
  commands[].registerSingleStepCommand("time set", 1, "byNumber", CommandType(3), bind1(timeSetByNumber, level))
  commands[].registerSingleStepCommand("querytarget", 1, "default", CommandType(3), querytargetDefault)
  commands[].registerSingleStepCommand("listd", 1, "default", CommandType(3), bind2(listdDefault, level, minecraft))
  commands[].registerSingleStepCommand("list", 1, "default", CommandType(3), bind2(listDefault, level, minecraft))
  commands[].registerSingleStepCommand("kill", 1, "default", CommandType(3), killDefault)
  commands[].registerSingleStepCommand("gamemode", 1, "byName", CommandType(3), gamemodeByName)
  commands[].registerSingleStepCommand("gamemode", 1, "byId", CommandType(3), gamemodeById)
  commands[].registerSingleStepCommand("toggledownfall", 1, "default", CommandType(3), bind1(toggledownfallDefault, level))
  commands[].registerSingleStepCommand("setworldspawn", 1, "default", CommandType(3), bind1(setworldspawnDefault, level))
  commands[].registerSingleStepCommand("say", 1, "default", CommandType(3), bind2(sayDefault, level, minecraft))
  commands[].registerSingleStepCommand("setblock", 1, "default", CommandType(3), setblockDefault)
  commands[].registerSingleStepCommand("weather", 1, "default", CommandType(3), bind1(weatherDefault, level))
  commands[].registerSingleStepCommand("testforblock", 1, "default", CommandType(3), testforblockDefault)
  commands[].registerSingleStepCommand("testforblocks", 1, "default", CommandType(3), testforblocksDefault)
  commands[].registerSingleStepCommand("tell", 1, "default", CommandType(3), bind1(tellDefault, minecraft))
  commands[].registerSingleStepCommand("op", 1, "default", CommandType(3), opDefault)
  commands[].registerSingleStepCommand("deop", 1, "default", CommandType(3), deopDefault)
  commands[].registerSingleStepCommand("summon", 1, "default", CommandType(3), summonDefault)
  commands[].registerSingleStepCommand("xp", 1, "byLevel", CommandType(3), xpByLevel)
  commands[].registerSingleStepCommand("xp", 1, "byXp", CommandType(3), xpByXp)
  commands[].registerSingleStepCommand("getspawnpoint", 1, "default", CommandType(3), getspawnpointDefault)
  commands[].registerSingleStepCommand("spawnpoint", 1, "default", CommandType(3), spawnpointDefault)
  commands[].registerSingleStepCommand("getchunkdata", 1, "default", CommandType(3), bind1(getchunkdataDefault, level))
  commands[].registerSingleStepCommand("getchunks", 1, "default", CommandType(3), bind1(getchunksDefault, level))
  commands[].registerSingleStepCommand("clone", 1, "default", CommandType(3), cloneDefault)
  commands[].registerSingleStepCommand("immutableworld", 1, "default", CommandType(3), bind1(immutableworldDefault, level))
  commands[].registerSingleStepCommand("gamerule", 1, "setter", CommandType(3), bind1(gameruleSetter, level))
  commands[].registerSingleStepCommand("gamerule", 1, "setint", CommandType(3), bind1(gameruleSetint, level))
  commands[].registerSingleStepCommand("gamerule", 1, "getter", CommandType(3), bind1(gameruleGetter, level))
  commands[].registerSingleStepCommand("executeasself", 1, "default", CommandType(3), bind1(executeasselfDefault, minecraft))
  commands[].registerSingleStepCommand("execute", 1, "asOther", CommandType(3), bind1(executeAsOther, minecraft))
  commands[].registerSingleStepCommand("execute", 1, "detect", CommandType(3), bind1(executeDetect, minecraft))
  commands[].registerSingleStepCommand("ability", 1, "default", CommandType(3), bind1(abilityDefault, level))
  commands[].registerSingleStepCommand("ability", 1, "getter", CommandType(3), abilityGetter)
  commands[].registerSingleStepCommand("worldbuilder", 1, "default", CommandType(3), bind1(worldbuilderDefault, level))
  commands[].registerMultiStepCommand("wsserver", 1, "default", CommandType(3), 0, wsserverDefault)
  commands[].registerSingleStepCommand("clearfixedinv", 1, "default", CommandType(3), bind1(clearfixedinvDefault, level))
  commands[].registerMultiStepCommand("wsserver", 1, "default", CommandType(3), 2, wsserverDefaultStep2)
  commands[].registerSingleStepCommand("setfixedinvslot", 1, "default", CommandType(3), bind1(setfixedinvslotDefault, level))
  commands[].registerSingleStepCommand("globalpause", 1, "setter", CommandType(3), bind1(globalpauseSetter, minecraft))
  commands[].registerSingleStepCommand("globalpause", 1, "getter", CommandType(3), bind1(globalpauseGetter, minecraft))
  commands[].registerSingleStepCommand("enchant", 1, "byId", CommandType(3), enchantById)
  commands[].registerSingleStepCommand("enchant", 1, "byName", CommandType(3), enchantByName)
  commands[].registerSingleStepCommand("locate", 1, "default", CommandType(3), locateDefault)
  commands[].registerSingleStepCommand("transferserver", 1, "default", CommandType(3), bind1(transferserverDefault, minecraft))
  commands[].registerSingleStepCommand("daylock", 1, "default", CommandType(3), bind1(daylockDefault, level))
  commands[].registerSingleStepCommand("clear", 1, "default", CommandType(3), clearDefault)
  commands[].registerSingleStepCommand("difficulty", 1, "byName", CommandType(3), bind1(difficultyByName, level))
  commands[].registerSingleStepCommand("difficulty", 1, "byId", CommandType(3), bind1(difficultyById, level))
  commands[].registerSingleStepCommand("effect", 1, "removeEffects", CommandType(3), effectRemoveEffects)
  commands[].registerSingleStepCommand("effect", 1, "addEffect", CommandType(3), effectAddEffect)
  commands[].registerSingleStepCommand("me", 1, "default", CommandType(3), bind1(meDefault, level))
  commands[].registerSingleStepCommand("playsound", 1, "default", CommandType(3), playsoundDefault)
  commands[].registerSingleStepCommand("stopsound", 1, "default", CommandType(3), stopsoundDefault)
  commands[].registerSingleStepCommand("testfor", 1, "default", CommandType(3), testforDefault)
  commands[].registerSingleStepCommand("spreadplayers", 1, "default", CommandType(3), spreadplayersDefault)
  commands[].registerSingleStepCommand("replaceitem", 1, "block", CommandType(3), replaceitemBlock)
  commands[].registerSingleStepCommand("replaceitem", 1, "entity", CommandType(3), bind1(replaceitemEntity, level))
  commands[].registerSingleStepCommand("title", 1, "clear", CommandType(3), titleClear)
  commands[].registerSingleStepCommand("title", 1, "reset", CommandType(3), titleReset)
  commands[].registerSingleStepCommand("title", 1, "title", CommandType(3), titleTitle)
  commands[].registerSingleStepCommand("title", 1, "subtitle", CommandType(3), titleSubtitle)
  commands[].registerSingleStepCommand("title", 1, "actionbar", CommandType(3), titleActionbar)
  commands[].registerSingleStepCommand("title", 1, "times", CommandType(3), titleTimes)
  commands[].registerSingleStepCommand("setmaxplayers", 1, "default", CommandType(3), bind1(setmaxplayersDefault, minecraft))
