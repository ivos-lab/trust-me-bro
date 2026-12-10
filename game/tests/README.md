# Tests

Own the automated GdUnit4 test suites. Manual check scenes stay in [`debug/`](../debug/README.md). The Android export preset must leave this folder out, as [Export exclusion](#export-exclusion) describes.

## Layout

Each test suite mirrors the path of the script it tests, under `tests/`, with `_test` added to the file name:

```text
gameplay/lobby/lobby_rules.gd   ->   tests/gameplay/lobby/lobby_rules_test.gd
```

GdUnit4 uses the same mapping when you right-click a function in the script editor and pick **Create Test**, because `project.godot` sets the test folder to `tests` and the naming to snake case.

## Writing a test

A suite is one file per script, named as [Layout](#layout) shows. It `extends GdUnitTestSuite`, and GdUnit4 runs every function in it whose name starts with `test_`. For how to name and write each test, follow the Testing Conventions document in Linear.

## Running the tests

From the repo root, with `godot` standing for your Godot 4.7 executable:

```powershell
godot --headless --path game --import
godot --headless --path game -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests -c --ignoreHeadlessMode
```

Pass `-c` (`--continue`) so a failure in one suite does not stop the remaining suites. The run writes HTML and JUnit XML reports to `game/reports/` (gitignored) and exits with one of these codes:

- `0`: every test passed.
- `100`: at least one test failed or hit an error.
- `101`: every test passed, but a test left orphan nodes (nodes it created and never freed).

GdUnit4 skips a parameterized row whose values do not match the test's parameters, and the run still exits `0`. Check that the summary shows `0 skipped`.

In the editor, open the **GdUnit** dock and press **Run overall tests**, or right-click `tests/` in the FileSystem dock and pick **Run Testsuites**.

## Export exclusion

When you configure the Android export preset (**Project > Export > Android > Resources**), set **Filters to exclude files/folders from project** to:

```text
res://tests/*, res://addons/gdUnit4/*
```
