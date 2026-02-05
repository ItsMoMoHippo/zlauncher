const std = @import("std");
const deque = @import("../util/types.zig").Deque;

pub const DownloadTask = struct {
    url: []const u8,
    size: u64,
    sha1: []const u8,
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

        std.log.debug("{s}", .{&final_hash_hex});

        var hash_bytes: [20]u8 = undefined;
        _ = try std.fmt.hexToBytes(&hash_bytes, self.sha1);

        if (std.mem.eql(u8, &hash_bytes, &final_hash_hex)) std.log.debug("hashes are the same", .{});
        // var hex_buf: [40]u8 = undefined;
        // const hex_str = try std.fmt.hexToBytes(&hex_buf, &final_hash_hex);
        //
        // if (!std.mem.eql(u8, hex_str, self.sha1)) {
        //     std.log.debug("sha mismatch: found {s}, expected {s}", .{ &final_hash_hex, self.sha1 });
        //     return error.UnverifiableDownload;
        // }
    }
};

pub const DownloadResult = struct {
    task: DownloadTask,
    success: bool = false,
    download_err: ?[]const u8,
};

pub const DownloadManager = struct {
    thread_pool: std.Thread.Pool,
    mutex: std.Thread.Mutex,

    pending: deque(DownloadTask),
    in_progress: deque(DownloadTask),
    completed: deque(DownloadResult),
    failed: deque(DownloadResult),

    pub fn init(alloctor: std.mem.Allocator) !DownloadManager {
        return DownloadManager{
            .pending = .initCapacity(alloctor, 16),
            .in_progress = .initCapacity(alloctor, 4),
            .completed = .initCapacity(alloctor, 16),
            .failed = .empty,
        };
    }

    pub fn deinit(self: *DownloadManager, allocator: std.mem.Allocator) void {
        allocator.free(self.pending);
        allocator.free(self.in_progress);
        allocator.free(self.completed);
        allocator.free(self.failed);
    }
};
