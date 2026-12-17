# Cellular signaling and Wi-Fi BFL

The BFL camera uses local Wi-Fi. Internet signaling may fail when iOS selects that Wi-Fi as its default route. The laboratory proxy is jitsi/ios/app/src/LabCellularSignalingProxy.swift; the MeliOra host implementation is MeliOra/MeliOra/Consultation/MeliOraCellularSignalingProxy.swift in the separate MeliOra repository.

The experimental proxy listens on loopback, restricts CONNECT destinations to an explicitly selected Jitsi host and opens upstream connections with Network.framework requiredInterfaceType=.cellular. The host must wait for listener readiness before advertising PAC and enabling preferBosh. The SDK bundle contains BOSH preference propagation and transport selection; it does not start the proxy. NET-03B used meet.ffmuc.net. Separate configuration is needed for another host.

The WebRTC patch has an ICE Wi-Fi exclusion macro enabled in the laboratory source. HTTP CONNECT/BOSH logs prove signaling path only. They do not establish the selected ICE media interface. The proxy remains a host responsibility, independent of the BFL camera service. Neither a generic proxy nor APEX routing was created for this archive.
