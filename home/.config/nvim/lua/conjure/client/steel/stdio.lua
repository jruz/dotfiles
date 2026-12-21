local scheme = require("conjure.client.scheme.stdio")
local client = vim.tbl_extend("force", {}, scheme)

client["eval-str"] = function(opts)
  return scheme["eval-str"](vim.tbl_extend("force", opts, {
    code = "(begin\n" .. opts.code .. "\n)",
  }))
end

return client
