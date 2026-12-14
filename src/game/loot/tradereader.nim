import api
import game/components/componentstypes

proc parseSingleTradeJson(T: typedesc[GlobalScope], item: var TradeItem, json: var JsonValue): bool {.impl: "tradereader_parseSingleTradeJson".} =
  var lo, hi: int32
  if not JsonUtil.parseRange(json["quantity"], lo, hi):
    hi = 1
    lo = 1
  if lo <= 0:
    lo = 1
  if lo >= hi:
    hi = lo
  var id, aux: int32
  if not JsonUtil.parseItem(id, aux, json["item"], 0):
    return false
  let probe = initItemInstance(Item.mItems[id], 1)
  var maxStack = int32(probe.getMaxStackSize())
  if maxStack > lo:
    maxStack = lo
  lo = maxStack
  maxStack = int32(probe.getMaxStackSize())
  if maxStack > hi:
    maxStack = hi
  hi = maxStack
  var functions = json["functions"]
  if functions.isArray():
    for entry in functions.mitems:
      let function = LootItemFunction.deserialize(entry)
      if function != nil:
        item.functions.add function
  item.id = id
  item.aux = aux
  item.minCount = lo
  item.maxCount = hi
  true

proc parseAllTradeJson(T: typedesc[GlobalScope], tiers: var seq[seq[Trade]], json: var JsonValue): bool {.impl: "tradereader_parseAllTradeJson".} =
  if json.isNull():
    return false
  var tiersJson = json["tiers"]
  if tiersJson.isNull():
    return false
  if not tiersJson.isArray():
    return false
  for tierEntry in tiersJson.mitems:
    var tierJson = tierEntry
    var tradesJson = tierJson["trades"]
    if not tradesJson.isNull() and tradesJson.isArray():
      var trades: seq[Trade]
      for tradeEntry in tradesJson.mitems:
        var tradeJson = tradeEntry
        var trade = Trade(maxUses: 7, rewardExp: true)
        var wants = tradeJson["wants"]
        for entry in wants.mitems:
          var item: TradeItem
          if GlobalScope.parseSingleTradeJson(item, entry):
            trade.wants.add item
        var gives = tradeJson["gives"]
        for entry in gives.mitems:
          var item: TradeItem
          if GlobalScope.parseSingleTradeJson(item, entry):
            trade.gives.add item
        trade.maxUses = tradeJson["max_uses"].asInt(7)
        trade.rewardExp = tradeJson["reward_exp"].isNull() or tradeJson["reward_exp"].asBool(false)
        if trade.wants.len != 0 and trade.gives.len != 0:
          trades.add trade
      tiers.add trades
  true
