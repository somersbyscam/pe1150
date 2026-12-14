import api

proc construct(self: var SocialGameConnectionInfo, address: RakSystemAddress, thirdParty: ThirdPartyInfo) {.impl: "socialgameconnectioninfo_construct".} =
  self.connectionType = int16(int(address.getIPVersion() == 6) + 1)
  self.hostIp = $cast[cstring](address.toString(false, '|'))
  self.port = int32(address.getPort() and 0xffff'u16)
  self.unkc = ""
  self.thirdParty = thirdParty
