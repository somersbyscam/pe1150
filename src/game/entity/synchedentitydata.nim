import api

proc construct(self: var SynchedEntityData) {.impl: "synchedentitydata_construct".} =
  self.items = @[]
  self.minDirty = 0xffff
  self.maxDirty = 0

proc construct(self: var SynchedEntityData, other: var SynchedEntityData) {.impl: "synchedentitydata_constructV2".} =
  self.minDirty = other.minDirty
  self.maxDirty = other.maxDirty
  self.items = move(other.items)

proc assign(self: var SynchedEntityData, other: var SynchedEntityData): var SynchedEntityData {.impl: "synchedentitydata_assign".} =
  self.minDirty = other.minDirty
  self.maxDirty = other.maxDirty
  self.items = move(other.items)
  self

proc destruct(self: var SynchedEntityData) {.impl: "synchedentitydata_destruct".} =
  self.items = @[]

proc cloneItem(item: DataItem): DataItem =
  template dup(T: typedesc) =
    let c = T()
    c[] = T(item)[]
    result = c
  case item.kind
  of DataItemType.Byte: dup(DataItemInt8)
  of DataItemType.Short: dup(DataItemShort)
  of DataItemType.Int: dup(DataItemInt)
  of DataItemType.Float: dup(DataItemFloat)
  of DataItemType.String: dup(DataItemString)
  of DataItemType.Slot: dup(DataItemSlot)
  of DataItemType.Pos: dup(DataItemPos)
  of DataItemType.Int64: dup(DataItemInt64)
  of DataItemType.Vec3: dup(DataItemVec3)

proc markDirty(self: var SynchedEntityData, item: DataItem) =
  item.dirty = true
  if item.id < self.minDirty:
    self.minDirty = item.id
  if self.maxDirty <= item.id:
    self.maxDirty = item.id

proc packDirty(self: var SynchedEntityData): seq[DataItem] {.impl: "synchedentitydata_packDirty".} =
  var i = uint32(self.minDirty)
  var last = uint32(self.maxDirty)
  while (i and 0xffff) <= last:
    let item = self.items[int(i and 0xffff)]
    if item != nil and item.dirty:
      item.dirty = false
      result.add cloneItem(item)
      last = uint32(self.maxDirty)
    inc i
  self.minDirty = 0xffff
  self.maxDirty = 0

proc packAll(self: SynchedEntityData): seq[DataItem] {.impl: "synchedentitydata_packAll".} =
  for item in self.items:
    if item != nil:
      result.add cloneItem(item)

proc assignValues(self: var SynchedEntityData, items: seq[DataItem], entity: Entity) {.impl: "synchedentitydata_assignValues".} =
  for src in items:
    if int(src.id) >= (self.items.len and 0xffff):
      continue
    let dst = self.items[src.id]
    if dst == nil:
      continue
    case src.kind
    of DataItemType.Byte:
      if dst.kind == DataItemType.Byte and DataItemInt8(dst).data != DataItemInt8(src).data:
        DataItemInt8(dst).data = DataItemInt8(src).data
        self.markDirty(dst)
    of DataItemType.Short:
      if dst.kind == DataItemType.Short and DataItemShort(dst).data != DataItemShort(src).data:
        DataItemShort(dst).data = DataItemShort(src).data
        self.markDirty(dst)
    of DataItemType.Int:
      if dst.kind == DataItemType.Int and DataItemInt(dst).data != DataItemInt(src).data:
        DataItemInt(dst).data = DataItemInt(src).data
        self.markDirty(dst)
    of DataItemType.Float:

      if dst.kind == DataItemType.Float and zfNe(DataItemFloat(dst).data, DataItemFloat(src).data):
        DataItemFloat(dst).data = DataItemFloat(src).data
        self.markDirty(dst)
    of DataItemType.String:
      if dst.kind == DataItemType.String and DataItemString(dst).data != DataItemString(src).data:
        DataItemString(dst).data = DataItemString(src).data
        self.markDirty(dst)
    of DataItemType.Slot:
      if dst.kind == DataItemType.Slot and DataItemSlot(dst).data != DataItemSlot(src).data:
        discard DataItemSlot(dst).data.assign(DataItemSlot(src).data)
        self.markDirty(dst)
    of DataItemType.Pos:
      if dst.kind == DataItemType.Pos:
        let a = DataItemPos(dst).data
        let b = DataItemPos(src).data
        if a.x != b.x or a.y != b.y or a.z != b.z:
          DataItemPos(dst).data = b
          self.markDirty(dst)
    of DataItemType.Int64:
      if dst.kind == DataItemType.Int64 and DataItemInt64(dst).data != DataItemInt64(src).data:
        DataItemInt64(dst).data = DataItemInt64(src).data
        self.markDirty(dst)
    of DataItemType.Vec3:
      if dst.kind == DataItemType.Vec3:
        let a = DataItemVec3(dst).data
        let b = DataItemVec3(src).data
        if zfNe(a.x, b.x) or zfNe(a.y, b.y) or zfNe(a.z, b.z):
          DataItemVec3(dst).data = b
          self.markDirty(dst)
    if entity != nil:
      entity.onSynchedDataUpdate(int32(src.id))

