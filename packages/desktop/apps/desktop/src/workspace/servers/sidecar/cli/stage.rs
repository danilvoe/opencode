//! Stages and cleans up the bundled opencode CLI executable under `<data>/cli/`.

use std::fs::{self, File};
use std::io::{ErrorKind, Read, Seek, SeekFrom, Write};
use std::path::{Path, PathBuf};
use std::time::UNIX_EPOCH;

use opencode_servers::sidecar::ConnectMode;
use serde::{Deserialize, Serialize};
use rune_sha::Sha256;

use super::{ResolvedCli, executable_name};

const STAGE_HASH_CHUNK: usize = 64 * 1024;
const STAGE_SAMPLE_THRESHOLD: u64 = 256 * 1024;
const STAGE_FINGERPRINT_BYTES: usize = 6;
const STAGE_CACHE_FILE: &str = "stage-cache.json";

fn current_arch() -> &'static str {
    match std::env::consts::ARCH {
        "x86_64" => "x64",
        "aarch64" => "arm64",
        other => other,
    }
}

/// stageName (packages/desktop/src/main/service/cli-version.ts:34-36).
pub(in super::super) fn stage_name(version: &str) -> String {
    format!("{version}-{}", current_arch())
        .chars()
        .map(|c| if c.is_ascii_alphanumeric() || matches!(c, '.' | '_' | '-') { c } else { '-' })
        .collect()
}

/// Content-addressed stage directory name: `<version>-<arch>-<fingerprint>`.
pub(in super::super) fn stage_dir_name(version: &str, fingerprint: &str) -> String {
    format!("{}-{fingerprint}", stage_name(version))
}

fn stage_binary(cli_root: &Path, version: &str, fingerprint: &str) -> PathBuf {
    cli_root.join(stage_dir_name(version, fingerprint)).join(executable_name())
}

enum AdoptedKeep {
    None,
    #[cfg(target_os = "linux")]
    Exact(String),
    Prefix(String),
}

impl AdoptedKeep {
    fn matches(&self, name: &str) -> bool {
        match self {
            Self::None => false,
            #[cfg(target_os = "linux")]
            Self::Exact(stage) => name == stage,
            Self::Prefix(prefix) => {
                name == prefix || name.strip_prefix(prefix.as_str()).is_some_and(|rest| rest.starts_with('-'))
            }
        }
    }
}

#[cfg(target_os = "linux")]
fn linux_adopted_stage(root: &Path, pid: u32) -> Option<AdoptedKeep> {
    let mut exe = fs::read_link(format!("/proc/{pid}/exe")).ok()?;
    if let Some(stripped) = exe.to_str().and_then(|s| s.strip_suffix(" (deleted)")).map(PathBuf::from) {
        exe = stripped;
    }
    let canonical_root = fs::canonicalize(root).unwrap_or_else(|_| root.to_path_buf());
    let rel = exe.strip_prefix(&canonical_root).or_else(|_| exe.strip_prefix(root));
    match rel.ok().and_then(|r| r.components().next()) {
        Some(std::path::Component::Normal(stage)) => stage.to_str().map(|n| AdoptedKeep::Exact(n.to_owned())),
        _ => Some(AdoptedKeep::None),
    }
}

fn adopted_stage_keep(root: &Path, running_version: Option<&str>, pid: u32) -> Option<AdoptedKeep> {
    #[cfg(target_os = "linux")]
    if let Some(keep) = linux_adopted_stage(root, pid) {
        return Some(keep);
    }
    #[cfg(not(target_os = "linux"))]
    let _ = (root, pid);
    running_version.map(|rv| AdoptedKeep::Prefix(stage_name(rv)))
}

/// Spawns background stage cleanup on initial launch when a bundled CLI was staged.
/// На Авроре без `staged_binary` тот же поток подчищает legacy-стадии прежних версий в `<data>/cli` (без «текущей»).
pub(in super::super) fn spawn_clean_stages(mode: ConnectMode, resolved: &ResolvedCli, running_version: Option<&str>, pid: u32, adopted_existing: bool) {
    if mode != ConnectMode::Initial {
        return;
    }
    let running_version = running_version.map(str::to_owned);
    if let Some(staged) = resolved.staged_binary.clone() {
        let _ = std::thread::Builder::new()
            .name("opencode-cli-clean".into())
            .spawn(move || clean_stages(&staged, running_version.as_deref(), pid, adopted_existing));
        return;
    }
    if !(resolved.bundled && cfg!(target_os = "linux") && crate::dirs::running_on_aurora()) { return; }
    let Some(root) = crate::dirs::data().map(|data| data.join("cli")) else { return };
    let _ = std::thread::Builder::new()
        .name("opencode-cli-clean".into())
        .spawn(move || clean_stages_root(&root, None, running_version.as_deref(), pid, adopted_existing));
}

