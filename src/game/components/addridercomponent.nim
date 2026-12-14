import api

proc construct(self: var AddRiderComponent, entity: Entity) {.impl: "addridercomponent_construct".} =
  self.entity = entity
  construct(self.entityType)

proc initFromDefinition(self: var AddRiderComponent) {.impl: "addridercomponent_initFromDefinition".} =
  let d = self.entity.description.addRider
  if d != nil:
    discard assign(self.entityType, d.entityType)

proc reloadComponent(self: var AddRiderComponent) {.impl: "addridercomponent_reloadComponent".} = self.addRider()

proc addRider(self: var AddRiderComponent) {.impl: "addridercomponent_addRider".} =
  let region = self.entity.getRegion()
  let rider = EntityFactory.createSpawnedEntity(self.entityType, nil, self.entity.getPos(), Vec2.ZERO)
  if rider != nil:
    let added = region.getLevel2().addEntity(region, rider)
    if added != nil:
      if not added.startRiding(self.entity):
        added.remove()
