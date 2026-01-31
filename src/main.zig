const std = @import("std");
const rl = @import("raylib");
const rg = @import("raygui");
const core = @import("core/manifest.zig");
const dw = @import("core/donwloader.zig");
const ui = @import("ui/state.zig");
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

    var dwn_arena = std.heap.ArenaAllocator.init(gpa);
    defer dwn_arena.deinit();
    const dwn_alloc = dwn_arena.allocator();

    var dwn_man = try dw.DownloadManager.init(dwn_alloc, &zms_file_system, 5);
    defer dwn_man.deinit(dwn_alloc);

    const screenWidth = 800;
    const screenHeight = 600;

    rl.initWindow(screenWidth, screenHeight, "zlauncher");
    defer rl.closeWindow();

    rl.setTargetFPS(60);

    while (!rl.windowShouldClose()) {
        rl.beginDrawing();
        defer rl.endDrawing();

        rl.clearBackground(.ray_white);
        if (rg.button(.{ .x = 100, .y = 100, .width = 60, .height = 40 }, "mojang stuff\n")) {
            try core.getManifest(gpa);
        }
    }
}
