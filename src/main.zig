const std = @import("std");
// const rl = @import("raylib");
// const rg = @import("raygui");
const core = @import("core/manifest.zig");
const dw = @import("core/downloader.zig");
// const ui = @import("ui/state.zig");
const zmcFs = @import("core/fs.zig");

pub fn main() !void {
    var debug_inst = std.heap.DebugAllocator(.{}).init;
    defer _ = debug_inst.deinit();
    const gpa = debug_inst.allocator();

    var fs_arena = std.heap.ArenaAllocator.init(gpa);
    defer fs_arena.deinit();
    const fs_alloc = fs_arena.allocator();
    var zms_file_system = try zmcFs.LauncherPath.init(fs_alloc);
    defer zms_file_system.deinit(fs_alloc);
    try zms_file_system.ensureDirs();

    var http_client = std.http.Client{ .allocator = gpa };
    defer http_client.deinit();

    std.log.debug("downloading file\n", .{});
    var task = dw.DownloadTask{ .url = "https://piston-data.mojang.com/v1/objects/ba2df812c2d12e0219c489c4cd9a5e1f0760f5bd/client.jar", .sha1 = "ba2df812c2d12e0219c489c4cd9a5e1f0760f5bd", .size = 31152600, .destination_path = try std.fs.path.join(gpa, &.{ zms_file_system.versions_dir, "foo.jar" }) };
    defer task.deinit(gpa);

    try task.downloadToDest(&http_client);
    std.log.debug("file finished writing\n", .{});

    // const screenWidth = 800;
    // const screenHeight = 600;
    //
    // rl.initWindow(screenWidth, screenHeight, "zlauncher");
    // defer rl.closeWindow();
    //
    // rl.setTargetFPS(60);
    //
    // while (!rl.windowShouldClose()) {
    //     rl.beginDrawing();
    //     defer rl.endDrawing();
    //
    //     rl.clearBackground(.ray_white);
    //     if (rg.button(.{ .x = 100, .y = 100, .width = 60, .height = 40 }, "mojang stuff\n")) {
    //         try core.getManifest(gpa);
    //     }
    // }
}
