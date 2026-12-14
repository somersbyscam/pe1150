import api
import game/blocks/blockstypes

proc construct(self: BeaconBlock, name: string, id: int32) {.impl: "beaconblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(0x10)))
  self.blockEntityType = BlockEntityType(0x15)
  self.renderLayer = BlockRenderLayer(9)
  discard Block_setLightBlock(self, Brightness(value: 0xe))

proc destruct(self: BeaconBlock) {.impl: "beaconblock_destruct".} =
  Block_destruct(self)

proc isInteractiveBlock(self: BeaconBlock): bool {.impl: "beaconblock_isInteractiveBlock".} =
  true

proc use(self: BeaconBlock, player: Player, pos: BlockPos): bool {.impl: "beaconblock_use".} =
  if not player.getLevel().isClientSide():
    let be = player.getRegion().getBlockEntity(pos)
    if be != nil and be.isType(BlockEntityType(0x15)):
      player.openBeacon(be.getPosition())
  true
