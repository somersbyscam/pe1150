import api

proc defineItem*(d: var SynchedEntityData, item: DataItem) =
  if d.find(item.id) == nil:
    d.resizeToContain(item.id)
    d.items[item.id] = item
    d.minDirty = min(d.minDirty, item.id)
    d.maxDirty = max(d.maxDirty, item.id)

proc markDirty*(d: var SynchedEntityData, item: DataItem) =
  item.dirty = true
  d.minDirty = min(d.minDirty, item.id)
  d.maxDirty = max(d.maxDirty, item.id)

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

proc setString*(d: var SynchedEntityData, id: uint16, v: string) =
  let item = d.get(id)
  if item.kind == DataItemType.String and DataItemString(item).data != v:
    DataItemString(item).data = v
    d.markDirty(item)

proc setInt64*(d: var SynchedEntityData, id: uint16, v: int64) =
  let item = d.get(id)
  if item.kind == DataItemType.Int64 and DataItemInt64(item).data != v:
    DataItemInt64(item).data = v
    d.markDirty(item)

proc setPosItem*(d: var SynchedEntityData, id: uint16, v: BlockPos) =
  let item = d.get(id)
  if item.kind == DataItemType.Pos and DataItemPos(item).data != v:
    DataItemPos(item).data = v
    d.markDirty(item)

proc setVec3*(d: var SynchedEntityData, id: uint16, v: Vec3) =
  let item = d.get(id)
  if item.kind == DataItemType.Vec3:

    let a = DataItemVec3(item).data
    if zfNe(a.x, v.x) or zfNe(a.y, v.y) or zfNe(a.z, v.z):
      DataItemVec3(item).data = v
      d.markDirty(item)

proc floorI*(v: float32): int32 =
  result = ftoi(v)
  if float32(result) > v:
    result = result -% 1

proc mthSin*(i: int32): float32 =
  Math.mSin[i and 0xffff]

proc nextFloat*(r: var Random): float32 =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

proc nextInt*(r: var Random, n: int32): int32 =
  if n == 0: 0 else: int32(r.genrand_int32() mod uint32(n))

proc compInit*(c: ref AddRiderComponent) = c[].initFromDefinition()
proc compInit*(c: ref AgeableComponent) = c[].initFromDefinition()
proc compInit*(c: ref AngryComponent) = c[].initFromDefinition()
proc compInit*(c: ref ScaleByAgeComponent) = c[].initFromDefinition()
proc compInit*(c: ref TargetNearbyComponent) = c[].initFromDefinition()
proc compInit*(c: ref BoostableComponent) = c[].initFromDefinition()
proc compInit*(c: ref RailMovementComponent) = c[].initFromDefinition()
proc compInit*(c: ref ExplodeComponent) = c[].initFromDefinition()
proc compInit*(c: ref LookAtComponent) = c[].initFromDefinition()
proc compInit*(c: ref TeleportComponent) = c[].initFromDefinition()
proc compInit*(c: ref MountTamingComponent) = c[].initFromDefinition()
proc compInit*(c: ref TimerComponent) = c[].initFromDefinition()
proc compInit*(c: ref RideableComponent) = c[].initFromDefinition()
proc compInit*(c: BreathableComponent) = c.initFromDefinition()
proc compInit*(c: BreedableComponent) = c.initFromDefinition()
proc compInit*(c: ContainerComponent) = c.initFromDefinition()
proc compInit*(c: TameableComponent) = c.initFromDefinition()
proc compInit*(c: ProjectileComponent) = c.initFromDefinition()
proc compInit*(c: ShooterComponent) = c.initFromDefinition()
proc compInit*(c: CommandBlockComponent) = c.initFromDefinition()
proc compInit*(c: NameableComponent) = c.initFromDefinition()
proc compInit*(c: AgentCommandComponent) = c.initFromDefinition()
proc compInit*(c: SpawnEntityComponent) = c.initFromDefinition()

proc compInit*(c: ref EnvironmentSensorComponent) = EnvironmentSensorComponent.initFromDefinition()
proc compInit*(c: ref DamageSensorComponent) = DamageSensorComponent.initFromDefinition()
proc compInit*(c: ref TransformationComponent) = TransformationComponent.initFromDefinition()
proc compInit*(c: ref InteractComponent) = InteractComponent.initFromDefinition()
proc compInit*(c: ref HopperComponent) = HopperComponent.initFromDefinition()
proc compInit*(c: ref RailActivatorComponent) = RailActivatorComponent.initFromDefinition()
proc compInit*(c: ref PeekComponent) = PeekComponent.initFromDefinition()
proc compInit*(c: ref ShareableComponent) = ShareableComponent.initFromDefinition()
proc compInit*(c: ref HealableComponent) = HealableComponent.initFromDefinition()
proc compInit*(c: ref NpcComponent) = NpcComponent.initFromDefinition()
proc compInit*(c: EquippableComponent) = EquippableComponent.initFromDefinition()
proc compInit*(c: LeashableComponent) = LeashableComponent.initFromDefinition()
proc compInit*(c: SitComponent) = SitComponent.initFromDefinition()
proc compInit*(c: TradeableComponent) = TradeableComponent.initFromDefinition()

proc compLoad*(c: ref ExplodeComponent, tag: CompoundTag) = c[].readAdditionalSaveData(tag)
proc compLoad*(c: ref AgeableComponent, tag: CompoundTag) = c[].readAdditionalSaveData(tag)
proc compLoad*(c: ref MountTamingComponent, tag: CompoundTag) = c[].readAdditionalSaveData(tag)
proc compLoad*(c: ref TimerComponent, tag: CompoundTag) = c[].readAdditionalSaveData(tag)
proc compLoad*(c: ref NpcComponent, tag: CompoundTag) = c[].readAdditionalSaveData(tag)
proc compLoad*(c: ContainerComponent, tag: CompoundTag) = c.readAdditionalSaveData(tag)
proc compLoad*(c: ProjectileComponent, tag: CompoundTag) = c.readAdditionalSaveData(tag)
proc compLoad*(c: TradeableComponent, tag: CompoundTag) = c.readAdditionalSaveData(tag)
proc compLoad*(c: CommandBlockComponent, tag: CompoundTag) = c.readAdditionalSaveData(tag)
proc compLoad*(c: SpawnEntityComponent, tag: CompoundTag) = c.readAdditionalSaveData(tag)
proc compLoad*(c: BreathableComponent, tag: CompoundTag) = c.readAdditionalSaveData(tag)
proc compLoad*(c: BreedableComponent, tag: CompoundTag) = c.readAdditionalSaveData(tag)

template tryLoadComponent*(present: bool, comp: untyped, make: untyped, tag: CompoundTag) =
  if not present:
    comp = nil
  else:
    if comp == nil:
      comp = make
    compInit(comp)
    compLoad(comp, tag)

template makeRef*(T: typedesc, owner: untyped): untyped =
  block:
    var made: ref T
    new(made)
    construct(made[], owner)
    made

template tryInitComponent*(present: bool, comp: untyped, make: untyped): bool =
  let wanted = present
  if not wanted:
    comp = nil
  else:
    if comp == nil:
      comp = make
    compInit(comp)
  wanted

proc paramSetEntity*(params: var VariantParameterList, name: string, entity: Entity) =
  params.setParameter(name, entity)

proc paramGetEntity*(params: VariantParameterList, name: string): Entity =
  params.getEntityParameter(name)
