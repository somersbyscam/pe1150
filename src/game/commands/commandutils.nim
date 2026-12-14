import api
import game/commands/commandstypes
import game/components/componentstypes

proc errorMessage(T: typedesc[CommandUtils], bag: CommandPropertyBag, message: string, params: seq[string]) {.impl: "commandutils_errorMessage".} =
  bag.bag.json.mget("statusMessage") = toJson(message)
  if params.len != 0:
    bag.bag.set("errorMsgParams", params)

proc validTargetsCount(T: typedesc[CommandUtils], target: var CommandTarget, bag: CommandPropertyBag): bool {.impl: "commandutils_validTargetsCount".} =
  if target.getMatchCount() < 1:
    CommandUtils.errorMessage(bag, "commands.generic.noTargetMatch", @[])
    return false
  true

proc validData(T: typedesc[CommandUtils], value: int32, data: var uint8, bag: CommandPropertyBag): bool {.impl: "commandutils_validData".} =
  result = CommandUtils.validRange(value, 0, 15, bag)
  if result:
    data = uint8(value and 0xff)

proc validRange(T: typedesc[CommandUtils], value: int32, min: int32, max: int32, bag: CommandPropertyBag): bool {.impl: "commandutils_validRange".} =
  if value < min:
    CommandUtils.errorMessage(bag, "commands.generic.num.tooSmall", @[$value, $min])
    return false
  if value <= max:
    return true
  CommandUtils.errorMessage(bag, "commands.generic.num.tooBig", @[$value, $max])
  false

proc validItemInstance(T: typedesc[CommandUtils], name: string, item: ItemInstance, bag: CommandPropertyBag): bool {.impl: "commandutils_validItemInstance".} =
  if item.count == 0 or item.isNull():
    CommandUtils.errorMessage(bag, "commands.give.item.notFound", @[name])
    return false
  let aux = item.getAuxValue()
  if item.item != nil:
    if item.item.isValidAuxValue(aux):
      return true
  elif item.blockObj != nil:
    if item.blockObj.isValidAuxValue(aux):
      return true

  CommandUtils.errorMessage(bag, "commands.give.item.invalid", @[name])
  false

proc createItemInstance(T: typedesc[CommandUtils], name: string, count: int32, aux: int32): ItemInstance {.impl: "commandutils_createItemInstance".} =
  var stack = if count > 0: count else: 1
  if not (count < 0x41):
    stack = 0x40
  let data = if cast[uint32](aux) < 0x8000'u32: aux else: 0'i32
  let item = Item.lookupByName(name, true)
  if item == nil:
    let blk = Block.lookupByName(name, true)
    if blk == nil:
      return initItemInstance()
    return initItemInstance(int32(blk.blockId.value), stack, data)
  result = initItemInstance(int32(item.id), stack, data)
  var limit = item.getMaxStackSize(result)
  let floor = if stack < 2: 1'u8 else: uint8(stack and 0xff)
  if stack <= int32(limit):
    limit = floor
  let own = result.getMaxStackSize()
  result.count = if limit <= own: limit else: own

proc createItemStacks(T: typedesc[CommandUtils], item: ItemInstance, count: int32, a2: var int32): seq[ItemInstance] {.impl: "commandutils_createItemStacks".} =
  if int32(item.count) == count:
    result.add(initItemInstance(item))
    a2 = count
    return
  let itemMax = int32(item.getMaxStackSize())
  var stack = initItemInstance(item)
  let own = stack.getMaxStackSize()
  stack.count = if uint8(itemMax) <= own: uint8(itemMax) else: own
  var rest = count
  var room = true
  if count < itemMax:
    discard
  else:
    rest = count - itemMax
    while true:
      result.add(initItemInstance(stack))
      if rest < itemMax or result.len > 0x23:
        break
      rest = rest - itemMax
    room = result.len < 0x24
  if rest > 0 and room:
    let limit = stack.getMaxStackSize()
    stack.count = if uint8(rest and 0xff) <= limit: uint8(rest and 0xff) else: limit
    result.add(initItemInstance(stack))
    rest = 0
  a2 = count - rest

proc addItemInstanceComponents(T: typedesc[CommandUtils], item: var ItemInstance, json: JsonValue, error: var string): bool {.impl: "commandutils_addItemInstanceComponents".} =
  if json.isNull():
    error = "commands.generic.componentError"
    return false
  item.addComponents(json, error)

proc addtoCSVList(T: typedesc[CommandUtils], list: var string, value: string) {.impl: "commandutils_addtoCSVList".} =
  if list.len != 0:
    list.add(", ")
  list.add(value)

proc displayLocalizableMessage(T: typedesc[CommandUtils], checkGameRule: bool, player: Player, message: string, params: seq[string], a4: bool) {.impl: "commandutils_displayLocalizableMessage".} =
  if checkGameRule:
    if not player.getLevel().getGameRules().getBool(ruleSendCommandFeedback):
      return
  player.displayLocalizableMessage(message, params, a4)
