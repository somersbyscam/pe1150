import api

proc construct(self: var HopperComponent, entity: Entity) {.impl: "hoppercomponent_construct".} =
  construct(self.hopper, 2, true)
  self.entity = entity
  self.lastPos = BlockPos.ZERO

proc initFromDefinition(T: typedesc[HopperComponent]) {.impl: "hoppercomponent_initFromDefinition".} = discard

proc tick(self: var HopperComponent) {.impl: "hoppercomponent_tick".} =
  if not self.entity.getLevel().isClientSide():
    let pos = initBlockPos(self.entity.pos)
    if pos.x == self.lastPos.x and pos.y == self.lastPos.y and pos.z == self.lastPos.z:
      let t = self.hopper.cooldownTime
      self.hopper.cooldownTime = t -% 1
      if 1 < t:
        return
    else:
      self.hopper.cooldownTime = 0
    self.hopper.cooldownTime = 0
    discard self.pullInItems()

proc pullInItems(self: var HopperComponent): bool {.impl: "hoppercomponent_pullInItems".} =
  let container = self.entity.getContainerComponent()
  if container != nil:
    let region = self.entity.getRegion()
    let pos = Vec3(x: self.entity.pos.x + (-0.5'f32), y: self.entity.pos.y, z: -0.5'f32 + self.entity.pos.z)
    if self.hopper.tryMoveItems(region, container.container, pos, 0, false):
      return true
  let region = self.entity.getRegion()
  let box = self.entity.aabb.grow(Vec3(x: 0.25'f32, y: 0'f32, z: 0.25'f32))
  let found = region.getEntities(EntityType(0x40), box, nil)
  let list = found[]
  if container != nil and list.len != 0:
    discard container.addItem(ItemEntity(list[0].get))
  false
