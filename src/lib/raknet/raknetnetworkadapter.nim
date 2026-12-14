import api

proc construct(self: var RakNetNetworkAdapter) {.impl: "raknetnetworkadapter_construct".} =
  for i in 0 ..< 21:
    construct(self.addresses[i])
  self.interfaceIndex = -1
  self.isDisabled = false
  self.attributeFlags = 0

proc getNumberOfAddresses(self: var RakNetNetworkAdapter): int32 {.impl: "raknetnetworkadapter_getNumberOfAddresses".} =
  for i in 0 ..< 21:
    let a = self.addresses[i]
    if rakAddrU16(a, 2) == 0:
      var same = false
      if rakAddrU16(a, 0) == 10:
        same = true
        for k in 8 ..< 24:
          if a.address[k] != 0:
            same = false
            break
      elif rakAddrU16(a, 0) == 2:
        same = rakAddrU32(a, 4) == 0
      if same:
        return int32(i)
  21
