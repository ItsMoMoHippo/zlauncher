const std = @import("std");
const deque = @import("../util/deque.zig").Deque;

pub const DownloadTask = struct {
    url: []const u8,
    size: u64,
    sha1: [20]u8,
    destination_path: []const u8,

    pub fn deinit(self: *DownloadTask, allocator: std.mem.Allocator) void {
        allocator.free(self.destination_path);
    }

    /// using a reusable `std.http.Client` fetch and download a file to a destination checks for sha1
    pub fn downloadToDest(self: *const DownloadTask, http_client: *std.http.Client) !void {
        const uri = try std.Uri.parse(self.url);

        var destination = try std.fs.createFileAbsolute(self.destination_path, .{});
        defer destination.close();
        errdefer std.fs.deleteFileAbsolute(self.destination_path) catch {};

        var io_writer = destination.writer(&.{});
        var hash_writer_buf: [4096]u8 = undefined;
        var hashed = std.Io.Writer.Hashed(std.crypto.hash.Sha1).initHasher(&io_writer.interface, .init(.{}), &hash_writer_buf);

        const request = try http_client.fetch(.{
            .method = .GET,
            .location = .{ .uri = uri },
            .response_writer = &hashed.writer,
        });
        if (request.status != .ok) {
            std.log.debug("HTTP error: {s}", .{@tagName(request.status)});
            return error.HttpError;
        }

        try hashed.writer.flush();
        var final_hash_hex: [20]u8 = undefined;
        hashed.hasher.final(&final_hash_hex);

        if (!std.mem.eql(u8, &self.sha1, &final_hash_hex)) return error.UnverifiableDownload;
    }
};

// pub const DownloadResult = struct {
//     task: DownloadTask,
//     success: bool = false,
//     download_err: ?[]const u8,
// };
//
// pub const DownloadManager = struct {
//     pending: deque(DownloadTask),
//     in_progress: deque(DownloadTask),
//     completed: deque(DownloadResult),
//     failed: deque(DownloadResult),
//
//     pub fn init(alloctor: std.mem.Allocator, concurrent_limit_buff: *[]DownloadTask) !DownloadManager {
//         return DownloadManager{
//             .pending = .initCapacity(alloctor, 16),
//             .in_progress = .initBuffer(concurrent_limit_buff),
//             .completed = .initCapacity(alloctor, 16),
//             .failed = .empty,
//         };
//     }
//
//     pub fn deinit(self: *DownloadManager, allocator: std.mem.Allocator) void {
//         self.pending.deinit(allocator);
//         self.in_progress.deinit(allocator);
//         self.completed.deinit(allocator);
//         self.failed.deinit(allocator);
//     }
//
//     pub fn queueTask(self: *DownloadManager, allocator: std.mem.Allocator, task: DownloadTask) !void {
//         try self.pending.pushBack(allocator, task);
//     }
//
//     pub fn queueDownload(self: *DownloadManager) !void {
//         if (self.in_progress.len == self.in_progress.buffer.len) return;
//         if (self.pending.popFront()) |first_task| {
//             self.in_progress.pushBackAssumeCapacity(first_task);
//         }
//     }
// };
