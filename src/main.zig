const ff = @import("ff");

const Architecture = @import("8x8/Architecture.zig").Architecture;
const Checked = @import("8x8/Checked.zig").Checked;
const Dashes = @import("8x8/Dashes.zig").Dashes;
const Dither = @import("8x8/Dither.zig").Dither;
const Dots = @import("8x8/Dots.zig").Dots;
const Grid = @import("8x8/Grid.zig").Grid;
const Lines = @import("8x8/Lines.zig").Lines;
const Nature = @import("8x8/Nature.zig").Nature;
const Other = @import("8x8/Other.zig").Other;
const Radial = @import("8x8/Radial.zig").Radial;
const Rectilinear = @import("8x8/Rectilinear.zig").Rectilinear;
const Round = @import("8x8/Round.zig").Round;
const Symbols = @import("8x8/Symbols.zig").Symbols;
const Waves = @import("8x8/Waves.zig").Waves;
const Woven = @import("8x8/Woven.zig").Woven;

const draw = ff.draw;

var buf: [1735]u8 = undefined;
var fff: ff.Font = undefined;
var btn: ff.Buttons = undefined;
var pre: ff.Buttons = undefined;
var pad: ff.Pad = undefined;
var old: ff.Pad = undefined;
var pal: ff.Palette = .{
    .black = 0x000000,
    .gray = 0x292929,
    .white = 0xffffff,
    .orange = 0xf7a41d,
};

pub export fn boot() void {
    app.boot();
}

pub export fn update() void {
    app.update();
}

pub export fn render() void {
    app.render();
}

const App = struct {
    const defaults = struct {
        const gallery: Gallery = .Nature;
        const number: i32 = 16;
        const palette: Palette = .ObraDinnIBM8503;
        const sprite = Gallery.sprite(gallery, number);
    };

    gallery: Gallery = defaults.gallery,
    palette: Palette = defaults.palette,
    number: i32 = defaults.number,

    color: ff.Color = .white,

    sprite: [8]u8 = defaults.sprite,
    tile: [4 + 8 * 4]u8 = makeTile(defaults.sprite, true),
    dirty: bool = true,
    idle_frames: u6 = 0,

    fn boot(self: *App) void {
        fff = ff.loadFile("font", buf[0..]);

        pal.set();
        self.setPalette();
        self.clean();
    }

    fn update(self: *App) void {
        const me = ff.getMe();

        btn = ff.readButtons(me);
        pad = ff.readPad(me).?;

        if (pad.y < -50 and old.y > -50) self.prevGallery();

        if (pad.y > 50 and old.y < 50) self.nextGallery();

        if (pad.x < -50 and old.x > -50) self.prevPattern();

        if (pad.x > 50 and old.x < 50) self.nextPattern();

        if (btn.n and !pre.n) self.nextPalette();

        if (btn.s and !pre.s) {
            self.color = if (self.color == .white) .black else .white;
            self.dirty = true;
        }

        if (btn.e != pre.e) self.dirty = true;

        pre = btn;
        old = pad;

        if (self.dirty) self.clean();
    }

    fn clean(self: *App) void {
        self.sprite = self.gallery.sprite(self.number);
        self.tile = makeTile(self.sprite, self.color == .white);
    }

    fn render(self: *App) void {
        if (!self.dirty) {
            self.idle_frames +|= 1;

            if (self.idle_frames < 60) return;
        }

        self.idle_frames = 0;
        self.dirty = false;

        ff.clearScreen(if (self.color == .white) .black else .white);

        ff.drawSubTile(
            .{
                .raw = &self.tile,
                .point = .{},
                .size = .new(8, 8),
            },
            .{},
            .new(ff.width, ff.height),
        );

        if (!btn.e) {
            zoom(self.gallery, self.color, self.sprite);
        }
    }

    fn nextPalette(self: *App) void {
        self.palette = self.palette.next();

        self.setPalette();
    }

    fn setPalette(self: *App) void {
        const p = self.palette.colors();

        ff.setColorHex(.black, p[0]);
        ff.setColorHex(.white, p[1]);

        self.dirty = true;
    }

    fn prevGallery(self: *App) void {
        self.gallery = self.gallery.prev();
        self.dirty = true;
    }

    fn nextGallery(self: *App) void {
        self.gallery = self.gallery.next();
        self.dirty = true;
    }

    fn prevPattern(self: *App) void {
        self.number -|= 1;
        self.dirty = true;
    }

    fn nextPattern(self: *App) void {
        self.number += 1;
        self.dirty = true;
    }

    fn zoom(g: Gallery, c: ff.Color, sprite: [8]u8) void {
        const s = ff.Style{
            .fill_color = c,
            .stroke_color = if (c == .white) .black else .white,
            .stroke_width = 1,
        };

        for (0.., sprite) |r, u| {
            const y: i32 = @intCast(r * 20);

            if (u & 0b00000001 != 0) ff.draw.rect(40 + 7 * 20, y, 19, 19, s);

            if (u & 0b00000010 != 0) ff.draw.rect(40 + 6 * 20, y, 19, 19, s);

            if (u & 0b00000100 != 0) ff.draw.rect(40 + 5 * 20, y, 19, 19, s);

            if (u & 0b00001000 != 0) ff.draw.rect(40 + 4 * 20, y, 19, 19, s);

            if (u & 0b00010000 != 0) ff.draw.rect(40 + 3 * 20, y, 19, 19, s);

            if (u & 0b00100000 != 0) ff.draw.rect(40 + 2 * 20, y, 19, 19, s);

            if (u & 0b01000000 != 0) ff.draw.rect(40 + 1 * 20, y, 19, 19, s);

            if (u & 0b10000000 != 0) ff.draw.rect(40 + 0 * 20, y, 19, 19, s);
        }

        const tn = @tagName(g);
        const pt = ff.Point.new(10, 10);

        ff.draw.rect(8, 3, @intCast(3 + tn.len * 6), 12, .{ .fill_color = .black });

        ff.draw.Text(tn, fff, pt, .white);
    }
};

