import api
import gamemath

proc construct(self: var RailActivatorComponent, entity: Entity) {.impl: "railactivatorcomponent_construct".} = self.entity = entity

proc initFromDefinition(T: typedesc[RailActivatorComponent]) {.impl: "railactivatorcomponent_initFromDefinition".} = discard

proc tick(self: var RailActivatorComponent) {.impl: "railactivatorcomponent_tick".} =
  let entity = self.entity
  let region = entity.getRegion()
  var pos = initBlockPos(self.entity.pos)
  if BaseRailBlock.isRail(region, BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z)):
    pos.y = pos.y -% 1
  let blk = region.getBlockAndData(pos)
  if BaseRailBlock.isRail(int32(blk.id.value)) and blk.id.value == Block.mActivatorRail.blockId.value:
    var params: VariantParameterList
    self.entity.initParams(params)
    let description = entity.description
    if (blk.data and 8) == 0:
      discard description[].executeTrigger(self.entity, description.railSensor.onDeactivate, params)
      if entity.description.railSensor.ejectOnDeactivate:
        self.ejectAllRiders()
      if self.entity.getCommandBlockComponent() != nil:
        self.entity.getCommandBlockComponent().setShouldTick(entity.description.railSensor.tickCommandBlockOnDeactivate)
    else:
      discard description[].executeTrigger(self.entity, description.railSensor.onActivate, params)
      if entity.description.railSensor.ejectOnActivate:
        self.ejectAllRiders()
      if self.entity.getCommandBlockComponent() != nil:
        self.entity.getCommandBlockComponent().setShouldTick(entity.description.railSensor.tickCommandBlockOnActivate)
  else:
    let description = entity.description
    let sensor = description.railSensor
    if sensor.checkBlockTypes:
      var params: VariantParameterList
      discard description[].executeTrigger(self.entity, sensor.onDeactivate, params)
      if self.entity.getCommandBlockComponent() != nil:
        self.entity.getCommandBlockComponent().setShouldTick(entity.description.railSensor.tickCommandBlockOnDeactivate)

proc ejectAllRiders(self: var RailActivatorComponent) {.impl: "railactivatorcomponent_ejectAllRiders".} =
  if self.entity.riders.len < 1:
    return
  const eps = 9.999999747378752e-05'f32
  var i = int32(self.entity.riders.len) + 1
  while true:
    let entity = self.entity
    let rider = entity.riders[i - 2]
    let px = entity.pos.x
    let py = entity.pos.y
    let pz = entity.pos.z
    let v = entity.getVelocity()
    let u = Vec3.UNIT_Y

    var cx = u.z * v.y - u.y * v.z
    var cy = v.z * u.x - u.z * v.x
    var cz = u.y * v.x - u.x * v.y
    let len = sqrt((cz * cz + cx * cx) + cy * cy)
    if len >= eps:
      let s = 1'f32 / len
      cx = cx * s
      cy = cy * s
      cz = cz * s
    else:
      cx = Vec3.ZERO.x
      cy = Vec3.ZERO.y
      cz = Vec3.ZERO.z
    var placed = rider.tryPlaceAt(Vec3(x: cx + px, y: (cy + py) + rider.heightOffset, z: cz + pz))
    if not placed:
      placed = rider.tryPlaceAt(Vec3(x: px - cx, y: (py - cy) + rider.heightOffset, z: pz - cz))
    if not placed:
      let w = self.entity.getVelocity()
      let len2 = sqrt((w.z * w.z + w.x * w.x) + w.y * w.y)
      var nx, ny, nz: float32
      if len2 >= eps:
        let s = 1'f32 / len2
        nx = (-w.x) * s
        ny = (-w.y) * s
        nz = s * (-w.z)
      else:
        nx = Vec3.ZERO.x
        ny = Vec3.ZERO.y
        nz = Vec3.ZERO.z
      discard rider.tryPlaceAt(Vec3(x: nx + px, y: (ny + py) + rider.heightOffset, z: nz + pz))
    rider.stopRiding(false, false)
    dec i
    if i < 2:
      break
