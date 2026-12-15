const std = @import("std");
extern "c" fn _wfopen(path: [*:0]const u16, mode: [*:0]const u16) ?*anyopaque;

pub fn open(path: [*:0]const u8, comptime mode: [:0]const u8) ?*anyopaque {
    if (@import("builtin").os.tag != .windows) return fopen(path, mode);
    var wide: [1024]u16 = undefined;
    const text = std.mem.span(path);
    if (text.len >= wide.len) return null;
    const len = std.unicode.utf8ToUtf16Le(&wide, text) catch return null;
    wide[len] = 0;
    return _wfopen(wide[0..len :0], std.unicode.utf8ToUtf16LeStringLiteral(mode));
}

pub extern "c" fn fopen(path: [*:0]const u8, mode: [*:0]const u8) ?*anyopaque;
pub extern "c" fn fread(ptr: [*]u8, size: usize, nmemb: usize, stream: *anyopaque) usize;
pub extern "c" fn fwrite(ptr: [*]const u8, size: usize, nmemb: usize, stream: *anyopaque) usize;
pub extern "c" fn fclose(stream: *anyopaque) c_int;
