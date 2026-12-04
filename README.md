# Omarchy-HotCorners

An Omarchy shell plugin that runs configured actions when the pointer reaches a
screen corner. It supports hover delays, click actions, right-click overrides,
and custom commands. Settings are read from
`~/.config/omarchy/hot-corners.json`.

Built-in actions can open CMenu or QMenu, toggle Column Control, switch focus
between columns, center or close the focused window, and show the desktop. The
related plugins must be installed for their actions to be available.

Install this directory as
`~/.config/omarchy/plugins/hotcorners` and add
`{"id":"hotcorners"}` to the `plugins` array in
`~/.config/omarchy/shell.json`.
