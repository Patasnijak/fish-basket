// Fish Scale (Patasnijak_FishScale.asi) 1.3.0 by Patasnijak
// Companion plugin for the Fish Basket Luau mod (Patasnijak_FishBasket.luau), VISE 0.7.1+,
// GTA VI 1.0.2.1 (Windows).
//
// Reads what the game's own fishing script does and passes it to Luau as host
// events. It puts a small VISE function hook (ABI 1.6) in front of a few
// fishing natives. Each detour copies the call's argument cells into a queue
// and runs the original unchanged; the plugin tick turns the queue into events.
// Other game code is not touched.
//
// Events:
//   "fish_scale:weight"   a fish was landed and weighed
//       { "native": "caught" | "weighed", "fish": <u32>, "value": <float>,
//         "n": <i32, weighed only>, "raw": "<hex of the float slot>" }
//   "fish_line:hooked"    a fish took the bait
//       { "line": "<handle>", "fish": "<handle>" }
//   "fish_line:fight"     the hooked fish starts or stops fighting
//       { "rod": "<handle>", "on": <bool> }
//   "fish_line:tension"   the game's line tension changed (about 5 per second)
//       { "rod": "<handle>", "value": <float> }
//   "fish_line:tackle"    the lure on the line (new lure, then about once a second
//       while the fishing script asks for it) { "tackle": "<handle>" }
// A <handle> is 32 hex digits: the entity handle's low cell, then its high cell.
//
// History: 1.0.0 used VISE's native call tracer, which slowed loading to a
// crawl. 1.1.0 hooked only the two weight natives. 1.2.0 adds the line events
// for the "line snaps" feature. 1.3.0 adds the lure for the glowing lure.

#include <vise.hpp>

#include <atomic>
#include <chrono>
#include <cinttypes>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <string_view>

