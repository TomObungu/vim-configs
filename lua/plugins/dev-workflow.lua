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

  -- 2. Debugging (tasks and launch configs are handled by lua/vscode)
  {
  "mfussenegger/nvim-dap",
  lazy = false,
  dependencies = { "rcarriga/nvim-dap-ui", "nvim-neotest/nvim-nio", "theHamsta/nvim-dap-virtual-text" },
  config = function()
    local dap, dapui, vscode = require("dap"), require("dapui"), require("vscode")

    -- Use the CodeLLDB that the VSCodium extension already installed.
    -- "gdb" configurations go through it too: gdb's own adapter was unreliable
    local found = vim.fn.glob("~/.vscode-oss/extensions/vadimcn.vscode-lldb-*/adapter/codelldb", true, true)
    if #found > 0 then
      dap.adapters.lldb = { type = "executable", command = found[#found] }
      dap.adapters.gdb = dap.adapters.lldb
    else
      vim.notify("CodeLLDB not found: install it in VSCodium", vim.log.levels.WARN)
    end

    dapui.setup()
    require("nvim-dap-virtual-text").setup() -- values shown beside your code
    dap.listeners.before.launch.ui = function() dapui.open() end
    dap.listeners.before.attach.ui = function() dapui.open() end
    -- The panels stay open after the program ends so you can read the output

    vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
    vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticWarn", linehl = "Visual" })
    vim.opt.signcolumn = "yes"
    vim.opt.mouse = "a"

    local function map(keys, fn, desc)
      for _, key in ipairs(type(keys) == "table" and keys or { keys }) do
        vim.keymap.set("n", key, fn, { desc = desc })
      end
    end
    local function stop()
      dap.terminate()
      dapui.close()
    end
    map("<F5>", vscode.continue, "Debug: start / continue")
    map("<leader>dd", vscode.pick_config, "Debug: choose configuration")
    map({ "<S-F5>", "<F17>", "<leader>dq" }, stop, "Debug: stop and close")
    map("<F9>", dap.toggle_breakpoint, "Debug: breakpoint")
    map("<F10>", dap.step_over, "Debug: step over")
    map("<F11>", dap.step_into, "Debug: step into")
    map({ "<S-F11>", "<F23>", "<leader>dO" }, dap.step_out, "Debug: step out")
    map("<F7>", vscode.build, "Run default build task")
    map("<leader>dt", vscode.pick_task, "Choose a task")
    map("<leader>du", dapui.toggle, "Debug: toggle panels")
    map("<leader>dh", function() require("dapui").eval() end, "Debug: inspect value")

    -- Your previous keys
    map("<leader>db", dap.toggle_breakpoint, "Debug: breakpoint")
    map("<leader>dc", vscode.continue, "Debug: start / continue")
    map("<leader>di", dap.step_into, "Debug: step into")
    map("<leader>do", dap.step_over, "Debug: step over")

    vscode.setup()
  end
  },
}
