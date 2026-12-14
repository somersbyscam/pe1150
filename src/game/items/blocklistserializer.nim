import api
import game/components/componentstypes

proc loadJSONSet(T: typedesc[BlockListSerializer], key: string, blocks: var SortedSet[Unowned[Block]], data: JsonValue) {.impl: "blocklistserializer_loadJSONSet".} =
  let value = data[key]
  if value.empty():
    return
  if value.isString():
    GlobalScope.loadBlock(value.asString(""), blocks)
  elif value.isArray():
    for i in 0 ..< int(value.size):
      GlobalScope.loadBlock(value[i].asString(""), blocks)
