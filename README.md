# WinCC OA Para Generator

[Русская версия](README_RU.md) · [Changelog](CHANGELOG.md) · [Sample files](data/) · [License](LICENSE)

Import data point types and points from JSON, compare them with a running WinCC OA project, and review changes before writing to Para. Use the built-in config editor to change a field across multiple points without creating a file.

![Import view with two selected types, ten points and their descriptions](pictures/panel-en.png)

The panel follows the WinCC OA interface language. In a multilingual project, choose **English, US** (`en_US.utf8`) or **Russian Federation** (`ru_RU.utf8`) in Vision. The Russian descriptions in the screenshots come from the sample JSON. The panel displays project data as supplied.

## First preview without writing to Para

1. Copy the contents of [panels](panels/), [scripts/libs](scripts/libs/), [pictures](pictures/) and [colorDB](colorDB/) into the matching directories of a WinCC OA project. Keep the subdirectories intact. The panel uses CTRL and was tested with WinCC OA 3.18.
2. Copy [ExampleAddress.json](data/ExampleAddress.json) into the project's `data/` directory. With the project running, open [generatordb.xml](panels/generatordb.xml) in GEDI and run the panel in Vision.
3. Under **Import to Para**, check the file on the **Tree** tab and click **Open JSON**. Select both types, `DO` and `NEDO`. The **Summary** tab shows ten points.
4. Check only **Data point types · DPT** and **Data points · DP**. Leave **Addresses · `_address`** off. Click **Preview import…**.
5. Expand `NEDO → NEDO_M2_FV109 → _common → Alias`. The file proposes `134`. The **Before** column shows the current value in your project. Click **Cancel** to close without writing.

![Preview of the proposed alias for NEDO_M2_FV109](pictures/import-preview-en.png)

## Read-only JSON comparison

The first time you open **Compare**, it starts with the categories checked under **Import to Para**. If none are checked, it selects the first seven entries through **Archives**. While the panel stays open, import, comparison and export each remember their own choices. If you clear every box in Compare, they stay clear when you return.

1. Open **Compare**. The panel keeps the open JSON file and the selected DPTs and DPs. Use **Compare with** to choose the local system or a Dist peer. The initial system matches the import target. Changing the comparison system leaves the import target unchanged.
2. Select DPTs and DPs. An empty selection includes the whole file or the current part of a large file. Press Enter to filter the DP list, then select the points you want to compare.
3. Choose categories and optionally enter a DPE pattern. To check speed values alone, select only **Values · _original** and enter `Speed` or `NPS1_NA1.Speed`. A blank pattern includes all elements of the selected points.
4. Click **Compare JSON with Para…**. The tree shows each path, its status and the values **In Para** and **In JSON**. Select a field to highlight text differences. **Next item** cycles through differences and errors. Clear **Differences and errors only** and compare again to include matches and skipped fields.

The tree uses `+` for JSON only, `−` for Para only, `~` for different values, `!` for errors, `·` for skipped fields and `=` for matches. It compares DPT element paths and types, DP types and the fields supplied in the selected JSON configs. It ignores the local `dpNo`. **Addresses · `_address`** covers the device address (`_address`) and driver assignment (`_distrib`). Omitted fields in partial configs do not imply removal. An explicit `$remove` appears in the tree and leaves the config intact.

The panel skips `null` in `_original.value`. Enable **Compare DPID links by name** to check non-empty targets. The comparison has no **Apply** button. To write data, open **Import to Para**, check the target and preview the import.

## Choosing a WinCC OA system

Open the system menu next to **Config editor**. It lists the local system and systems connected through Dist, each with its system number. Import and export both start on the local system.

For example, **ParaLab · local system № 77** identifies the WinCC OA system running the panel. A remote system is marked **via Dist**. The number is the WinCC OA system ID.

- Under **Export from Para**, use **Read from**. Changing the source refreshes the DPT and DP lists and clears the selection. Both export buttons read from that system. Files are saved in the `data/` directory of the project running the panel.
- Under **Import to Para**, use **Write to**. The current JSON stays open. Check the system at the root of the preview tree and the values in **Before**. If the connection drops, the panel blocks the write. Select the system again after reconnecting.
- **Config editor** uses the system shown on the button when you open it. Its title shows the system name.

For example, to copy `NPS1_NA1.Speed` from `ParaLab` to `ParaPeer`, export the value from `ParaLab` with **Portable export (no dpNo)** enabled. Open the file, choose **Write to · ParaPeer**, check **Values · _original** and preview the import. If the point needs to be created, also check **Data points · DP**. Its type must already exist on `ParaPeer`.

### When the DPT receiver is needed

**You can edit configs over Dist without installing the generator on the remote system.** You need an active Dist connection and permission for the selected operation. The `paraDptReceiver.ctl` script is only needed to process DPT structure requests automatically.

