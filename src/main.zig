const std = @import("std");

// const rl = @import("raylib");
// const rg = @import("raygui");

const dw = @import("core/downloader.zig");
const zmcFs = @import("core/fs.zig");
const json_nav = @import("core/json_nav.zig");

const zmc_types = @import("util/sha1.zig");

pub fn main() !void {
    var debug_inst = std.heap.DebugAllocator(.{}).init;
    defer _ = debug_inst.deinit();
    const gpa = debug_inst.allocator();

    var zms_file_system = try zmcFs.LauncherPath.init(gpa);
    defer zms_file_system.deinit();

    var http_client = std.http.Client{ .allocator = gpa };
    defer http_client.deinit();

    const json_str =
        \\{"sha1": "ba2df812c2d12e0219c489c4cd9a5e1f0760f5bd", "size": 31152600, "url": "https://piston-data.mojang.com/v1/objects/ba2df812c2d12e0219c489c4cd9a5e1f0760f5bd/client.jar"}
    ;

    var json_arena = std.heap.ArenaAllocator.init(gpa);
    defer json_arena.deinit();

    const dest = try std.fs.path.join(gpa, &.{ zms_file_system.versions_dir, "foo.jar" });
    defer gpa.free(dest);

    const dwn_task: zmc_types.Download_Task_Min = try std.json.parseFromSliceLeaky(zmc_types.Download_Task_Min, json_arena.allocator(), json_str, .{ .ignore_unknown_fields = true });
    const task = dw.DownloadTask{ .sha1 = dwn_task.sha1.bytes, .size = dwn_task.size, .url = dwn_task.url, .destination_path = dest };
    try task.downloadToDest(&http_client);

    // var json_arena = std.heap.ArenaAllocator.init(gpa);
    // defer json_arena.deinit();
    // const json_alloc = json_arena.allocator();
    // const mani = try json_nav.Version_Manifest.init(json_alloc, zms_file_system.version_metadata_json_path);
    // mani.printLatest();
    // const ver = try mani.getLastest();
    // ver.debugPrint();

    // std.log.debug("downloading file\n", .{});
    // var task = dw.DownloadTask{ .url = "https://piston-data.mojang.com/v1/objects/ba2df812c2d12e0219c489c4cd9a5e1f0760f5bd/client.jar", .sha1 = "ba2df812c2d12e0219c489c4cd9a5e1f0760f5bd", .size = 31152600, .destination_path = try std.fs.path.join(gpa, &.{ zms_file_system.versions_dir, "foo.jar" }) };
    // defer task.deinit(gpa);
    //
    // try task.downloadToDest(&http_client);
    // std.log.debug("file finished writing\n", .{});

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
