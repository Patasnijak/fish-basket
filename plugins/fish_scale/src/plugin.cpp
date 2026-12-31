// Fish Scale (Patasnijak_FishScale.asi) 1.4.0 by Patasnijak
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
//   "fish_scale:prompts"  which button prompts are set in the runner (at the start,
//       within a second when he changes them, and every 5 seconds, so a reloaded
//       Luau script hears it too)
//       { "value": "playstation" | "xbox" | "keys" | "steam" | "auto" }
// A <handle> is 32 hex digits: the entity handle's low cell, then its high cell.
//
// History: 1.0.0 used VISE's native call tracer, which slowed loading to a
// crawl. 1.1.0 hooked only the two weight natives. 1.2.0 adds the line events
// for the "line snaps" feature. 1.3.0 adds the lure for the glowing lure.
// 1.4.0 reads which button prompts the runner uses.

#include <vise.hpp>

#include <atomic>
#include <chrono>
#include <cinttypes>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string_view>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#else
#include <sys/stat.h>
#include <unistd.h>
#endif

namespace {

constexpr std::string_view kBuild = "1.0.2.1";
constexpr const char* kVersion = "1.4.0";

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
    const char* prompts = nullptr; // what the runner shows, one of kPrompts
    std::chrono::steady_clock::time_point last_prompts_emit{};
    std::chrono::steady_clock::time_point last_prompts_look{};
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

// ---------------------------------------------------------------------------
// The runner's button prompts: read at the start, and again when the runner has
// saved its settings (looked at once a second). Only reads, never writes.
//   1. LARP_PROMPTS: the Larp launchers hand the setting to the game this way
//   2. ../lmb.toml  (Larp More Better): prompts = "playstation"
//   3. bindings.ini (VODKA and others): Prompts = playstation
// ---------------------------------------------------------------------------

constexpr const char* kPrompts[] = {"playstation", "xbox", "keys", "steam", "auto"};

char lower(char c)
{
    return c >= 'A' && c <= 'Z' ? static_cast<char>(c - 'A' + 'a') : c;
}

bool same_word(std::string_view a, std::string_view b)
{
    if (a.size() != b.size())
        return false;
    for (size_t i = 0; i < a.size(); ++i)
        if (lower(a[i]) != lower(b[i]))
            return false;
    return true;
}

std::string_view trim(std::string_view s)
{
    constexpr std::string_view kSkip = " \t\r\n\"'";
    const size_t from = s.find_first_not_of(kSkip);
    if (from == std::string_view::npos)
        return {};
    return s.substr(from, s.find_last_not_of(kSkip) - from + 1u);
}

// One of the known values, or nullptr: anything else is not guessed.
const char* known_prompts(std::string_view value)
{
    value = trim(value);
    for (const char* known : kPrompts)
        if (same_word(value, known))
            return known;
    return nullptr;
}

const char* prompts_in_text(std::string_view text)
{
    const char* found = nullptr;
    if (text.substr(0, 3) == "\xEF\xBB\xBF") // saved with a byte order mark
        text.remove_prefix(3);
    while (!text.empty()) {
        const size_t end = text.find('\n');
        std::string_view line = text.substr(0, end);
        text = end == std::string_view::npos ? std::string_view{} : text.substr(end + 1u);
        line = line.substr(0, line.find_first_of("#;"));
        const size_t eq = line.find('=');
        if (eq != std::string_view::npos && same_word(trim(line.substr(0, eq)), "prompts"))
            found = known_prompts(line.substr(eq + 1u));
    }
    return found;
}

constexpr size_t kMaxFile = 64u * 1024u;
char g_file[kMaxFile];

// A settings file next to the runner's .exe (or in the folder above it).
struct Settings {
    const char* relative;
    const char* name;
    uint64_t stamp;    // when it was saved, 0 = not there
    const char* value; // what it said last
};
Settings g_settings[] = {{"../lmb.toml", "lmb.toml", 0u, nullptr}, {"bindings.ini", "bindings.ini", 0u, nullptr}};

// Reads the file if it was saved since the last look. true = it says something new.
bool look_at(Settings& f)
{
    size_t size = 0;
    uint64_t stamp = 0;
#ifdef _WIN32
    wchar_t path[1024];
    const DWORD n = GetModuleFileNameW(nullptr, path, 1024u);
    if (n == 0u || n >= 1024u)
        return false;
    size_t at = n;
    while (at > 0u && path[at - 1u] != L'\\' && path[at - 1u] != L'/')
        --at;
    for (const char* c = f.relative; *c && at < 1023u; ++c)
        path[at++] = static_cast<wchar_t>(*c == '/' ? '\\' : *c);
    path[at] = L'\0';
    WIN32_FILE_ATTRIBUTE_DATA info{};
    if (!GetFileAttributesExW(path, GetFileExInfoStandard, &info))
        return false;
    stamp = (static_cast<uint64_t>(info.ftLastWriteTime.dwHighDateTime) << 32) | info.ftLastWriteTime.dwLowDateTime;
    if (stamp == f.stamp)
        return false;
    const HANDLE file = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr,
                                    OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, nullptr);
    if (file == INVALID_HANDLE_VALUE)
        return false; // being saved right now: next second
    DWORD got = 0;
    if (ReadFile(file, g_file, static_cast<DWORD>(kMaxFile), &got, nullptr))
        size = got;
    CloseHandle(file);
#else
    char path[1024];
    const ssize_t n = readlink("/proc/self/exe", path, sizeof(path) - 1u);
    if (n <= 0)
        return false;
    path[n] = '\0';
    char* slash = std::strrchr(path, '/');
    if (!slash)
        return false;
    std::snprintf(slash + 1, sizeof(path) - static_cast<size_t>(slash + 1 - path), "%s", f.relative);
    struct stat info{};
    if (stat(path, &info) != 0)
        return false;
    stamp = static_cast<uint64_t>(info.st_mtim.tv_sec) * 1000000000u + static_cast<uint64_t>(info.st_mtim.tv_nsec);
    if (stamp == f.stamp)
        return false;
    std::FILE* file = std::fopen(path, "rb");
    if (!file)
        return false;
    size = std::fread(g_file, 1u, kMaxFile, file);
    std::fclose(file);
#endif
    const char* value = prompts_in_text(std::string_view(g_file, size));
    if (size == 0u)
        return false; // caught half saved: next second
    f.stamp = stamp;
    if (!value || value == f.value)
        return false;
    f.value = value;
    return true;
}