namespace {

constexpr std::string_view kBuild = "1.0.2.1";
constexpr const char* kVersion = "1.3.0";

struct NativeCall {
    uint64_t* args;
    uint64_t* result;
    int32_t arg_count;
    int32_t reserved;
};
using NativeHandler = void(NativeCall* call);

enum Kind : uint32_t { kCaught, kWeighed, kTension, kRodFlags, kLineTarget, kTackle, kKindCount };

struct Target {
    const char* name;
    uint64_t rva; // offset in build 1.0.2.1, from VISE's native catalog
};
constexpr Target kTargets[kKindCount] = {
    {"_STAT_FISH_CAUGHT", 0x04463730u},             // STATS   h,u32,f32
    {"_STAT_FISH_WEIGHED", 0x04463790u},            // STATS   u32,i32,f32
    {"_SET_FISHING_ROD_LINE_TENSION", 0x04A8F5B0u}, // OBJECT  h,f32
    {"_SET_FISHING_ROD_STATE_FLAGS", 0x04A8F610u},  // OBJECT  h,i32,b
    {"_SET_ACTIVE_FISHING_LINE_TARGET", 0x04A8DBF0u}, // OBJECT h,h,f32,f32
    {"_GET_FISHING_TACKLE_ENTITY", 0x04A83230u},      // OBJECT h->h (result read after the call)
};

struct Record {
    uint32_t kind;
    uint32_t arg_count;
    uint64_t args[6];
    uint64_t result[2];
};

// Bounded multi-producer, single-consumer queue (sequence number per slot).
constexpr uint32_t kRingSize = 256u; // power of two
struct Slot {
    std::atomic<uint32_t> seq{0};
    Record rec{};
};

struct ModState {
    vise::Host host{nullptr};
    vise_handle_t tick{};
    vise_handle_t hooks[kKindCount]{};
    NativeHandler* originals[kKindCount]{};
    Slot ring[kRingSize];
    std::atomic<uint32_t> write_pos{0};
    uint32_t read_pos = 0;
    std::atomic<uint32_t> dropped{0};
    float last_tension = -1.0f;
    char last_tackle[33]{};
    std::chrono::steady_clock::time_point last_tackle_emit{};
};

ModState g_mod;

void log_line(vise_log_level_t level, const char* text)
{
    char line[320];
    std::snprintf(line, sizeof(line), "fish_scale: %s", text);
    g_mod.host.log(level, line);
}

// Runs on a game script thread inside the native call. Only copies.
void capture(uint32_t kind, const NativeCall* call)
{
    if (!call || !call->args || call->arg_count <= 0)
        return;
    uint32_t pos = g_mod.write_pos.load(std::memory_order_relaxed);
    Slot* slot = nullptr;
    for (;;) {
        slot = &g_mod.ring[pos & (kRingSize - 1u)];
        const uint32_t seq = slot->seq.load(std::memory_order_acquire);
        const int32_t dif = static_cast<int32_t>(seq - pos);
        if (dif == 0) {
            if (g_mod.write_pos.compare_exchange_weak(pos, pos + 1u, std::memory_order_relaxed))
                break;
        } else if (dif < 0) {
            g_mod.dropped.fetch_add(1u, std::memory_order_relaxed);
            return;
        } else {
            pos = g_mod.write_pos.load(std::memory_order_relaxed);
        }
    }
    Record& r = slot->rec;
    r.kind = kind;
    r.arg_count = static_cast<uint32_t>(call->arg_count);
    const uint32_t n = r.arg_count < 6u ? r.arg_count : 6u;
    for (uint32_t i = 0; i < 6u; ++i)
        r.args[i] = i < n ? call->args[i] : 0u;
    for (uint32_t i = 0; i < 2u; ++i)
        r.result[i] = call->result ? call->result[i] : 0u;
    slot->seq.store(pos + 1u, std::memory_order_release);
}

template <uint32_t K>
void detour(NativeCall* call)
{
    capture(K, call);
    g_mod.originals[K](call);
}

// The lure is the native's result, so it is copied after the original ran.
void detour_tackle(NativeCall* call)
{
    g_mod.originals[kTackle](call);
    capture(kTackle, call);
}

constexpr NativeHandler* kDetours[kKindCount] = {
    &detour<kCaught>, &detour<kWeighed>, &detour<kTension>, &detour<kRodFlags>, &detour<kLineTarget>, &detour_tackle,
};

float slot_float(uint64_t slot)
{
    const uint32_t bits = static_cast<uint32_t>(slot & 0xFFFFFFFFu);
    float value = 0.0f;
    std::memcpy(&value, &bits, sizeof(value));
    return value;
}

void handle_hex(char (&out)[33], uint64_t lo, uint64_t hi)
{
    std::snprintf(out, sizeof(out), "%016" PRIX64 "%016" PRIX64, lo, hi);
}

void emit(const char* name, const char* payload)
{
    (void)g_mod.host.emit_event(name, payload);
}

void report_weight(const Record& r)
{
    char payload[256];
    char text[256];
    if (r.kind == kCaught) {
        // ped (2 cells), fish id, weight
        const uint32_t fish = static_cast<uint32_t>(r.args[2] & 0xFFFFFFFFu);
        const float value = slot_float(r.args[3]);
        std::snprintf(text, sizeof(text), "caught: fish 0x%08" PRIX32 " value %.4f", fish, static_cast<double>(value));
        std::snprintf(payload, sizeof(payload),
                      "{\"native\":\"caught\",\"fish\":%" PRIu32 ",\"value\":%.6f,\"raw\":\"%016" PRIX64 "\"}", fish,
                      static_cast<double>(value), r.args[3]);
    } else {
        const uint32_t fish = static_cast<uint32_t>(r.args[0] & 0xFFFFFFFFu);
        const int32_t n = static_cast<int32_t>(static_cast<uint32_t>(r.args[1] & 0xFFFFFFFFu));
        const float value = slot_float(r.args[2]);
        std::snprintf(text, sizeof(text), "weighed: fish 0x%08" PRIX32 " n %d value %.4f", fish, n,
                      static_cast<double>(value));
        std::snprintf(payload, sizeof(payload),
                      "{\"native\":\"weighed\",\"fish\":%" PRIu32 ",\"n\":%d,\"value\":%.6f,\"raw\":\"%016" PRIX64 "\"}",
                      fish, n, static_cast<double>(value), r.args[2]);
    }
    log_line(VISE_LOG_INFO, text);
    emit("fish_scale:weight", payload);
}

void report(const Record& r)
{
    char payload[256];
    char a[33];
    char b[33];
    switch (r.kind) {
    case kCaught:
    case kWeighed:
        report_weight(r);
        break;
    case kTension: { // rod (2 cells), tension
        if (r.arg_count < 3u)
            break;
        const float value = slot_float(r.args[2]);
        if (value == g_mod.last_tension)
            break;
        g_mod.last_tension = value;
        handle_hex(a, r.args[0], r.args[1]);
        std::snprintf(payload, sizeof(payload), "{\"rod\":\"%s\",\"value\":%.5f}", a, static_cast<double>(value));
        emit("fish_line:tension", payload);
        break;
    }
    case kRodFlags: { // rod (2 cells), flag, on
        if (r.arg_count < 4u)
            break;
        const uint32_t flag = static_cast<uint32_t>(r.args[2] & 0xFFFFFFFFu);
        if (flag != 8u) // 8 = the hooked fish is fighting
            break;
        const bool on = (r.args[3] & 0xFFu) != 0u;
        handle_hex(a, r.args[0], r.args[1]);
        std::snprintf(payload, sizeof(payload), "{\"rod\":\"%s\",\"on\":%s}", a, on ? "true" : "false");
        emit("fish_line:fight", payload);
        break;
    }
    case kLineTarget: { // line (2 cells), fish (2 cells), f32, f32
        if (r.arg_count < 4u)
            break;
        handle_hex(a, r.args[0], r.args[1]);
        handle_hex(b, r.args[2], r.args[3]);
        std::snprintf(payload, sizeof(payload), "{\"line\":\"%s\",\"fish\":\"%s\"}", a, b);
        g_mod.last_tension = -1.0f;
        log_line(VISE_LOG_INFO, "a fish took the bait");
        emit("fish_line:hooked", payload);
        break;
    }
    case kTackle: { // line (2 cells) -> lure (2 result cells)
        if (r.result[0] == 0u && r.result[1] == 0u)
            break;
        handle_hex(a, r.result[0], r.result[1]);
        const auto now = std::chrono::steady_clock::now();
        const bool same = std::strcmp(a, g_mod.last_tackle) == 0;
        // The script asks every frame: report a new lure at once and repeat it
        // about once a second, so a reloaded Luau script finds it again.
        if (same && now - g_mod.last_tackle_emit < std::chrono::seconds(1))
            break;
        g_mod.last_tackle_emit = now;
        std::memcpy(g_mod.last_tackle, a, sizeof(a));
        std::snprintf(payload, sizeof(payload), "{\"tackle\":\"%s\"}", a);
        emit("fish_line:tackle", payload);
        break;
    }
    default:
        break;
    }
}

void VISE_CALL on_tick(void*, double)
{
    for (uint32_t guard = 0; guard < kRingSize; ++guard) {
        Slot& slot = g_mod.ring[g_mod.read_pos & (kRingSize - 1u)];
        if (slot.seq.load(std::memory_order_acquire) != g_mod.read_pos + 1u)
            break;
        const Record rec = slot.rec;
        slot.seq.store(g_mod.read_pos + kRingSize, std::memory_order_release);
        ++g_mod.read_pos;
        report(rec);
    }
    if (const uint32_t lost = g_mod.dropped.exchange(0u, std::memory_order_relaxed); lost != 0u) {
        char text[96];
        std::snprintf(text, sizeof(text), "%u records dropped (too many at once)", lost);
        log_line(VISE_LOG_WARN, text);
    }
}

const char* why(vise_status_t status)
{
    switch (status) {
    case VISE_ERR_NOT_FOUND:
        return "not found";
    case VISE_ERR_NOT_SUPPORTED:
        return "cannot be hooked (see the VISE log)";
    case VISE_ERR_ALREADY_REGISTERED:
        return "already hooked by another plugin (remove fish_sensor.asi or lure_sensor.asi)";
    case VISE_ERR_UNAVAILABLE:
        return "in use right now";
    default:
        return "see the VISE log";
    }
}

} // namespace

