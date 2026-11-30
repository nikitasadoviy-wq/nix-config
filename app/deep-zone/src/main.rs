use std::{
    io::{self, Cursor, Write},
    time::{Duration, Instant},
};

use anyhow::Result;
use crossterm::{
    cursor::{Hide, MoveTo, Show},
    event::{self, Event, KeyCode, KeyEventKind},
    execute,
    terminal::{
        Clear, ClearType, EnterAlternateScreen, LeaveAlternateScreen, disable_raw_mode,
        enable_raw_mode,
    },
};
use deepzone_core::{Tile, World};
use image::{ImageBuffer, ImageFormat, Rgba, RgbaImage};

const TILE_PIXELS: u32 = 12;
const FRAME_INTERVAL: Duration = Duration::from_millis(100);
const TERMINAL_COLUMNS: u16 = 60;
const TERMINAL_ROWS: u16 = 22;
const IMAGE_ID: u32 = 1;

fn main() -> Result<()> {
    let vulkan = deepzone_vulkan::VulkanContext::new()?;
    eprintln!("Vulkan device: {}", vulkan.device_name());

    enable_raw_mode()?;
    let mut stdout = io::stdout();
    execute!(stdout, EnterAlternateScreen, Hide, Clear(ClearType::All))?;

    let result = run_game(&mut stdout);

    let _ = deepzone_terminal::delete_image(&mut stdout, IMAGE_ID);
    let _ = execute!(stdout, Show, LeaveAlternateScreen);
    let _ = disable_raw_mode();

    result
}

fn run_game(stdout: &mut impl Write) -> Result<()> {
    let mut world = World::demo();
    let mut last_frame = Instant::now() - FRAME_INTERVAL;

    loop {
        if event::poll(Duration::from_millis(16))? {
            if let Event::Key(key) = event::read()? {
                if key.kind != KeyEventKind::Press {
                    continue;
                }

                match key.code {
                    KeyCode::Esc | KeyCode::Char('q') | KeyCode::Char('Q') => break,
                    KeyCode::Char('w') | KeyCode::Up => world.move_player(0, -1),
                    KeyCode::Char('s') | KeyCode::Down => world.move_player(0, 1),
                    KeyCode::Char('a') | KeyCode::Left => world.move_player(-1, 0),
                    KeyCode::Char('d') | KeyCode::Right => world.move_player(1, 0),
                    _ => {}
                }
            }
        }

        if last_frame.elapsed() >= FRAME_INTERVAL {
            let frame = render_world(&world);
            let mut png = Cursor::new(Vec::new());
            image::DynamicImage::ImageRgba8(frame).write_to(&mut png, ImageFormat::Png)?;
            execute!(stdout, MoveTo(0, 0))?;
            deepzone_terminal::display_png(
                stdout,
                png.get_ref(),
                TERMINAL_COLUMNS,
                TERMINAL_ROWS,
                IMAGE_ID,
            )?;
            stdout.flush()?;
            last_frame = Instant::now();
        }
    }

    Ok(())
}

fn render_world(world: &World) -> RgbaImage {
    let width = world.width() as u32 * TILE_PIXELS;
    let height = world.height() as u32 * TILE_PIXELS;
    let mut frame = ImageBuffer::from_pixel(width, height, Rgba([8, 12, 18, 255]));

    for y in 0..world.height() {
        for x in 0..world.width() {
            let color = match world.tile_at(x, y).unwrap_or(Tile::Wall) {
                Tile::Wall => Rgba([38, 48, 58, 255]),
                Tile::Floor => Rgba([17, 25, 32, 255]),
            };
            let px = x as u32 * TILE_PIXELS;
            let py = y as u32 * TILE_PIXELS;
            fill_rect(&mut frame, px, py, TILE_PIXELS, TILE_PIXELS, color);

            if color[0] > 30 {
                fill_rect(
                    &mut frame,
                    px + 1,
                    py + 1,
                    TILE_PIXELS - 2,
                    TILE_PIXELS - 2,
                    Rgba([29, 37, 46, 255]),
                );
            } else {
                fill_rect(
                    &mut frame,
                    px + 1,
                    py + 1,
                    TILE_PIXELS - 2,
                    TILE_PIXELS - 2,
                    Rgba([20, 29, 36, 255]),
                );
            }
        }
    }

    let player = world.player();
    let px = player.x as u32 * TILE_PIXELS;
    let py = player.y as u32 * TILE_PIXELS;
    fill_rect(&mut frame, px + 2, py + 1, 8, 10, Rgba([4, 10, 14, 255]));
    fill_rect(&mut frame, px + 3, py + 2, 6, 8, Rgba([75, 205, 190, 255]));
    fill_rect(&mut frame, px + 4, py + 3, 4, 3, Rgba([205, 230, 220, 255]));
    fill_rect(&mut frame, px + 4, py + 7, 4, 2, Rgba([38, 105, 105, 255]));

    frame
}

fn fill_rect(
    image: &mut RgbaImage,
    x: u32,
    y: u32,
    width: u32,
    height: u32,
    color: Rgba<u8>,
) {
    for py in y..(y + height).min(image.height()) {
        for px in x..(x + width).min(image.width()) {
            image.put_pixel(px, py, color);
        }
    }
}
