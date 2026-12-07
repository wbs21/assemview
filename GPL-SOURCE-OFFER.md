# GPL Corresponding Source

This page is the stable public index for the corresponding source code of every
distributed AssemView binary.

**Stable public URL:**  
https://github.com/wbs21/assemview/blob/main/GPL-SOURCE-OFFER.md

**Source repository:**  
https://github.com/wbs21/assemview

**Source releases:**  
https://github.com/wbs21/assemview/releases

App Store Connect, TestFlight notes, support pages, and binary distributions
should link to the stable public URL above rather than to an individual archive.

## Current build: 1.0.0 (202612070002)

| Item | Value |
| --- | --- |
| Build commit | `79df033` |
| App source | https://github.com/wbs21/assemview/archive/refs/tags/v1.0.0-build.202612070002.tar.gz |
| Source tag | https://github.com/wbs21/assemview/tree/v1.0.0-build.202612070002 |
| OCCT source | https://dev.opencascade.org/release/8.0.2 |
| OCCT archive SHA-256 | `ab834000f0b4c39979a1a0312179d03f43bd4477c40cb6e275b9cf0170552916` |
| Three.js source | `three@0.180.0` from `viewer/package-lock.json` |
| Combined source SHA-256 | `5d79d0a7f00a679b7e93319a31f5bc71cb0e7794343ceb08bc68a2d4647511f6` |

The app source archive includes the complete AssemView application, website,
build scripts, license notices, and compliance workflow. The exact OCCT 8.0.2
source archive is available from the Open CASCADE release page and is verified
by the SHA-256 above.

## Corresponding source per binary

Each distributed binary must have an immutable source reference: either a
Git tag containing the exact app source plus exact upstream dependency sources,
or a GitHub Release asset containing the combined source package. The recommended
release asset naming scheme is:

```text
Tag:   v<marketing-version>-build.<bundle-version>
Asset: AssemView-<marketing-version>-build.<bundle-version>-source.tar.gz
URL:   https://github.com/wbs21/assemview/releases/download/v<marketing-version>-build.<bundle-version>/AssemView-<marketing-version>-build.<bundle-version>-source.tar.gz
```

Example for AssemView 1.0.0 build 42:

```text
https://github.com/wbs21/assemview/releases/download/v1.0.0-build.42/AssemView-1.0.0-build.42-source.tar.gz
```

Do not overwrite a published source archive. Publish a new tag and asset for
every new binary build.

## Source package contents

Create the release archive with:

```bash
BUILD_NUMBER=<bundle-version> ./scripts/package-compliance-sources.sh
```

The archive includes:

- the complete GPL-3.0-only AssemView source used by the build;
- the English and Simplified Chinese static website source;
- the matching OCCT 8.0.2 source snapshot;
- OCCT LGPL-2.1 and Open CASCADE Exception 1.0 texts;
- Three.js source and license notices;
- build and relinking instructions;
- the repository `LICENSE`, `NOTICE`, and `THIRD-PARTY-NOTICES.md`.

Publish the archive and its SHA-256 checksum in the GitHub Release. Keep the
release public and available for as long as the corresponding binary is
distributed.

## Release checklist

1. Build the exact binary to be distributed.
2. Run `BUILD_NUMBER=<bundle-version> ./scripts/package-compliance-sources.sh`.
3. Create tag `v<marketing-version>-build.<bundle-version>` from the exact source commit used to build the binary.
4. Upload the source archive and `.sha256` file to the GitHub Release.
5. Verify that the stable page and the immutable release asset are publicly accessible without authentication.
6. Record the release URL in App Store Connect and the build records.
