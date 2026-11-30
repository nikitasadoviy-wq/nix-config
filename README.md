# Plombir: Deep Zone

A real-time 2D terminal roguelike built with Rust.

The primary target is **Ghostty** with the **Kitty Graphics Protocol**. The game is designed around permanent progression between procedurally generated expeditions: the operator returns to a shelter, improves their equipment, and ventures into the Deep Zone again.

## Technology

- Rust 2024 workspace
- Vulkan through `ash` for the GPU backend
- Kitty Graphics Protocol for displaying raster frames inside a terminal
- Crossterm for keyboard input and terminal control
- PNG frame transport for the initial terminal-output prototype

## Current foundation

The first vertical slice contains:

- a small grid-based world and player movement;
- keyboard controls (WASD or arrow keys);
- a terminal graphics output module using Kitty Graphics Protocol;
- Vulkan loader, instance, physical-device and graphics-queue initialization;
- a workspace split between game logic, terminal output, Vulkan and the executable.

**Rendering status:** Vulkan is initialized and the graphics-device selection is in place. The first prototype currently draws its test frame on the CPU and sends it to the terminal as PNG. The next renderer milestone is to replace that temporary frame generator with Vulkan offscreen rendering and GPU readback.

## Run

Use Ghostty with Kitty Graphics Protocol support and a working Vulkan driver/loader.

```sh
cargo run -p deep-zone
```

Controls:

- `W`, `A`, `S`, `D` or arrow keys — move
- `Q` or `Esc` — quit

Cargo is only needed to build and develop the game. Players will receive prebuilt Windows and Linux binaries in releases.

## Workspace

```text
app/deep-zone/           Executable and initial game loop
crates/deepzone-core/    World model and game rules
crates/deepzone-terminal/Kitty Graphics Protocol output
crates/deepzone-vulkan/  Vulkan instance and device bootstrap
assets/                  Game art, textures and audio
data/                    Static game definitions
docs/                    Architecture notes
```

## Platform direction

- Windows: Ghostty for Windows + Vulkan-capable graphics driver
- Linux: Ghostty + Vulkan-capable graphics driver

The terminal backend is kept separate from the game core so other terminal output backends can be added later.
