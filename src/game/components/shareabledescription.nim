import api
import game/components/componentstypes

proc parseData(self: ShareableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "shareabledescription_parseData".} =
  let items = json["items"]
  if not items.isNull:

    var s = Shareable(itemId: -1, itemAux: -1, wantAmount: -1, surplusAmount: -1, craftIntoId: -1, craftIntoAux: -1)
    if not items.isString:
      if items.isArray:
        for v in items:
          if not v.isString:
            if v.isObject:
              if JsonUtil.parseItem(s.itemId, s.itemAux, v["item"].asString(""), 0):
                s.wantAmount = v["want_amount"].asInt(-1)
                s.surplusAmount = v["surplus_amount"].asInt(-1)
                if not JsonUtil.parseItem(s.craftIntoId, s.craftIntoAux, v["craft_into"].asString(""), 0):
                  s.craftIntoId = -1
                  s.craftIntoAux = -1
                self.items.add s
          else:
            if JsonUtil.parseItem(s.itemId, s.itemAux, v.asString(""), 0):
              s.craftIntoAux = -1
              s.craftIntoId = -1
              s.surplusAmount = -1
              s.wantAmount = -1
              self.items.add s
    else:
      if JsonUtil.parseItem(s.itemId, s.itemAux, items.asString(""), 0):
        s.wantAmount = -1
        s.surplusAmount = -1
        self.items.add s

proc destruct(self: ShareableDescription) {.impl: "shareabledescription_destruct".} = discard
