# Local Setup

## Node Runtime

The server's default `node` is v12, while YuraScanner is confirmed to work with Node.js 18. This workspace uses a local Node 18 runtime:

```text
/home/lzn/fcrawler/.tools/node-v18.20.8-linux-x64
```

Dependencies were installed with:

```bash
cd /home/lzn/fcrawler/baselines/yurascanner
PATH=/home/lzn/fcrawler/.tools/node-v18.20.8-linux-x64/bin:$PATH \
PUPPETEER_SKIP_DOWNLOAD=true \
npm ci
```

`PUPPETEER_SKIP_DOWNLOAD=true` is used because the server already has `/usr/bin/google-chrome`.

## CLI Command

The upstream README asks users to run `npm install -g`, which creates a global `yurascanner` command. We did not install into the system Node.js environment because that environment is Node v12.

Instead, this workspace provides a user-local wrapper:

```text
/home/lzn/.local/bin/yurascanner
```

The wrapper executes YuraScanner with the local Node 18 runtime and system Chrome.

If `yurascanner --help` still reports `command not found` in an already-open terminal, refresh the PATH:

```bash
source ~/.bashrc
```

or run it once with:

```bash
PATH="$HOME/.local/bin:$PATH" yurascanner --help
```

New shells should pick up `~/.local/bin` automatically.

## Output Directory

The local YuraScanner copy supports an output-directory override for parallel runs:

```bash
yurascanner <url> --output-dir /tmp/yurascanner-run-001 ...
```

The same setting can be provided as an environment variable:

```bash
YURA_OUTPUT_DIR=/tmp/yurascanner-run-001 node src/main.js <url> ...
```

If neither is provided, YuraScanner keeps the upstream-style default:

```text
/home/lzn/fcrawler/baselines/yurascanner/output/
```
