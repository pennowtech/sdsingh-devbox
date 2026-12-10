-- Space n (notification history): wrapped plain text, no markdown rendering, no diagnostics
return {
  "folke/snacks.nvim",
  opts = {
    picker = {
      sources = {
        notifications = {
          preview = function(ctx)
            ctx.preview:reset()
            ctx.preview:set_lines(vim.split(ctx.item.preview.text, "\n"))
            vim.diagnostic.enable(false, { bufnr = ctx.buf })
          end,
          win = {
            list = { wo = { wrap = true, linebreak = true, breakindent = true } },
            preview = { wo = { wrap = true, linebreak = true, number = false, relativenumber = false, signcolumn = "no", statuscolumn = "", conceallevel = 0 } },
          },
        },
      },
    },
  },
}
