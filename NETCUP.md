# Netcup-only setup and verification

Run ONLY inside the authorized, independently administered Netcup isolated Linux x86-64 environment, as an unprivileged service account with no credentials, host mounts or unrelated data exposed. A shell acknowledgement is not host authentication; the operator/service must verify the host before running. Do not execute this script in a GitHub Actions job or in an assistant-local environment.

Review the exact upstream scripts, archive lake configuration, and binary provenance before allowing dependency preparation or Lean execution. Keep the object cache private/read-only for verification; upstream bubblewrap mounts read-only root but does not hide readable secrets, so use an isolated environment with none.

Prerequisites: Bash, git, curl, zstd, sha256sum, flock, Python 3.12+, GNU time, bubblewrap, libseccomp2, and an existing persistent elan/Lean installation. Plan sufficient disk for the compressed cache (~28.6 GB), extracted objects (~89 GiB), archive source, Mathlib cache, logs and swap if required. Inspect actual resources first; no automatic sysctl, swap or root changes are performed.

After an authenticated checkout of FAST_RH on Netcup (do not put credentials in shell scripts), run:

```bash
git submodule update --init --checkout -- upstream/RiemannGaussian
export FAST_RH_NETCUP_AUTHORIZED=1
export FAST_RH_CACHE=/path/to/dedicated/persistent/fast-rh-cache
bash ops/netcup.sh stage
# After review and explicit approval of the pinned dependency bootstrap:
bash ops/netcup.sh deps
# Reuse the verified staged data; no cold downloads in this measurement:
bash ops/netcup.sh verify
```

Stage is downloads, hash checks and safe extraction only. It may be lengthy; partial downloads are retained and hashes must match before use. Stage must complete before deps; deps uses the exact pinned toolchain and manifest, with network access only for explicitly reviewed dependency bootstrap. Verify uses the original unmodified verifier with `--sandbox`. Its `lake env` probes are outside bubblewrap, so the enclosing environment must be isolated and network disabled for verify. Use a persistent cache on Netcup, not a GitHub Actions cache. A failed stage never becomes a warm run.

The `verify` logs and resource/timing records go to the cache's `runs/` directory; the logs are local diagnostic evidence only. Confirm matching theorem name/type and axiom audit, complete standalone kernel replay, exit code and measured duration. Do not call a partial check a PASS. The original verifier creates temporary outputs and deletes them. Retention/export and authenticated final receipts require further reviewed implementation.

No generic relay command or arbitrary payload is authorized. The provider relay is not confirmed deployed; a reviewed manual Netcup operation or a later specifically authorized, allowlisted service adapter is required. Never copy the upstream CI job into our pipeline.
