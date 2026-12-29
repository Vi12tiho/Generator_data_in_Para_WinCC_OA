# WinCC OA Generator Changelog

[Русская версия](CHANGELOG_RU.md)

## 2026-12-29 — Copy and move entire CNS views across Dist systems

**Before** — Selecting the view itself disabled Copy and Move. Each root had to be transferred separately to an existing view.

**After** — Select the top row, choose **Copy…** or **Move…**, then pick another system and an unused view ID. Preview all roots and links. The new view keeps translations, separators and matching group permissions. Move requires explicit confirmation and verifies the entire copy before deleting the original view.

## 2026-12-29 — Copy and move CNS branches across Dist systems

**Before** — Copy and Move listed only views in the source system.

**After** — Choose **Copy…** or **Move…**, then **System ▾**, a view and a parent. Preview the destination links. Missing or incompatible DP/DPE block the operation. Copy keeps the source. Move removes it only after confirmation and verification of the copy. The editor returns to the source system.

## 2026-12-29 — Copy and move branches between CNS views

**Before** — Moving a node only changed its parent in the open view. Copying a branch to another view was unavailable.

**After** — Choose **Copy…** or **Move…**, select a target view and parent, and preview the paths. Copy keeps the source. Moving between views requires confirmation and verifies the copy before removing the source. The target view opens with the new branch selected.

## 2026-12-29 — Move and delete CNS branches

**Before** — Changing a node’s parent was blocked, and only new leaves could be removed from a draft.

**After** — Choose **Move…** and a parent, or select **Delete…**. Preview includes all affected descendants. Moving verifies the copy before removing the source. Deleting requires separate confirmation and keeps the linked data points. If the branch changes after preview, the editor stops the operation.

## 2026-12-29 — CNS editor

**Before** — To change an existing CNS tree, users had to leave the generator.

**After** — Open **CNS editor**, select a local or Dist view, and edit names, links or node IDs. Add branches by pattern or import JSON or CSV. Preview lists affected paths. Apply rechecks the tree, preserves unrelated branches and verifies the result. Save the draft as a new JSON file.

## 2026-12-18 — Workspace and config table

**Before** — Controls shifted across modes, captions stretched and long filenames were clipped. Filling a column required manual row selection.

**After** — Controls stay in place. A shared category list keeps separate selections for each mode. The Addresses tooltip explains `_address` and `_distrib`. The system menu shows the system ID and connection type. Expand Summary or Log and resize columns in the `data/` tree to see JSON names, sizes and modification dates.

The editor shows DPE types and CTRL attribute names. Clear all field checks or just search matches. Clipboard, fill and review actions are grouped. Filling a visible column requires confirmation. Sorting preserves filters and keeps edits and errors with their DPEs. Original value also supports bit fields, characters, time, BLOBs, translations and arrays.

## 2026-12-18 — DPT request recovery and status

**Before** — The receiver rejected requests when it started without Dist. A restart after partial deletion could cause the entire request to fail.

**After** — Trusted requests stay queued until Dist reconnects. In `extend-drop` mode the receiver checks completed steps and resumes interrupted removals. It stops if a deleted name has been reused. The live status window shows each DPT operation, including pending, completed and blocked items.

## 2026-12-18 — Signals, DP functions and driver conversions

**Before** — JSON transfers left some signal settings behind. The examples had alias conflicts and an invalid BLOB.

**After** — Eight categories are available for export, comparison, import and editing locally and over Dist.

- Signal activity and manual invalidity, `_pv_range`, `_u_range` and `_default`. Editing one user level preserves the others.
- `_dp_fct` with conditions, arrays, global inputs, built-in and permitted project functions, and statistics. The panel checks dependencies and loads initial values before configuring the function.
- Three `_smooth` modes and separate `_msg_conv` and `_cmd_conv` scales. Preview shows removed fields and errors by DPE.

`ExampleAddress.json` now uses unique aliases. `ExampleAlertsArchveAddress.json` encodes the `FIRST.BLOB` byte as `0x0C`.

## 2026-12-17 — Alarms, NGA archiving and MODBUS polling

**Before** — Alarm classes and texts, archiving switches and poll groups were read-only. Archive group names required manual entry.

**After** — Edit disabled alarms locally or over Dist, including their classes and current-language texts. Other translations are preserved. Select a poll group and register together for disabled polled MODBUS addresses.

Toggle archiving without recreating the config. The NGA list shows database names, node roles and group status. Pick smoothing modes by name. Preview flags groups with smoothing turned off.

## 2026-12-17 — Comparison and transfer controls