VISE_PLUGIN_ENTRY(const vise_host_api_v1* host, vise_plugin_info_v1* info)
{
    const vise::Host api(host);
    if (const auto status = api.check(); status != VISE_OK)
        return status;
    if (g_mod.host)
        return VISE_ERR_ALREADY_REGISTERED;
    if (const auto status = vise::fill_info(info, "fish_scale", kVersion, "Patasnijak"); status != VISE_OK)
        return status;
    g_mod.host = api;
    for (uint32_t i = 0; i < kRingSize; ++i)
        g_mod.ring[i].seq.store(i, std::memory_order_relaxed);

    if (!api.has_hooks()) {
        log_line(VISE_LOG_INFO, "this host has no function hooks; nothing to do");
        return VISE_OK;
    }
    vise_target_image_info_v1 image{};
    image.size = sizeof(image);
    if (api.target_image(&image) != VISE_OK ||
        std::string_view(image.build.data ? image.build.data : "", image.build.data ? image.build.len : 0u) != kBuild) {
        log_line(VISE_LOG_WARN, "not game build 1.0.2.1; nothing to do");
        return VISE_OK;
    }

    char text[200];
    int ok = 0;
    for (uint32_t k = 0; k < kKindCount; ++k) {
        const auto st = api.register_hook(kTargets[k].rva, kDetours[k], &g_mod.originals[k], &g_mod.hooks[k]);
        if (st == VISE_OK) {
            ++ok;
        } else {
            std::snprintf(text, sizeof(text), "no hook on %s: %s", kTargets[k].name, why(st));
            log_line(VISE_LOG_WARN, text);
        }
    }
    if (ok == 0)
        return VISE_OK; // stay loaded, do nothing

    (void)api.register_tick(&on_tick, nullptr, &g_mod.tick);
    std::snprintf(text, sizeof(text), "%s ready: weight%s, line%s, lure%s", kVersion,
                  g_mod.originals[kCaught] || g_mod.originals[kWeighed] ? " on" : " off",
                  g_mod.originals[kTension] && g_mod.originals[kLineTarget] ? " on" : " off",
                  g_mod.originals[kTackle] ? " on" : " off");
    log_line(VISE_LOG_INFO, text);
    return VISE_OK;
}

VISE_PLUGIN_SHUTDOWN(const vise_host_api_v1* host)
{
    if (g_mod.host.get() != host)
        return;
    // VISE removed the hooks before calling this. The originals stay valid.
    (void)g_mod.host.unregister_tick(g_mod.tick);
    log_line(VISE_LOG_INFO, "shutdown");
    g_mod.host = vise::Host(nullptr);
    g_mod.tick = {};
}
