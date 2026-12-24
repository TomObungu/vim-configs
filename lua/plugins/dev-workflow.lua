return {
  -- 1. Neo-tree (File Explorer Sidebar)
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      "MunifTanjim/nui.nvim",
    },
    keys = {
      { "<leader>e", "<cmd>Neotree toggle<cr>", desc = "Toggle Explorer" },
    },
    opts = {
      filesystem = {
        follow_current_file = { enabled = true },
        use_libuv_file_watcher = true,
      },
    },
  },

  -- 2. Overseer (Runs VSCodium .vscode/tasks.json)
  {
    "stevearc/overseer.nvim",
    keys = {
      { "<leader>or", "<cmd>OverseerRun<cr>", desc = "Run VSCode Task" },
      { "<leader>ot", "<cmd>OverseerToggle<cr>", desc = "Toggle Task Output" },
    },
    opts = {}, -- Automatically detects .vscode/tasks.json
  },

  -- 3. Visual Debugging (nvim-dap + UI + Inline Variable Values + Mason)
  {
    "mfussenegger/nvim-dap",
    dependencies = {
      "rcarriga/nvim-dap-ui",
      "nvim-neotest/nvim-nio",
      "theHamsta/nvim-dap-virtual-text",
      "jay-babu/mason-nvim-dap.nvim",
    },
    keys = {
      { "<leader>db", function() require("dap").toggle_breakpoint() end, desc = "Toggle Breakpoint" },
      { "<leader>dc", function() require("dap").continue() end, desc = "Debug: Start/Continue" },
      { "<leader>do", function() require("dap").step_over() end, desc = "Debug: Step Over" },
      { "<leader>di", function() require("dap").step_into() end, desc = "Debug: Step Into" },
      { "<leader>du", function() require("dapui").toggle() end, desc = "Debug: Toggle UI" },
    },
    config = function()
      local dap = require("dap")
      local dapui = require("dapui")

      -- Automatically install codelldb via Mason
      require("mason-nvim-dap").setup({
        ensure_installed = { "codelldb" },
        handlers = {},
      })

      dapui.setup()
      require("nvim-dap-virtual-text").setup()

      -- Automatically open/close the visual debug panels when debugging starts/stops
      dap.listeners.before.attach.dapui_config = function() dapui.open() end
      dap.listeners.before.launch.dapui_config = function() dapui.open() end
      dap.listeners.before.event_terminated.dapui_config = function() dapui.close() end
      dap.listeners.before.event_exited.dapui_config = function() dapui.close() end

      -- Sync VSCodium's .vscode/launch.json
      if not dap.adapters.cppdbg then
        dap.adapters.cppdbg = dap.adapters.codelldb
      end
      require("dap.ext.vscode").load_launchjs(nil, {
        codelldb = { "c", "cpp" },
        cppdbg = { "c", "cpp" },
      })
    end,
  },
}
