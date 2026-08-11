# Hacker Tycoon

Hacker Tycoon is a neon cyberpunk idle game for Roblox. Players build a server rig, generate Bits, unlock stronger cores, and progress through a shared Mainframe city.

The project is built in Luau with a Rojo-compatible source tree. World geometry, effects, services, and player interfaces are created at runtime, which keeps the experience reproducible from source without relying on manually placed Studio assets.

## Engineering highlights

- Server-authoritative economy, purchases, progression, and world state
- DataStore persistence with protected calls and graceful Studio fallback
- Modular service architecture across economy, maps, audio, progression, ambient systems, and endgame loops
- Runtime-generated plots, districts, buildings, effects, interfaces, and environmental activity
- Remote-event boundaries for client presentation while the server retains game-state authority
- Throttled heartbeat loops and isolated service failures to keep ambient systems resilient

## Source layout

```text
src/
  ReplicatedStorage/HackerTycoon/       Shared configuration and utilities
  ServerScriptService/HackerTycoon/     Server-owned systems and world builders
  StarterPlayer/StarterPlayerScripts/   Client presentation and interface scripts
```

`default.project.json` maps the source tree for Rojo.

## Local workflow

1. Install Rojo and open a Roblox Studio place.
2. Start the Rojo server from this directory.
3. Connect the Studio Rojo plugin to the project.
4. Run a multiplayer test and verify purchases, persistence fallbacks, and server-owned progression.

DataStore-backed features require a published experience with Studio API access enabled. Without that access, persistence services warn and fall back safely so local gameplay can still be tested.

## Architecture

The game separates shared configuration, server authority, and client presentation. Economy mutations are performed by server services. Persistent stores are acquired lazily and wrapped in protected calls. World builders generate deterministic structures, while ambient services own their models and update them on bounded loops.

This repository contains the editable source of truth for the experience.