**Before** — Comparison required an import preview. Stopping an import still processed the rest of the JSON part. Invalid `DPEL_INT` input could turn into zero.

**After** — Compare selected systems, tags and configs in a read-only view with a DPE filter. The panel shows progress and stops after the current operation or submitted batch. Cancellation preserves the export file and pending editor changes.

Preview identifies the DPE for invalid or out-of-range `DPEL_INT` input. Strict mode blocks the selection. Continue-on-error mode keeps the previous field value.

## 2026-12-16 — Bulk DPE editing

**Before** — The editor required cell-by-cell entry and a new field selection each time it opened.

**After** — Copy ranges, paste blocks from Excel and fill a selection. Search and filters limit edits to visible rows. Preview includes hidden edits. The editor remembers DPTs, the filter and columns per user, project and system.

Edit descriptions, aliases, formats, standard smoothing and disabled MODBUS address references locally or over Dist. Preview flags duplicate aliases and incompatible formats. Description changes preserve other translations.

## 2026-12-14 — Faster Original value previews and readback through Dist

**Before** — the preview looked up the DPT for each existing point in the type list. After writing, the panel rebuilt the full preview to verify scalar values.

**After** — the panel reads up to 256 scalar values per request. For an Original value plan containing only existing INT, FLOAT, BOOL or STRING fields, it verifies the confirmed fields directly on the selected system. A failed group read identifies the individual DPEs it could not read.

## 2026-12-14 — Strict writes to a remote system

**Before** — the panel requested the list of connected systems before each sequential scalar write.

**After** — it checks the selected system ID and waits for that system’s Event Manager to confirm each write. A failed write stops the import at the affected DPE.

## 2026-12-14 — Batch writes through Dist

**Before** — the panel sent one request per changed `_original.value` to the selected remote system.

**After** — in skip-errors mode it sends up to 64 consecutive INT, FLOAT, BOOL and STRING values to that system per request. The report identifies each rejected DPE. If the target disconnects, the panel reports the affected fields. Strict mode waits for each DPE and stops at the first failed write.

## 2026-12-14 — Faster writes of local original values

**Before** — importing local `_original.value` sent a separate write request for each changed field.

**After** — in skip-errors mode, the panel sends consecutive INT, FLOAT, BOOL and STRING values in groups of up to 64. If a group fails, it checks each DPE before retrying and reports individual failures. Strict mode avoids a duplicate type check and waits for each write to finish before sending the next one.

## 2026-12-11 — Faster JSON opening and comparison with Para

**Before** — the panel read large JSON files line by line and fetched each `_original` value from Para separately.

**After** — the panel reads files in blocks. During preview, the pre-write check and readback, it fetches INT, FLOAT, BOOL and STRING values in groups of up to 64. If a group read fails, the panel retries each address and identifies the field that failed.

## 2026-12-11 — Import all JSON parts

**Before** — each part required a separate selection, preview and confirmation.

**After** — **Preview all parts** shows a combined summary. **Apply all** imports the parts in sequence with a progress bar, a stop button and a per-part report. In strict mode a preview error in any part blocks the entire run.

## 2026-12-11 — Importing large JSON files and checking changes before writing

**Before** — the panel decoded the entire file in memory. A truncated file could raise an exception. Strict mode could write some changes even when the preview already showed an error.

**After** — the panel checks the entire file and lets you choose a part containing complete DPs. Read errors block the import. In strict mode, preview errors disable **Apply**.

**Before** — repeated local imports could recreate matching alerts and archives. A failed removal due to pending alerts only surfaced during the write.

**After** — the panel skips matching configs. The preview explains why pending events prevent replacing or removing an alert config.

## 2026-12-11 — Background DPT reception over Dist

**Before** — each request required opening the destination panel and approving the changes.

**After** — `paraDptReceiver.ctl` automatically creates types and adds DPEs for allowed source systems. The sender sees the result in the panel. Deleting unused types requires explicitly enabling `extend-drop`.

## 2026-12-11 — Addresses, DP deletion and DPT requests over Dist

**Before** — users could only verify remote DPTs. Address imports and deletion of remote DPs and DPTs were unavailable.

**After** — the panel checks the destination driver and imports the address with its driver assignment. Maintenance can delete explicitly selected DPs. Creating a type, adding DPEs or deleting an unused DPT requires approval on the destination system.

## 2026-12-11 — Alarm and archive imports over Dist

**Before** — selecting another system blocked JSON imports of `_alert_hdl` and `_archive`.

**After** — the panel creates missing configs and updates the supplied fields in place. Removal requires `$remove`. Enabled handlers and pending alarms block alarm edits and removal. Remote DPTs are checked only, and address selection is disabled.

