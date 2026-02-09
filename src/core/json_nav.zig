const std = @import("std");
const zmcfs = @import("fs.zig");
const Sha1_struct = @import("../util/sha1.zig");

pub const Version_Manifest = struct {
    latest: struct {
        release: []const u8,
        snapshot: []const u8,
    },
    versions: []Version,

    pub fn init(allocator: std.mem.Allocator, path: []const u8) !Version_Manifest {
        var file_handle = try std.fs.openFileAbsolute(path, .{});
        defer file_handle.close();
        var buf: [2048]u8 = undefined;
        var file_reader = file_handle.reader(&buf);
        var json_reader: std.json.Reader = .init(allocator, &file_reader.interface);
        defer json_reader.deinit();
        return std.json.parseFromTokenSourceLeaky(Version_Manifest, allocator, &json_reader, .{ .ignore_unknown_fields = true });
    }

    pub fn printLatest(self: *const Version_Manifest) void {
        std.debug.print("latest : {s}\n", .{self.latest.release});
    }

    pub fn getLastest(self: *const Version_Manifest) !Version {
        const lastest_id = self.latest.release;
        for (self.versions) |ver| {
            if (std.mem.eql(u8, ver.id, lastest_id)) return ver;
        }
        return error.VersionNotFound;
    }
};

pub const Version = struct {
    id: []const u8,
    type: []const u8,
    url: []const u8,

    pub fn format(
        self: @This(),
        writer: *std.Io.Writer,
    ) std.Io.Writer.Error!void {
        try writer.print("Verion: {{\n", .{});
        try writer.print("\tid: {s},\n", .{self.id});
        try writer.print("\ttype: {s},\n", .{self.type});
        try writer.print("\turl: {s}\n", .{self.url});
        try writer.print("}}", .{});
    }

    pub fn debugPrint(self: *const Version) void {
        std.debug.print("{{\n\tid: {s},\n\ttype: {s},\n\turl: {s},\n}}", .{ self.id, self.type, self.url });
    }
};

pub const MC_VersionMD = struct {
    arguments: struct {
        game: struct {},
        jvm: struct {},
    },
    assetIndex: struct {
        id: usize,
        sha1: Sha1,
        size: usize,
        totalSize: usize,
        url: []const u8,
    },
    assets: usize,
    complianceLevel: usize,
    downloads: []Download_Mini,
    id: []const u8,
    javaVersion: struct {
        component: []const u8,
        majorVersion: usize,
    },
    libraries: []Library,
    logging: struct {
        client: struct {
            argument: []const u8,
            file: struct {
                id: []const u8,
                sha1: Sha1,
                size: usize,
                url: []const u8,
            },
            type: []const u8,
        },
    },
    mainClass: []const u8,
    minimumLauncherVersion: usize,
    releaseTime: []const u8,
    time: []const u8,
    type: ReleaseType,
};

pub const Library = struct {
    downloads: struct {
        artifact: struct {
            path: []const u8,
            sha1: Sha1,
            size: i32,
            url: []const u8,
        },
        name: []const u8,
    },
    name: []const u8,
    rules: ?[]RulesStruct,
};

pub const RulesStruct = struct { action: RulesAction, os: []RulesOS };

pub const RulesAction = enum { allow };
pub const RulesOS = enum { linux, windows, osx };
pub const ReleaseType = enum { snapshot, release, old_alpha, old_beta };

pub const Sha1 = struct {
    bytes: [20]u8,

    pub fn jsonParse(
        allocator: std.mem.Allocator,
        source: anytype,
        options: std.json.ParseOptions,
    ) !Sha1 {
        const hex_str = try std.json.parseFromValue([]const u8, allocator, source, options);
        defer hex_str.deinit();
        if (hex_str.value.len != 40) return error.InvalidSha1Length;

        var out: [20]u8 = undefined;
        _ = try std.fmt.hexToBytes(&out, hex_str.value);
        return Sha1{ .bytes = out };
    }
};

pub const Download_Mini = struct {
    sha1: Sha1,
    size: usize,
    url: []const u8,
};
