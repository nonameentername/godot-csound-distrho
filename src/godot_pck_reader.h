#ifndef GODOT_PCK_READER_H
#define GODOT_PCK_READER_H

#include <cstdint>
#include <optional>
#include <string>
#include <unordered_map>
#include <vector>

class GodotPckReader {
public:
    bool load_directory(const std::string &base_dir);
    bool load_pck(const std::string &pck_path);

    bool exists(const std::string &path) const;
    std::optional<std::vector<uint8_t>> read(const std::string &path) const;
    size_t entry_count() const;

    static std::string normalize_path(const std::string &path);

private:
    struct Entry {
        size_t pck_index = 0;
        uint64_t offset = 0;
        uint64_t size = 0;
    };

    struct PckFile {
        std::string path;
        uint64_t file_size = 0;
    };

    std::vector<PckFile> pck_files;
    std::unordered_map<std::string, Entry> entries;
};

#endif // GODOT_PCK_READER_H
