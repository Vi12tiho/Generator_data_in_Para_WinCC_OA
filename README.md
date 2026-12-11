# WinCC OA Para Generator

[Русская версия](README_RU.md) · [Changelog](CHANGELOG.md) · [Sample files](data/) · [License](LICENSE)

Import data point types and points from JSON, compare them with a running WinCC OA project, and review changes before writing to Para. Use the built-in config editor to change a field across multiple points without creating a file.

![Import view with two selected types, ten points and their descriptions](pictures/panel-en.png)

The panel follows the WinCC OA interface language. In a multilingual project, choose **English, US** (`en_US.utf8`) or **Russian Federation** (`ru_RU.utf8`) in Vision. The Russian descriptions in the screenshots come from the sample JSON. The panel displays project data as supplied.

## First preview without writing to Para

1. Copy the contents of [panels](panels/), [scripts/libs](scripts/libs/), [pictures](pictures/) and [colorDB](colorDB/) into the matching directories of a WinCC OA project. Keep the subdirectories intact. The panel uses CTRL and was tested with WinCC OA 3.18.
2. Copy [ExampleAddress.json](data/ExampleAddress.json) into the project's `data/` directory. With the project running, open [generatordb.xml](panels/generatordb.xml) in GEDI and run the panel in Vision.
3. Under **Import to Para**, select the file in the list or tree and click **Open JSON**. Select both types, `DO` and `NEDO`. The **Summary** tab shows ten points.
4. Check only **Data point types · DPT** and **Data points · DP**. Leave **Addresses · `_address`** off. Click **Preview import…**.
5. Expand `NEDO → NEDO_M2_FV109 → _common → Alias`. The file proposes `134`. The **Before** column shows the current value in your project. Click **Cancel** to close without writing.

![Preview of the proposed alias for NEDO_M2_FV109](pictures/import-preview-en.png)

## Choosing a WinCC OA system

Open the system menu next to **Config editor**. It lists the local system and systems connected through Dist, each with its system number. Import and export both start on the local system.

- Under **Export from Para**, use **Read from**. Changing the source refreshes the DPT and DP lists and clears the selection. Both export buttons read from that system. Files are saved in the `data/` directory of the project running the panel.
- Under **Import to Para**, use **Write to**. The current JSON stays open. Check the system at the root of the preview tree and the values in **Before**. If the connection drops, the panel blocks the write. Select the system again after reconnecting.
- **Config editor** uses the system shown on the button when you open it. Its title shows the system name. **Maintenance** allows deletion only on the local system.

For example, to copy `NPS1_NA1.Speed` from `ParaLab` to `ParaPeer`, export the value from `ParaLab` with **Portable export (no dpNo)** enabled. Open the file, choose **Write to · ParaPeer**, check **Values · _original** and preview the import. If the point needs to be created, also check **Data points · DP**. Its type must already exist on `ParaPeer`.

### Importing JSON over Dist

In **Import to Para**, use **Write to** to select the destination. **Verify DPTs** checks a type against an existing DP. Create or change types and import addresses locally. Switching back to the local system restores the previous address selection.

In addition to creating DPs and writing `_original` and `_common`, you can select **Alarms · _alert_hdl** and **Archives · _archive**. The panel creates missing configs and updates existing fields in place. For example, to move a shared limit from 55 to 61, set both `".2._u_limit": 61` and `".3._l_limit": 61` in `_alert_hdl`. To change the smoothing interval of group 2, set `".2._std_time": 9.25` in `_archive`. Other settings remain unchanged.

- **Alarms.** Binary alarms and continuous numeric ranges are supported. Alarm classes must exist at the destination. Enabled handlers and pending alarms block edits and removal. Check the alarm state first and disable the handler separately in Para or the editor if needed. Change the number of ranges of an existing alarm locally.
- **Archives.** Use an NGA value group on the destination system. You can add a second group while keeping the first one. Missing groups and references to another system block the config write.
- **Removal.** To delete a config, set its entire section to `{"$remove": true}` and check the removal in the preview. Omitted sections and groups stay in place. If the selected fields have changed since the comparison, review the import again.

