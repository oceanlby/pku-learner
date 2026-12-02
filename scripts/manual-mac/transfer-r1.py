"""Append only the three verified manual v1.1.1 files. Existing assets are immutable."""
import hashlib
import http.client
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
from urllib.parse import quote
import zipfile

REPO = "oceanlby/pku-learner"
REPO_ID = 1463064837
RELEASE_ID = 463083586
TAG = "v1.1.1"
RUN = 46838463388
SOURCE_COMMIT = "1344f386d6a5e0ae4d4f92f7ac1692ba477592b1"
SOURCE_BRANCH = "qa/manual-mac-1.1.1-20261202-080730"
TRANSFER_BRANCH = "qa/transfer-manual-r1-46838463388"
MANIFEST = "SHA256SUMS-mac-manual-r1.txt"
MANIFEST_SHA = "40446959ca6e4e09fd24e09a3a7e45e90f14713e0c72fc04490268b419f2e10e"

# Each entry pins the immutable Actions archive and the actual disk image independently.
CANDIDATES = {
    "arm64": (15582224191, 347060015, "1eba20a43326cbf754a8474422c9cf01d212a1cb5be44836bd9357a482991e26",
              347058725, "f93efa6dcfbf3d730b0106798240fda71c8667452e766af064c852d03b684356"),
    "x64": (15582474086, 361344122, "35cc09363eb09ce2da7f82bababa2b2995719275eaaa48a79dd17203cf2000f2",
            361342845, "99c68de74b4f2b55cffe19cf1fe038fdc3781dc34b2ec82bc81316b8bdea5ad9"),
}
ORIGINALS = {
    "pku-learner-1.1.1-android.apk": (811830331, "8da106e6e8ec83cba42d485a5203a3cee3724fa9d0c36cee8278f2f557f3d651"),
    "pku-learner-1.1.1-ios-unsigned.ipa": (811830329, "29c1b8bc5c0d55bdbf0e42b1334647ef453fc4200d44dee0df3606b7e6bbb57c"),
    "pku-learner-1.1.1-linux-x86_64.AppImage": (811830772, "b6871064c71a2d5bb4e488faa71da49cffb8e157d85c75ad9539fbb86888cfc0"),
    "pku-learner-1.1.1-mac-arm64.dmg": (811830778, "c45759a2731d4232f2dfe38fd0867245477c60c761eeef14bcc13d286f5abaf1"),
    "pku-learner-1.1.1-mac-arm64.zip": (811830827, "8781a66b2f45b9ff52e5041f13d5435341f5dd01da2ea1e91433f6b65c27fb29"),
    "pku-learner-1.1.1-mac-x64.dmg": (811831534, "cd16fb024e5663502c0bb232c766251119ad90f6e574b2f8d3e5762f3be9d092"),
    "pku-learner-1.1.1-mac-x64.zip": (811831658, "7e31541d31d914c32360bde80bc98cbf93920fab677987f3df203baba2309d65"),
    "pku-learner-Setup-1.1.1-win-x64.exe": (811831903, "0785a167a18364d7231de8576053cd4cc72cae0474d26bf598eec168e9a99f3b"),
    "SHA256SUMS.txt": (811832199, "2503c7b69d117ec30f479cc7ff65e68e488d92d134c71ef763f107ed8e621bac"),
}

def require(ok, message):
    if not ok:
        raise RuntimeError(message)

def basename(arch):
    return f"pku-learner-1.1.1-manual-r1-mac-{arch}"

def expected_files():
    return {**{basename(a) + ".dmg": (v[3], v[4]) for a, v in CANDIDATES.items()},
            MANIFEST: (214, MANIFEST_SHA)}

def checksum_text():
    return "".join(f"{entry[4]}  {basename(arch)}.dmg\n" for arch, entry in CANDIDATES.items()).encode("ascii")

def api(route):
    return json.loads(subprocess.check_output(["gh", "api", f"repos/{REPO}{route}"]))

def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()

def check_asset(asset, name, size, sha):
    require(asset["name"] == name and asset["state"] == "uploaded" and asset["size"] == size
            and asset.get("digest") == "sha256:" + sha, f"Release asset conflicts with verified bytes: {name}")

def check_assets(assets):
    for name, (asset_id, sha) in ORIGINALS.items():
        old = assets.get(name, {})
        require(old.get("id") == asset_id and old.get("digest") == "sha256:" + sha
                and old.get("state") == "uploaded", f"Original release asset changed: {name}")
    for name, (size, sha) in expected_files().items():
        if name in assets:
            check_asset(assets[name], name, size, sha)

def release_assets():
    assets = {}
    page = 1
    while True:
        batch = api(f"/releases/{RELEASE_ID}/assets?per_page=100&page={page}")
        for item in batch:
            require(item["name"] not in assets, "Duplicate release asset name")
            assets[item["name"]] = item
        if len(batch) < 100:
            break
        page += 1
    return assets

