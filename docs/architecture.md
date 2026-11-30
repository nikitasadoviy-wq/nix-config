# Architecture

## Runtime flow

```text
Game Core
  ├── World state
  ├── Player state
  └── Simulation rules
       |
       v
Renderer
  ├── Vulkan device and queue
  ├── Offscreen color target (next milestone)
  └── Frame readback (next milestone)
       |
       v
Terminal Backend
  └── Kitty Graphics Protocol
       |
       v
Ghostty
```

## Boundaries

- `deepzone-core` must not depend on terminal or graphics APIs.
- `deepzone-vulkan` owns Vulkan initialization and GPU resources.
- `deepzone-terminal` owns terminal-specific image transport.
- The executable coordinates input, simulation and rendering.

## Rendering milestones

1. Initialize Vulkan and select a graphics-capable physical device.
2. Create an offscreen RGBA image and its device memory.
3. Render sprites and tile layers into the offscreen image.
4. Copy the image into a host-visible staging buffer.
5. Encode the frame as PNG and transmit it through Kitty Graphics Protocol.
6. Reuse GPU resources and image IDs to reduce per-frame overhead.

The initial prototype deliberately keeps the CPU-generated frame as a temporary test pattern. It is not presented as Vulkan rendering.
