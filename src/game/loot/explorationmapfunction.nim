import api
import game/components/componentstypes

proc apply(self: ExplorationMapFunction, item: var ItemInstance, random: var Random, trade: Trade, context: var LootTableContext): int32 {.impl: "explorationmapfunction_apply".} =
  let level = context.getLevel()
  let entity = context.getEntity(EntityTarget(0))
  let region = entity.getRegion()
  var found = BlockPos.ZERO
  let kind = ChunkSource.getFeatureId(self.destination)
  discard region.getChunkSource().findNearestFeature(kind, region, initBlockPos(entity.getPos()), found)
  var decoration = 0xc'i32
  if self.destination == "monument":
    item.setAuxValue(3)
    decoration = 0xf
  elif self.destination == "mansion":
    item.setAuxValue(4)
    decoration = 0xe
  let data = level.createMapSavedData(EntityUniqueID(id: -1'i64))
  EmptyMapItem.addPlayerMarker(item)
  MapItem.setItemInstanceInfo(item, data)
  data.scale = 2
  data.setOrigin(initVec3(found), int32(data.scale))
  data.unk18 = int32(region.getDimensionId())
  discard data.addTrackedMapEntity(found, region, MapDecorationType(decoration))
  data.unk38 = true
  data.dirty = true
  data.unk59 = true
  if item.item == Item.mFilledMap:
    MapItem.renderBiomePreviewMap(region.getDimension2(), data)
  0

proc deserialize(T: typedesc[ExplorationMapFunction], json: JsonValue, conditions: var seq[LootItemCondition]): LootItemFunction {.impl: "explorationmapfunction_deserialize".} =
  ExplorationMapFunction(conditions: move(conditions), destination: json["destination"].asString(""))

proc destruct(self: ExplorationMapFunction) {.impl: "explorationmapfunction_destruct".} =
  self.destination = ""
  LootItemFunction_destruct(self)

proc apply(self: ExplorationMapFunction, item: var ItemInstance, random: var Random, context: var LootTableContext) {.impl: "explorationmapfunction_applyV2".} =
  discard
