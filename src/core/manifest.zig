const std = @import("std");

pub fn getManifest(allocator: std.mem.Allocator) !void {
    const uri = try std.Uri.parse("https://piston-meta.mojang.com/mc/game/version_manifest.json");

    var client = std.http.Client{ .allocator = allocator };
    defer client.deinit();

    var body_writer = std.Io.Writer.Allocating.init(allocator);
    defer body_writer.deinit();

    const resp = try client.fetch(.{
        .method = .GET,
        .location = .{ .uri = uri },
        .response_writer = &body_writer.writer,
    });
    if (resp.status != .ok) {
        std.log.err("HTTP error: {d}", .{@intFromEnum(resp.status)});
        return error.HttpError;
    }

    const body_data = try allocator.dupe(u8, body_writer.written());
    defer allocator.free(body_data);
    std.debug.print("{s}\n", .{body_data});

    const parsed: std.json.Parsed(Manifest) = try std.json.parseFromSlice(Manifest, allocator, body_data, .{});
    defer parsed.deinit();

    std.debug.print("Latest release: {s}\n", .{parsed.value.latest.release});
    std.debug.print("Total versions: {d}\n", .{parsed.value.versions.len});
}

pub const Manifest = struct {
    latest: struct {
        release: []const u8,
        snapshot: []const u8,
    },
    versions: []struct { id: []const u8, type: []const u8, url: []const u8, time: []const u8, releaseTime: []const u8 },
};

pub const VersionMetadata = struct {
    assetIndex: struct {
        id: []const u8,
        sha1: []const u8,
        url: []const u8,
    },
    downloads: struct { client: struct {
        sha1: []const u8,
        url: []const u8,
    } },
    libraries: []Library,
    mainClass: []const u8,
    minecraftArguments: ?[]const u8 = null, //older versions
    arguments: ?struct { // new versions (1.13+)
        game: []std.json.Value,
        jvm: []std.json.Value,
    } = null,
};

pub const Library = struct {
    name: []const u8,
    downloads: struct {
        artifact: struct {
            path: []const u8,
            sha1: []const u8,
            url: []const u8,
        },
    },
};
