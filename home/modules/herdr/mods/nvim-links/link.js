import { openInNvim } from "./open-in-nvim.js";

export async function handleLink({ link, source }) {
  if (!link.path || !source.tab) return "pass";
  await openInNvim(source.tab, link.path, link.line, link.column);
  return "handled";
}
