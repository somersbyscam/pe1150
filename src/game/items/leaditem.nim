import api

proc construct(self: LeadItem, name: string, id: int32) {.impl: "leaditem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.unk2b = true

proc useOn(self: LeadItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "leaditem_useOn".} =
  let fb = entity.getRegion().getBlockAndData(pos)
  let level = entity.getLevel()

  if not Block.mBlocks[fb.id.value].hasProperty(BlockProperty(0x80)):
    return false
  if not level.isClientSide():
    discard LeadItem.bindPlayerMobs(entity, pos.x, pos.y, pos.z)
  true

proc bindPlayerMobs(T: typedesc[LeadItem], entity: Entity, x: int32, y: int32, z: int32): bool {.impl: "leaditem_bindPlayerMobs".} =
  let pos = BlockPos(x: x, y: y, z: z)
  var knot = GlobalScope.findKnotAt(entity.getRegion(), pos)
  let box = initAABB(float32(x) + -7.0'f32, float32(y) + -7.0'f32, -7.0'f32 + float32(z),
    float32(x) + 7.0'f32, float32(y) + 7.0'f32, float32(z) + 7.0'f32)
  let found = entity.getRegion().getEntities(EntityType(0x100), box, nil)
  var bound = false
  var i = 0
  while i < found[].len:
    let e = found[][i]
    if e.isLeashed():
      if e.getLeashHolder().id == entity.getUniqueID().id:
        if knot == nil:
          knot = GlobalScope.createAndAddKnot(entity.getRegion(), pos)
          if knot == nil:
            return false
        e.setLeashHolder(knot.getUniqueID())
        bound = true
    inc i
  bound

proc destruct(self: LeadItem) {.impl: "leaditem_destruct".} = Item_destruct(self)
