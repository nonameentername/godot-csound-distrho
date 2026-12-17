#include "godot_pck_reader.h"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <sstream>

namespace {

constexpr uint32_t PCK_MAGIC = 0x43504447u; // "GDPC"
constexpr uint32_t PACK_DIR_ENCRYPTED = 1u << 0;
constexpr uint32_t PACK_REL_FILEBASE = 1u << 1;
constexpr uint32_t PACK_FILE_ENCRYPTED = 1u << 0;
constexpr uint32_t PACK_FILE_REMOVAL = 1u << 1;

bool read_u32_le(std::istream &in, uint32_t &out) {
    uint8_t b[4];
    if (!in.read(reinterpret_cast<char *>(b), 4)) {
        return false;
    }
    out = static_cast<uint32_t>(b[0]) | (static_cast<uint32_t>(b[1]) << 8) | (static_cast<uint32_t>(b[2]) << 16) |
          (static_cast<uint32_t>(b[3]) << 24);
    return true;
}

bool read_u64_le(std::istream &in, uint64_t &out) {
    uint32_t lo = 0;
    uint32_t hi = 0;
    if (!read_u32_le(in, lo) || !read_u32_le(in, hi)) {
        return false;
    }
    out = static_cast<uint64_t>(lo) | (static_cast<uint64_t>(hi) << 32);
    return true;
}

std::vector<std::string> list_pck_files(const std::filesystem::path &dir) {
    namespace fs = std::filesystem;
    std::vector<std::string> results;
    std::error_code ec;
    if (!fs::is_directory(dir, ec)) {
        return results;
    }

    for (const auto &entry : fs::directory_iterator(dir, ec)) {
        if (ec) {
            break;
        }
        if (!entry.is_regular_file(ec)) {
            continue;
        }
        std::string ext = entry.path().extension().string();
        std::transform(ext.begin(), ext.end(), ext.begin(),
                       [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
        if (ext == ".pck") {
            results.push_back(entry.path().string());
        }
    }

    std::sort(results.begin(), results.end());
    return results;
}

} // namespace

std::string GodotPckReader::normalize_path(const std::string &path) {
    std::string out = path;
    std::replace(out.begin(), out.end(), '\\', '/');

    if (out.rfind("res://", 0) == 0) {
        out.erase(0, 6);
    }

    while (!out.empty() && out.front() == '/') {
        out.erase(out.begin());
    }

    std::vector<std::string> parts;
    std::stringstream ss(out);
    std::string segment;
    while (std::getline(ss, segment, '/')) {
        if (segment.empty() || segment == ".") {
            continue;
        }
        if (segment == "..") {
            if (!parts.empty() && parts.back() != "..") {
                parts.pop_back();
            } else {
                parts.push_back(segment);
            }
        } else {
            parts.push_back(segment);
        }
    }

    std::string result;
    for (size_t i = 0; i < parts.size(); ++i) {
        if (i > 0) {
            result += '/';
        }
        result += parts[i];
    }
    return result;
}

bool GodotPckReader::load_directory(const std::string &base_dir) {
    namespace fs = std::filesystem;
    if (base_dir.empty()) {
        return false;
    }

    bool any_loaded = false;
    const fs::path root(base_dir);

    // Load ui/*.pck first (e.g. Godot Web export ui/index.pck), then root *.pck so
    // top-level packs can override UI pack entries if both exist.
    for (const std::string &pck : list_pck_files(root / "ui")) {
        if (load_pck(pck)) {
            any_loaded = true;
        }
    }
    for (const std::string &pck : list_pck_files(root)) {
        if (load_pck(pck)) {
            any_loaded = true;
        }
    }

    return any_loaded;
}

bool GodotPckReader::load_pck(const std::string &pck_path) {
    std::ifstream file(pck_path, std::ios::binary | std::ios::ate);
    if (!file.is_open()) {
        return false;
    }

    const std::streamoff raw_file_size = file.tellg();
    if (raw_file_size < 16) {
        return false;
    }
    const uint64_t file_size = static_cast<uint64_t>(raw_file_size);
    file.seekg(0, std::ios::beg);

    uint32_t magic = 0;
    uint32_t format_version = 0;
    uint32_t ver_major = 0;
    uint32_t ver_minor = 0;
    uint32_t ver_patch = 0;

    if (!read_u32_le(file, magic) || magic != PCK_MAGIC) {
        return false;
    }
    if (!read_u32_le(file, format_version) || !read_u32_le(file, ver_major) || !read_u32_le(file, ver_minor) ||
        !read_u32_le(file, ver_patch)) {
        return false;
    }
    (void)ver_major;
    (void)ver_minor;
    (void)ver_patch;

    if (format_version < 1 || format_version > 4) {
        std::fprintf(stderr, "godot-csound-distrho: unsupported PCK format version %u in '%s'\n", format_version,
                     pck_path.c_str());
        return false;
    }

    uint32_t pack_flags = 0;
    uint64_t file_base = 0;
    uint64_t dir_offset = 0;

    if (format_version >= 2) {
        if (!read_u32_le(file, pack_flags) || !read_u64_le(file, file_base)) {
            return false;
        }
        if ((pack_flags & PACK_DIR_ENCRYPTED) != 0) {
            std::fprintf(stderr, "godot-csound-distrho: encrypted PCK directory is not supported ('%s')\n",
                         pck_path.c_str());
            return false;
        }
    }

    if (format_version >= 3) {
        if (!read_u64_le(file, dir_offset)) {
            return false;
        }
    }

    // Skip 16 reserved uint32_t header slots (64 bytes).
    file.seekg(16 * 4, std::ios::cur);
    if (!file) {
        return false;
    }

    if (format_version >= 3) {
        if (dir_offset >= file_size) {
            return false;
        }
        file.seekg(static_cast<std::streamoff>(dir_offset), std::ios::beg);
        if (!file) {
            return false;
        }
    }

    uint32_t file_count = 0;
    if (!read_u32_le(file, file_count)) {
        return false;
    }

    const size_t pck_index = pck_files.size();
    pck_files.push_back(PckFile{pck_path, file_size});

    const bool use_rel_filebase = (format_version == 2) || ((pack_flags & PACK_REL_FILEBASE) != 0);

    for (uint32_t i = 0; i < file_count; ++i) {
        uint32_t path_len = 0;
        if (!read_u32_le(file, path_len) || path_len > (16u * 1024u * 1024u)) {
            return false;
        }

        std::string raw_path(path_len, '\0');
        if (path_len > 0 && !file.read(&raw_path[0], static_cast<std::streamsize>(path_len))) {
            return false;
        }
        while (!raw_path.empty() && raw_path.back() == '\0') {
            raw_path.pop_back();
        }

        uint64_t offset = 0;
        uint64_t size = 0;
        uint8_t md5[16];
        if (!read_u64_le(file, offset) || !read_u64_le(file, size) ||
            !file.read(reinterpret_cast<char *>(md5), sizeof(md5))) {
            return false;
        }

        uint32_t entry_flags = 0;
        if (format_version >= 2) {
            if (!read_u32_le(file, entry_flags)) {
                return false;
            }
        }

        const std::string normalized = normalize_path(raw_path);
        if (normalized.empty()) {
            continue;
        }

        if ((entry_flags & PACK_FILE_REMOVAL) != 0) {
            entries.erase(normalized);
            continue;
        }

        if ((entry_flags & PACK_FILE_ENCRYPTED) != 0) {
            std::fprintf(stderr, "godot-csound-distrho: skipping encrypted PCK entry '%s'\n", normalized.c_str());
            continue;
        }

        const uint64_t actual_offset = use_rel_filebase ? (file_base + offset) : offset;
        if (actual_offset > file_size || size > (file_size - actual_offset)) {
            std::fprintf(stderr, "godot-csound-distrho: skipping out-of-bounds PCK entry '%s'\n", normalized.c_str());
            continue;
        }

        entries[normalized] = Entry{pck_index, actual_offset, size};
    }

    return true;
}

bool GodotPckReader::exists(const std::string &path) const {
    const std::string normalized = normalize_path(path);
    return entries.find(normalized) != entries.end();
}

std::optional<std::vector<uint8_t>> GodotPckReader::read(const std::string &path) const {
    const std::string normalized = normalize_path(path);
    auto it = entries.find(normalized);
    if (it == entries.end()) {
        return std::nullopt;
    }

    const Entry &entry = it->second;
    if (entry.pck_index >= pck_files.size()) {
        return std::nullopt;
    }

    std::ifstream file(pck_files[entry.pck_index].path, std::ios::binary);
    if (!file.is_open()) {
        return std::nullopt;
    }

    std::vector<uint8_t> bytes(static_cast<size_t>(entry.size));
    if (entry.size > 0) {
        file.seekg(static_cast<std::streamoff>(entry.offset), std::ios::beg);
        if (!file.read(reinterpret_cast<char *>(bytes.data()), static_cast<std::streamsize>(entry.size))) {
            return std::nullopt;
        }
    }

    return bytes;
}

size_t GodotPckReader::entry_count() const {
    return entries.size();
}
