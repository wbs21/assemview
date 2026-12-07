# Open-source compliance and relinking

AssemView application code is licensed under GPL-3.0-only. OCCT 8.0.2 is
distributed under LGPL-2.1-only with the Open CASCADE Exception 1.0 and is
statically linked into the iOS app. Three.js remains MIT-licensed.

## GPL source distribution

Stable public corresponding-source index:

https://github.com/wbs21/assemview/blob/main/GPL-SOURCE-OFFER.md

Every binary distribution of AssemView must be accompanied by the corresponding
GPL source: the exact application source, build scripts, third-party notices,
and the OCCT source used by that build. The source package produced below is the
preferred corresponding-source artifact. Each App Store build must be listed on
the stable source page with an immutable GitHub Release asset.

## App Store distribution

AssemView's copyright holders may distribute their own App Store binary under
separate terms, while publishing the project source under GPL-3.0-only.
External contributions must not be merged until the Contributor License
Agreement at https://github.com/wbs21/assemview/blob/main/CLA.md is signed. Do not rely on a DCO alone for this
dual-licensing model.

## Tracked materials

- `LICENSE`
- `NOTICE`
- `ios/AssemView/Resources/ASSEMVIEW-LICENSE.txt`
- `third_party/occt/LGPL-2.1.txt`
- `third_party/occt/OCCT_LGPL_EXCEPTION.txt`
- `third_party/occt/README.md`
- `third_party/three/LICENSE.txt`
- `THIRD-PARTY-NOTICES.md`
- `CLA.md`
- `GPL-SOURCE-OFFER.md`
- `ios/AssemView/Resources/OPEN-SOURCE-NOTICES.txt`

## Reproducing the OCCT source tree

The OCCT source snapshot is excluded from Git because of its size. Restore the
exact source version with:

```bash
./scripts/bootstrap-occt.sh
```

The script verifies the archive SHA-256 before extraction. A mirror can be
provided through `OCCT_SOURCE_URL`.

## Release source package

Before distributing a binary, create a corresponding source package:

```bash
BUILD_NUMBER=202612060001 ./scripts/package-compliance-sources.sh
```

The package under `.build/compliance/` contains:

- the complete GPL-3.0-only AssemView source and build scripts;
- the English and Simplified Chinese static website source;
- the OCCT 8.0.2 source snapshot used by the build;
- OCCT LGPL and exception texts;
- Three.js viewer source and lockfile;
- the repository `LICENSE` and third-party notices.

Upload the package to an immutable GitHub Release and list the release on the
stable source page above. Reference the stable source page in support materials
and App Store metadata. Keep the package available for at least as long as the
corresponding binary is distributed.

This document describes the project's compliance workflow and is not legal
advice; a final review should be performed before commercial distribution.
