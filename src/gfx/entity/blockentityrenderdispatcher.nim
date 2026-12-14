import api

proc destroyRenderers(self: ref BlockEntityRenderDispatcher) =
  for i in countdown(self.renderers.len - 1, 0):
    let renderer = self.renderers.valAt(i)
    if renderer != nil:
      renderer.destruct()
  self.renderers.clear()

proc put(self: var BlockEntityRenderDispatcher, id: int32, renderer: BlockEntityRenderer) =
  let old = self.renderers.getOrDefault(id)
  self.renderers[id] = renderer
  if old != nil:
    old.destruct()

proc dispatch(renderer: BlockEntityRenderer, alpha: bool, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) =
  if alpha:
    renderer.renderAlpha(region, entity, pos, a3, a4, material, texture, a7)
  else:
    renderer.render(region, entity, pos, a3, a4, material, texture, a7)

proc construct(self: var BlockEntityRenderDispatcher, game: MinecraftGame, client: ClientInstance) {.impl: "blockentityrenderdispatcher_construct".} =
  self.font = nil
  self.minecraftGame = game
  self.clientInstance = client

proc createInstance(T: typedesc[BlockEntityRenderDispatcher], game: MinecraftGame, client: ClientInstance) {.impl: "blockentityrenderdispatcher_createInstance".} =
  let created = new(BlockEntityRenderDispatcher)
  created.font = nil
  created.minecraftGame = game
  created.clientInstance = client
  let old = BlockEntityRenderDispatcher.instance
  BlockEntityRenderDispatcher.instance = created
  if old != nil:
    destroyRenderers(old)

proc getInstance(T: typedesc[BlockEntityRenderDispatcher]): ptr BlockEntityRenderDispatcher {.impl: "blockentityrenderdispatcher_getInstance".} =
  let current = BlockEntityRenderDispatcher.instance
  if current == nil:
    return nil
  addr current[]

proc destroyInstance(T: typedesc[BlockEntityRenderDispatcher]) {.impl: "blockentityrenderdispatcher_destroyInstance".} =
  let old = BlockEntityRenderDispatcher.instance
  BlockEntityRenderDispatcher.instance = nil
  if old != nil:
    destroyRenderers(old)

proc prepare(self: var BlockEntityRenderDispatcher, font: Font) {.impl: "blockentityrenderdispatcher_prepare".} =
  self.font = font

proc init(self: var BlockEntityRenderDispatcher, geometry: GeometryGroup, textures: MceTextureGroup, font: Font, blockTessellator: BlockTessellator) {.impl: "blockentityrenderdispatcher_init".} =
  self.put(1, newChestRenderer(textures))
  self.put(2, newSignRenderer(textures, font))
  let spawner = MobSpawnerRenderer()
  construct(BaseEntityRenderer(spawner))
  self.put(3, spawner)
  self.put(4, newSkullBlockRenderer(textures))
  self.put(5, newEnchantingTableRenderer(textures))
  self.put(7, newItemFrameRenderer(textures))
  self.put(6, newPistonBlockEntityRenderer(textures))
  self.put(10, newBeaconRenderer(textures))
  self.put(8, newMovingBlockEntityRenderer(textures, blockTessellator))
  self.put(12, newChestRenderer(textures))
  self.put(13, newStructureBlockRenderer(textures, blockTessellator, self))
  self.put(9, newChalkboardRenderer(textures, font, geometry))
  self.put(14, newShulkerBoxRenderer(textures, geometry))
  self.put(11, newEndGatewayRenderer(textures))
  self.put(15, newCommandBlockRenderer(self))
  self.put(16, newBedRenderer(textures))

proc render(self: var BlockEntityRenderDispatcher, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: bool, a5: float32, material: MceMaterialPtr, texture: MceTexturePtr, a8: int32) {.impl: "blockentityrenderdispatcher_render".} =
  let renderer = self.renderers.getOrDefault(int32(entity.getRendererId()))
  if renderer != nil:
    dispatch(renderer, a4, region, entity, pos, a3, a5, material, texture, a8)

proc getRenderer(self: var BlockEntityRenderDispatcher, entity: BlockEntity): BlockEntityRenderer {.impl: "blockentityrenderdispatcher_getRenderer".} =
  self.renderers.getOrDefault(int32(entity.getRendererId()))

proc render(self: var BlockEntityRenderDispatcher, region: BlockSource, entity: BlockEntity, a2: uint8, a3: bool, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "blockentityrenderdispatcher_renderV2".} =
  if not (entity.getAABB().distanceToSqr(BlockEntityRenderDispatcher.playerPosition) >= 4096'f32):
    var blockPos: Vec3
    construct(blockPos, entity.getPosition())
    let offset = Vec3(
      x: blockPos.x - BlockEntityRenderDispatcher.playerPosition.x,
      y: blockPos.y - BlockEntityRenderDispatcher.playerPosition.y,
      z: blockPos.z - BlockEntityRenderDispatcher.playerPosition.z)
    let renderer = self.renderers.getOrDefault(int32(entity.getRendererId()))
    if renderer != nil:
      dispatch(renderer, a3, region, entity, offset, a2, a4, material, texture, a7)

proc getRenderer(self: var BlockEntityRenderDispatcher, id: BlockEntityRendererId): BlockEntityRenderer {.impl: "blockentityrenderdispatcher_getRendererV2".} =
  self.renderers.getOrDefault(int32(id))

proc getPlayerPosition(T: typedesc[BlockEntityRenderDispatcher]): Vec3 {.impl: "blockentityrenderdispatcher_getPlayerPosition".} =
  BlockEntityRenderDispatcher.playerPosition

proc setCameraTargetPos(T: typedesc[BlockEntityRenderDispatcher], pos: Vec3) {.impl: "blockentityrenderdispatcher_setCameraTargetPos".} =
  BlockEntityRenderDispatcher.playerPosition = pos

proc getMinecraftGame(self: var BlockEntityRenderDispatcher): MinecraftGame {.impl: "blockentityrenderdispatcher_getMinecraftGame".} =
  self.minecraftGame

proc getClientInstance(self: var BlockEntityRenderDispatcher): ClientInstance {.impl: "blockentityrenderdispatcher_getClientInstance".} =
  self.clientInstance

proc getFont(self: var BlockEntityRenderDispatcher): Font {.impl: "blockentityrenderdispatcher_getFont".} =
  self.font
