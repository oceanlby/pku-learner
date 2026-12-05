"""Replace the existing v1.1.1 Mac assets and their checksums without breaking old URLs."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import zipfile

REPO = "oceanlby/pku-learner"
TAG = "v1.1.1"
RELEASE = f"repos/{REPO}/releases/463083586"
ASSET = f"repos/{REPO}/releases/assets"
MANUAL_SUMS = "SHA256SUMS-mac-manual-r1.txt"
MAIN_SUMS = "SHA256SUMS.txt"


def api(route, *options, data=None):
    return json.loads(subprocess.check_output(["gh", "api", route, *options], input=data))


def release():
    result = api(RELEASE)
    if result["tag_name"] != TAG or result["draft"] or result.get("immutable"):
        raise RuntimeError("The target must be the mutable public v1.1.1 release.")
    return result


def assets_by_name(release_data):
    return {asset["name"]: asset for asset in release_data["assets"]}


def digest(path):
    with path.open("rb") as handle:
        return "sha256:" + hashlib.file_digest(handle, "sha256").hexdigest()


def read_checksums(content):
    result = {}
    for line in content.splitlines():
        value, name = line.split()
        if not re.fullmatch(r"[0-9a-f]{64}", value) or name in result:
            raise ValueError(f"Invalid checksum for {name}")
        result[name] = "sha256:" + value
    return result


def rename_asset(asset_id, name):
    api(f"{ASSET}/{asset_id}", "--method", "PATCH", "-f", f"name={name}")


def delete_asset(asset_id):
    subprocess.run(["gh", "api", "--method", "DELETE", f"{ASSET}/{asset_id}"], check=True)


def update_notes(body):
    payload = json.dumps({"body": body}).encode()
    result = api(RELEASE, "--method", "PATCH", "--input", "-", data=payload)
    if result["body"] != body:
        raise RuntimeError("Release notes did not match after updating.")


def replace(build_dir, upload_dir):
    original = release()
    old = assets_by_name(original)
    files = {}
    for arch in ("arm64", "x64"):
        prefix = f"pku-learner-1.1.1-mac-{arch}"
        source = build_dir / f"mac-release-{arch}"
        recorded = read_checksums((source / "checksums.txt").read_text())
        names = [f"{prefix}.dmg", f"{prefix}.zip"]
        if set(recorded) != set(names):
            raise ValueError(f"Unexpected {arch} build output.")
        for name in names:
            path = source / name
            if digest(path) != recorded[name]:
                raise ValueError(f"Build checksum mismatch: {name}")
            files[name] = path
        alias = upload_dir / f"pku-learner-1.1.1-manual-r1-mac-{arch}.dmg"
        os.link(files[names[0]], alias)
        files[alias.name] = alias

    new_hashes = {name: digest(path) for name, path in files.items()}
    for checksum, expected in [
        (MAIN_SUMS, {name for name in files if "manual-r1" not in name}),
        (MANUAL_SUMS, {name for name in files if "manual-r1" in name}),
    ]:
        previous = old[checksum]
        raw = subprocess.check_output(["gh", "api", f"{ASSET}/{previous['id']}", "-H", "Accept: application/octet-stream"])
        if "sha256:" + hashlib.sha256(raw).hexdigest() != previous["digest"]:
            raise ValueError(f"Release checksum file changed: {checksum}")
        entries = read_checksums(raw.decode("ascii"))
        if not expected.issubset(entries):
            raise ValueError(f"Missing Mac entries in {checksum}")
        for name in entries:
            if entries[name] != old[name]["digest"]:
                raise ValueError(f"Original checksum mismatch: {name}")
            if name in expected:
                entries[name] = new_hashes[name]
        path = upload_dir / checksum
        path.write_text("".join(f"{value[7:]}  {name}\n" for name, value in entries.items()), encoding="ascii")
        files[checksum] = path
        new_hashes[checksum] = digest(path)

    marker = "## PKU Learner 1.1.1"
    body = original["body"]
    if body.count(marker) != 1 or not body.startswith("## "):
        raise ValueError("Unexpected release note structure.")
    original_notes = body[body.index(marker):].replace(
        "原始发布文件的校验值见 `SHA256SUMS.txt`，新增 Mac 手动安装包使用上方独立校验清单。",
        "正式下载文件的校验值见 `SHA256SUMS.txt`。旧链接中的 `manual-r1` 文件名使用上方手动包校验清单。")
    guide = Path(__file__).with_name("notes.md").read_text(encoding="utf-8").strip()
    versions = {"arm64": "26", "x64": "15"}
    log_archive = Path(os.environ["RUNNER_TEMP"]) / "mac-build-logs.zip"
    if zipfile.is_zipfile(log_archive):
        with zipfile.ZipFile(log_archive) as logs:
            for log in logs.namelist():
                for arch in versions:
                    if arch in log and log.endswith(".txt"):
                        version = re.search(rb"ProductVersion:\s*([\d.]+)", logs.read(log))
                        if version:
                            versions[arch] = version[1].decode("ascii")
    for arch in ("arm64", "x64"):
        guide = guide.replace("{{" + arch + "_short}}", new_hashes[f"pku-learner-1.1.1-mac-{arch}.dmg"][7:19])
        guide = guide.replace("{{" + arch + "_os}}", versions[arch])
    new_body = guide + "\n\n" + original_notes
    tag = ".retired-" + os.environ["GITHUB_RUN_ID"]
    changed = []
    try:
        for name, path in files.items():
            if new_hashes[name] == old[name]["digest"]:
                continue
            before = assets_by_name(release())
            if before.get(name, {}).get("id") != old[name]["id"] or name + tag in before:
                raise RuntimeError(f"Concurrent change to {name}.")
            changed.append(name)
            # Keep the old asset by ID until ALL replacements, both manifests and notes are verified.
            rename_asset(old[name]["id"], name + tag)
            subprocess.run(["gh", "release", "upload", TAG, str(path), "--repo", REPO], check=True)
            actual = assets_by_name(release())[name]
            if actual["digest"] != new_hashes[name] or actual["size"] != path.stat().st_size:
                raise ValueError(f"Uploaded asset failed verification: {name}")
        current = release()
        items = assets_by_name(current)
        if current["body"] != body or any(items[name]["digest"] != value for name, value in new_hashes.items()):
            raise RuntimeError("Release changed before updating the notes.")
        update_notes(new_body)
    except Exception:
        for name in reversed(changed):
            items = assets_by_name(release())
            active = items.get(name)
            if active and active["id"] == old[name]["id"]:
                continue
            if items.get(name + tag, {}).get("id") != old[name]["id"]:
                raise RuntimeError(f"Rollback conflict for {name}")
            if active:
                if active["digest"] != new_hashes[name] and active["state"] != "starter":
                    raise RuntimeError(f"Unexpected concurrent upload for {name}")
                delete_asset(active["id"])
            rename_asset(old[name]["id"], name)
        if release()["body"] == new_body and new_body != body:
            update_notes(body)
        raise

    for name in changed:
        retired = api(f"{ASSET}/{old[name]['id']}")
        if retired["name"] != name + tag or retired["digest"] != old[name]["digest"]:
            raise RuntimeError(f"Unexpected retired asset: {name}")
        delete_asset(retired["id"])
    final = release()
    published = assets_by_name(final)
    if set(published) != set(old) or final["body"] != new_body:
        raise RuntimeError("Unexpected final release inventory.")
    for name, item in published.items():
        if item["digest"] != new_hashes.get(name, old[name]["digest"]):
            raise RuntimeError(f"Final content mismatch: {name}")
        if name not in new_hashes and item["id"] != old[name]["id"]:
            raise RuntimeError(f"Unexpected change to non-Mac asset: {name}")
    print("Replaced the existing release files and verified the complete asset inventory.", flush=True)
    for name, value in new_hashes.items():
        print(value, name)


if __name__ == "__main__":
    if os.environ["GITHUB_REPOSITORY"] != REPO:
        raise SystemExit("Unexpected repository.")
    build = Path("dist").resolve()
    with tempfile.TemporaryDirectory(dir=build) as folder:
        replace(build, Path(folder))
