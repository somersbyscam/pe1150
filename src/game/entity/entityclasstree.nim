import api

proc getEntityTypeIdLegacy(T: typedesc[EntityClassTree], entityType: EntityType): uint8 {.impl: "entityclasstree_getEntityTypeIdLegacy".} =
  uint8(cast[uint32](int32(entityType)) and 0xff)

proc isMobLegacy(T: typedesc[EntityClassTree], entityType: EntityType): bool {.impl: "entityclasstree_isMobLegacy".} =
  let t = cast[uint32](int32(entityType))
  (t - 10) < 0x36 or ((t shr 8) and 1) != 0

proc isMob(T: typedesc[EntityClassTree], entityType: EntityType): bool {.impl: "entityclasstree_isMob".} =
  ((cast[uint32](int32(entityType)) shr 8) and 1) != 0

proc getMobCategory(T: typedesc[EntityClassTree], entityType: EntityType): EntityType {.impl: "entityclasstree_getMobCategory".} =
  let t = cast[uint32](int32(entityType))
  if (t and 0x1300) == 0x1300:
    return EntityType(0x1300)
  if (t and 0xb00) == 0xb00:
    return EntityType(0xb00)
  if (t and 0x2300) == 0x2300:
    return EntityType(0x2300)
  if (t and 0xff) == 0x3f:
    return EntityType(0x13f)
  if (t and 0xff) == 0xf:
    return EntityType(0x30f)
  if (t and 0x8100) == 0x8100:
    return EntityType(0x8100)
  EntityType(0x40)

proc isTypeInstanceOf(T: typedesc[EntityClassTree], entityType: EntityType, base: EntityType): bool {.impl: "entityclasstree_isTypeInstanceOf".} =
  let t = cast[uint32](int32(entityType))
  let b = cast[uint32](int32(base))
  if (b and 0xffffff00'u32) == 0 or (b and 0xff) != 0:
    return (t and 0xff) == (b and 0xff)
  (t and b and 0xffffff00'u32) == (b and 0xffffff00'u32)

proc isInstanceOf(T: typedesc[EntityClassTree], entity: Entity, base: EntityType): bool {.impl: "entityclasstree_isInstanceOf".} =
  let t = cast[uint32](entity.getEntityTypeId())
  let b = cast[uint32](int32(base))
  let hi = b and 0xffffff00'u32
  if hi == 0 or (b and 0xff) != 0:
    return (t and 0xff) == (b and 0xff)
  (t and hi) == hi

proc isOfType(T: typedesc[EntityClassTree], entityType: EntityType, other: EntityType): bool {.impl: "entityclasstree_isOfType".} =
  int32(entityType) == int32(other) or (int32(other) and 0xff) == (int32(entityType) and 0xff)

proc isHangingEntity(T: typedesc[EntityClassTree], entity: Entity): bool {.impl: "entityclasstree_isHangingEntity".} =
  let t = entity.getEntityTypeId()
  (t and 0xff) == 0x53 or t == 0x400053
