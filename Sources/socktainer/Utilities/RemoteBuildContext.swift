import Foundation

/// What a remote build context (`POST /build?remote=<URL>`) turned out to be, told from its
/// first bytes as moby does, not from the URL or the content type.
enum RemoteBuildContext: Equatable {
    /// A tar archive, plain or compressed, to extract as the context.
    case archive
    /// Anything else: a Dockerfile, which is then the whole context.
    case dockerfile

    static func kind(of data: Data) -> RemoteBuildContext {
        let bytes = [UInt8](data.prefix(512))
        let startsWith = { (magic: [UInt8]) in bytes.count >= magic.count && Array(bytes.prefix(magic.count)) == magic }
        // gzip, bzip2, xz, zstd
        if startsWith([0x1f, 0x8b]) || startsWith([0x42, 0x5a, 0x68]) || startsWith([0xfd, 0x37, 0x7a, 0x58, 0x5a, 0x00])
            || startsWith([0x28, 0xb5, 0x2f, 0xfd])
        {
            return .archive
        }
        // A tar header carries "ustar" at offset 257.
        if bytes.count >= 262, Array(bytes[257..<262]) == Array("ustar".utf8) {
            return .archive
        }
        return .dockerfile
    }
}
