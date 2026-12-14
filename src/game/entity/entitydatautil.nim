import api

proc defineItem*(d: var SynchedEntityData, item: DataItem) =
  if d.find(item.id) == nil:
    d.resizeToContain(item.id)
    d.items[item.id] = item
    if item.id < d.minDirty:
      d.minDirty = item.id
    if d.maxDirty <= item.id:
      d.maxDirty = item.id

proc markDirty*(d: var SynchedEntityData, item: DataItem) =
  item.dirty = true
  if item.id < d.minDirty:
    d.minDirty = item.id
  if d.maxDirty <= item.id:
    d.maxDirty = item.id

proc defineByte*(d: var SynchedEntityData, id: uint16, v: int8) =
  d.defineItem(DataItemInt8(kind: DataItemType.Byte, id: id, dirty: true, data: v))

proc defineShort*(d: var SynchedEntityData, id: uint16, v: int16) =
  d.defineItem(DataItemShort(kind: DataItemType.Short, id: id, dirty: true, data: v))

proc defineInt*(d: var SynchedEntityData, id: uint16, v: int32) =
  d.defineItem(DataItemInt(kind: DataItemType.Int, id: id, dirty: true, data: v))

proc defineFloat*(d: var SynchedEntityData, id: uint16, v: float32) =
  d.defineItem(DataItemFloat(kind: DataItemType.Float, id: id, dirty: true, data: v))

proc defineString*(d: var SynchedEntityData, id: uint16, v: string) =
  d.defineItem(DataItemString(kind: DataItemType.String, id: id, dirty: true, data: v))

proc defineInt64*(d: var SynchedEntityData, id: uint16, v: int64) =
  d.defineItem(DataItemInt64(kind: DataItemType.Int64, id: id, dirty: true, data: v))

proc definePos*(d: var SynchedEntityData, id: uint16, v: BlockPos) =
  d.defineItem(DataItemPos(kind: DataItemType.Pos, id: id, dirty: true, data: v))

proc defineVec3*(d: var SynchedEntityData, id: uint16, v: Vec3) =
  d.defineItem(DataItemVec3(kind: DataItemType.Vec3, id: id, dirty: true, data: v))

proc setByte*(d: var SynchedEntityData, id: uint16, v: int8) =
  let item = d.get(id)
  if item.kind == DataItemType.Byte and DataItemInt8(item).data != v:
    DataItemInt8(item).data = v
    d.markDirty(item)

proc setShort*(d: var SynchedEntityData, id: uint16, v: int16) =
  let item = d.get(id)
  if item.kind == DataItemType.Short and DataItemShort(item).data != v:
    DataItemShort(item).data = v
    d.markDirty(item)

proc setInt*(d: var SynchedEntityData, id: uint16, v: int32) =
  let item = d.get(id)
  if item.kind == DataItemType.Int and DataItemInt(item).data != v:
    DataItemInt(item).data = v
    d.markDirty(item)

proc setFloat*(d: var SynchedEntityData, id: uint16, v: float32) =
  let item = d.get(id)
  if item.kind == DataItemType.Float and zfNe(DataItemFloat(item).data, v):
    DataItemFloat(item).data = v
    d.markDirty(item)

proc setInt64*(d: var SynchedEntityData, id: uint16, v: int64) =
  let item = d.get(id)
  if item.kind == DataItemType.Int64 and DataItemInt64(item).data != v:
    DataItemInt64(item).data = v
    d.markDirty(item)

proc setString*(d: var SynchedEntityData, id: uint16, v: string) =
  let item = d.get(id)
  if item.kind == DataItemType.String and DataItemString(item).data != v:
    DataItemString(item).data = v
    d.markDirty(item)

proc setPos*(d: var SynchedEntityData, id: uint16, v: BlockPos) =
  let item = d.get(id)
  if item.kind == DataItemType.Pos:
    let a = DataItemPos(item).data
    if a.x != v.x or a.y != v.y or a.z != v.z:
      DataItemPos(item).data = v
      d.markDirty(item)

proc setVec3*(d: var SynchedEntityData, id: uint16, v: Vec3) =
  let item = d.get(id)
  if item.kind == DataItemType.Vec3:
    let a = DataItemVec3(item).data
    if zfNe(a.x, v.x) or zfNe(a.y, v.y) or zfNe(a.z, v.z):
      DataItemVec3(item).data = v
      d.markDirty(item)

proc floorF*(v: float32): int32 =
  let t = ftoi(v)
  if float32(t) > v: t -% 1 else: t

proc truncToInt*(v: float32): int32 =
  if v >= -2147483648.0'f32 and v < 2147483648.0'f32: ftoi(v) else: low(int32)

proc unitFloat*(u: uint32): float32 =
  float32(float64(u) * 2.3283064365386963e-10)

proc negUnitFloat*(u: uint32): float32 =
  float32((0.0 - float64(u)) * 2.3283064365386963e-10)

proc lo8*(v: int32): int8 =
  cast[int8](cast[uint8](cast[uint32](v) and 0xff'u32))

proc lo16*(v: int32): int16 =
  cast[int16](cast[uint16](cast[uint32](v) and 0xffff'u32))

proc zext8*(v: int16): int32 =
  int32(cast[uint32](int32(v)) and 0xff'u32)

proc floatList*(a: float32, b: float32, c: float32): ListTag =
  result = newListTag()
  result.add newFloatTag("", a)
  result.add newFloatTag("", b)
  result.add newFloatTag("", c)
