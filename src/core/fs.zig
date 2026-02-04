const std = @import("std");
const builtin = @import("builtin");

pub const LauncherPath = struct {
    app_name: []const u8,
    base_dir: []const u8,
    libraries_dir: []const u8,
    assets_dir: []const u8,
    versions_dir: []const u8,

    pub fn init(allocator: std.mem.Allocator) !LauncherPath {
        var launcherPath: LauncherPath = undefined;
        launcherPath.base_dir = try getLauncherBasePath(allocator, ".zmclauncher");
        errdefer allocator.free(launcherPath.base_dir);
        launcherPath.assets_dir = try launcherPath.getAssetDir(allocator);
        errdefer allocator.free(launcherPath.assets_dir);
        launcherPath.libraries_dir = try launcherPath.getLibDir(allocator);
        errdefer allocator.free(launcherPath.libraries_dir);
        launcherPath.versions_dir = try launcherPath.getVersionDir(allocator);
        errdefer allocator.free(launcherPath.versions_dir);
        return launcherPath;
    }

    pub fn deinit(self: *LauncherPath, allocator: std.mem.Allocator) void {
        allocator.free(self.base_dir);
        allocator.free(self.libraries_dir);
        allocator.free(self.assets_dir);
        allocator.free(self.versions_dir);
    }

    fn getLauncherBasePath(allocator: std.mem.Allocator, app_name: []const u8) ![]const u8 {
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
    fn getAssetDir(self: *LauncherPath, allocator: std.mem.Allocator) ![]const u8 {
        return try std.fs.path.join(allocator, &.{ self.base_dir, "assets" });
    }
    fn getLibDir(self: *LauncherPath, allocator: std.mem.Allocator) ![]const u8 {
        return try std.fs.path.join(allocator, &.{ self.base_dir, "libs" });
    }
    fn getVersionDir(self: *LauncherPath, allocator: std.mem.Allocator) ![]const u8 {
        return try std.fs.path.join(allocator, &.{ self.base_dir, "versions" });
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

    pub fn ensureDirs(self: *const LauncherPath) !void {
        if (!self.baseFolderExists()) try self.makeBaseFolder();
        if (!self.assetFolderExists()) try self.makeAssetFolder();
        if (!self.libFolderExists()) try self.makeLibFolder();
        if (!self.versionFolderExists()) try self.makeVersionFolder();
        std.debug.print("\nfolders exist\n", .{});
    }
};
