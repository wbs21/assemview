# Third-Party Notices

AssemView is licensed under GPL-3.0-only. It also uses the following third-party components.

AssemView source: https://github.com/wbs21/assemview
GPL corresponding source: https://github.com/wbs21/assemview/blob/main/GPL-SOURCE-OFFER.md

## Open CASCADE Technology (OCCT) 8.0.2

- Project: https://dev.opencascade.org/
- License: LGPL-2.1-only with the Open CASCADE Exception 1.0
  (`LGPL-2.1-only WITH OCCT-exception-1.0`).
- License text: `third_party/occt/LGPL-2.1.txt` and
  `third_party/occt/OCCT_LGPL_EXCEPTION.txt`.
- AssemView builds OCCT from the unmodified OCCT 8.0.2 source tree with
  `scripts/build-occt-ios.sh`. Restore the source with
  `scripts/bootstrap-occt.sh`; generate a release source/relinking package with
  `scripts/package-compliance-sources.sh`.

## Three.js

- Project: https://threejs.org/
- License: MIT
- Copyright: 2010-2025 three.js authors
- License text: `third_party/three/LICENSE.txt`
- Bundled app notice: `ios/AssemView/Resources/THREE-LICENSE.txt`

## Build tooling

- Vite, TypeScript, XcodeGen and related npm packages are used at build time.
  Their licenses are available in their respective package metadata.
- Apple system frameworks (SwiftUI, WebKit, UIKit) are provided by iOS.
