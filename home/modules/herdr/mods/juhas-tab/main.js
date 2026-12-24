// Opens Juhas in a new tab for the focused tab's folder. The new tab has no terminal, so Juhas
// gets the folder and the source tab, where it looks for the agent to send comments to.
import { View, div } from "gpui-kit";
import { checking, closeOverlay, focused, panes, props, run, spaces } from "herdr";

export default class JuhasTab extends View {
  init() {
    if (checking()) return;
    closeOverlay(props().overlay);
    const focus = focused();
    const space = spaces().find((candidate) => candidate.id === focus?.space);
    const terminal = panes().find((pane) => pane.tab === focus?.tab && pane.cwd);
    const folder = focus?.cwd ?? terminal?.cwd ?? space?.folder;
    const machine = space?.machine ?? null;
    const spaceId = focus?.space ?? null;
    const tabId = focus?.tab ?? null;
    run("tab.new", {
      name: folder ? `Review · ${folder.split("/").at(-1)}` : "Review",
      mod: "juhas",
      props: {
        folder,
        machine,
        reviewContext: {
          key: JSON.stringify([spaceId, tabId, machine, folder]),
          spaceId,
          tabId,
          machine,
          folder,
        },
      },
    });
  }

  render() {
    return div();
  }
}
