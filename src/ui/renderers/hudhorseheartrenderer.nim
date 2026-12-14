import api
import gfx/entity/gfxentitytypes
import gfx/render/gfxrendertypes

proc construct(self: HudHorseHeartRenderer) {.impl: "hudhorseheartrenderer_construct".} = discard

proc destruct(self: HudHorseHeartRenderer) {.impl: "hudhorseheartrenderer_destruct".} = discard

proc clone(self: HudHorseHeartRenderer): UICustomRenderer {.impl: "hudhorseheartrenderer_clone".} = newHudHorseHeartRenderer()

proc render(self: HudHorseHeartRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hudhorseheartrenderer_render".} =
  let now = getTimeS()
  let renderer = ScreenRenderer.singleton()
  var texture = newMceTexturePtr(client.getTextures(), ResourceLocation(path: "textures/gui/icons"), false)
  let player = client.getLocalPlayer()
  let ride = player.ride
  if ride != nil and (EntityClassTree.isTypeInstanceOf(EntityType(ride.getEntityTypeId()), EntityType(0x205300)) or
      EntityClassTree.isTypeInstanceOf(EntityType(player.ride.getEntityTypeId()), EntityType(0x130c)) or
      EntityClassTree.isTypeInstanceOf(EntityType(player.ride.getEntityTypeId()), EntityType(0x131d))):
    let mount = Mob(player.ride)
    let invulnerable = mount.invulnerableTime
    let health = mount.getHealth()
    let ticks = ftoi(now * 20.0)
    let lastHealth = mount.unkcf4
    var random = seededRandom(cast[uint32](ticks *% 0x4c627'i32))
    let maxHealth = cvttss2si32(mount.getAttribute(SharedAttributes.HEALTH).getMaxValue())
    var regenIndex = -1'i32
    if mount.hasEffect(MobEffect.REGENERATION):
      regenIndex = ticks mod int32(float64(maxHealth +% 5))
    var u = 0x10'i32
    var v = 0x2d'i32
    if not mount.hasEffect(MobEffect.POISON):
      let withered = mount.hasEffect(MobEffect.WITHER)
      v = if withered: 0x2d'i32 else: 9'i32
      u = if withered: 0x34'i32 else: 0x10'i32
    var offset: int32
    if client.getOptions().getUIProfile() != 0:
      offset = 0
      if not player.isCreative():
        offset = if player.isUnderLiquid(MaterialType(5)): 0x14'i32 else: 10'i32
    else:
      offset = 0x10
      if not player.isCreative():
        offset = if player.isUnderLiquid(MaterialType(5)): -10'i32 else: 0'i32
    var area = initRectangleArea()
    if maxHealth >= 2:
      var count = maxHealth div 2
      let flash = invulnerable > 9 and (invulnerable div 3) mod 2 == 1
      let container = int32(ord(flash)) * 9 + 0x10
      var threshold = count * 2 - 1
      while true:
        let rowsExact = float32(count) * cast[float32](0x3dcccccd'u32)
        var rows = cvttss2si32(rowsExact)
        if zfNe(float32(rows), rowsExact):
          rows = rows + 1
        let index = count - 1
        let direction = if client.getOptions().getUIProfile() == 0: -1'i32 else: 1'i32
        let originX = cvttss2si32(owner.getPosition().x)
        let originY = cvttss2si32(owner.getPosition().y)
        let x = originX -% (index mod 10) * 8 -% 8
        var y = (rows * 10 - 10) * direction + offset +% originY
        if health <= 4:
          y = y +% int32(random.genrand_int32() and 1'u32) -% 1
        if index == regenIndex:
          y = y +% 2
        renderer[].blit(texture, x, y, container, 0'i32, 9'i32, 9'i32, 0'i32, 0'i32, nil)
        if flash:
          if threshold < lastHealth:
            renderer[].blit(texture, x, y, u + 0x5a, v, 9'i32, 9'i32, 0'i32, 0'i32, nil)
          elif lastHealth == threshold:
            renderer[].blit(texture, x, y, u + 0x63, v, 9'i32, 9'i32, 0'i32, 0'i32, nil)
        if threshold < health:
          renderer[].blit(texture, x, y, u or 0x48, v, 9'i32, 9'i32, 0'i32, 0'i32, nil)
        elif health == threshold:
          renderer[].blit(texture, x, y, u + 0x51, v, 9'i32, 9'i32, 0'i32, 0'i32, nil)
        area = area.unionRects(initRectangleArea(float32(x), float32(y), float32(x +% 9), float32(y +% 9), true))
        threshold = threshold - 2
        count = index
        if index <= 0:
          break
    renderAabb = area
  destruct(texture)
