# Hexven

A client-side Fabric project for Minecraft **1.21.11**.

## Development

- Minecraft: 1.21.11
- Java: 21
- Fabric Loader: 0.18.4
- Yarn mappings: 1.21.11+build.4
- Fabric API: 0.141.1+1.21.11
- Fabric Loom: 1.14-SNAPSHOT

## Build

With Gradle installed:

```bash
gradle clean build
```

The remapped mod JAR is produced in `build/libs/`.

GitHub Actions also builds the project on pushes to `main`, pull requests, and manual workflow dispatches. Download the JAR from the workflow run's **Artifacts** section.

## Source layout

- `src/client/java/client/hexven/HexvenClient.java` — client entrypoint
- `src/main/resources/fabric.mod.json` — Fabric metadata
- `.github/workflows/build.yml` — CI build workflow
