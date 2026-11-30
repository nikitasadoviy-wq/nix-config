#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Tile {
    Wall,
    Floor,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Position {
    pub x: usize,
    pub y: usize,
}

#[derive(Debug, Clone)]
pub struct World {
    width: usize,
    height: usize,
    tiles: Vec<Tile>,
    player: Position,
}

impl World {
    pub fn demo() -> Self {
        let width = 40;
        let height = 22;
        let mut world = Self {
            width,
            height,
            tiles: vec![Tile::Floor; width * height],
            player: Position { x: 4, y: 4 },
        };

        for x in 0..width {
            world.set_tile(x, 0, Tile::Wall);
            world.set_tile(x, height - 1, Tile::Wall);
        }
        for y in 0..height {
            world.set_tile(0, y, Tile::Wall);
            world.set_tile(width - 1, y, Tile::Wall);
        }

        for x in 8..29 {
            world.set_tile(x, 7, Tile::Wall);
        }
        for y in 7..17 {
            world.set_tile(20, y, Tile::Wall);
        }
        for x in 27..36 {
            world.set_tile(x, 15, Tile::Wall);
        }

        world
    }

    pub fn width(&self) -> usize {
        self.width
    }

    pub fn height(&self) -> usize {
        self.height
    }

    pub fn player(&self) -> Position {
        self.player
    }

    pub fn tile_at(&self, x: usize, y: usize) -> Option<Tile> {
        if x >= self.width || y >= self.height {
            return None;
        }
        Some(self.tiles[y * self.width + x])
    }

    pub fn move_player(&mut self, dx: isize, dy: isize) -> bool {
        let next_x = self.player.x as isize + dx;
        let next_y = self.player.y as isize + dy;

        if next_x < 0 || next_y < 0 {
            return false;
        }

        let (next_x, next_y) = (next_x as usize, next_y as usize);
        if self.tile_at(next_x, next_y) != Some(Tile::Floor) {
            return false;
        }

        self.player = Position {
            x: next_x,
            y: next_y,
        };
        true
    }

    fn set_tile(&mut self, x: usize, y: usize, tile: Tile) {
        self.tiles[y * self.width + x] = tile;
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn player_moves_on_floor() {
        let mut world = World::demo();
        assert!(world.move_player(1, 0));
        assert_eq!(world.player(), Position { x: 5, y: 4 });
    }

    #[test]
    fn player_cannot_walk_through_walls() {
        let mut world = World::demo();
        world.player = Position { x: 7, y: 7 };
        assert!(!world.move_player(1, 0));
        assert_eq!(world.player(), Position { x: 7, y: 7 });
    }
}
