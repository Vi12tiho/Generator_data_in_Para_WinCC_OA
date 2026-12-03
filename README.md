# Generator_data_in_Para_WinCC_OA

Generator_data_in_Para_WinCC_OA is a collection of reusable WinCC OA libraries and tools for managing data points, configuration elements, and project data using JSON.

The project uses **JSON** as the primary format for importing and exporting data, making it easy to integrate with external tools and automate engineering workflows.

### JSON exchange format

Full and selected exports include the top-level string `"formatVersion": "1.0"`. The panel accepts files with data points (`DP`), type definitions (`DPT`), or both. An absent, unrecognized or non-string version raises a warning and uses the 1.0 import rules. Data errors still follow the selected error policy.

For `_original.value`, leaving the field out or providing `null` preserves the current value. An empty string clears a `STRING`, numeric `0` writes zero, and `false` clears a Boolean. On a structured DPT reference, `null` skips the parent while explicitly supplied child values still apply.

## Screenshot

![Main panel](pictures/panel.png)

## Features

- Create and delete data points
- Create, modify and delete data points type
- Export and Import project configuration in JSON format
- Automatically split exported data into multiple files based on their size
- Estimate memory usage before export

---

# How it works

The generator is designed to simplify importing large amounts of configuration into a WinCC OA project.

The workflow is as follows:

1. The panel scans the project for available JSON files.
2. The user selects the desired JSON file.
3. The panel displays the available data points.
4. The user selects the required data points.
5. The user chooses one or more configuration elements that should be written into the database.
6. After pressing **Load to Para**, the application processes the selected data and writes the requested configuration into WinCC OA.
P.S. Data upload works on approximately the same principle.

---

## Project Structure

The repository contains several reusable libraries that can also be used independently in other WinCC OA projects.

| Library | Description |
|---------|-------------|
| **consts.ctl** | Common constants used throughout the project. |
| **conversation.ctl** | Functions for converting data between different formats and data types. |
| **helper.ctl** | Collection of helper and utility functions. |
| **panel.ctl** | Functions related to the main user interface panel. |
| **paraconfigelement.ctl** | Functions for getting and setting configuration elements of data point elements. |
| **parapoints.ctl** | Functions for creating, editing, and deleting data points. |
| **uploaddata.ctl** | Export functionality, memory usage calculation, and automatic distribution of exported data into multiple files depending on the output size. |

## User Interface Libraries

| Library | Description |
|----------|-------------|
| **progressbar.ctl** | Controls the visualization of long-running operations. Works together with the **Progressbar.ct** class located in the **classes/** directory. |
| **styles.ctl** | Provides predefined panel styles and manages the visual appearance (CSS-like styling) of the interface. |
| **rulesC.ctl** | Contains coding style rules and helper definitions used to keep the project consistent. |

---

## Data Format

The primary exchange format is **JSON**.

The generator reads project descriptions from JSON and can export project data back into JSON files.

## Use Cases

- Bulk creation of data points
- Migration between WinCC OA projects
- Backup and restore of project configuration
- Automated project generation
- Integration with external engineering tools

## Requirements

- Siemens WinCC Open Architecture (WinCC OA) v 3.18 and higher
- CTRL scripting support

## License

Specify the license used by this repository.

