import api
import game/components/componentstypes

proc loadJSONSet(T: typedesc[ItemListSerializer], key: string, items: var SortedSet[Unowned[Item]], data: JsonValue) {.impl: "itemlistserializer_loadJSONSet".} =
  let value = data[key]
  if value.empty():
    return
  if value.isString():
    GlobalScope.loadItem(value.asString(""), items)
  elif value.isArray():
    for i in 0 ..< int(value.size):
      GlobalScope.loadItem(value[i].asString(""), items)

proc saveNBTSet(T: typedesc[ItemListSerializer], key: string, tag: CompoundTag, items: SortedSet[Unowned[Item]]) {.impl: "itemlistserializer_saveNBTSet".} =
  let list = newListTag()
  for item in items:

    list.add(newStringTag(item.descriptionId))
  tag.put(key, list)

proc loadNBTSet(T: typedesc[ItemListSerializer], key: string, items: var SortedSet[Unowned[Item]], tag: CompoundTag) {.impl: "itemlistserializer_loadNBTSet".} =
  if not tag.contains(key, TagType(9)):
    return
  let list = tag.getList(key)
  var i = 0'i32
  while i < list.size():
    GlobalScope.loadItem(list.get(i).toString(), items)
    i = i + 1