## 2026-12-10 — Archive groups in the config editor

**Before** — remote archive settings were read-only. The editor displayed smoothing intervals as dates.

**After** — you can change the assigned NGA group, smoothing mode, tolerance and interval in seconds. The editor updates existing fields in place and reports changes made since the table was loaded.

## 2026-12-10 — WinCC OA system selection

**Before** — JSON export and import always used the local system.

**After** — **Read from** and **Write to** let you choose connected systems independently. The preview and result show the destination. The panel blocks writes if the connection drops. Both selections default to the local system.

Remote import can verify DPTs, create DPs of existing types and write values and general properties. To import type definitions, addresses, alarms or archives from JSON, run the panel on the destination system.

## 2026-12-10 — English interface

**Before** — some labels, messages and results stayed in Russian when English was selected in WinCC OA.

**After** — selecting `en_US.utf8` displays the main window, config editor, import preview, results and generator messages in English. The Russian interface remains available with `ru_RU.utf8`. Text from JSON keeps its original language.

## 2026-12-10 — Main window, config editor and import preview

**Before** — after reading JSON, users filled the lists with a separate button. Four lists and commands for different tasks shared the screen. The config editor, import preview and import results windows had fixed sizes.

**After** — import, export and maintenance have separate views. **Open JSON** immediately lists types and points. Switching views preserves the selections.

- The main window retains its lavender background. Buttons use the module’s colors, with the active section in bold.
- Drag the edges of the main window, config editor, import preview or import results to resize them. Lists, trees and tables fill the available space. Action buttons stay at the bottom of the dialogs.
- The lower pane has two tabs. **Summary** shows descriptions, aliases and `dpNo` from JSON or point counts by type in Para. After export, **Log** opens and shows the file path.
- After applying a mask, select DPs before opening the preview. Exporting a type with no points no longer includes every DP in the project.
- Delete buttons show object counts. Changing the selection or leaving maintenance locks deletion again.

## 2026-12-04 — Para config editor

**Before** — to change settings for several DPEs through the generator, users prepared a JSON file and imported it into Para.

**After** — **Config editor…** opens a table for working directly with Para. Select one or more DPTs and a DPE name pattern such as `NPS1_NA*.Speed`. Check the fields in the tree and open them in the table. Each field shows a sample value and the number of matching DPEs where it is configured.

- The table supports editing **Original value** for BOOL, INT, UINT, LONG, ULONG, FLOAT and STRING, the engineering unit in the active language, the group assigned to a configured NGA archive slot, and the alert handler’s active flag.
- For adjacent continuous alarm ranges without hysteresis, you can edit their shared limit. The preview shows both affected thresholds. Limits are read-only while alert handling is active or an alert awaits acknowledgment.
- The editor reads smoothing (`_smooth`), address (`_address`) and conversion settings (`_cmd_conv`, `_msg_conv`) from the assigned driver. The table distinguishes an unconfigured field, an offline driver and a field that could not be read.
- The preview shows the old and new values for each edit. Applying the changes writes the confirmed cells and reports each result. If a value has changed in Para since it was read, the editor reports a conflict and preserves the current value.

## 2026-12-03 — JSON format version

**Before** — full and selected exports omitted the format version. The panel opened files without any version notice.

**After** — both exports include `"formatVersion": "1.0"`. The panel logs a warning if the version is missing, differs from `"1.0"` or has the wrong type. Import continues under the 1.0 rules, including in stop-on-first-error mode.

## 2026-12-03 — Skip null values on DPT references

**Before** — importing `null` on the `Sensor` reference node reported a type mismatch. In stop-on-first-error mode, the following `Sensor.Speed` field kept its previous value.

**After** — the preview marks `Sensor` as skipped. In both modes the panel writes the value supplied for `Sensor.Speed` and preserves the other sensor fields. If a number is supplied on `Sensor` itself, the panel prompts the user to set the value on a child element.

## 2026-12-03 — Validate 64-bit values on import

**Before** — importing `-1` into an unsigned `ULONG` appeared as a change and wrote `18446744073709551615`.

**After** — for `LONG`, `ULONG` and `BIT64`, the preview flags an out-of-range or fractional `_original.value`. Applying the import preserves the existing value of that field.

## 2026-12-03 — Skip null Original values on import

**Before**, importing `"value": null` from an older JSON file reset numbers, text and timestamps. BLOBs and arrays triggered an error.

**After**, the preview shows a skip for both `"value": null` and `"_value": null`, including on a structure. Para keeps the current value and strict mode continues. Explicit `0`, `false`, an empty STRING and `"0x"` for an empty BLOB still apply.

