import gamemath
import api

proc nextFloat*(r: var Random): float32 {.inline, raises: [].} =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc markDirty*(d: var SynchedEntityData, id: uint16) {.inline, raises: [].} =
  if id < d.minDirty: d.minDirty = id
  if id > d.maxDirty: d.maxDirty = id

proc defineData*(self: Entity, id: uint16, v: int8) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemInt8(kind: DataItemType.Byte, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc defineData*(self: Entity, id: uint16, v: int16) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemShort(kind: DataItemType.Short, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc defineData*(self: Entity, id: uint16, v: int32) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemInt(kind: DataItemType.Int, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc defineData*(self: Entity, id: uint16, v: int64) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemInt64(kind: DataItemType.Int64, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc defineData*(self: Entity, id: uint16, v: float32) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemFloat(kind: DataItemType.Float, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc setData*(self: Entity, id: uint16, v: int8) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.Byte and DataItemInt8(item).data != v:
    DataItemInt8(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)

proc setData*(self: Entity, id: uint16, v: int16) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.Short and DataItemShort(item).data != v:
    DataItemShort(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)

proc setData*(self: Entity, id: uint16, v: int32) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.Int and DataItemInt(item).data != v:
    DataItemInt(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)

proc setData*(self: Entity, id: uint16, v: int64) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.Int64 and DataItemInt64(item).data != v:
    DataItemInt64(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)

proc setData*(self: Entity, id: uint16, v: float32) {.raises: [].} =
  let item = self.entityData.get(id)

  if item.kind == DataItemType.Float and (v < DataItemFloat(item).data or v > DataItemFloat(item).data):
    DataItemFloat(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)

proc nextGaussian*(r: var Random): float32 {.raises: [].} =
  if r.haveNextNextGaussian:
    r.haveNextNextGaussian = false
    return r.nextNextGaussian
  var v1, v2, s: float32
  while true:
    v1 = r.nextFloat()
    v1 = v1 + -1.0'f32 + v1
    v2 = r.nextFloat()
    v2 = v2 + -1.0'f32 + v2
    s = v2 * v2 + v1 * v1
    if not (s >= 1.0'f32) and zfNe(s, 0.0'f32):
      break
  let m = sqrt((ln(s) * -2.0'f32) / s)
  r.nextNextGaussian = v2 * m
  r.haveNextNextGaussian = true
  v1 * m

proc defineData*(self: Entity, id: uint16, v: BlockPos) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemPos(kind: DataItemType.Pos, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc setData*(self: Entity, id: uint16, v: BlockPos) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.Pos:
    let held = DataItemPos(item).data
    if held.x != v.x or held.y != v.y or held.z != v.z:
      DataItemPos(item).data = v
      item.dirty = true
      markDirty(self.entityData, item.id)

proc floorToInt*(f: float32): int32 {.inline, raises: [].} =
  result = ftoi(f)
  result = result -% int32(f < float32(result))

proc defineData*(self: Entity, id: uint16, v: string) {.raises: [].} =
  if self.entityData.find(id) == nil:
    self.entityData.resizeToContain(id)
    self.entityData.items[id] = DataItemString(kind: DataItemType.String, id: id, dirty: true, data: v)
    markDirty(self.entityData, id)

proc setData*(self: Entity, id: uint16, v: string) {.raises: [].} =
  let item = self.entityData.get(id)
  if item.kind == DataItemType.String and DataItemString(item).data != v:
    DataItemString(item).data = v
    item.dirty = true
    markDirty(self.entityData, item.id)
