local function repl(action)
  return function()
    require("conjure.client").call(action)
  end
end

local function evaluate(action)
  return function()
    require("conjure.eval")[action]()
  end
end

return function(buffer)
  local paredit = require("nvim-paredit")
  require("which-key").add({
    buffer = buffer,
    { "<space>s", group = "Scheme" },
    { "<space>ss", repl("start"), desc = "Start Steel REPL" },
    { "<space>sq", repl("stop"), desc = "Stop Steel REPL" },
    { "<space>se", evaluate("current-form"), desc = "Evaluate expression" },
    { "<space>sE", evaluate("root-form"), desc = "Evaluate whole function" },
    { "<space>sb", evaluate("buf"), desc = "Evaluate buffer" },
    { "<space>sf", evaluate("file"), desc = "Evaluate saved file" },
    {
      "<space>sl",
      function()
        require("conjure.log").split()
      end,
      desc = "Show REPL log",
    },
    { "<space>sd", "daf", remap = true, desc = "Delete nearest expression (daf)" },
    { "<space>sD", "daF", remap = true, desc = "Delete whole function (daF)" },
    { "<space>sy", "yaF", remap = true, desc = "Copy whole function (yaF)" },
    { "<space>sv", "vaF", remap = true, desc = "Select whole function (vaF)" },
    {
      "<space>sF",
      function()
        require("conform").format({ async = true })
      end,
      desc = "Format buffer",
    },
    { "<space>sp", group = "Structural editing" },
    { "<space>sps", paredit.api.slurp_forwards, desc = "Pull next expression inside" },
    { "<space>spb", paredit.api.barf_forwards, desc = "Push last expression outside" },
    { "<space>spr", paredit.api.raise_form, desc = "Replace parent with expression" },
    { "<space>spx", paredit.unwrap.unwrap_form_under_cursor, desc = "Remove surrounding parentheses" },
    { "<space>sh", group = "Help" },
    { "<space>shc", "<cmd>help conjure<cr>", desc = "Conjure manual" },
    { "<space>shr", "<cmd>help conjure-log<cr>", desc = "REPL log manual" },
    {
      "<space>shp",
      function()
        vim.ui.open("https://github.com/julienvincent/nvim-paredit#configuration")
      end,
      desc = "Structural editing guide",
    },
    {
      "<space>shs",
      function()
        vim.ui.open("https://mattwparas.github.io/steel/book/")
      end,
      desc = "Steel language manual",
    },
    { "<space>se", evaluate("selection"), mode = "x", desc = "Evaluate selection" },
  })
end