## 2026-12-03 — JSON import preview and results in Para

### Added

- **Load to Para** opens a tree of the selected DPTs, DPs and DPEs with standard Para icons. It shows type structure changes, old and new field values, and configs marked for removal. In text fields, additions are underlined and deletions are struck through.
- A legend above the tree explains the counts. For example, `· 1  = 14` on a point means one operation will be skipped and 14 values already match. Hover over a count to see the breakdown for that branch.
- If an alias is already in use, the preview shows its owner. If several elements request the same available alias, the preview shows which element will receive it first.
- Users can cancel before writing. If data in Para changes during review, **Apply** refreshes the comparison and asks for confirmation again. The panel skips matching values and configs that are already absent.
- After the import, the panel shows write and error counts. The tree opens at the first failed field and shows the reason. Users can jump to the next error, or to a written field after a successful import. The panel reads back `_original.value` and `_common` fields from Para to confirm writes.

### Fixed

| Before | After |
| --- | --- |
| An alias conflict prevented the remaining `_common` fields on the element from being written. | In continue-on-error mode, changes to `Description`, `Format` and `Unit` are written independently of `Alias`. Strict mode stops at the first failed field. |
| The panel rewrote matching `StateText` values from Excel on repeat imports. | The string `"Running"` matches `["Running", ""]` in Para. If the JSON contains a nonempty translation for a language absent from the project, the panel reports its position before writing. |
| An address or alert config could be rebuilt even when `_active` matched. | The comparison treats `0` as equal to `false` and `1` as equal to `true`. |
| Multiline errors overlapped adjacent panel log entries. | Each message occupies one line. |

## 2026-12-02 — transfer DPID links by name

| Before | After |
| --- | --- |
| DPID links had to be assigned again in another project. Regular exports wrote `0` and portable exports omitted the value. | With **Transfer DPID by name** enabled, both exports write the target name. For example, `Valve_7` refers to the whole DP, `Valve_7.` to its root element, and `Valve_7.State` to a DPE. When importing **Original value**, the panel resolves names after creating the selected points. |
| A named link in a file could stop a strict import. | The option is off by default and named links are skipped. With the option enabled, a missing target preserves the current link and the log identifies both the source element and the target name. Empty links and legacy `0` placeholders preserve the local link in both modes. |
| Starting a selective export during a full export could interrupt the first export. | Both exports finish in sequence. Each file uses the points and settings selected when its button was pressed. |

## 2026-12-02 — re-importing timestamps

| Before | After |
| --- | --- |
| Re-importing an exported `LastStart` value could replace the event date with today's date. | The panel preserves the date, time and milliseconds. For example, `2024-01-15T04:12:03.001Z` round-trips unchanged. An invalid UTC date leaves the previous value in place and the log identifies the element and input string. |

## 2026-12-02 — address and archive import

| Before | After |
| --- | --- |
| The panel rejected a Modbus address when the PLC number differed from the driver number. | The panel looks up the PLC by `PlcNumber` and checks its configured `DrvNumber`. For example, driver 44 accepts `M.203.5.11` for PLC 203. |
| An OPC DA address could replace a working address with a missing server, a missing group, or an empty ItemID. For OPC UA, the server and subscription only had to exist somewhere in the project. | Before replacing an OPC DA address, the panel checks the server, group, and presence of an ItemID. For OPC UA, it checks that the server belongs to the client and that the specified subscription belongs to the server. On failure, the panel keeps the address and driver and logs the DPE and reason. |
| Importing archive settings on HDB or RDB could report a missing NGA group. | The panel reports that archive settings can be imported only on NGA. It preserves the existing HDB or RDB settings. |

## 2026-12-02 — legacy original values and the address flag

| Before | After |
| --- | --- |
| The panel silently skipped `_original._value` in older JSON files. The data point kept its previous value. | The panel reads both `_original._value` and `_original.value` and exports `_original.value`. If the two keys disagree, the log identifies the DPE and its previous value is preserved. |
| Replacing an address reset an omitted `_address._internal` flag to `false`. Supplied flags were converted without validation. | An existing address keeps its flag when the key is omitted. New addresses default to `false`. Valid values are `true`, `false`, `1`, and `0`. An invalid value preserves the address and its driver assignment. |
| If reading address attributes failed, the export could contain defaults, including `0` for `_internal`. | The export skips `_address` for the affected DPE. The log identifies the DPE and the read error. |
| In CTRL 3.18, the protocol check could report `Cannot find value from previous execute` even for MODBUS. | MODBUS passes the check. For an unsupported protocol, the panel logs its name. |

## 2026-12-02 — BLOB values in JSON

