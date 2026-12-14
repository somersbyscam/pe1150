import api

proc getHost(self: LocalConnectivitySystem): LocalConnector {.impl: "localconnectivitysystem_getHost".} =
  self.host

proc addHost(self: var LocalConnectivitySystem, connector: LocalConnector) {.impl: "localconnectivitysystem_addHost".} =
  self.host = connector

proc removeHost(self: var LocalConnectivitySystem, connector: LocalConnector) {.impl: "localconnectivitysystem_removeHost".} =
  if self.host == connector:
    self.host = nil