var app = App{};

const Gallery = enum {
    Architecture,
    Checked,
    Dashes,
    Dither,
    Dots,
    Grid,
    Lines,
    Nature,
    Other,
    Radial,
    Rectilinear,
    Round,
    Symbols,
    Waves,
    Woven,

    fn wrapIndex(value: i32, count: i32) i32 {
        var r = @mod(value, count);

        if (r < 0) r += count;

        return r;
    }

    fn sprite(self: Gallery, number: i32) [8]u8 {
        const idx: u8 = @intCast(switch (self) {
            .Dither => wrapIndex(number, Dither.Count),
            .Dots => wrapIndex(number, Dots.Count),
            .Dashes => wrapIndex(number, Dashes.Count),
            .Lines => wrapIndex(number, Lines.Count),
            .Waves => wrapIndex(number, Waves.Count),
            .Grid => wrapIndex(number, Grid.Count),
            .Checked => wrapIndex(number, Checked.Count),
            .Rectilinear => wrapIndex(number, Rectilinear.Count),
            .Radial => wrapIndex(number, Radial.Count),
            .Round => wrapIndex(number, Round.Count),
            .Woven => wrapIndex(number, Woven.Count),
            .Architecture => wrapIndex(number, Architecture.Count),
            .Nature => wrapIndex(number, Nature.Count),
            .Symbols => wrapIndex(number, Symbols.Count),
            .Other => wrapIndex(number, Other.Count),
        });

        return switch (self) {
            .Dither => Dither.sprite(@fromBackingInt(idx)),
            .Dots => Dots.sprite(@fromBackingInt(idx)),
            .Dashes => Dashes.sprite(@fromBackingInt(idx)),
            .Lines => Lines.sprite(@fromBackingInt(idx)),
            .Waves => Waves.sprite(@fromBackingInt(idx)),
            .Grid => Grid.sprite(@fromBackingInt(idx)),
            .Checked => Checked.sprite(@fromBackingInt(idx)),
            .Rectilinear => Rectilinear.sprite(@fromBackingInt(idx)),
            .Radial => Radial.sprite(@fromBackingInt(idx)),
            .Round => Round.sprite(@fromBackingInt(idx)),
            .Woven => Woven.sprite(@fromBackingInt(idx)),
            .Architecture => Architecture.sprite(@fromBackingInt(idx)),
            .Nature => Nature.sprite(@fromBackingInt(idx)),
            .Symbols => Symbols.sprite(@fromBackingInt(idx)),
            .Other => Other.sprite(@fromBackingInt(idx)),
        };
    }

    fn prev(self: Gallery) Gallery {
        return switch (self) {
            .Dither => .Other,
            .Dots => .Dither,
            .Dashes => .Dots,
            .Lines => .Dashes,
            .Waves => .Lines,
            .Grid => .Waves,
            .Checked => .Grid,
            .Rectilinear => .Checked,
            .Radial => .Rectilinear,
            .Round => .Radial,
            .Woven => .Round,
            .Architecture => .Woven,
            .Nature => .Architecture,
            .Symbols => .Nature,
            .Other => .Symbols,
        };
    }

    fn next(self: Gallery) Gallery {
        return switch (self) {
            .Dither => .Dots,
            .Dots => .Dashes,
            .Dashes => .Lines,
            .Lines => .Waves,
            .Waves => .Grid,
            .Grid => .Checked,
            .Checked => .Rectilinear,
            .Rectilinear => .Radial,
            .Radial => .Round,
            .Round => .Woven,
            .Woven => .Architecture,
            .Architecture => .Nature,
            .Nature => .Symbols,
            .Symbols => .Other,
            .Other => .Dither,
        };
    }
};