/// cleanStages (packages/desktop/src/main/service/cli-stages.ts:6-31): removes old staged
/// directories beside `staged_binary` except the current stage (and, when adopting an existing
/// server, its backing stage), plus unlocked `.stage-tmp-*` and orphaned `.lock` files.
pub(in super::super) fn clean_stages(staged_binary: &Path, running_version: Option<&str>, pid: u32, adopted_existing: bool) {
    let Some(current) = staged_binary.parent() else { return };
    let Some(root) = current.parent() else { return };
    clean_stages_root(root, current.file_name().and_then(|n| n.to_str()), running_version, pid, adopted_existing);
}

fn clean_stages_root(root: &Path, current_name: Option<&str>, running_version: Option<&str>, pid: u32, adopted_existing: bool) {
    let extra_keep = if adopted_existing {
        let Some(keep) = adopted_stage_keep(root, running_version, pid) else { return };
        keep
    } else {
        AdoptedKeep::None
    };
    let Ok(entries) = fs::read_dir(root) else { return };
    for entry in entries.flatten() {
        let name = entry.file_name();
        let Some(name_str) = name.to_str() else { continue };
        if current_name == Some(name_str) || extra_keep.matches(name_str) { continue; }
        let target = entry.path();
        if entry.file_type().is_ok_and(|ft| ft.is_dir()) {
            let _ = fs::remove_dir_all(&target);
        } else {
            super::super::staging::remove_stale_entry(root, &target, name_str);
        }
    }
}

#[derive(PartialEq, Eq, Serialize, Deserialize)]
struct StageCacheKey {
    path: String,
    len: u64,
    modified_nanos: Option<String>,
    #[cfg(unix)]
    dev: u64,
    #[cfg(unix)]
    ino: u64,
    #[cfg(unix)]
    ctime: i64,
    #[cfg(unix)]
    ctime_nsec: i64,
    sample: String,
}

#[derive(Serialize, Deserialize)]
struct StageCache {
    key: StageCacheKey,
    fingerprint: String,
}

fn hex_prefix(bytes: &[u8], len: usize) -> String {
    bytes.iter().take(len).map(|b| format!("{b:02x}")).collect()
}

fn is_valid_fingerprint(fp: &str) -> bool {
    fp.len() == STAGE_FINGERPRINT_BYTES * 2 && fp.bytes().all(|b| matches!(b, b'0'..=b'9' | b'a'..=b'f'))
}

fn copy_and_hash(src: &mut File, dst: &mut File, buf: &mut [u8]) -> std::io::Result<String> {
    let mut hasher = Sha256::new();
    loop {
        match src.read(buf) {
            Ok(0) => break,
            Ok(n) => {
                let chunk = &buf[..n];
                hasher.update(chunk);
                dst.write_all(chunk)?;
            }
            Err(err) if err.kind() == ErrorKind::Interrupted => continue,
            Err(err) => return Err(err),
        }
    }
    dst.flush()?;
    Ok(hex_prefix(&hasher.finalize(), STAGE_FINGERPRINT_BYTES))
}

fn hash_sample(file: &mut File, len: u64, buf: &mut [u8]) -> std::io::Result<String> {
    let window = buf.len() as u64;
    let mut hasher = Sha256::new();
    for offset in [0, (len - window) / 2, len - window] {
        file.seek(SeekFrom::Start(offset))?;
        file.read_exact(buf)?;
        hasher.update(&*buf);
    }
    Ok(hex_prefix(&hasher.finalize(), 32))
}

fn stage_cache_key(source: &Path, meta: &fs::Metadata, file: &mut File, buf: &mut [u8]) -> Option<StageCacheKey> {
    let path = fs::canonicalize(source).ok()?.to_str()?.to_owned();
    let len = meta.len();
    let sample = hash_sample(file, len, buf).ok()?;
    let modified_nanos =
        meta.modified().ok().and_then(|t| t.duration_since(UNIX_EPOCH).ok()).map(|d| d.as_nanos().to_string());
    #[cfg(unix)]
    use std::os::unix::fs::MetadataExt;
    Some(StageCacheKey {
        path,
        len,
        modified_nanos,
        #[cfg(unix)]
        dev: meta.dev(),
        #[cfg(unix)]
        ino: meta.ino(),
        #[cfg(unix)]
        ctime: meta.ctime(),
        #[cfg(unix)]
        ctime_nsec: meta.ctime_nsec(),
        sample,
    })
}