| Operation over Dist | Without the script | With the script |
|---|:---:|:---:|
| Read data and export to JSON | ✅ | ✅ |
| Edit configs in the table | ✅ | ✅ |
| Create and delete DPs | ✅ | ✅ |
| Import values and common properties (`_original`, `_common`) | ✅ | ✅ |
| Signal activity, manual invalidity, DP expressions and statistics | ✅ | ✅ |
| Signal limits and user ranges by authorization level | ✅ | ✅ |
| Default values for invalid signals and PV violations | ✅ | ✅ |
| Driver smoothing (`_smooth`) | ✅ | ✅ |
| Message and command conversions (`_msg_conv`, `_cmd_conv`) | ✅ | ✅ |
| Import addresses and driver assignments (`_address`, `_distrib`) | ✅ | ✅ |
| Import alarms and archives (`_alert_hdl`, `_archive`) | ✅ | ✅ |
| Verify a DPT against an existing DP | ✅ | ✅ |
| Automatically create DPTs | ❌ | ✅ |
| Automatically add DPEs to an existing DPT | ❌ | ✅ |
| Automatically delete an empty DPT with no references from other types | ❌ | `extend-drop` only |

The receiver defaults to `extend`, which disables type deletion. When the script is stopped, you can [approve requests manually in the destination panel](#sending-dpts-to-another-system).

### Importing JSON over Dist

In **Import to Para**, choose the destination under **Write to**. **Verify DPTs** compares the structure against an existing DP. To create or extend types, [send a DPT request](#sending-dpts-to-another-system).

In addition to creating DPs and writing `_original` and `_common`, you can select **Alarms · _alert_hdl** and **Archives · _archive**. The panel creates missing configs and updates existing fields in place. For example, to move a shared limit from 55 to 61, set both `".2._u_limit": 61` and `".3._l_limit": 61` in `_alert_hdl`. To change the smoothing interval of group 2, set `".2._std_time": 9.25` in `_archive`. Other settings remain unchanged.

- **Alarms.** Binary alarms and continuous numeric ranges are supported. Alarm classes must exist at the destination. Enabled handlers and pending alarms block edits and removal. Check the alarm state first and disable the handler separately in Para or the editor if needed. Change the number of ranges of an existing alarm locally.
- **Archives.** Use an NGA value group on the destination system. You can add a second group while keeping the first one. Missing groups and references to another system block the config write.
- **Removal.** To delete a config, set its entire section to `{"$remove": true}` and check the removal in the preview. Omitted sections and groups stay in place. If the selected fields have changed since the comparison, review the import again.

### Importing addresses over Dist

Check **Addresses · `_address`**. For each DPE, supply `_address` with `_drv_ident` and `_distrib` with `_driver` together. New addresses also require `_type` (16), `_reference`, `_direction` and `_datatype`. The driver number in `_distrib` may differ from the PLC number in a MODBUS address.

- The driver must be running on the destination system. If no driver is assigned yet, driver 1 must also be available to read the current address. Poll groups and PLCs must exist on the destination.
- Before editing or removing an active address, disable it in a separate import with `_active: 0`, keeping the same protocol and driver number. To switch drivers, remove the previous pair first. Removal requires `{"$remove": true}` in both sections.
- The panel reads the settings back before activating an address. Driver assignment and address changes are separate steps. Review the current state again after any failure.

### Sending DPTs to another system

**On the destination**, run one CTRL manager. Copy [scripts/paraDptReceiver.ctl](scripts/paraDptReceiver.ctl) and [scripts/libs](scripts/libs/) from the same generator version to the project's `scripts/` and `scripts/libs/` directories. The receiver requires no panels or graphics.

1. Add a **CTRL** manager in the project console. Choose automatic startup to run it with the project. For example, to accept requests from `ParaLab` (system 77) with manager number 87 available, use `-num 87 paraDptReceiver.ctl ParaLab:77 extend`.
2. Replace `ParaLab:77` with the **source system** name and number. Separate multiple entries with commas and no spaces, for example `ParaLab:77,Plant:12`. The receiver checks the writing manager's system against this list and the request. Restrict write access to `_ParaGenDptInbox.Request` to trusted senders. Changes run with the destination CTRL manager's permissions.
3. Start the manager and look for `ParaDptReceiver` and `ready` in the log. On first startup the receiver creates the service type and DP `_ParaGenDptInbox`. It checks `Request` for a pending request at startup.

If the trusted sender is offline at startup or disconnects before the write, the receiver logs `waiting for Dist` and keeps the request in the queue. Once the connection returns, it logs `Dist connected`, reads the current request again and checks the DPT structure. You do not need to resend the request. Check the next receiver log entry or the request status on the source system for the result.

| Mode | Operations applied without approval on the destination |
|---|---|
| `extend` (default) | Create types and add DPEs while preserving existing names, types and order |
| `extend-drop` | The same operations plus deletion of empty types with no references from other DPTs |

**If removal is interrupted**, restart the receiver in `extend-drop` mode and leave the original request pending. On the first automatic removal the receiver creates a service DP named `_ParaGenDptDrop` of type `_ParaGenDptInbox` on the destination. Restrict write access to this DP to the local receiver. The existing inbox needs no changes.

The receiver matches its progress record to the request, verifies earlier removals and rechecks the remaining types, their structures, DPs and references. A reply of `2 / 2` with “Already absent on restart — 1” means one type was removed before the interruption and one after. If a removed name reappears or the last removal is uncertain, the receiver declines the request. Review the types in Para before resubmitting. Do not replace pending types with identical copies while a request is queued. Name and structure checks cannot distinguish those copies.

**On the source**, open the JSON under **Import to Para**, choose the destination under **Write to** and select the DPTs. Reopen **Write to → Send selected DPTs…**. Check the selection before clicking **Send request**. The receiver may apply changes immediately.

The panel logs a quick reply as soon as it arrives. The destination holds one pending request and the last reply. Wait for the result before sending another request. Resending the exact last packet returns its saved reply. If a request is rejected, fix the cause and send a new request.

**DPT request status** opens a read-only table. On the source, use **Write to → DPT request status**. On the destination, select the local system under **Maintenance → System → DPT request status**. The window follows the selected system and updates automatically. Select a row to read the details.

- **Processed** — the receiver verified the structure after creation or extension, or confirmed removal.
- **Pending** — the request is still in the queue and the receiver has yet to confirm this DPT. The heading shows **Waiting for Dist** if the receiver is waiting for the source to reconnect.
- **Needs attention** — the request ended without confirmation for this DPT. Check the reason in the row and review the types in Para before resubmitting.

If the connection to the destination drops, the window marks the displayed data as stale and refreshes when it reconnects. The receiver stores details of the pending request and last reply in the service DP `_ParaGenDptStatus` of type `_ParaGenDptInbox`. Limit write access to the local receiver or the operator handling requests manually. For per-DPT details, update the libraries on both systems and restart the receiver with the new script. If details are unavailable, the window shows the overall reply for a completed request.

After creating a type, import its first point with only **Data points · DP** checked and **Verify DPTs** off. Then import its settings.

**Manual reception** remains available with the background manager stopped. Select the local system under **Maintenance → System** on the destination. Choose **Set up DPT reception…** once, then **Review incoming DPTs…** or **Decline DPT request…**.

## Import scope and confirmation

A **DPT** is a data point type (`DO`), a **DP** is a data point (`DO_M2_FV109`), and a **DPE** is one of its elements (`DO_M2_FV109.Name`).

| Selection | What the panel uses |
| --- | --- |
| No DPT or DP selected | All types and points in the source for the checked categories |
| One or more DPTs, no individual DPs | All points of those types |
| Individual DPs | Only those points. If no DPT is selected, the import uses their types. |
| DP mask, e.g. `DO_M2_FV*` | Press **Enter**, then select the matching points to import. The mask only filters the list. |

The summary shows up to 200 rows. The operation covers the full selection.

Click **Expand** next to the status line to view **Summary** or **Log** across the panel. Switch between these tabs as needed. Click **Restore** to return to the same mode and selection.

The **Tree** tab opens by default. It shows JSON files directly in the project `data/` directory, their sizes and modification times. Use **List** for files elsewhere in the project. The refresh button updates both views. The JSON selection has no effect on export or maintenance.

To read a long filename, drag the divider between **data / JSON file** and **Size** to the right. Use the scrollbar at the bottom of the tree to see columns that extend beyond the window.

**Changing a DPT affects all points of that type.** The **DP** checkbox also includes the point’s own description and alias. To update existing elements only, leave **DPT** and **DP** unchecked and select the relevant sections.

In the preview, `+` adds, `~` changes, `−` removes, `!` flags an error, `·` skips and `=` means the value already matches. Counts refer to operations in each branch. Review removals before clicking **Apply**. If Para changes during review, the panel refreshes the comparison and asks again.

By default the import continues with valid items. With **Stop on first error** checked, any preview error disables **Apply** for the current selection. If an error occurs during the write, the panel stops and keeps earlier changes. If a type cannot be created or updated, the panel skips its points.

Local imports skip matching alerts and archives, including trailing empty translations and zero smoothing defaults added by Para. Pending events block replacement and removal of the affected alert config. Check the alert screen and preview again after the events have cleared. The generator does not acknowledge events automatically.

### Progress and stopping an operation

The status line shows the current stage, the number of items processed in that stage and the total. For example, **DP configs 64/70** means the panel has gone through 64 points. The result window shows how many changes reached Para.

- Click **Stop** during a preview, comparison or recheck to discard the incomplete result. No writes start for that selection.
- During import, the panel finishes the current config or an already submitted batch, discards queued values and verifies the writes. Earlier changes remain in Para. Run the preview again to see what is left.
- During export, **Stop** leaves the existing JSON file intact. The button is disabled once the panel starts saving the file.
- In the config editor, **Stop** is available during **Apply**. Return to the table to review and apply the remaining edits.

### Opening a large JSON file

1. Click **Open JSON**. For files larger than 12 MiB, the panel checks the syntax in parts before displaying any points. Use **Cancel reading** to stop the check. If the file is damaged, the panel blocks the import.
2. If the file was split, **Part 1/… · Select…** lists the parts and their DP counts. Each DP and all its elements stay together. All parts share the same DPT definitions.
3. Choose the points, review the changes and click **Apply**. With no selection, the checked categories cover all DPs in the current part and all DPTs. Repeat for each part you need. Each write requires separate confirmation. Switching parts clears the selection and mask.
4. If you edit the source JSON, choose **Read the file again** in the part menu. Until then, the panel uses the snapshot in memory.

For manual imports, strict mode applies to the selected part. If the panel cannot find a boundary because an individual DP is too large, it reports the problem. Try exporting that point with fewer configs.

### Importing all parts with one confirmation

1. Open the file, choose the destination and check the categories. Select one or more DPTs to limit the entire run, or leave the type selection empty for all types. Clear individual DP selections and the mask, then press **Enter**.
2. Click **Preview all parts…** below the file list. Checking starts at the first part regardless of the current view. The summary shows operations and removals for each part. Expand a row for examples. To inspect a complete tree, close the summary and preview that part separately.
3. Click **Apply all**. In strict mode a preview error even in the last part blocks the entire run. Continue-on-error mode processes valid entries. The panel checks each part against Para again before writing. If the plan has changed, the run stops. Preview the file again.
4. The progress bar tracks completed parts. **Stop** also works within a part. The report marks the interrupted part, shows its writes and skips, and lists later parts as unprocessed.

Parts follow the order in the file. For DPID transfer by name the target must be available when its part is processed. If necessary, create the DPs first and import values in a second pass.

## Export from Para

In **Export from Para**, choose **Export selection** for the selected types, points and categories. **Full export** exports all available user types, points and supported sections regardless of that selection. Both modes respect the following options.

| Option | Effect |
| --- | --- |
| **Portable export (no dpNo)** | Omits project-specific point numbers. The file name ends in `_portable.json`. |
| **Transfer DPID by name** | Transfers a link by target name, e.g. `Valve_7` or `Valve_7.State`. Enable it on both sides and include `_original`. By default, import preserves local links. |

The **Log** tab shows the output path under `data/`. A full export uses `projectData.json` by default. Repeating an export with the same file name replaces that file.

## Edit configs without JSON

Open **Config editor…**, select one or more DPTs and enter a full DPE pattern such as `NPS1_NA*.Speed`. Click **Select fields from Para…**, check attributes in the tree, then click **Show in table**. The tree shows a sample and the number of matching elements with each field.

Hover over any cell in an attribute row to see the CTRL name, such as `_alert_hdl.3._l_limit` for the lower limit of range 3. Common properties show the read and write functions, such as `dpGetDescription` and `dpSetDescription`, and the editor key `_common.._description`. Click the attribute name to keep the details below the tree.

**Clear all** removes all check marks in the field tree. **Clear matches** affects only fields matching the search text. **Cancel** keeps the existing table.

Edit writable cells and click **Preview changes**. Confirm with **Apply**. If a value has changed in Para since the table was loaded, the editor reports a conflict and keeps the current value.

### DPE type and Original value

The **DPE type** column shows the value type. Brackets `[]` indicate an array. Hover over a type for input hints. Edit individual values directly in the table.

| Type | Example input in Original value |
|---|---|
| BIT32, BIT64 | `4294967295` as an unsigned decimal integer |
| CHAR | `X` or a byte code from `#0` to `#255` |
| TIME | `2026-12-16T10:20:30.125Z` in UTC |
| BLOB | `0x0012AF`. Enter `0x` to clear |
| LANGSTRING | `["Работа","Running"]` for a project with Russian followed by English. Include every language in project order |
| INT[], UINT[], LONG[], ULONG[], FLOAT[], BOOL[], STRING[] | A JSON array such as `[-2,5]` for INT[] or `[true,false]` for BOOL[]. Enter `[]` to clear |

DPID links are read-only in the table. Use **Transfer DPID by name** during JSON exchange to transfer them.

### Signal flags and DP functions

Under **_original**, select **Signal active** and **Manually invalid**. Enter `1` to set a flag or `0` to clear it. Clearing the manual flag leaves any driver fault in effect. **Invalid (combined)** and the other diagnostic flags are read-only.

For a calculated DPE, open **_dp_fct**. The expression `p1*2+p2` with inputs `["NPS1_NA2.Speed:_original.._value","NPS1_NA1.Speed:_original.._value"]` returns 115 for values 42 and 31. List inputs in parameter order without the system name. **Compare values** accepts 0 or 1.

Select **Signal flags** and **Function · _dp_fct** independently of the value. Full export includes both. Para calculates the output whenever the function is included. JSON import can create a function. The editor updates existing functions and lets you change the expression, inputs and statistics together. Before writing, the panel checks the entire configuration against the preview snapshot.

Use `:_original.._value` or `:_online.._value` paths without a system prefix. For a new input in the same JSON file, select the source point and include its type if the structure changes. Point order does not matter. The panel checks both path lists and rejects cycles and cross-system references.

| Function type | What the expression receives | Example |
|---|---|---|
| `60` | Current input values, including strings and arrays | `sqrt(fabs(p1))+p2` |
| `63` | One statistical result per input | `p1+p2` with codes `[8,1]` and a `60` s interval adds the first input’s mean to the second input’s maximum over one minute. |

In **Statistics (JSON)**, enter one [code](https://www.winccoa.com/documentation/WinCCOA/latest/en_US/Notes/dpconfig_dp_fct.html) per input in `_param`, in order. Entries in `_global` take no statistics codes. For a moving window, add 64 to each code. For example, `[72,65]` selects a moving mean and maximum. **Initialize from archive** controls whether the calculation reads historical values at startup.

#### Initial values and arrays

In the editor, open `_dp_fct` and select **Initial values g (JSON)**. For `p1 > 0 ? p1 * g1 : 0`, supply two path lists.

| Field | Path list | When the value is read |
|---|---|---|
| `_param` | `["NPS1_NA1.Speed:_original.._value"]` | `p1` follows the source |
| `_global` | `["NPS1_NA2.Speed:_original.._value"]` | Event initializes `g1` at startup or when the configuration changes |

If `g1` starts at 10 and its source later changes to 12, `p1 = 8` gives **80**. To get **96**, add the second path to `_param` and use `p2`. To clear `_global`, enter `[]` and remove references to `g1`, `g2` and any other global variables from the expression. When importing values and functions together, the panel writes the initial values first.

- For an array, use `dynlen(p1) >= 2 ? p1[2] : 0`. The first index is 1.
- To test the low bits, use `(p1 & 0x0F) != 0`. Conditions, comparisons, shifts and casts are supported.
- For text, try `strpos(p1,"Log") >= 0 ? strlen(p1) : 0`. Available functions include `dynlen`, `dynContains`, `dynSum`, `dynMin`, `dynMax`, `dynAvg`, `strlen`, `strpos`, `substr`, `getBit`.

The panel checks allowed calls and input numbers, then uses [checkScript()](https://www.winccoa.com/documentation/WinCCOA/latest/en_US/ControlA_D/checkScript_2.html) to check CTRL syntax without evaluating the expression. The actual result depends on the types, data and libraries on the target system.

> **Statistics with `g1` in WinCC OA 3.18.** After writing type `63`, the settings may match while the calculated value stays stale. Wait a full interval plus the configured delay, then check the value, timestamp and `_invalid` flag. If the second input should be sampled each interval, use `p2` with the appropriate statistics code.

#### Calling functions in expressions

The following built-in mathematical functions are available immediately. `abs`, `fabs`, `sqrt`, `pow`, `exp`, `log`, `log10`, `sin`, `cos`, `tan`, `asin`, `acos`, `atan`, `atan2`, `floor`, `ceil`, `fmod`.

To use `MyScale(sqrt(p1),p2)`, configure the two projects as follows.

1. On the system that owns the point, put the library containing `MyScale` in `scripts/libs/OwnFunctions.ctl` and [load it in the Event Manager](https://www.winccoa.com/documentation/WinCCOA/latest/en_US/Referenz_PARA/Referenz_PARA-14.html) through `config/config`. Skip this step if Event already loads the library.

```ini
[event]
LoadCtrlLibs = "OwnFunctions.ctl"
```

2. In the **panel project**, create `config/generator-dp-functions.json`. Use the system name without a colon, the allowed function name and its argument count. This example allows `MyScale` with two arguments on both systems.

```json
{
  "ParaLab":  {"MyScale": 2},
  "ParaPeer": {"MyScale": 2}
}
```

For Dist, the panel checks the destination system’s entry. Allow only trusted calculation functions. The panel checks names and argument counts but cannot confirm that Event loaded the library. Importing point data cannot grant permissions or install code.

### Signal limits and user ranges

For export, comparison or import, select **Limits · `_pv_range`** and **Levels · `_u_range`** together or separately. A full export includes both configurations. Over Dist these operations use the connection to the selected system.

- Use `_pv_range` to set allowed signal values. For `[-10, 50)`, set `_min = -10`, `_max = 50`, `_incl_min = 1` and `_incl_max = 0`. With `_ignor_inv = 0`, the system accepts 50 and flags it as out of range. With `1`, it keeps the previous value.
- In `_u_range`, choose an authorization level from 1 to 32. For example, `_u_range.5._max` changes the upper limit for level 5. Level 9 stays unchanged. The target system controls user permissions.
- In the editor, select fields of an existing range, edit the cells and preview the changes. Enter a set as a JSON array such as `[1,3,9]` and a pattern as text such as `abc*`. The editor validates both limits together. Reload the table if someone else has changed the range. Use JSON to create a range or change its type.

### Default values for invalid signals and PV violations

Select **Default · `_default`** independently of the signal value for export, comparison or import. Full export includes configured defaults. To create one, supply the value in JSON. In the editor, open `_default` and select fields of an existing configuration.

| Field | Effect |
| --- | --- |
| Default value | Sets the substitute for `_online`. For example, if 42 becomes invalid, the online value can show 17 while `_original` retains 42. |
| If invalid | `1` enables substitution for an invalid original value. `0` disables this condition. |
| If outside PV | `1` enables substitution for a PV violation. `0` disables this condition. |

When the signal recovers, `_online` shows the current value again. Turning off both conditions keeps the configuration. If the PV range rejects the incoming value, that value may never trigger substitution.

The preview checks new PV limits and the default together. For DPID, enable **Transfer DPID by name** to transfer the target. Use JSON arrays for lists and translations. BLOB elements do not support this configuration.

### Last selection in the config editor

After loading a nonempty table, the editor remembers the selected DPTs, DPE pattern and columns. The next time you open the editor, check the names below the table and click **Read from Para** to get current values. Click **Select fields from Para…** to change the columns. The tree already has the available fields from your last selection checked.

Vision stores the selection in the operating system profile on the client computer, separately for each project, WinCC OA user and target system. The directory is `~/.para-generator` on Linux or `%LOCALAPPDATA%\ParaGenerator` on Windows. The local system and each Dist system have separate selections. Cell values, pending edits and filters stay out of the settings file.

The editor lists any DPTs that are no longer available. A failed read, an empty result or cancelling the field picker leaves the previous selection intact. If saving settings fails, the loaded table remains usable.

### Search and filters

Click a column header to sort in ascending order ▲. Click again for descending order ▼. Numbers sort by value. Empty and unconfigured cells stay at the bottom. Filters, edits and errors are preserved. Select the cells again before copying or filling them.

Type part of a DPT, DP / DPE, DPE type or value above the table. For example, `na3.speed` matches `NPS1_NA3.Speed`. Search ignores case and includes unsaved values. It runs after a short pause or when you click **Find**.

- **Edited rows only** shows rows with pending edits.
- **Errors only** shows unreadable fields and rows that failed the last preview or write. Use **Preview changes** to check new edits. The preview and write results also have an **Errors only** button. Select a row to see the reason.
- Either filter works with the search text. **All rows** clears both the search and the filter and keeps your edits.

Copy, fill and paste use only visible rows. If only pumps 1 and 3 are visible, two pasted values go to pumps 1 and 3. **Preview changes** includes every pending edit, including those in hidden rows. The preview counts edits from hidden rows. Review the full list before applying it.

### Bulk editing

Use **Clipboard** to exchange data with Excel and **Bulk fill** to set a value for a selection or the visible part of a column. Under **Review and apply**, click **Preview changes** to check edits before writing to Para.

To set speeds for four pumps, load `NPS1_NA*.Speed` and include **Original value** in the table.

- **From Excel.** Copy four values without a header, select the first **Original value** cell and click **Paste**. The button distributes the values across cells. While editing text, `Ctrl+V` pastes into one cell.
- **One value for several rows.** Drag over the cells, enter a value below the table and click **Fill selection**. To select rows 1 and 3 of one column, hold `Ctrl` while clicking the second cell.
- **Fill column.** Select a cell in the target column, enter a value below and click **Fill column**. Check the number of editable cells and click **Confirm**. Only visible, editable rows in that column change in the table. Click **Preview changes** to review all pending edits before applying them.
- **To Excel.** Select a range and click **Copy**. Paste into Excel with `Ctrl+V`. The clipboard contains the cells without headers.

When copying or filling across multiple rows and columns, the editor shows the rectangle boundaries. Click the same button again to include the whole block, including any gaps inside it.

Check the order of rows and columns before pasting. Values are placed by position, starting at the selected cell and moving right and down. Empty values and read-only cells are skipped in place. If the block exceeds the table or the row lengths differ, the entire paste is cancelled. To undo pending edits, click **Discard edits**. To write to Para, click **Preview changes** → **Apply**.

### Value display format

Under `_common`, select **Format** and click **Show in table**. For example, enter `%8.2f` for the FLOAT element `NPS1_NA1.PressureOut` to display two decimal places. Click **Preview changes** to compare the old and new formats, then **Apply**.

Use `%6d` for `INT`, `%10u` for `UINT`, `%20ld` for `LONG` and `%20lu` for `ULONG`. On Kaskad 3.18 under Astra Linux, the `LONG` value `4294967297` displayed as `1` with the older `%20d` format. With `%20ld`, it displayed in full. For `STRING` and `LANGSTRING`, `%20s` sets a minimum width of 20 characters. Formats for `CHAR`, `BIT32`, `BIT64` and `DPID` are read-only.

The editor changes the format for the current interface language. Clear the cell to remove the DPE’s own format for that language. The editor rereads the other language formats before writing. To read and edit formats through Dist, configure the target system’s separator on the client as you would for descriptions. If the systems use different separators, edit the format locally on the destination. [Client configuration](#element-description-in-the-current-language)

### Element alias

Under `_common`, select **Alias** and click **Show in table**. For example, enter `NA1_OutletPressure` for `NPS1_NA1.PressureOut`. Click **Preview changes** to compare the old and new names, then **Apply**. To remove an alias, clear the cell and apply the edit. An element has one alias across all project languages. The editor preserves case, spaces and Cyrillic characters. It rejects colons because Kaskad 3.18 cannot resolve an alias containing a colon to its element.

The same alias can belong to different DPEs on different systems. If another element on the selected system already owns the name, the preview identifies it. To transfer an alias, clear it on the current owner, apply that edit, then assign it to the new element.

### Element description in the current language

In **Config editor**, expand `_common`, select **Description** and click **Show in table**. With the interface in English, enter a description such as “Outlet pressure”. Click **Preview changes** to compare the old and new text. **Apply** writes the English translation to the selected system and preserves the Russian translation. Sign in as a WinCC OA user with permission to change descriptions. To clear the English translation, empty the cell and apply the change. The table shows the DPE’s own text. An empty cell can correspond to a tag name or an inherited master description displayed in Para.

For Dist writes, check `[general] DpCommentSeparator` on the client and on the destination. The default is `@`. If both use the same character, record the destination name, system number and separator in the client project configuration. For `ParaPeer`, system 78, use the following entry.

```ini
[paraGenerator]
descriptionSeparator_78 = "ParaPeer:@"
```

After adding the entry to a configuration file already used by the manager, reopen the field picker. If you changed `DpCommentSeparator` itself, restart the manager to apply that setting. If the separators differ, edit the description locally on the destination. WinCC OA uses this character to store the description, format and unit. The editor blocks the write if this character occurs in any translation being sent. [How WinCC OA stores descriptions](https://www.winccoa.com/documentation/WinCCOA/latest/en_US/ControlA_D/dpSetDescription_2.html)

### MODBUS address reference and poll group

Select the system and a DPE with a configured MODBUS address. In the `_address` tree, select **Address reference** (`_reference`) and click **Show in table**. For example, to move from register `9999` to `9997`, change `M.1.4.9999` to `M.1.4.9997`. Here `1` is the PLC number and `4` is the function code. The driver assignment is stored separately in `_distrib`.

For a polled input or I/O address, select **Poll group** (`_poll_group`) under `_address`. Click **Poll…**, choose a group from the selected system, select the cells in the poll group column and click **Fill selection**. The tree, table and preview show the short name. For example, `Fast` on `ParaPeer` refers to `ParaPeer:_Fast`.

Disable the address in Para and reload the table before editing. You can change the reference and group in one preview. Click **Preview changes**, check each field and click **Apply**. Locally and through Dist, the editor writes and verifies each change separately. The address stays disabled. If someone changes or activates it after preview, reload the table before trying again.

### Driver conversions

Select **Messages · `_msg_conv`** for measurements from the PLC or **Commands · `_cmd_conv`** for setpoints from OA. Full exports include both directions. The assigned driver must be online in the selected system.

For example, configure the input scale 0–27648 → 0–16 and the output scale 0–16 → 0–27648 independently. The input scale for a DPE looks like this in JSON

```json
{"_msg_conv":{"steps":[{"_type":3,"_linint_num":2,"_linint1_x":0,"_linint1_y":0,"_linint2_x":27648,"_linint2_y":16}]}}
```

List conversions in execution order in `steps`. Supported operations include interpolation with 2–5 points, logarithm, polynomial, suppression, rounding, inversion, counting and a final trigger. The list replaces the entire sequence for that direction. Preview shows any fields that will be removed. To edit existing parameters, expand the step in the editor, select the fields and click **Show changes**. X coordinates must increase.

If the driver number changes, import the address first and refresh the preview. A command conversion error skips the value write for that DPE. Use comparison for a read-only check.

### Driver smoothing

Select **Smoothing · `_smooth`** for export, comparison or import. Full exports include configured settings. Driver smoothing and archive smoothing have separate controls.

| Type | Fields in JSON and the editor |
| --- | --- |
| 48 — standard | Mode, tolerance and interval |
| 49 — rate-dependent | Threshold, interval and two tolerances |
| 50 — flicker suppression | Interval and old/new comparison |

Intervals are in seconds. For example, `{"_smooth":{"_std_time":0.125}}` changes just the interval of existing standard smoothing. To create a configuration or switch types, supply `_type` and the fields required by the selected mode. The editor adjusts an existing configuration.

The assigned driver must be connected on the selected system. The panel checks the assignment and settings again before writing. Refresh the preview if either changed. The `_smooth` object omits the driver number.

For `NPS1_NA1.PressureOut`, expand `_smooth` in the tree and add **Smoothing type**, **Smoothing tolerance** or **Smoothing time, s** to the table. These fields are available for a DPE with standard smoothing configured and its driver connected on the selected system. The editor works locally and through Dist.

For example, in mode `2` (value AND time), enter a tolerance of `0.5` in DPE units and an interval of `2.5` seconds. Click **Preview changes** to compare the old and new values, then **Apply**. In mode `4`, the driver only compares old and new values, so the tolerance and interval are read-only. The **Smoothing type** tooltip lists the other mode codes.

### Bulk editing of alarm classes and texts

Select the system in the main window. Open **Config editor…** and choose DPTs and a pattern such as `NPS1_NA*.Speed`. Click **Select fields from Para…** and expand `_alert_hdl`.

| Alarm type | Fields to select |
| --- | --- |
| Numeric | In the desired range, select **Alert class** (`_class`), **Incoming alert text** (`_text`) and **Alert cleared text** (`_went_text`). |
| Binary | Select **Alert class** (`_class`), **State 0 text** (`_text0`) and **State 1 text** (`_text1`). |

1. Click **Show in table**. A class column adds the **Classes…** button below the table. Pick a class on the selected system or enter its name without the system prefix, e.g. `warning`.
2. Select the target class cells and click **Fill selection**. To enter different texts in one operation, copy two columns without headers, select the first text cell and click **Paste**. Only the current interface language changes. Clear a cell manually to remove that translation.
3. Click **Preview changes** to compare old and new values for each DPE and field. **Apply** updates the selected fields in place and reads them back.

Local and Dist edits require an existing disabled alarm with no outstanding or unacknowledged alerts. Disabling alert handling requires a separate confirmation. For multi-instance alarms, these fields are read-only. You cannot clear a class. Numeric alarms must retain at least one normal range without a class.

### Enabling archiving and selecting NGA groups

Select a system in the main window. In **Config editor**, choose DPTs and a DPE pattern. Click **Select fields from Para…**, expand `_archive` and check the fields you need.

| Field | What you can change |
| --- | --- |
| **Archiving** (`_archive.._archive`) | **Archiving…** supplies `1` to enable or `0` to disable archiving for all groups on this DPE. Group settings are retained. The switch supports groups with and without smoothing. |
| **Group 2 → Archive group** (`_archive.2._class`) | **Groups…** shows the DP name, database group name and node for each NGA value group. Disabled groups are marked. For manual entry, use the DP name without the system prefix. |
| **Group 2 → Smoothing type** (`_archive.2._std_type`) | **Smoothing…** lists all ten modes by name. For example, choosing **2 · Value AND time** fills the selected smoothing type cells with `2`. |

Click **Show in table**. For each column, pick a value using the corresponding button below the table, select the target cells and click **Fill selection**. Click **Preview changes**, review the values and click **Apply**. The editor skips cells where the DPE has no archive or lacks the selected group slot.

The table and clipboard use codes 0–9. The preview shows the old and new codes with their names. If the group does not use smoothing, the editor marks the change **smoothing off**. Applying the change saves the mode without enabling smoothing or changing the archive procedure.

To replace the second group and enable archiving, fill both columns before previewing. The editor writes and verifies the group first. If this fails, archiving stays off for that DPE. When disabling archiving, the editor changes the flag first.

The **(disabled)** label refers to the group in NGA. You can assign it in advance. Enabling archiving on a DPE does not start the group or the database. The editor verifies the Para settings. Recording history requires an active group and a connected database.

### Editing alarm limits and archive settings through Dist

- **Alarms.** To move the boundary between ranges 2 and 3, choose `_alert_hdl → Range 3 → Lower limit`. The editor updates the upper limit of range 2 as well. This requires continuous ranges without hysteresis, disabled alert handling and no outstanding or unacknowledged alarms. The editor never disables alert handling automatically.
- **Archives.** Under `_archive → Group 2`, select the fields you need and click **Show in table**. In **Groups…**, `_NGA_G_EVENT` and `_NGA_G_EVENT_2` can share the database group name `EVENT`. “Node 2 (redundant peer)” identifies the second node in the pair. This label does not indicate which server is currently active. Choose a separate group for an independent history. Choose a mode with **Smoothing…** or enter its code (0–9). Depending on the mode, set a non-negative tolerance, a time interval in seconds (e.g. `9.25`), or both.

The editor changes only the selected fields of an existing config. If another user changes that group's settings, reload the table before writing.

## Delete points or types

> On the **local system**, deleting with no selection in **Maintenance** removes **all entries in the corresponding list**. Check the count on the button before selecting **Enable deletion**. Changing the selection or leaving this view locks deletion again.

For a **remote system**, choose it under **Maintenance → System**, select individual DPs or DPTs and check **Enable deletion**. Both buttons stay disabled with an empty selection.

- **Delete selected DPs** — review the system, point names, types and IDs. After confirmation the panel deletes the points over Dist and stops on the first error. Completed deletions remain in effect.
- **Request DPT removal** — in `extend-drop` mode the receiver automatically removes unused types. In manual mode the recipient approves the request under **Review incoming DPTs…**. Any DP, including a master DP, or a reference from another DPT blocks deletion.

## JSON exchange

Exports use `"formatVersion": "1.0"`. A file can contain `DPT`, `DP` or both. If the version is missing, unknown or not a string, the panel warns you and uses the 1.0 rules.

For example, to change just the description of an existing element, select only **General · `_common`** and preview this file.

```json
{
  "formatVersion": "1.0",
  "DP": {
    "DO_M2_FV109": {
      "dpType": "DO",
      "DO_M2_FV109.Name": {
        "dpElementType": 25,
        "_common": { "Description": "Feed valve" }
      }
    }
  }
}
```

- An omitted `_original.value` or `null` keeps the current value. A `null` on a structured reference still allows updates to its children.
- Explicit `0`, `false` and `""` write zero, false and an empty STRING respectively. Use `"0x0001FF"` for BLOB bytes and `"0x"` for an empty BLOB.
- Omitting a config preserves it. Use `{"$remove": true}` in `_archive` or `_alert_hdl` to remove it. Removing an address requires the command in both `_address` and `_distrib`.
- Address imports depend on the project's drivers and polling groups. Archive imports require NGA. See [alarm settings](data/ExampleAlerts.json) and [combined configs](data/ExampleAlertsArchveAddress.json) for more examples. In the combined example, `FIRST.BLOB` contains one byte, `"0x0C"` (decimal 12).

## Source and license

[CTRL libraries](scripts/libs/generator/) · [Import](scripts/libs/generator/import.ctl) · [Preview](scripts/libs/generator/preview.ctl) · [Export](scripts/libs/generator/uploaddata.ctl) · [Config editor](scripts/libs/generator/configEditor.ctl)

[GNU GPL v3 or later](LICENSE)

