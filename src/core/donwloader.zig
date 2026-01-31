const std = @import("std");
const util = @import("../util/types.zig");
const zmc_fs = @import("fs.zig");

pub const DownloadManager = struct {
    pending_queue: util.Deque(DownloadContent),
    downloading_queue: util.Deque(DownloadContent),
    failed_queue: util.Deque(DownloadContent),
    file_sys: *zmc_fs.LauncherPath,

    pub fn init(arena_alloc: std.mem.Allocator, file_sys: *zmc_fs.LauncherPath, concurrent_limit: u32) !DownloadManager {
        return .{
            .pending_queue = try .initCapacity(arena_alloc, 25),
            .downloading_queue = try .initCapacity(arena_alloc, concurrent_limit),
            .failed_queue = try .initCapacity(arena_alloc, 5),
            .file_sys = file_sys,
        };
    }

    pub fn deinit(self: *DownloadManager, arena_alloc: std.mem.Allocator) void {
        var it = self.pending_queue.iterator();
        while (it.next()) |*content| content.deinit(arena_alloc);

        it = self.downloading_queue.iterator();
        while (it.next()) |*content| content.deinit(arena_alloc);

        it = self.failed_queue.iterator();
        while (it.next()) |*content| content.deinit(arena_alloc);

        self.pending_queue.deinit(arena_alloc);
        self.downloading_queue.deinit(arena_alloc);
        self.failed_queue.deinit(arena_alloc);
    }

    pub fn queueDownload(self: *DownloadManager, arena_alloc: std.mem.Allocator, url: []const u8) !void {
        _ = self;
        _ = arena_alloc;
        _ = url;
    }

    pub fn initDownload(self: *DownloadManager, arena_alloc: std.mem.Allocator) void {
        _ = self;
        _ = arena_alloc;
        // go through self.downloading_queue
        // anything .pending to start
        // and change to .downloading
    }

    fn removeCompleted(self: *DownloadManager) void {
        _ = self;
        // go through self.downloading_queue
        // anything .downloading that is completed
        // remove
    }

    fn retryFailed(self: *DownloadManager) !void {
        _ = self;
        // anything in self.failed_queue
        // move to self.pending_queue and put .pending
    }

    fn moveFailed(self: *DownloadManager) void {
        _ = self;
        // go through self.downloading_queue
        // anything .failed move to self.failed_queue
        // change to .failed
    }
};

pub const DownloadContent = struct {
    url: []const u8,
    progress: usize,
    size: usize,
    state: DownloadState,
    sha1: [20]u8,

    pub fn init(allocator: std.mem.Allocator, url: []const u8) !DownloadContent {
        const url_copy = try allocator.dupe(u8, url);
        errdefer allocator.free(url_copy);
        return .{
            .url = url_copy,
            .progress = 0,
            .size = undefined,
            .state = .pending,
            .sha1 = undefined,
        };
    }

    pub fn deinit(self: *const DownloadContent, allocator: std.mem.Allocator) void {
        allocator.free(self.url);
    }

    pub fn downloadStreaming(self: DownloadContent, arena_alloc: std.mem.Allocator) !void {
        self.state = .downloading;
        errdefer self.state = .failed;
        //use self.url to download content
        _ = arena_alloc;
    }

    pub fn verifyDownload(self: DownloadContent) void {
        self.state = .verifying;
        defer self.state = .completed;
        errdefer self.state = .failed;
        // check sha1
    }
};

pub const DownloadState = enum {
    pending,
    downloading,
    verifying,
    completed,
    failed,
};