fn read_stage_cache(cli_root: &Path) -> Option<StageCache> {
    let raw = fs::read_to_string(cli_root.join(STAGE_CACHE_FILE)).ok()?;
    serde_json::from_str(&raw).ok()
}

fn write_stage_cache(cli_root: &Path, entry: &StageCache) {
    let Ok(bytes) = serde_json::to_vec(entry) else { return };
    if fs::create_dir_all(cli_root).is_err() {
        return;
    }
    let temp = cli_root.join(format!("{STAGE_CACHE_FILE}.{}.tmp", std::process::id()));
    if fs::write(&temp, bytes).is_err() || fs::rename(&temp, cli_root.join(STAGE_CACHE_FILE)).is_err() {
        let _ = fs::remove_file(&temp);
    }
}

fn same_file_meta(a: &fs::Metadata, b: &fs::Metadata) -> bool {
    #[cfg(unix)]
    use std::os::unix::fs::MetadataExt;
    let same = a.len() == b.len() && a.modified().ok() == b.modified().ok();
    #[cfg(unix)]
    let same = same && a.dev() == b.dev() && a.ino() == b.ino() && a.ctime() == b.ctime() && a.ctime_nsec() == b.ctime_nsec();
    same
}

/// installCli (packages/desktop/src/main/service/desktop-cli.ts:132-155): atomically stages
/// the bundled CLI to `<data>/cli/<version>-<arch>-<fingerprint>/opencode-cli[.exe]` via a
/// single-pass copy+hash over one open handle (so concurrent replacements cannot mismatch the
/// fingerprint), with a metadata + 192 KiB sample cache in `stage-cache.json` for large binaries.
pub(super) fn stage_cli(source: &Path, version: &str) -> Result<PathBuf, String> {
    let data = super::super::host::data_dir().ok_or_else(|| "App data directory unavailable".to_owned())?;
    let cli_root = data.join("cli");
    let mut file = File::open(source).map_err(|e| format!("Failed opening bundled CLI: {e}"))?;
    let meta = file.metadata().map_err(|e| format!("Failed reading bundled CLI metadata: {e}"))?;
    let mut buf = vec![0u8; STAGE_HASH_CHUNK];
    let mut cache_key = None;
    if meta.len() > STAGE_SAMPLE_THRESHOLD {
        cache_key = stage_cache_key(source, &meta, &mut file, &mut buf);
        if let Some(key_ref) = cache_key.as_ref()
            && let Some(cached) = read_stage_cache(&cli_root)
            && cached.key == *key_ref
            && is_valid_fingerprint(&cached.fingerprint)
        {
            let destination = stage_binary(&cli_root, version, &cached.fingerprint);
            if destination.is_file() {
                return Ok(destination);
            }
        }
        file.seek(SeekFrom::Start(0)).map_err(|e| format!("Failed seeking bundled CLI: {e}"))?;
    }
    fs::create_dir_all(&cli_root).map_err(|e| format!("Failed creating CLI stage dir: {e}"))?;
    let (stage, out_file) = super::super::staging::StageTemp::create(&cli_root)?;
    let mut out = out_file;
    let fingerprint = copy_and_hash(&mut file, &mut out, &mut buf).map_err(|e| format!("Failed copying CLI to stage: {e}"))?;
    let directory = cli_root.join(stage_dir_name(version, &fingerprint));
    let destination = directory.join(executable_name());
    if destination.is_file() {
        drop(out);
        drop(stage);
    } else {
        fs::create_dir_all(&directory).map_err(|e| format!("Failed creating CLI stage dir: {e}"))?;
        #[cfg(unix)]
        out.set_permissions(std::os::unix::fs::PermissionsExt::from_mode(0o755))
            .map_err(|e| format!("Failed setting CLI permissions: {e}"))?;
        out.sync_all().map_err(|e| format!("Failed syncing CLI stage temp file: {e}"))?;
        if let Err(e) = stage.publish(out, &destination)
            && !destination.is_file()
        {
            return Err(format!("Failed staging CLI executable: {e}"));
        }
    }
    if let Some(key) = cache_key
        && file.metadata().is_ok_and(|after| same_file_meta(&meta, &after))
    {
        write_stage_cache(&cli_root, &StageCache { key, fingerprint });
    }
    Ok(destination)
}
