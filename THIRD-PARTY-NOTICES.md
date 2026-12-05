# Third-Party Notices

AssemView is MIT-licensed. It also uses the following third-party components.

## Open CASCADE Technology (OCCT) 8.0.2

- Project: https://dev.opencascade.org/
- License: GNU Lesser General Public License version 2.1, with the OCCT
  exception.
- License text: `OCCT-8_0_2/LICENSE_LGPL_21.txt` in the source tree.
- AssemView builds OCCT from the unmodified OCCT 8.0.2 source tree with
  `scripts/build-occt-ios.sh`. The OCCT source, build scripts, and the rest of
  the AssemView source are available in this repository so users can rebuild
  and relink the application.

## Three.js

- Project: https://threejs.org/
- License: MIT
- Copyright: Three.js authors.

## Build tooling

- Vite, TypeScript, XcodeGen and related npm packages are used at build time.
  Their licenses are available in their respective package metadata.
- Apple system frameworks (SwiftUI, WebKit, UIKit) are provided by iOS.
