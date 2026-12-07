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

## Corresponding source per binary

Each distributed binary must have an immutable GitHub Release asset containing
the exact corresponding source for that build. Use the following naming scheme:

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
