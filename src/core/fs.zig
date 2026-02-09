const std = @import("std");
const builtin = @import("builtin");

pub const LauncherPath = struct {
    arena: std.heap.ArenaAllocator,
    app_name: []const u8,
    base_dir: []const u8,
    libraries_dir: []const u8,
    assets_dir: []const u8,
    versions_dir: []const u8,
    version_metadata_json_path: []const u8,

    pub fn init(allocator: std.mem.Allocator) !LauncherPath {
        var launcherPath: LauncherPath = undefined;
        launcherPath.arena = .init(allocator);
        errdefer launcherPath.arena.deinit();

        launcherPath.base_dir = try launcherPath.getLauncherBasePath(".zmclauncher");
        launcherPath.assets_dir = try launcherPath.getAssetDir();
        launcherPath.libraries_dir = try launcherPath.getLibDir();
        launcherPath.versions_dir = try launcherPath.getVersionDir();
        try launcherPath.ensureDirsExist();
        launcherPath.version_metadata_json_path = try launcherPath.ensureVersionMD();
        return launcherPath;
    }

    pub fn deinit(self: *LauncherPath) void {
        self.arena.deinit();
    }

    fn getLauncherBasePath(self: *LauncherPath, app_name: []const u8) ![]const u8 {
        const allocator = self.arena.allocator();
        switch (builtin.os.tag) {
            .windows => {
                const app_data = std.process.getEnvVarOwned(allocator, "APPDATA") catch return error.NoAppData;
                defer allocator.free(app_data);
                return try std.fs.path.join(allocator, &.{ app_data, app_name });
            },
            .macos => {
                const home = std.process.getEnvVarOwned(allocator, "HOME") catch return error.NoHome;
                defer allocator.free(home);
                return try std.fs.path.join(allocator, &.{ home, "Library", "Application Support", app_name });
            },
            .linux => {
                const xdg = std.process.getEnvVarOwned(allocator, "XDG_DATA_HOME") catch |err| switch (err) {
                    error.EnvironmentVariableNotFound => {
                        const home = std.process.getEnvVarOwned(allocator, "HOME") catch return error.NoHome;
                        defer allocator.free(home);
                        return try std.fs.path.join(allocator, &.{ home, ".local", "share", app_name });
                    },
                    else => return err,
                };
                defer allocator.free(xdg);
                return try std.fs.path.join(allocator, &.{ xdg, app_name });
            },
            else => @compileError("not supported platform\n"),
        }
    }
    fn getAssetDir(self: *LauncherPath) ![]const u8 {
        return try std.fs.path.join(self.arena.allocator(), &.{ self.base_dir, "assets" });
    }
    fn getLibDir(self: *LauncherPath) ![]const u8 {
        return try std.fs.path.join(self.arena.allocator(), &.{ self.base_dir, "libs" });
    }
    fn getVersionDir(self: *LauncherPath) ![]const u8 {
        return try std.fs.path.join(self.arena.allocator(), &.{ self.base_dir, "versions" });
    }

    fn baseFolderExists(self: *const LauncherPath) bool {
        std.fs.accessAbsolute(self.base_dir, .{}) catch return false;
        return true;
    }
    fn assetFolderExists(self: *const LauncherPath) bool {
        std.fs.accessAbsolute(self.assets_dir, .{}) catch return false;
        return true;
    }
    fn libFolderExists(self: *const LauncherPath) bool {
        std.fs.accessAbsolute(self.libraries_dir, .{}) catch return false;
        return true;
    }
    fn versionFolderExists(self: *const LauncherPath) bool {
        std.fs.accessAbsolute(self.versions_dir, .{}) catch return false;
        return true;
    }

    fn makeBaseFolder(self: *const LauncherPath) !void {
        try std.fs.makeDirAbsolute(self.base_dir);
    }
    fn makeLibFolder(self: *const LauncherPath) !void {
        try std.fs.makeDirAbsolute(self.libraries_dir);
    }
    fn makeAssetFolder(self: *const LauncherPath) !void {
        try std.fs.makeDirAbsolute(self.assets_dir);
    }
    fn makeVersionFolder(self: *const LauncherPath) !void {
        try std.fs.makeDirAbsolute(self.versions_dir);
    }

    fn ensureDirsExist(self: *const LauncherPath) !void {
        if (!self.baseFolderExists()) try self.makeBaseFolder();
        if (!self.assetFolderExists()) try self.makeAssetFolder();
        if (!self.libFolderExists()) try self.makeLibFolder();
        if (!self.versionFolderExists()) try self.makeVersionFolder();
    }

    fn ensureVersionMD(self: *LauncherPath) ![]u8 {
        const allocator = self.arena.allocator();
        const version_md_file = try std.fs.path.join(allocator, &.{ self.versions_dir, "version_metadata.json" });
        var json_file = std.fs.openFileAbsolute(version_md_file, .{}) catch |err| switch (err) {
            error.FileNotFound => {
                try self.makeVersionMDFile(version_md_file);
                return version_md_file;
            },
            else => return err,
        };
        defer json_file.close();
        return version_md_file;
    }

    pub fn makeVersionMDFile(self: *LauncherPath, path: []u8) !void {
        const file_handle = try std.fs.createFileAbsolute(path, .{});

        defer file_handle.close();

        var writer_buf: [4096]u8 = undefined;
        var file_writer = file_handle.writer(&writer_buf);
        const writer = &file_writer.interface;

        var client = std.http.Client{ .allocator = self.arena.allocator() };
        defer client.deinit();

        const json = try client.fetch(.{
            .method = .GET,
            .location = .{ .url = "https://piston-meta.mojang.com/mc/game/version_manifest.json" },
            .response_writer = writer,
        });
        if (json.status != .ok) return error.HttpError;
        try writer.flush();
    }

    pub fn makeGameFolderSubDir(self: *LauncherPath, name: []const u8) !void {
        const new_dir_name = try std.fs.path.join(self.arena.allocator(), &.{ self.versions_dir, name });
        try std.fs.makeDirAbsolute(new_dir_name);
    }
};
