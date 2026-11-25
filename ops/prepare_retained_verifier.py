#!/usr/bin/env python3
"""Prepare a retention-only modification of the exact pinned upstream verifier.

No Lean or Lake is run by this preparation script. The derived script is
written in an isolated run directory on Netcup, not into upstream source.
"""
import argparse
import ast
import hashlib
from pathlib import Path

BLOB = "2e8e09eb37f25eb13c5f4ee0887de084a687e87e"
REPLACEMENTS = [
  [
    "ROOT = Path(__file__).resolve().parents[1]",
    "ROOT = Path(os.environ[\"FAST_RH_UPSTREAM_ROOT\"]).resolve()"
  ],
  [
    "def run_check(archive, compiled, sandbox):",
    "def run_check(archive, compiled, sandbox, retain_local):"
  ],
  [
    "        subprocess.run([*command, lean.with_name(\"leanchecker\"), \"-v\", ENDPOINT], env=env, cwd=output, check=True)\n",
    "        subprocess.run([*command, lean.with_name(\"leanchecker\"), \"-v\", ENDPOINT], env=env, cwd=output, check=True)\n        # FAST_RH modification: retain local outputs only after replay returns zero.\n        if any(p.is_symlink() for p in output.rglob(\"*\")):\n            raise ValueError(\"Unexpected symlink in local outputs\")\n        retain_local.mkdir(mode=0o700, exist_ok=False)\n        lib = retain_local / \"lib\" / \"lean\"\n        shutil.copytree(output, lib)\n        (retain_local / \"archive-source-closure.tsv\").write_text(\n            \"\".join(f\"{module}\\t{archive_hashes[module]}\\n\" for module in sorted(archive_hashes)))\n        (retain_local / \"local-source-closure.tsv\").write_text(\n            \"\".join(f\"{module}\\t{path.relative_to(ROOT).as_posix()}\\t{hashlib.sha256(path.read_bytes()).hexdigest()}\\n\"\n                    for module, path in sorted(local_sources.items())))\n        with (retain_local / \"local-binary.sha256\").open(\"w\") as f:\n            for path in sorted(lib.rglob(\"*\")):\n                if path.is_file():\n                    f.write(f\"{hashlib.sha256(path.read_bytes()).hexdigest()}  {path.relative_to(retain_local).as_posix()}\\n\")\n        (retain_local / \"STATUS\").write_text(\"LOCAL_BINARY_CANDIDATE_ONLY\\n\")\n"
  ],
  [
    "    args = parser.parse_args()\n    run_check(args.archive.resolve(), args.compiled_objects.resolve(), args.sandbox)",
    "    parser.add_argument(\"--retain-local\", type=Path, required=True)\n    args = parser.parse_args()\n    if not args.sandbox:\n        parser.error(\"FAST_RH retention requires --sandbox\")\n    run_check(args.archive.resolve(), args.compiled_objects.resolve(), args.sandbox, args.retain_local.resolve())"
  ]
]

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("upstream", type=Path)
    parser.add_argument("destination", type=Path)
    args = parser.parse_args()
    original = args.upstream / "scripts" / "verify_alpoge_archive_rh.py"
    data = original.read_bytes()
    header = f"blob {len(data)}\0".encode()
    if hashlib.sha1(header + data).hexdigest() != BLOB:
        raise SystemExit("PINNED_VERIFIER_BLOB_MISMATCH")
    text = data.decode("utf-8")
    for old, new in REPLACEMENTS:
        if text.count(old) != 1:
            raise SystemExit("PINNED_VERIFIER_ANCHOR_MISMATCH")
        text = text.replace(old, new)
    text = text.replace("#!/usr/bin/env python3\n", "#!/usr/bin/env python3\n# FAST_RH modified copy: retention only; original upstream Apache-2.0. See upstream LICENSE.\n", 1)
    ast.parse(text, filename=str(args.destination))
    with args.destination.open("x", encoding="utf-8") as output:
        output.write(text)

if __name__ == "__main__":
    main()
