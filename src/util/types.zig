const std = @import("std");

pub const Sha1 = struct {
    bytes: [20]u8,

    pub fn jsonParse(
        allocator: std.mem.Allocator,
        source: anytype,
        options: std.json.ParseOptions,
    ) std.json.ParseError(@TypeOf(source.*))!Sha1 {
        const hex_str = try std.json.innerParse([]const u8, allocator, source, options);

        if (hex_str.len != 40) return error.LengthMismatch;

        var out: [20]u8 = undefined;
        _ = std.fmt.hexToBytes(&out, hex_str) catch {
            return error.LengthMismatch;
        };

        return Sha1{ .bytes = out };
    }
};

pub const Download_Task_Min = struct {
    sha1: Sha1,
    size: u64,
    url: []const u8,
};
