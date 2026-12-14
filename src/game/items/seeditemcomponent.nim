import api
import game/components/componentstypes

proc construct(self: var SeedItemComponent, item: Item) {.impl: "seeditemcomponent_construct".} =
  self.item = item
  self.cropResult = BlockID.AIR
  self.plantAt = BlockID.AIR

proc init(self: var SeedItemComponent, data: var JsonValue): bool {.impl: "seeditemcomponent_init".} =
  let cropName = data["crop_result"].asString("")
  let plantName = data["plant_at"].asString("")
  let crop = Block.lookupByName(cropName, true)
  let plant = Block.lookupByName(plantName, true)
  if crop == nil or plant == nil:
    return false
  self.cropResult = crop.blockId
  self.plantAt = plant.blockId
  true

proc useOn(self: var SeedItemComponent, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3): bool {.impl: "seeditemcomponent_useOn".} =
  if face != 1 or self.cropResult.value == BlockID.AIR.value:
    return false
  let region = entity.getRegion()
  let id = region.getBlockID(pos)
  let above = BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z)
  if id.value != self.plantAt.value:
    return false
  if not region.isEmptyBlock(above):
    return false
  if not region.setBlockAndData(above, FullBlock(id: self.cropResult, data: 0), 3, entity):
    return false
  entity.useItem(inst)
  true
