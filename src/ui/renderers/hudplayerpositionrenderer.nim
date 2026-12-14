import api

proc construct(self: HudPlayerPositionRenderer) {.impl: "hudplayerpositionrenderer_construct".} = discard

proc destruct(self: HudPlayerPositionRenderer) {.impl: "hudplayerpositionrenderer_destruct".} = discard

proc clone(self: HudPlayerPositionRenderer): UICustomRenderer {.impl: "hudplayerpositionrenderer_clone".} = newHudPlayerPositionRenderer()

proc render(self: HudPlayerPositionRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hudplayerpositionrenderer_render".} =
  let font = client.getFont()
  if self.isVisible(client):
    font.draw(HudPlayerPositionRenderer.getPlayerPositionString(client), 1.0'f32, 1.0'f32, Color.WHITE, false, nil, -1'i32)

proc isVisible(self: HudPlayerPositionRenderer, client: ClientInstance): bool {.impl: "hudplayerpositionrenderer_isVisible".} =
  if not client.getLevel().getLevelData().isEduLevel():
    return false
  let player = client.getLocalPlayer()
  if player == nil:
    return false
  let item = player.getCarriedItem()
  item.valid and item.item != nil and not item[].isNull() and item.item == Item.mFilledMap

proc getPlayerPositionString(T: typedesc[HudPlayerPositionRenderer], client: ClientInstance): string {.impl: "hudplayerpositionrenderer_getPlayerPositionString".} =
  let player = client.getLocalPlayer()
  if player == nil:
    return ""
  let position = player.getPos()
  let cell = initBlockPos(Vec3(x: position.x, y: player.aabb.min.y, z: position.z))
  I18n.get("map.position", @[$cell.x, $cell.y, $cell.z])