def release_state():
    release = api("/releases/tags/" + TAG)
    require(release["id"] == RELEASE_ID and release["tag_name"] == TAG and not release["draft"]
            and not release["prerelease"], "Wrong release identity or state")
    assets = release_assets()
    check_assets(assets)
    return release, assets

def fetch_candidates(folder):
    run = api(f"/actions/runs/{RUN}")
    require(run["id"] == RUN and run["head_sha"] == SOURCE_COMMIT and run["head_branch"] == SOURCE_BRANCH
            and run["repository"]["id"] == REPO_ID and run["head_repository"]["id"] == REPO_ID
            and run["path"] == ".github/workflows/mac-manual-candidate.yml" and run["conclusion"] == "success",
            "Unexpected or incomplete source workflow")
    for arch, (aid, archive_size, archive_sha, size, sha) in CANDIDATES.items():
        artifact = api(f"/actions/artifacts/{aid}")
        require(artifact["id"] == aid and artifact["name"] == basename(arch) and not artifact["expired"]
                and artifact["workflow_run"]["id"] == RUN and artifact["size_in_bytes"] == archive_size
                and artifact.get("digest") == "sha256:" + archive_sha, f"Unexpected {arch} artifact metadata")
        archive = folder / (arch + "-transport.zip")
        with archive.open("wb") as output:
            subprocess.run(["gh", "api", f"repos/{REPO}/actions/artifacts/{aid}/zip"], stdout=output, check=True)
        require(archive.stat().st_size == archive_size and digest(archive) == archive_sha, f"Invalid {arch} archive bytes")
        name = basename(arch) + ".dmg"
        target = folder / name
        with zipfile.ZipFile(archive) as source:
            require(source.namelist().count(name) == 1 and source.getinfo(name).file_size == size,
                    f"Incorrect image entry in {arch} archive")
            require(source.read("SHA256SUMS.txt") == f"{sha}  {name}\n".encode(), "Unexpected artifact manifest")
            with source.open(name) as src, target.open("wb") as dst:
                shutil.copyfileobj(src, dst)
        require(target.stat().st_size == size and digest(target) == sha, f"Incorrect {arch} DMG")
        archive.unlink()
    (folder / MANIFEST).write_bytes(checksum_text())
    require((folder / MANIFEST).stat().st_size == 214 and digest(folder / MANIFEST) == MANIFEST_SHA,
            "Incorrect companion manifest")

def append_file(path):
    conn = http.client.HTTPSConnection("uploads.github.com", timeout=300, blocksize=1024 * 1024)
    try:
        headers = {"Authorization": "Bearer " + os.environ["GH_TOKEN"], "Accept": "application/vnd.github+json",
                   "User-Agent": "PKU-Learner-release-transfer", "X-GitHub-Api-Version": "2022-11-28",
                   "Content-Length": str(path.stat().st_size),
                   "Content-Type": "text/plain; charset=utf-8" if path.name == MANIFEST else "application/octet-stream"}
        with path.open("rb") as data:
            conn.request("POST", f"/repos/{REPO}/releases/{RELEASE_ID}/assets?name={quote(path.name)}",
                         body=data, headers=headers)
            response = conn.getresponse()
            body = response.read()
        if response.status == 201:
            item = json.loads(body)
            require(item["name"] == path.name and item["size"] == path.stat().st_size, "Unexpected upload response")
        elif response.status != 422:
            raise RuntimeError(f"Upload of {path.name} returned HTTP {response.status}")
    finally:
        conn.close()
    # A 422 may mean another run inserted the same asset. Only accept verified bytes.
    for attempt in range(5):
        existing = release_assets().get(path.name)
        if existing and existing.get("digest"):
            check_asset(existing, path.name, *expected_files()[path.name])
            return
        time.sleep(2 ** attempt)
    raise RuntimeError(f"Could not verify {path.name}. No existing asset will be replaced.")

def main():
    require(os.getenv("GITHUB_REPOSITORY") == REPO and os.getenv("GITHUB_REF") == "refs/heads/" + TRANSFER_BRANCH
            and os.getenv("GITHUB_EVENT_NAME") == "push" and os.getenv("GITHUB_ACTIONS") == "true",
            "This transfer requires the designated public branch job")
    repository = api("")
    require(repository["id"] == REPO_ID and repository["full_name"] == REPO and not repository["private"],
            "Wrong destination repository")
    before, assets = release_state()
    if all(name in assets for name in expected_files()):
        print("All three verified files are already present.")
        return
    require(not before.get("immutable"), "GitHub has marked this published release immutable")
    with tempfile.TemporaryDirectory() as temp:
        folder = Path(temp)
        fetch_candidates(folder)
        for name in expected_files():
            _, current = release_state()
            if name not in current:
                append_file(folder / name)
            print("Verified release asset:", name)
    _, current = release_state()
    require(all(name in current for name in expected_files()), "Release inventory is incomplete")

if __name__ == "__main__":
    main()
