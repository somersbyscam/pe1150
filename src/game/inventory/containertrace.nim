import api

type ContainerEvent* = enum
  opened, replaced, closed, outsideMenu

var
  traceContainer*: proc (event: ContainerEvent, player: LocalPlayer,
                         manager: IContainerManager) {.nimcall, raises: [].}
  reported {.threadvar.}: bool

proc containerChanged*(player: Player, manager: IContainerManager) =
  if traceContainer == nil or not (player of LocalPlayer): return
  reported = false
  if player.containerManager != nil:
    let event = if manager == nil: closed else: replaced
    traceContainer(event, LocalPlayer(player), player.containerManager)
  if manager != nil:
    traceContainer(opened, LocalPlayer(player), manager)

proc checkContainerState*(player: LocalPlayer, showingMenu: bool) =
  if traceContainer == nil: return
  if showingMenu or player.containerManager == nil:
    reported = false
  elif not reported:
    reported = true
    traceContainer(outsideMenu, player, player.containerManager)

proc describeContainer*(event: ContainerEvent, player: LocalPlayer, manager: IContainerManager): string {.raises: [].} =
  result = "container " & $event
  if manager of ContainerManagerModel:
    let model = ContainerManagerModel(manager)
    result.add " type=" & $model.containerType & " id=" & $int32(model.containerId)
    if model of LevelContainerManagerModel:
      let level = LevelContainerManagerModel(model)
      if level.entityUniqueId.id != -1:
        result.add " entity=" & $level.entityUniqueId.id
      else:
        let p = level.blockPos
        result.add " block=" & $p.x & "," & $p.y & "," & $p.z
  elif manager of BaseContainerMenuManager:
    let menu = BaseContainerMenuManager(manager).menu
    if menu != nil:
      result.add " type=" & $menu.containerType & " id=" & $int32(menu.containerId)
  let client = player.clientInstance
  if client != nil and client.minecraftGame != nil and client.minecraftGame.screenStack != nil:
    let stack = client.minecraftGame.screenStack
    if stack.screens.len > 0 and stack.screens[^1] of ScreenView:
      let tree = ScreenView(stack.screens[^1]).visualTree
      if tree != nil and tree.rootControl != nil:
        result.add " screen=" & tree.rootControl.name
    elif stack.screens.len > 0 and stack.screens[^1] of InventoryScreen:
      result.add " screen=pocket_inventory"
    result.add " pendingPop=" & $stack.scheduledPopCount & " pendingPush=" & $stack.scheduledScreens.len
