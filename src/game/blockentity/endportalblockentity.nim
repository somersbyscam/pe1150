import api

proc construct(self: EndPortalBlockEntity, pos: BlockPos) {.impl: "endportalblockentity_construct".} =
  construct(BlockEntity(self), betEndPortal, pos, "EndPortal")
  self.rendererId = BlockEntityRendererId(11)

proc destruct(self: EndPortalBlockEntity) {.impl: "endportalblockentity_destruct".} =
  BlockEntity_destruct(self)
