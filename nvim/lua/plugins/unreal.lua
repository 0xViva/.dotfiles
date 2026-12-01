return {
  "mbwilding/UnrealEngine.nvim",
  lazy = false,
  dependencies = {
    -- optional, this registers the Unreal Engine icon to .uproject files
    "nvim-tree/nvim-web-devicons",
  },
  -- No build_engine(): this engine is an installed (promoted) build, so UBT cannot compile new engine plugin rules; build_plugin() works.
  keys = {
    {
      "<leader>ug",
      function()
        require("unrealengine.commands").generate_lsp()
      end,
      desc = "UnrealEngine: Generate LSP"
    },
    {
      "<leader>ub",
      function()
        require("unrealengine.commands").build()
      end,
      desc = "UnrealEngine: Build"
    },
    {
      "<leader>ur",
      function()
        require("unrealengine.commands").rebuild()
      end,
      desc = "UnrealEngine: Rebuild"
    },
    {
      "<leader>uo",
      function()
        require("unrealengine.commands").open()
      end,
      desc = "UnrealEngine: Open Editor"
    },
    {
      "<leader>uc",
      function()
        require("unrealengine.commands").clean()
      end,
      desc = "UnrealEngine: Clean"
    },
    {
      "<leader>up",
      function()
        require("unrealengine.commands").build_plugin()
      end,
      desc = "UnrealEngine: Build Plugin"
    },
  },
  opts = {
    auto_generate = true,                      -- Auto generates LSP info when detected in CWD | default: false
    auto_build = true,                         -- Auto builds on save | default: false
    engine_path = "/home/ajg/UnrealEngine",    -- Path to your UnrealEngine source directory
    build_type = "Development",                -- Build type: "DebugGame", "Development", or "Shipping"
    with_editor = true,                        -- Build with editor | default: true
    register_icon = true,                      -- Register Unreal Engine icon for .uproject files | default: true
    register_filetypes = true,                 -- Register .uproject and .uplugin as JSON | default: true
    close_on_success = true,                   -- Close terminal split on successful builds | default: true
    environment_variables = nil,               -- Environment variables to pass when launching editor (Linux/Mac only)
  }
}
