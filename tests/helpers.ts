import { readFileSync } from "node:fs";
import { cp, mkdtemp, realpath } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { Client } from "@modelcontextprotocol/client";
import { StdioClientTransport } from "@modelcontextprotocol/client/stdio";

export const repo = join(import.meta.dir, "..");
export const fakeGodot = join(repo, "tests", "fakes", "fake-godot.sh");
export const fakeDotnet = join(repo, "tests", "fakes", "fake-dotnet.sh");

// Fixtures are copied so `.godot/` never lands in the repo (plan D4).
export async function copyFixture(
  name = "gd",
  prefix = "godot-mcp-",
): Promise<string> {
  const dir = await mkdtemp(join(tmpdir(), prefix));
  await cp(join(repo, "fixtures", name), dir, { recursive: true });
  return await realpath(dir);
}

// Spawns a separate server process, as a Claude session would.
export async function connect(
  env: Record<string, string> = {},
): Promise<Client> {
  const client = new Client({ name: "godot-mcp-test", version: "0.0.0" });
  await client.connect(
    new StdioClientTransport({
      command: process.execPath,
      args: [join(repo, "src", "server.ts")],
      cwd: repo,
      // The SDK passes the server only the variables named here (plus a short default list), so the root warning
      // switch has to be set here to reach the engine. Godot warns when it runs as root, as in the CI container.
      env: { GODOT_SILENCE_ROOT_WARNING: "1", ...env },
    }),
  );
  return client;
}

// A zombie still answers kill(pid, 0). In a container whose PID 1 does not reap orphans (the CI job), a killed
// grandchild stays a zombie for good, so read the state from /proc where there is one.
export function isAlive(pid: number): boolean {
  try {
    process.kill(pid, 0);
  } catch {
    return false;
  }
  try {
    const stat = readFileSync(`/proc/${pid}/stat`, "utf8");
    // "pid (comm) S ...": comm may hold spaces and parentheses, so the state follows the last ")".
    return stat.charAt(stat.lastIndexOf(")") + 2) !== "Z";
  } catch {
    // No /proc (macOS), or the process went away since kill: kill's answer stands, and waitFor asks again.
    return true;
  }
}

// As root, chmod cannot make a write fail, so tests that rely on a read-only path prove nothing.
export const isRoot = process.getuid?.() === 0;

export async function waitFor<T>(
  probe: () => Promise<T | undefined> | T | undefined,
  timeoutMs = 5000,
): Promise<T> {
  const deadline = Date.now() + timeoutMs;
  for (;;) {
    const value = await probe();
    if (value !== undefined) return value;
    if (Date.now() > deadline) throw new Error("waitFor timed out");
    await Bun.sleep(25);
  }
}

export async function readPid(file: string): Promise<number | undefined> {
  const text = await Bun.file(file)
    .text()
    .catch(() => "");
  return text.trim() === "" ? undefined : Number(text);
}