proc find(self: SynchedEntityData, id: uint16): DataItem {.impl: "synchedentitydata_find".} =
  if int(id) < (self.items.len and 0xffff):
    return self.items[id]
  nil

proc resizeToContain(self: var SynchedEntityData, id: uint16) {.impl: "synchedentitydata_resizeToContain".} =
  while (self.items.len and 0xffff) <= int(id):
    self.items.add nil

proc get(self: var SynchedEntityData, id: uint16): DataItem {.impl: "synchedentitydata_get".} =
  self.items[id]

proc getInt8(self: SynchedEntityData, id: uint16): int8 {.impl: "synchedentitydata_getInt8".} =
  let item = self.find(id)
  if item != nil and item.kind == DataItemType.Byte:
    return DataItemInt8(item).data
  0

proc getShort(self: SynchedEntityData, id: uint16): int16 {.impl: "synchedentitydata_getShort".} =
  let item = self.find(id)
  if item != nil and item.kind == DataItemType.Short:
    return DataItemShort(item).data
  0

proc getInt(self: SynchedEntityData, id: uint16): int32 {.impl: "synchedentitydata_getInt".} =
  let item = self.find(id)
  if item != nil and item.kind == DataItemType.Int:
    return DataItemInt(item).data
  0

proc getInt64(self: SynchedEntityData, id: uint16): int64 {.impl: "synchedentitydata_getInt64".} =
  let item = self.find(id)
  if item != nil and item.kind == DataItemType.Int64:
    return DataItemInt64(item).data
  0

proc getFloat(self: SynchedEntityData, id: uint16): float32 {.impl: "synchedentitydata_getFloat".} =
  let item = self.find(id)
  if item != nil and item.kind == DataItemType.Float:
    return DataItemFloat(item).data
  0

proc getString(self: SynchedEntityData, id: uint16): string {.impl: "synchedentitydata_getString".} =
  let item = self.find(id)
  if item != nil and item.kind == DataItemType.String:
    return DataItemString(item).data
  ""

proc getItemInstance(self: SynchedEntityData, id: uint16): ItemInstance {.impl: "synchedentitydata_getItemInstance".} =
  let item = self.find(id)
  if item != nil and item.kind == DataItemType.Slot:
    return initItemInstance(DataItemSlot(item).data)
  initItemInstance()

proc getPos(self: SynchedEntityData, id: uint16): BlockPos {.impl: "synchedentitydata_getPos".} =
  let item = self.find(id)
  if item != nil and item.kind == DataItemType.Pos:
    return DataItemPos(item).data
  default(BlockPos)

proc getVec3(self: SynchedEntityData, id: uint16): Vec3 {.impl: "synchedentitydata_getVec3".} =
  let item = self.find(id)
  if item != nil and item.kind == DataItemType.Vec3:
    return DataItemVec3(item).data
  default(Vec3)

proc hasData(self: SynchedEntityData, id: uint16): bool {.impl: "synchedentitydata_hasData".} =
  self.find(id) != nil
