"""Run, test or package the direct recommendation experiment from the fork's CloudBase source."""
import argparse
from getpass import getpass
import os
from pathlib import Path
from shutil import copyfile
import subprocess
import sys
import tarfile
import tempfile
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]


def run(target, *command):
    subprocess.run(command, cwd=target, check=True)


def package(target, output):
    # Preserve the existing Linux bootstrap mode, pinned modules and PostgreSQL adapter.
    entry = "dist/server/index.js"
    with ZipFile(ROOT / "dachuan-cloudbase-full.zip") as original:
        original.getinfo(entry)
        with ZipFile(output, "x") as bundle:
            for info in original.infolist():
                data = (target / entry).read_bytes() if info.filename == entry else original.read(info)
                bundle.writestr(info, data)
    print(output, flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--test", action="store_true")
    mode.add_argument("--package", type=Path, metavar="OUTPUT.zip")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory(prefix="dachuan-direct-") as directory:
        with tarfile.open(ROOT / "dachuan-cloudbase-source.tar.gz", "r:gz") as source:
            source.extractall(directory, filter="data")
        target = Path(directory) / "dachuan-cloudbase"
        run(target, "git", "-c", "core.autocrlf=false", "apply", "--no-index", str(HERE / "integration.patch"))
        copyfile(HERE / "direct-recommendation.mjs", target / "direct-recommendation.mjs")
        run(target, "node", "build.mjs")
        if args.test:
            copyfile(HERE / "direct.test.mjs", target / "direct.test.mjs")
            run(target, "node", "--test", "direct.test.mjs", "public-food-api.test.mjs", "deepseek-search.test.mjs")
        elif args.package:
            package(target, args.package.resolve())
        else:
            env = os.environ.copy()
            if not env.get("DEEPSEEK_API_KEY") and sys.stdin.isatty():
                env["DEEPSEEK_API_KEY"] = getpass("DeepSeek API key (hidden, local session only): ").strip()
            print("直接推荐 http://127.0.0.1:3000/direct   原版 http://127.0.0.1:3000/#ai", flush=True)
            subprocess.run(["node", "local.mjs", "--port", "3000"], cwd=target, env=env, check=True)


if __name__ == "__main__":
    main()