void say_prompts(const char* from)
{
    char text[96];
    if (g_mod.prompts)
        std::snprintf(text, sizeof(text), "button prompts of the runner: %s (%s)", g_mod.prompts, from);
    else
        std::snprintf(text, sizeof(text), "button prompts of the runner: not found");
    log_line(VISE_LOG_INFO, text);
}

void read_prompts()
{
    char value[32]{};
#ifdef _WIN32
    const DWORD n = GetEnvironmentVariableA("LARP_PROMPTS", value, sizeof(value));
    if (n >= sizeof(value))
        value[0] = '\0';
#else
    if (const char* env = std::getenv("LARP_PROMPTS"))
        std::snprintf(value, sizeof(value), "%s", env);
#endif
    const char* from = "LARP_PROMPTS";
    g_mod.prompts = known_prompts(value);
    for (Settings& f : g_settings) {
        f.stamp = 0u;
        f.value = nullptr;
        if (look_at(f) && !g_mod.prompts) {
            from = f.name;
            g_mod.prompts = f.value;
        }
    }
    say_prompts(from);
}

void tell_prompts()
{
    const auto now = std::chrono::steady_clock::now();
    if (now - g_mod.last_prompts_look >= std::chrono::seconds(1)) {
        g_mod.last_prompts_look = now;
        for (Settings& f : g_settings) {
            if (!look_at(f) || f.value == g_mod.prompts)
                continue;
            g_mod.prompts = f.value; // changed while the game runs
            g_mod.last_prompts_emit = {};
            say_prompts(f.name);
        }
    }
    if (!g_mod.prompts)
        return;
    if (g_mod.last_prompts_emit != std::chrono::steady_clock::time_point{} &&
        now - g_mod.last_prompts_emit < std::chrono::seconds(5))
        return;
    g_mod.last_prompts_emit = now;
    char payload[64];
    std::snprintf(payload, sizeof(payload), "{\"value\":\"%s\"}", g_mod.prompts);
    emit("fish_scale:prompts", payload);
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
    tell_prompts();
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

    // The prompts need no hook: they are told on every host and game build.
    read_prompts();
    g_mod.last_prompts_emit = {};
    g_mod.last_prompts_look = std::chrono::steady_clock::now();
    const auto ticking = api.register_tick(&on_tick, nullptr, &g_mod.tick);
    if (ticking != VISE_OK)
        log_line(VISE_LOG_WARN, "no tick: nothing can be told to the basket");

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
