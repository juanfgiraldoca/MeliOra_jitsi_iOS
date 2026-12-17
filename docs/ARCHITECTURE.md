# Architecture at archive time

`jitsi/` is the complete laboratory source snapshot excluding installed dependencies, generated builds, personal state, private-key test fixtures and the BFL vendor framework. It is not a Git checkout of upstream.

The customized Jitsi SDK owns React Native UI, native ExternalAPI/JitsiMeetView, WebRTC source switching and BFL frame injection. The host owns the BFL SDK, camera lifecycle, frame consumer, and cellular signaling proxy. The SDK public Objective-C entry points are `offerBFLImage:` and `setBFLVideoEnabled:completion:`. The camera selector uses the original Jitsi title-bar control and a native bottom sheet.

The host's proxy is separate from WebRTC ICE. A successful HTTP CONNECT or BOSH session does not prove which interface carries ICE media. See `CELLULAR_CONNECTIVITY.md`.