const Palette = enum {
    OneBitMonitorGlow, // https://lospec.com/palette-list/1bit-monitor-glow
    ObraDinnIBM8503, // https://lospec.com/palette-list/obra-dinn-ibm-8503
    MacPaint, // https://lospec.com/palette-list/mac-paint
    Note2C, // https://lospec.com/palette-list/note-2c
    IBM51, // https://lospec.com/palette-list/ibm-51
    DesertSunset, // https://lospec.com/palette-list/desert-sunset

    fn colors(self: Palette) [2]u32 {
        return switch (self) {
            .OneBitMonitorGlow => .{ 0xf0f6f0, 0x222323 },
            .ObraDinnIBM8503 => .{ 0xebe5ce, 0x2e3037 },
            .MacPaint => .{ 0x8bc8fe, 0x051b2c },
            .Note2C => .{ 0xedf2e2, 0x222a3d },
            .IBM51 => .{ 0xd3c9a1, 0x323c39 },
            .DesertSunset => .{ 0xffc787, 0x0b0012 },
        };
    }

    fn next(self: Palette) Palette {
        return switch (self) {
            .OneBitMonitorGlow => .ObraDinnIBM8503,
            .ObraDinnIBM8503 => .MacPaint,
            .MacPaint => .Note2C,
            .Note2C => .IBM51,
            .IBM51 => .DesertSunset,
            .DesertSunset => .OneBitMonitorGlow,
        };
    }
};

fn makeTile(sprite: [8]u8, invert: bool) [4 + 8 * 4]u8 {
    const pairs = [4]u8{ 0xCC, 0xC0, 0x0C, 0x00 };

    var tile = [4]u8{ 0x22, 8, 0, 0xFF } ++ @as([32]u8, @splat(0));

    inline for (0..8) |row| {
        const bits: u8 = if (invert) ~sprite[row] else sprite[row];

        inline for (0..4) |i| {
            const pair = (bits >> @as(u3, @intCast(6 - i * 2))) & 3;

            tile[4 + row * 4 + i] = pairs[@intCast(pair)];
        }
    }

    return tile;
}
