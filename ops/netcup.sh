#!/usr/bin/env bash
# Explicit operator-only Netcup entrypoint. Never invoke from GitHub Actions.
set -euo pipefail
umask 077
[[ "${FAST_RH_NETCUP_AUTHORIZED:-}" == 1 && -z "${GITHUB_ACTIONS:-}" && "$EUID" -ne 0 ]] || { echo "BLOCKED: authorized isolated non-root Netcup operator required" >&2; exit 1; }
[[ "$(uname -s)" == Linux && "$(uname -m)" == x86_64 ]] || { echo "BLOCKED: linux-x86_64 required" >&2; exit 1; }
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
UP="$ROOT/upstream/RiemannGaussian"
UP_SHA=bbcc0615a14ece5e6dcc8f80714e7a1e1cdd77b6
UP_TREE=92fceb441d7b5a0c268b12f9e0f00261f6d88ba5
TOOLCHAIN=leanprover/lean4:v4.33.1
LAKE_SHA=fee57ee9ed399d0a638ca955e5ad40a37a36eeb9b6dfd9f5964114fa7bbe4774
ARCHIVE_URL=https://huggingface.co/datasets/JackMcCarthy/riemann-hypothesis-build/resolve/9036e64326acf4acfae159b96664e9708445c1d1/oleans.tar.zst
: "${FAST_RH_CACHE:?Specify an absolute dedicated persistent Netcup cache directory}"
[[ "$FAST_RH_CACHE" == /* ]] || exit 1
mkdir -p "$FAST_RH_CACHE"
CACHE="$(cd "$FAST_RH_CACHE" && pwd -P)"
[[ "$CACHE" != / && "$CACHE" != "$ROOT" && "$CACHE" != "$ROOT/"* ]] || exit 1
exec 9>"$CACHE/.fast-rh.lock"
flock -n 9 || { echo "BLOCKED: cache in use" >&2; exit 1; }
[[ -d "$UP/scripts" && "$(git -C "$UP" rev-parse HEAD)" == "$UP_SHA" && "$(git -C "$UP" rev-parse HEAD^{tree})" == "$UP_TREE" ]] || { echo "BLOCKED: initialize exact upstream gitlink" >&2; exit 1; }
[[ -z "$(git -C "$UP" status --porcelain --untracked-files=all)" && -z "$(git -C "$ROOT" status --porcelain --untracked-files=all)" ]] || { echo "BLOCKED: dirty checkout" >&2; exit 1; }
[[ -z "$(git -C "$UP" clean -ndx)" ]] || { echo "BLOCKED: ignored or untracked upstream files may shadow imports" >&2; exit 1; }
PINS="$ROOT/pins"
cmp "$PINS/source.sha256" "$UP/docs/research-evidence/alpoge-archive-rh/source.sha256"
cmp "$PINS/compiled.sha256" "$UP/docs/research-evidence/alpoge-archive-rh/compiled.sha256"
DL="$CACHE/downloads"
SRC="$CACHE/source/lean"
OBJ="$CACHE/objects/.lake/build/lib/lean"
check_manifest() {
  [[ "$(cat "$SRC/lean-toolchain")" == "$TOOLCHAIN" ]]
  printf '%s  %s\n' "$LAKE_SHA" "$SRC/lake-manifest.json" | sha256sum -c -
}
fetch_checked() {
  local url="$1" name="$2" digest="$3" target="$DL/$2"
  [[ "$name" =~ ^(lean\.tar\.gz\.part[0-9]{2}|oleans\.tar\.zst)$ && "$digest" =~ ^[a-f0-9]{64}$ ]]
  if [[ ! -f "$target" && -f "$target.partial" ]] && printf '%s  %s\n' "$digest" "$target.partial" | sha256sum -c - >/dev/null 2>&1; then
    mv "$target.partial" "$target"
  fi
  if [[ ! -f "$target" ]]; then
    curl --fail --location --proto '=https' --proto-redir '=https' --retry 4 --continue-at - --output "$target.partial" "$url"
    printf '%s  %s\n' "$digest" "$target.partial" | sha256sum -c -
    mv "$target.partial" "$target"
  fi
  printf '%s  %s\n' "$digest" "$target" | sha256sum -c -
}
extract_safe() {
  # Python's data filter rejects absolute/escaping paths, unsafe links and devices.
  python3 -I -c 'import sys,tarfile; assert sys.version_info >= (3,12); t=tarfile.open(fileobj=sys.stdin.buffer,mode=sys.argv[1]); t.extractall(path=sys.argv[2],filter="data"); t.close()' "$1" "$2"
}
check_staged() {
  [[ -f "$CACHE/STAGED" && "$(cat "$CACHE/STAGED")" == "$UP_SHA" && -d "$OBJ/Formalism" ]] || { echo "BLOCKED: verified stage missing" >&2; exit 1; }
  check_manifest
}
case "${1:-}" in
 stage)
  mkdir -p "$DL"
  df -h "$CACHE"; free -h
  parts=()
  while read -r digest name; do
    [[ "$name" =~ ^lean\.tar\.gz\.part[0-9]{2}$ ]]
    fetch_checked "https://alpo.ge/$name" "$name" "$digest"
    parts+=("$DL/$name")
  done < "$PINS/source.sha256"
  [[ "${#parts[@]}" -eq 14 ]]
  read -r digest name < "$PINS/compiled.sha256"
  fetch_checked "$ARCHIVE_URL" "$name" "$digest"
  if [[ -f "$CACHE/STAGED" ]]; then check_staged; echo "Existing stage retained"; exit 0; fi
  [[ ! -e "$CACHE/source" && ! -e "$CACHE/objects" ]] || { echo "BLOCKED: partial extraction already present; inspect and reconcile manually" >&2; exit 1; }
  build="$(mktemp -d "$CACHE/extract.XXXXXXXX")"
  mkdir "$build/source" "$build/objects"
  echo "Extraction staging: $build"
  cat "${parts[@]}" | extract_safe 'r|gz' "$build/source"
  zstd -dc "$DL/oleans.tar.zst" | extract_safe 'r|' "$build/objects"
  [[ "$(cat "$build/source/lean/lean-toolchain")" == "$TOOLCHAIN" ]]
  printf '%s  %s\n' "$LAKE_SHA" "$build/source/lean/lake-manifest.json" | sha256sum -c -
  [[ -d "$build/objects/.lake/build/lib/lean/Formalism" ]]
  mv "$build/source" "$CACHE/source"
  mv "$build/objects" "$CACHE/objects"
  rmdir "$build"
  printf '%s\n' "$UP_SHA" > "$CACHE/STAGED"
  echo "STAGE_COMPLETE (not a proof pass)"
  ;;
 deps)
  check_staged
  command -v elan >/dev/null
  elan toolchain install "$TOOLCHAIN"
  (cd "$SRC"; lake +"$TOOLCHAIN" exe cache get)
  check_manifest
  printf '%s\n' "$UP_SHA" > "$CACHE/DEPS_PREPARED"
  echo "DEPENDENCIES_PREPARED (not a proof pass)"
  ;;
 status)
  df -h "$CACHE"; free -h; uname -m
  printf 'vm.max_map_count=%s\n' "$(cat /proc/sys/vm/max_map_count)"
  if [[ -f "$CACHE/STAGED" ]]; then check_staged; echo "STAGE_MARKER_MATCH"; else echo "STAGE_NOT_RECORDED"; fi
  if [[ -f "$CACHE/DEPS_PREPARED" && "$(cat "$CACHE/DEPS_PREPARED")" == "$UP_SHA" ]]; then echo "DEPENDENCY_MARKER_MATCH"; else echo "DEPENDENCIES_NOT_RECORDED"; fi
  echo "Status is diagnostic, not proof evidence."
  ;;
 verify|verify-retain)
  check_staged
  [[ -f "$CACHE/DEPS_PREPARED" && "$(cat "$CACHE/DEPS_PREPARED")" == "$UP_SHA" ]] || { echo "BLOCKED: dependency bootstrap not recorded" >&2; exit 1; }
  command -v bwrap >/dev/null
  bwrap --unshare-all --ro-bind / / -- /bin/true
  mkdir -p "$CACHE/runs"
  RUN="$(mktemp -d "$CACHE/runs/verify.XXXXXXXX")"
  export LEAN_NUM_THREADS="${LEAN_NUM_THREADS:-1}"
  [[ "$LEAN_NUM_THREADS" =~ ^[1-9][0-9]*$ ]]
  export LAKE="$(command -v lake)"
  {
    date -u +%FT%TZ; uname -a; free -h; df -h "$CACHE"
    git -C "$ROOT" rev-parse HEAD HEAD^{tree}
    git -C "$UP" rev-parse HEAD HEAD^{tree}
    printf 'toolchain=%s\nthreads=%s\n' "$TOOLCHAIN" "$LEAN_NUM_THREADS"
    (cd "$SRC"; "$LAKE" env lean --version)
    cat "$PINS/compiled.sha256"
  } > "$RUN/environment.txt"
  verifier="$UP/scripts/verify_alpoge_archive_rh.py"
  extra=()
  printf 'mode=%s\n' "$1" >> "$RUN/environment.txt"
  if [[ "$1" == verify-retain ]]; then
    verifier="$RUN/verify_retained.py"
    python3 -I "$ROOT/ops/prepare_retained_verifier.py" "$UP" "$verifier"
    export FAST_RH_UPSTREAM_ROOT="$UP"
    extra=(--retain-local "$RUN/local-candidate")
  fi
  set +e
  /usr/bin/time -v -o "$RUN/timing.txt" python3 "$verifier" "$SRC" "$OBJ" --sandbox "${extra[@]}" 2>&1 | tee "$RUN/check.log"
  codes=("${PIPESTATUS[@]}")
  set -e
  printf 'verifier_exit=%s\nlog_exit=%s\n' "${codes[0]}" "${codes[1]}" > "$RUN/status.txt"
  check_manifest
  printf 'Diagnostic records: %s\n' "$RUN"
  [[ "${codes[0]}" == 0 && "${codes[1]}" == 0 ]] || exit 1
  echo "VERIFIER_EXIT_ZERO: inspect complete endpoint/axiom/replay logs; not an authenticated final pass"
  ;;
 *)
  echo "Usage: bash ops/netcup.sh {status|stage|deps|verify|verify-retain}" >&2; exit 2;;
esac
