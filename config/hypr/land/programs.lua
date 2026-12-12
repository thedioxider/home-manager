M = {}

M.terminal = "kitty"
M.term_launch = M.terminal .. " sh -c"
M.drun = "gtk-launch"

M.launcher = "rofi -show drun"
M.clipboard = "rofi-clipboard"
M.emoji_picker = "rofimoji"

M.screenshot_region = "spectacle"
M.screenshot_window = "spectacle -u"
M.file_manager = "nemo"
M.browser = M.drun .. " app.zen_browser.zen.desktop"

return M