## Import scope and confirmation

A **DPT** is a data point type (`DO`), a **DP** is a data point (`DO_M2_FV109`), and a **DPE** is one of its elements (`DO_M2_FV109.Name`).

| Selection | What the panel uses |
| --- | --- |
| No DPT or DP selected | All types and points in the source for the checked categories |
| One or more DPTs, no individual DPs | All points of those types |
| Individual DPs | Only those points. If no DPT is selected, the import uses their types. |
| DP mask, e.g. `DO_M2_FV*` | Press **Enter**, then select the matching points to import. The mask only filters the list. |

The summary shows up to 200 rows. The operation covers the full selection.

**Changing a DPT affects all points of that type.** The **DP** checkbox also includes the point’s own description and alias. To update existing elements only, leave **DPT** and **DP** unchecked and select the relevant sections.

In the preview, `+` adds, `~` changes, `−` removes, `!` flags an error, `·` skips and `=` means the value already matches. Counts refer to operations in each branch. Review removals before clicking **Apply**. If Para changes during review, the panel refreshes the comparison and asks again.

By default the import continues with valid items. **Stop on first error** stops at the first error. Earlier writes remain in place. If a type cannot be created or updated, its points are skipped.

## Export from Para

In **Export from Para**, choose **Export selection** for the selected types, points and categories. **Full export** exports all available user types, points and supported sections regardless of that selection. Both modes respect the following options.

| Option | Effect |
| --- | --- |
| **Portable export (no dpNo)** | Omits project-specific point numbers. The file name ends in `_portable.json`. |
| **Transfer DPID by name** | Transfers a link by target name, e.g. `Valve_7` or `Valve_7.State`. Enable it on both sides and include `_original`. By default, import preserves local links. |

The **Log** tab shows the output path under `data/`. A full export uses `projectData.json` by default. Repeating an export with the same file name replaces that file.

## Edit configs without JSON

Open **Config editor…**, select one or more DPTs and enter a full DPE pattern such as `NPS1_NA*.Speed`. Click **Select fields from Para…**, check attributes in the tree, then click **Show in table**. The tree shows a sample and the number of matching elements with each field.

Edit writable cells and click **Preview changes**. Confirm with **Apply**. If a value has changed in Para since the table was loaded, the editor reports a conflict and keeps the current value.

### Editing alarm limits and archive settings through Dist

- **Alarms.** To move the boundary between ranges 2 and 3, choose `_alert_hdl → Range 3 → Lower limit`. The editor updates the upper limit of range 2 as well. This requires continuous ranges without hysteresis, disabled alert handling and no outstanding or unacknowledged alarms. The editor never disables alert handling automatically.
- **Archives.** Under `_archive → Group 2`, select the fields you need and click **Show in table**. Enter an existing NGA value group name on the selected system without a system prefix. Set the smoothing code (0–9), a non-negative tolerance or an interval in seconds, e.g. `9.25`. The tooltip explains the codes. The smoothing mode determines which settings apply.

The editor changes only the selected fields of an existing config. If another user changes that group's settings, reload the table before writing.

## Delete points or types

> In **Maintenance**, deleting with no selection removes **all entries in the corresponding list**. Check the count on the button before enabling **Enable deletion**. Changing the selection or leaving this view locks deletion again.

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
- Address imports depend on the project's drivers and polling groups. Archive imports require NGA. See [alarm settings](data/ExampleAlerts.json) and [combined configs](data/ExampleAlertsArchveAddress.json) for more examples. The combined example contains the number `12` in `FIRST.BLOB`. Replace it with a hex string before importing `_original`.

## Source and license

[CTRL libraries](scripts/libs/generator/) · [Import](scripts/libs/generator/import.ctl) · [Preview](scripts/libs/generator/preview.ctl) · [Export](scripts/libs/generator/uploaddata.ctl) · [Config editor](scripts/libs/generator/configEditor.ctl)

[GNU GPL v3 or later](LICENSE)