- Full and selective exports store BLOB bytes in `_original.value` as a hex string such as `"0x0001FF"`. Import preserves every byte, including leading and trailing zeros. Use `"0x"` for an empty BLOB.
- An omitted `value` keeps the current data. For a number from an older Excel file or an invalid hex string, the panel reports the element and the reason for skipping it and preserves the existing bytes.
- Samples of 0, 6, and 257 bytes were preserved after saving in Excel and importing back into `ParaGenerator_Test`.

## 2026-12-02 — Portable JSON export

- **Portable export (no dpNo)** applies to full and selective exports. The file name ends in `_portable.json`. Each DP retains its name and `dpType`, and each DPE retains its full path.
- For a local `DPID`, the panel omits only `_original.value`. The description and other selected configurations are preserved. Importing a legacy `0` placeholder also preserves the current link target.
- A configuration-only export contains just the selected points and sections. It can be imported into a project that already contains the corresponding types.
- Full and selective exports were imported back into `ParaGenerator_Test`. When the original point number was occupied, WinCC OA assigned the new point an available `dpNo`.

## 2026-12-02 — Handling DPT and configuration errors during import

- If WinCC OA cannot create or update a data point type (DPT), the panel skips its data points (DPs) and their settings. For an existing DP, the panel checks that it belongs to the expected type.
- Before writing a configuration, the panel checks the data point element (DPE) type, driver number and protocol, archive group, and alert classes. If a check fails, the log identifies the DP or DPE, the configuration section, and the reason.
- By default, the panel continues importing valid points and sections. Select **Stop on first error** to stop the import at the first failure. If any errors occur, the panel shows a single summary dialog.
- Tests on `ParaGenerator_Test` covered both modes. Existing settings survived a failed import, and a subsequent import accepted the corrected type.

## 2026-12-01 — Partial configuration imports from JSON

- **Load to Para** uses the current DP selection. The panel reads `dpNo` and `_common` separately for each point, so a missing field no longer carries over from the previous point.
- When importing a description, the panel preserves the address, driver assignment, archive settings, and alert settings if their JSON sections are missing or empty.
- Use `{"$remove": true}` to remove an archive or alert configuration. To remove an address, specify this command in both `_address` and `_distrib`.
- After removing a configuration, the panel checks `_type`. If the previous type is still present, the panel stops the replacement and logs the affected attribute.

## 2026-12-01 — Full and selective JSON exports in WinCC OA 3.18

- The panel now sends log entries to `addLogEntry`. The previous call used the undefined `syb_addLogEntry` function.
- When exporting `_original`, the panel uses a separate `anytype` variable for each DPE. An assignment of `NULL` that stopped the export has been removed. If `dpGet` fails, the panel continues with the next DPE.
- `getConfig` now takes its `mapping` parameter by reference, so selective exports include the configurations read from the project.

### Verification on `ParaGenerator_Test`

The panel imported the workbook’s JSON and created the `TEST_JSON_GEN` type and four points, `NPS1_NA1` through `NPS1_NA4`. For each point, the database returned `Speed = 42`, `PressureOut = 123`, and the Russian descriptions. Both full and selective exports produced JSON files. The selective export included this type, all four points, and the `_original` and `_common` sections.

The comparison files are in the `tmpExcel` repository. The workbook exported `outputs/config.json`, and the panel exported `outputs/ParaGenerator_Test.json`. In the second row of `DPT.TEST_JSON_GEN.types`, the panel returned `[0, 24]`. The workbook had exported `["", 24]` in that row.

**Database readback.** The source `DP` section contained 92 elements, and the panel exported 88. The `Settings` node remained in the `DPT` definition and was omitted from the `DP` section for all four points. Of the 52 populated source values, 32 matched. Each of the five differences below occurred for all four points.

| Field and type | Workbook export | Panel export |
| --- | --- | --- |
| `RawData` (`BLOB`) | `12` | Empty `_original` object |
| `ModeCode` (`CHAR`) | `"w"` | `119` |
| `LinkedValve` (`DPID`) | `"FIRST_TEMP.DPID"` | `0` |
| `StateText` (`LANGSTRING`) | `"asdvczываф"` | `["asdvczываф", ""]` |
| `LastStart` (`TIME`) | `"1970.01.01 07:00:00.000"` | `"1970-01-01T04:00:00.000Z"` |

## 2026-11-30 — Limitations when writing original values

In the tested version, `setOriginalConfig` in `paraconfigelement.ctl` writes `0` for `DPID` and skips `BLOB`. The [sample JSON file](data/ExampleAlertsArchveAddress.json) shows how these values are represented.
