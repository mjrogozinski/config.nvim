return {
  'ray-x/go.nvim',
  ft = { 'go', 'gomod', 'gosum', 'gowork', 'gotmpl' },
  dependencies = {
    'ray-x/guihua.lua',
    'neovim/nvim-lspconfig',
    'nvim-treesitter/nvim-treesitter',
  },
  opts = {
    -- Keep LSP setup and keymaps in the shared configuration.
    lsp_cfg = false,
    lsp_keymaps = false,
    -- Neotest configures Go debugging through nvim-dap-go.
    dap_debug = false,
  },
}
