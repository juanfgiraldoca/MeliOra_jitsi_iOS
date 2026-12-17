# Custom modifications inventory

Known custom areas in the copied source (not an exhaustive upstream diff because the laboratory has no Git metadata):

- Native SDK API: `jitsi/ios/sdk/src/JitsiMeetView.h/.m`, `ExternalAPI.h/.m`, `JitsiMeetViewDelegate.h`.
- React Native selector and state: `jitsi/react/features/mobile/meliora-camera/`, `react/features/toolbox/components/native/MeliOraCameraSourceMenu.tsx`, `ToggleCameraButton.ts`, `react/features/conference/components/native/TitleBar.tsx`, and associated media/tracks/external-api actions and reducers.
- BOSH option propagation/selection: `react/features/app/actions.native.ts`, `react/features/base/connection/actions.any.ts`.
- WebRTC source switching, frame gate, BFL producer, mute/unmute handling and ICE option: `jitsi/patches/react-native-webrtc+124.0.8.patch` (five files in react-native-webrtc).
- Giphy installed dependency patch: `jitsi/patches/@giphy+js-brand+2.2.2.patch`.
- Experimental host references: `jitsi/ios/app/src/BFLLabCameraAdapter.h/.m`, `LabCellularSignalingProxy.swift`, `LabNetworkDiagnostics.swift`, `AppDelegate.swift`, `ViewController.swift`.

Both patch files passed a reverse-apply check against the installed dependencies on 2026-12-16. That check does not prove that no further manual changes exist inside node_modules or Pods. A clean isolated dependency install and tree comparison remains necessary.
