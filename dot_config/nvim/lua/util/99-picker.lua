-- 99.nvim only ships fzf-lua/telescope pickers. We use snacks, which overrides
-- vim.ui.select, so drive the shared picker util through that instead.
local pickers_util = require("99.extensions.pickers")

local M = {}

--- @param provider _99.Providers.BaseProvider?
function M.select_model(provider)
  pickers_util.get_models(provider, function(models, current)
    vim.ui.select(models, {
      prompt = "99: Select Model (current: " .. current .. ")",
    }, function(choice)
      if not choice then
        return
      end
      pickers_util.on_model_selected(choice)
    end)
  end)
end

function M.select_provider()
  local info = pickers_util.get_providers()

  vim.ui.select(info.names, {
    prompt = "99: Select Provider (current: " .. info.current .. ")",
  }, function(choice)
    if not choice then
      return
    end
    pickers_util.on_provider_selected(choice, info.lookup)
  end)
end

return M
