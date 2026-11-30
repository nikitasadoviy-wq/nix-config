use std::io::{self, Write};

use base64::{engine::general_purpose::STANDARD, Engine as _};

const BASE64_CHUNK_SIZE: usize = 4096;
const ESC: &str = "\x1b";
const ST: &str = "\x1b\\";

/// Sends a PNG frame to a Kitty Graphics Protocol compatible terminal.
///
/// The image is transmitted directly and displayed at the current cursor position.
pub fn display_png(
    writer: &mut impl Write,
    png: &[u8],
    columns: u16,
    rows: u16,
    image_id: u32,
) -> io::Result<()> {
    let encoded = STANDARD.encode(png);
    let chunks: Vec<&str> = encoded
        .as_bytes()
        .chunks(BASE64_CHUNK_SIZE)
        .map(|chunk| std::str::from_utf8(chunk).expect("base64 is ASCII"))
        .collect();

    for (index, chunk) in chunks.iter().enumerate() {
        let more = index + 1 < chunks.len();
        if index == 0 {
            write!(
                writer,
                "{ESC}_Ga=T,f=100,t=d,i={image_id},c={columns},r={rows},m={};",
                u8::from(more)
            )?;
        } else {
            write!(writer, "{ESC}_Gm={};", u8::from(more))?;
        }

        writer.write_all(chunk.as_bytes())?;
        writer.write_all(ST.as_bytes())?;
    }

    writer.flush()
}

/// Deletes a previously displayed image by its Kitty image ID.
pub fn delete_image(writer: &mut impl Write, image_id: u32) -> io::Result<()> {
    write!(writer, "{ESC}_Ga=d,d=i,i={image_id}{ST}")?;
    writer.flush()
}
