import api

proc itemUsable*(i: ptr ItemInstance): bool {.inline, raises: [].} =
  not i.isNil and i[].valid and not i[].item.isNil and not i[].isNull()

proc itemIdIn*(item: ptr ItemInstance, ids: seq[int16]): bool {.raises: [].} =
  if not itemUsable(item):
    return false
  for id in ids:
    if item[].getId() == int32(id):
      return true
  false
