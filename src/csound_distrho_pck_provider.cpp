#include "csound_distrho_provider.h"
#include "godot_pck_reader.h"

#include <cstdlib>
#include <cstring>
#include <memory>

namespace {

int pck_exists(void *user_data, const char *path) {
    if (user_data == nullptr || path == nullptr) {
        return 0;
    }
    const auto *reader = static_cast<const GodotPckReader *>(user_data);
    return reader->exists(path) ? 1 : 0;
}

int pck_read(void *user_data, const char *path, CsoundDistrhoResourceBuffer *out_buffer) {
    if (user_data == nullptr || path == nullptr || out_buffer == nullptr) {
        return 0;
    }
    const auto *reader = static_cast<const GodotPckReader *>(user_data);
    auto bytes = reader->read(path);
    if (!bytes.has_value()) {
        return 0;
    }

    if (bytes->empty()) {
        out_buffer->data = nullptr;
        out_buffer->size = 0;
        return 1;
    }

    uint8_t *copy = static_cast<uint8_t *>(std::malloc(bytes->size()));
    if (copy == nullptr) {
        return 0;
    }

    std::memcpy(copy, bytes->data(), bytes->size());
    out_buffer->data = copy;
    out_buffer->size = bytes->size();
    return 1;
}

void pck_free_buffer(void *user_data, CsoundDistrhoResourceBuffer *buffer) {
    (void)user_data;
    if (buffer != nullptr && buffer->data != nullptr) {
        std::free(buffer->data);
        buffer->data = nullptr;
        buffer->size = 0;
    }
}

void pck_destroy(void *user_data) {
    delete static_cast<GodotPckReader *>(user_data);
}

} // namespace

extern "C" CSOUND_DISTRHO_PROVIDER_EXPORT int
csound_distrho_create_provider(const char *base_dir, CsoundDistrhoResourceProvider *out_provider) {
    if (base_dir == nullptr || out_provider == nullptr) {
        return 0;
    }

    auto reader = std::make_unique<GodotPckReader>();
    if (!reader->load_directory(base_dir)) {
        return 0;
    }

    out_provider->abi_version = CSOUND_DISTRHO_PROVIDER_ABI_VERSION;
    out_provider->user_data = reader.release();
    out_provider->exists = pck_exists;
    out_provider->read = pck_read;
    out_provider->free_buffer = pck_free_buffer;
    out_provider->destroy = pck_destroy;
    return 1;
}
