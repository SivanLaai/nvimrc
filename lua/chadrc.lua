-- This file needs to have same structure as nvconfig.lua
-- https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua
-- Please read that file to know all available options :(

local highlights = require "highlights"

---@type ChadrcConfig
local M = {}

M.base46 = {
	theme = "bearded-arc",

	-- hl_override = {
	-- 	Comment = { italic = true },
	-- 	["@comment"] = { italic = true },
	-- },
}

-- M.nvdash = { load_on_startup = true }
-- M.ui = {
--       tabufline = {
--          lazyload = false
--      }
-- }

M.ui = {
	theme = "bearded-arc",
	theme_toggle = { "onedark", "bearded-arc" },

	hl_override = highlights.override,
	hl_add = highlights.add,
	-- nvdash (dashboard)
	nvdash = {
	  load_on_startup = true,

	  header = {
	   "                                                        ",
	   "                                                        ",
	   " ███╗   ██╗ ███████╗ ██████╗  ██╗   ██╗ ██╗ ███╗   ███╗ ",
	   " ████╗  ██║ ██╔════╝██╔═══██╗ ██║   ██║ ██║ ████╗ ████║ ",
	   " ██╔██╗ ██║ █████╗  ██║   ██║ ██║   ██║ ██║ ██╔████╔██║ ",
	   " ██║╚██╗██║ ██╔══╝  ██║   ██║ ╚██╗ ██╔╝ ██║ ██║╚██╔╝██║ ",
	   " ██║ ╚████║ ███████╗╚██████╔╝  ╚████╔╝  ██║ ██║ ╚═╝ ██║ ",
	   " ╚═╝  ╚═══╝ ╚══════╝ ╚═════╝    ╚═══╝   ╚═╝ ╚═╝     ╚═╝ ",
	   "                                                        ",
	   "                                                        ",
	  },

	  buttons = {
		{ "  Find File", "<leader> f f", "Telescope find_files" },
		{ "  Recent Files", "<leader> f o", "Telescope oldfiles" },
		{ "  Find Word", "<leader> f w", "Telescope live_grep" },
		{ "  Projects", "<leader> f p", "Telescope projects" },
		{ "  Bookmarks", "<leader> b m", "Telescope marks" },
		{ "  Themes", "<leader> t h", "Telescope themes" },
		{ "  Mappings", "<leader> c h", "NvCheatsheet" },
	  },

	},
  }

return M
