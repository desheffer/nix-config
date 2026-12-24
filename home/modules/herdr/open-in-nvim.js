// Opens a file in an nvim that runs in a terminal of the tab, or in a new nvim pane when no nvim
// answers on its socket. neovim-config makes nvim listen on
// $XDG_RUNTIME_DIR/nvim-$HC_TERMINAL_ID.sock.
import { exec, panes, run } from "herdr";

export async function openInNvim(tab, file, line, column) {
  const cursorCommands = line ? [`call cursor(${line}, ${column ?? 1})`] : [];
  // The mod API cannot read environment variables.
  const runtimeDirectory = (await exec("sh", ["-c", "echo $XDG_RUNTIME_DIR"])).stdout.trim();
  for (const pane of panes().filter((pane) => pane.tab === tab && pane.program.key === "nvim")) {
    const socket = `${runtimeDirectory}/nvim-${pane.terminal}.sock`;
    const expression = `execute(["edit " .. fnameescape(${JSON.stringify(file)})] + ${JSON.stringify(cursorCommands)})`;
    // --remote-expr fails when no nvim answers on the socket, so the loop tries the next pane. A
    // busy nvim does not answer. exec rejects when the timeout ends or nvim cannot start.
    const opened = await exec("nvim", ["--server", socket, "--remote-expr", expression], { timeout: 2000 }).catch(() => null);
    if (opened?.code !== 0) continue;
    run("pane.focus", { pane: pane.pane });
    return;
  }
  run("pane.split", { direction: "right", argv: ["nvim", file, ...cursorCommands.flatMap((command) => ["-c", command])] });
}
