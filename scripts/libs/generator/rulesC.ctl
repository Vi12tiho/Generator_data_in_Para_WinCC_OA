/*
 * \brief       Здесь должны отражаться требования для оформления кода. Писать все должны строго по этим правилам и никак иначе либо
                смотреть уже ранее написанный код и операться на его стиль оформления.
                Я переведу все правила на русский по оформлению. Но всегда старайтесь соблюдать стилистику все переменные в нижнем регистре,
                отступы, скобки и тд.

 * \note        https://habr.com/ru/articles/172091/
 * \note        https://github.com/MaJerle/c-code-style
 */
/*
 * \file            rulesC.ctl
 */
/*
  Generatordb its mass configurator of data points in Para based on json-file

  This file is part of generatordb

  Copyright (C) 2026  Vlad P.

  This program is free software: you can redistribute it and/or modify
  it under the terms of the GNU General Public License as published by
  the Free Software Foundation, either version 3 of the License, or
  (at your option) any later version.

  This program is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
  GNU General Public License for more details.

  You should have received a copy of the GNU General Public License
  along with this program.  If not, see <http://www.gnu.org/licenses/>.

  Contacts:             ba3ing471@gmail.com
 */
/*
 * Список требований по оформлению кода (пока что неполный). Можно смотреть на текущий код и понимать по оформлению и тд.
 */
/*
--Do not use tabs, use spaces instead
--Use 4 spaces per indent level
--Use 1 space between keyword and opening bracket
--Do not use space between function name and opening bracket
--Use single space before and after comparison and assignment operators
--Use single space after every comma
--Do not initialize global variables to any default value (or NULL), implement it in the dedicated init function (if REQUIRED).
--Declare all local variables of the same type in the same line
--Declare local variables in order
----Custom structures and enumerations
----Integer types, wider unsigned type first
----Single/Double floating point
--Declare counter variables in for loop
--Avoid variable assignment with function call in declaration, except for single variables
--Align all function prototypes (with the same/similar functionality) for better readability
--Group local variables together by type
--You may declare new variables inside next indent level
--Every compound statement MUST include opening and closing curly bracket, even if it includes only 1 nested statement
--Every compound statement MUST include single indent; when nesting statements, include 1 indent size for each nest
--Симметричные имена должны использоваться для соответствующих операций
----get/set, add/remove, create/destroy, start/stop, insert/delete,
----increment/decrement, old/new, begin/end, first/last, up/down, min/max,
----next/previous, old/new, open/close, show/hide, suspend/resume, и т. д.
*/
