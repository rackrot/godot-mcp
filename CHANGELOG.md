# Changelog

## [0.1.1] - 2026-12-15

### Documentation

- Install from the latest release's tag, not /releases/latest/download (#15)
## [0.1.0] - 2026-12-15

### Features

- Scaffold MCP server with godot_project_info tool
- Add headless godot_run and godot_import with diagnostics parsing
- *(addon)* Serve MCP over Streamable HTTP from the Godot editor
- *(addon)* Add read tools, value codec, editor log and request cancellation
- *(addon)* Add scene, node and setting mutations with play and stop
- *(addon)* Add script read, create, edit and validate tools
- *(addon)* Add run_headless and import_assets jobs
- *(addon)* Install the agent skill and show the .mcp.json entry
- *(addon)* Add build_dotnet with an MSBuild output parser
- *(addon)* Let create_script and edit_script write .cs files
- *(addon)* Add create_dotnet_project
- *(addon)* Enable_plugin and disable_plugin tools (#1)
- *(addon)* Add_input_action tool (#3)
- *(addon)* Capture_viewport tool (#4)
- *(addon)* Add install_asset tool

### Bug fixes

- *(addon)* Always list build_dotnet so a new csproj needs no restart
- *(addon)* Let rotation_degrees through the editor-property check
- *(addon)* Take the C# spelling of extends and keep the csproj in the root
- *(addon)* Indent a .cs body one level
- *(import)* Skip the language-server port during --import (#2)
- *(addon)* Skip .import files and honour allowNativeCode in install_asset

### Documentation

- Add v0 plan
- Add addon v1 plan
- *(addon)* Write the agent skill and server instructions
- *(issues)* Note why issue 003 leaves global_* helpers out
- Add the MIT license and a README for publishing
- Rewrite the README for addon users
- *(plans)* Record the install_asset native-code, .import and local-header decisions
- *(addon)* Spell out the job-slot risk after a native-code install
