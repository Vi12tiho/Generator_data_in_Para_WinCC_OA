#uses "generator/locale.ctl"
#uses "generator/consts.ctl"
#uses "classes/Log.ctl"

/*
 * \file            panel.ctl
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

/***********************************************************/
/*             Start of the function block                 */
/***********************************************************/

/*
 * \brief           @@@
 * \param[in]       dpes:  mapping of the dpes
 * \note            @@@
 */
void clearMapping(mapping &m) {
    m.clear();
}
/*
 * \brief           @@@
 * \param[in]       dpes:  mapping of the dpes
 * \note            @@@
 */
void clearDynString(dyn_string &ds) {
    ds.clear();
}
/*
 * \brief           @@@
 * \param[in]       dpes:  mapping of the dpes
 * \note            @@@
 */
void clearDynDynAnytype(dyn_dyn_anytype &dda) {
    dda.clear();
}
/*
 * \brief           @@@
 * \param[in]       dpes:  mapping of the dpes
 * \note            @@@
 */
void clearDynAnytype(dyn_anytype &da) {
    da.clear();
}
/*
 * \brief           Jenkins method of calculating hash
 * \note            @@@
 * \param[in]       @@@
 * \return          @@@
 */
uint jenkins32(string s) {

    uint i     = 0;
    uint hash  = 0;

    for (uint i = 0; i < s.length(); i++) {

      hash += (unsigned)s[i];
      hash += hash << 10;
      hash ^= hash >> 6;
    }

    hash += hash << 3;
    hash ^= hash >> 11;
    hash += hash << 15;

    return hash;
}
/*
 * \brief           Pjw method of calculating hash
 * \note            @@@
 * \param[in]       @@@
 * \return          @@@
 */
uint pjw32(string s) {

    uint hash = 0;
    uint test = 0;
    char c;

    for (uint i = 0; i < s.length(); i++) {

        c = s[i];
        hash = (hash << 4) + (unsigned)c;

        if ((test = hash & 0xF0000000UL) != 0)
            hash = ((hash ^ (test >> 24)) & 0x0FFFFFFFUL);
    }

    return hash % 0xFFFFFFFFUL;
}
/*
 * \brief           @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \note            @@@
 */
void createMappingHashPointAndPointHash(mapping &pointhash, mapping &hashpoint, dyn_string ds) {

    uint   hash1, hash2, sumhash;
    string s, smsg;

    for (uint i = 1; i <= ds.count(); i++) {

      hash1 = 0;
      hash2 = 0;

      hash1 = pjw32(ds[i]);

      if (mappingHasKey(hashpoint, hash1))
          hash2 = jenkins32(ds[i]);

      sumhash = hash1 + hash2;

      if (mappingHasKey(hashpoint, sumhash)) {

          smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + ds[i] + "|" + genText("Unresolved hash table collisions may affect the result", "Остались коллизии при создании хэш-таблицы. Возможна некорректная работа");
          messagelist.addMessage(Message(smsg, MessageType::warning));
      }

      hashpoint[sumhash] = ds[i];
      pointhash[ds[i]] = sumhash;
    }
}
/*
 * \brief           @@@
 * \note            @@@
 * \param[in]       @@@
 * \return          @@@
 */
dyn_string getDataPoints(dyn_string dsdatapoints) {
    return dsdatapoints.count() < 200 ? dsdatapoints : makeDynString();
}
/*
 * \brief           refresh Selection List in megaMachine.xml
 * \param[in]       shapeName:  name of Selection list
 * \param[in]       event:  name of event like "Create", "Delete" its for "DptParaSelList"
 */
void refreshSelList(string shapeName, dyn_anytype dpt = makeDynAnytype(), dyn_anytype dp = makeDynAnytype(), dyn_anytype userdata = makeDynAnytype()) {

    if (!shapeExists(shapeName)) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + genText("Graphic object not found: ", "Не найден графический объект: ") + shapeName;
        messagelist.addMessage(Message(smsg, MessageType::error));
        return;
    }

    clearSelList(shapeName);

    switch (shapeName)
    {
      case "DptFileSelList":
        break;
      case "DpFileSelList":
        break;
      case "DptParaSelList":
        fillSelList(shapeName, dpt);
        break;
      case "DpParaSelList":
        fillSelList(shapeName, dp);
        break;
      case "JsonSelectionList":
        break;
    }
}
/*
 * \brief           Fill message into Log
 * \param[in]       msg:  text of message
 */
void addLogEntry(string msg) {

    // Таблица имеет фиксированную высоту строк. Полный многострочный ответ остаётся в дереве результата.
    strreplace(msg, "\r\n", " ");
    strreplace(msg, "\n", " ");
    strreplace(msg, "\r", " ");
    setValue("LogTable", "insertLineN", 0);
    setValue("LogTable", "updateLine", 0, "Msg", msg);
}
/*
 * \brief           fill Selection List in megaMachine.xml
 * \param[in]       shapeName: name of Selection list
 * \param[in]       ds:  array of data should be filled in Selection list
 */
void fillSelList(string shapeName, dyn_string ds) {

    if (!shapeExists(shapeName)) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + genText("Graphic object not found: ", "Не найден графический объект: ") + shapeName;
        messagelist.addMessage(Message(smsg, MessageType::error));
        return;
    }

    for (int i = 1; i <= dynlen(ds); i++)
        setValue(shapeName, "appendItem", ds[i]);
}
/*
 * \brief           clear Tree in megaMachine.xml
 * \param[in]       shapeName:  name of Selection list
 */
void clearTree(string shapeName) {

    if (!shapeExists(shapeName)) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + genText("Graphic object not found: ", "Не найден графический объект: ") + shapeName;
        messagelist.addMessage(Message(smsg, MessageType::error));
        return;
    }
    setValue(shapeName, "clear");
}
/*
 * \brief           clear Selection List in megaMachine.xml
 * \param[in]       shapeName:  name of Selection list
 */
void clearSelList(string shapeName) {

    if (!shapeExists(shapeName)) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + genText("Graphic object not found: ", "Не найден графический объект: ") + shapeName;
        messagelist.addMessage(Message(smsg, MessageType::error));
        return;
    }

    setValue(shapeName, "deleteAllItems");
}
/*
 * \brief           clear any table from megaMachine.xml
 * \param[in]       shapeName:  name of Table
 */
void clearTable(string shapeName) {

    if (!shapeExists(shapeName)) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + genText("Graphic object not found: ", "Не найден графический объект: ") + shapeName;
        messagelist.addMessage(Message(smsg, MessageType::error));
        return;
    }

    setValue(shapeName, "deleteAllLines");
}
/*
 * \brief           Init size of any table from megaMachine.xml
 * \param[in]       shapeName:  name of Table
 * \param[in]       columnsWidth: column width array
 */
void initTableSize(string shapeName, dyn_int columnsWidth) {

    if (!shapeExists(shapeName)) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + genText("Graphic object not found: ", "Не найден графический объект: ") + shapeName;
        messagelist.addMessage(Message(smsg, MessageType::error));
        return;
    }

    shape table = getShape(shapeName);

    for (int i = 1; i <= dynlen(columnsWidth); i++)
      table.columnWidth(i - 1, columnsWidth[i]);
}
/*
 * \brief           Init setting of any table from megaMachine.xml
 * \param[in]       shapeName:  name of Table
 * \param[in]       columnsWidth: column names array
 */
void initTableSettings(string shapeName, dyn_string columnNames) {

    if (!shapeExists(shapeName)) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + genText("Graphic object not found: ", "Не найден графический объект: ") + shapeName;
        messagelist.addMessage(Message(smsg, MessageType::error));
        return;
    }

    uint   tableRowHeight = 25;
    string tableFont      = "Roboto,-1,16,5,50,0,0,0,0,0,Regular";
    shape  table          = getShape(shapeName);

    for (int i = 0; i <= columnNames.count() - 1; i++) {

        table.columnName(i, columnNames[i + 1]);
        table.columnHeader(i, columnNames[i + 1]);
        table.columnHeaderAlignment(i, "AlignHCenter|AlignVCenter");

        if (i == 0) {
            table.columnFormat(columnNames[i + 1], "[0s,,,AlignLeft|AlignVCenter]");
        } else {
            table.columnFormat(columnNames[i + 1], "[0s,,,AlignHCenter|AlignVCenter]");
        }
  	}

    table.rowHeight(tableRowHeight);
    table.sortOnClick(false);
    table.hScrollBarMode("Auto");// AlwaysOff, AlwaysOn, Auto
    table.vScrollBarMode("Auto");
    table.enableColumnResize(true);
    table.enableRowResize(false);
    table.font(tableFont);
}
/***********************************************************/
/*              End of the  function block                 */
/***********************************************************/




/***********************************************************/
/*             Start of the function block                 */
/***********************************************************/

/*
 * \brief           Вызов функций которые заполняют соответствующие таблицы
 * \note            Пока что на стадии эскиза
 */
void updateDataInTable() {

    switch (udatatabactiveregister)
    {
      case 0:
        break;
      case 1:
        break;
      case 2:
        break;
      case 3:
        break;
      case 4:
        break;
    }
}
/*
 * \brief           Fills in all configuration tables with the exception of the dpTable
 * \param[in]       dpes:  mapping of the dpes
 * \param[in]       commonTableShapeName: name of commonTable
 * \param[in]       addressTableShapeName: name of addressTable
 * \param[in]       archiveTableShapeName: name of archiveTable
 * \param[in]       distribTableShapeName: name of distribTable
 * \note            @
 */
void fillTablesOfConfig(mapping dpes, string commonTableShapeName, string addressTableShapeName, string archiveTableShapeName, string distribTableShapeName) {
    /*Clear tables*/
    clearTable(commonTableShapeName);
    clearTable(addressTableShapeName);
    clearTable(archiveTableShapeName);
    clearTable(distribTableShapeName);
    /*Fills tdata into tables*/
    fillCommonTable(commonTableShapeName, dpes);
    fillAddressTable(addressTableShapeName, dpes);
    fillDistribTable(distribTableShapeName, dpes);
}
/*
 * \brief           Fills data into the dpTable
 * \param[in]       shapeName:  name of Table
 * \param[in]       dp:  mapping of the dps
 * \note            @
 */
void fillDpTable(string shapeName, mapping dp) {

    dyn_string res;
    mapping  attributes, values;
    int      dpNo;
    string   alias, desc, dpName, dpType;
    shape    table;

    table = getShape(shapeName);

    table.getColumnN(0, res);

    for (int i = 1; i <= mappinglen(dp); i++) {

        attributes.clear();
        values.clear();

        dpName = mappingGetKey(dp, i);
        values = mappingGetValue(dp, i);

        /*def value*/
        dpNo    = 0;
        dpType  = "";
        alias   = "";
        desc    = "";

        if (mappinglen(values) == 0) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
//             DebugTN(__FUNCTION__, dpName, "Нет атрибутов.");
            continue;
        }

        if(mappingHasKey(values, DP_DPTYPE)) {
            dpType = values[DP_DPTYPE];
        }

        if(mappingHasKey(values, DP_NUMBER)) {
            dpNo = (int)values[DP_NUMBER];
        }

        if(!mappingHasKey(values, CONFIG_COMMON_NAME)) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
//             DebugTN(__FUNCTION__, dpName, "Нет конфигурационного элемента _common.");
            continue;
        }

        attributes = values[CONFIG_COMMON_NAME];

        if (mappinglen(attributes) == 0) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
//             DebugTN(__FUNCTION__, dpName, "У конфигурационного элемента _common нет атрибутов.");
            continue;
        }

        if(mappingHasKey(attributes, COMMON_DESCRIPTION)) {
            desc  = attributes[COMMON_DESCRIPTION];
        }
        if(mappingHasKey(attributes, COMMON_ALIAS)) {
            alias = attributes[COMMON_ALIAS];
        }

        table.appendLine(DP,                  dpName,
                      	 COMMON_DESCRIPTION,  desc,
                         COMMON_ALIAS,        alias,
                         DP_NUMBER,           dpNo,
                         DP_DPTYPE,           dpType);

    }
}
/*
 * \brief           Fills data into the commonTable
 * \param[in]       shapeName:  name of Table
 * \param[in]       dpes:  mapping of the dpes
 * \note            @
 */
void fillCommonTable(string shapeName, mapping dpes) {

    mapping  attributes, configs;
    string   alias, desc, format, unit, dpe;
    int      elementType;
    shape    table;

    table = getShape(shapeName);

    for (int i = 1; i <= mappinglen(dpes); i++) {

        attributes.clear();
        configs.clear();

        dpe = mappingGetKey(dpes, i);

        if (dpe == DP_DPTYPE || dpe == CONFIG_COMMON_NAME || dpe == DP_NUMBER) {
            continue;
        }

        configs = mappingGetValue(dpes, i);

        if (!mappingHasKey(configs, DPE_ELEMENTTYPE)) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
  //           addLogEntry("у точки нет типа данных заполнять ее не будем " + dpe);
            continue;
        }

        elementType = configs[DPE_ELEMENTTYPE];

        /*def value*/
        alias   = "";
        desc    = "";
        format  = "";
        unit    = "";

        if (!mappingHasKey(configs, CONFIG_COMMON_NAME)) {/*Проверка есть ли ключ Common*/
            continue;
        }

        attributes = configs[CONFIG_COMMON_NAME];

        if (mappinglen(attributes) == 0) {/*Проверка есть ли аттрибуты для конфиг элемента Common*/
            continue;
        }

        /*Вытаскиваем все атрибуты, да можно было этого не делать а сразу все или вообще через массив пиздануть так еще проще типа но нет:)*/
        if (mappingHasKey(attributes, COMMON_ALIAS)) {
            alias   = (string)attributes[COMMON_ALIAS];
        }
        if (mappingHasKey(attributes, COMMON_DESCRIPTION)) {
            desc    = (string)attributes[COMMON_DESCRIPTION];
        }
        if (mappingHasKey(attributes, COMMON_FORMAT)) {
            format  = (string)attributes[COMMON_FORMAT];
            format.replace("%", "");
        }
        if (mappingHasKey(attributes, COMMON_UNIT)) {
            unit    = (string)attributes[COMMON_UNIT];
        }

        if (mappingHasKey(ELEMENT_TYPE, elementType)) {
            table.appendLine(DPE,                 dpe,
                             COMMON_DESCRIPTION,  desc,
                             COMMON_ALIAS,        alias,
                             COMMON_UNIT,         unit,
                             COMMON_FORMAT,       format,
                             DPE_ELEMENTTYPE,     ELEMENT_TYPE[elementType]);
        } else {
            table.appendLine(DPE,                 dpe,
                             COMMON_DESCRIPTION,  desc,
                             COMMON_ALIAS,        alias,
                             COMMON_UNIT,         unit,
                             COMMON_FORMAT,       format,
                             DPE_ELEMENTTYPE,     "none");
        }
    }
}
/*
 * \brief           Fills data into the addressTable
 * \param[in]       shapeName:  name of Table
 * \param[in]       dpes:  mapping of the dpes
 * \note            @
 */
void fillAddressTable(string shapeName, mapping dpes) {

    mapping attributes, configs;
    int     addressType, addressDataType, addressDirection, elementType;//
    uint    addressOffset, addressSubIndex;
    string  addressDriverIdent, addressReference, addressPollGroup, addressConnection, dpe;
    bool    addressInternal, addressLowLevel, addressActive;//
    shape   table;

    table = getShape(shapeName);

    for (int i = 1; i <= mappinglen(dpes); i++) {

        attributes.clear();
        configs.clear();

        dpe = mappingGetKey(dpes, i);

        if (dpe == DP_DPTYPE || dpe == CONFIG_COMMON_NAME || dpe == DP_NUMBER) {
            continue;
        }

        configs = mappingGetValue(dpes, i);

        if (!mappingHasKey(configs, DPE_ELEMENTTYPE)) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
//             addLogEntry("у точки нет типа данных заполнять ее не будем " + dpe);
            continue;
        }

        elementType = configs[DPE_ELEMENTTYPE];

        /*def value*/
        addressType           = 0;
        addressDataType       = 0;
        addressDirection      = 0;
        addressOffset         = 0;
        addressSubIndex       = 0;
        addressDriverIdent    = "";
        addressReference      = "";
        addressPollGroup      = "";
        addressConnection     = "";
        addressInternal       = false;
        addressLowLevel       = false;
        addressActive         = false;

        if (!mappingHasKey(configs, CONFIG_ADDRESS_NAME)) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
//             DebugTN(__FUNCTION__, dpe, "Нет конфигурационного элемента _address");
            continue;
        }

        attributes = configs[CONFIG_ADDRESS_NAME];

        if (mappinglen(attributes) == 0) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
//             DebugTN(__FUNCTION__, dpe, "У конфигурационного элемента _address нет атрибутов.");
            continue;
        }

        /*Вытаскиваем все атрибуты, да можно было этого не делать а сразу все или вообще через массив пиздануть так еще проще типа но нет:)*/
        if (mappingHasKey(attributes, ADDRESS_TYPE)) {
            addressType         = (int)attributes[ADDRESS_TYPE];
        }
        if (mappingHasKey(attributes, ADDRESS_DATATYPE)) {
            addressDataType     = (int)attributes[ADDRESS_DATATYPE];
        }
        if (mappingHasKey(attributes, ADDRESS_DIRECTION)) {
            addressDirection    = (int)attributes[ADDRESS_DIRECTION];
        }
        if (mappingHasKey(attributes, ADDRESS_OFFSET)) {
            addressOffset       = (int)attributes[ADDRESS_OFFSET];
        }
        if (mappingHasKey(attributes, ADDRESS_SUBINDEX)) {
            addressSubIndex     = (int)attributes[ADDRESS_SUBINDEX];
        }
        if (mappingHasKey(attributes, ADDRESS_IDENT)) {
            addressDriverIdent  = (string)attributes[ADDRESS_IDENT];
        }
        if (mappingHasKey(attributes, ADDRESS_REFERENCE)) {
            addressReference    = (string)attributes[ADDRESS_REFERENCE];
        }
        if (mappingHasKey(attributes, ADDRESS_POLL_GROUP)) {
            addressPollGroup    = (string)attributes[ADDRESS_POLL_GROUP];
        }
        if (mappingHasKey(attributes, ADDRESS_CONNECTION)) {
            addressConnection   = (string)attributes[ADDRESS_CONNECTION];
        }
        if (mappingHasKey(attributes, ADDRESS_INTERNAL)) {
            addressInternal     = (bool)attributes[ADDRESS_INTERNAL];
        }
        if (mappingHasKey(attributes, ADDRESS_LOWLEVEL)) {
            addressLowLevel     = (bool)attributes[ADDRESS_LOWLEVEL];
        }
        if (mappingHasKey(attributes, ADDRESS_ACTIVE)) {
            addressActive       = (bool)attributes[ADDRESS_ACTIVE];
        }

        table.appendLine(DPE,                 dpe,
                         ADDRESS_TYPE,        addressType,
                         ADDRESS_IDENT,       addressDriverIdent,
                         ADDRESS_REFERENCE,   addressReference,
                         ADDRESS_POLL_GROUP,  addressPollGroup,
                         ADDRESS_DIRECTION,   addressDirection,
                         ADDRESS_DATATYPE,    addressDataType,
                         ADDRESS_LOWLEVEL,    addressLowLevel,
                         ADDRESS_OFFSET,      addressOffset,
                         ADDRESS_INTERNAL,    addressInternal,
                         ADDRESS_CONNECTION,  addressConnection,
                         ADDRESS_SUBINDEX,    addressSubIndex,
                         ADDRESS_ACTIVE,      addressActive);
    }
}
/*
 * \brief           Fills data into the addressTable
 * \param[in]       shapeName:  name of Table
 * \param[in]       dpes:  mapping of the dpes
 * \note            @
 */
void fillArchiveTable(string shapeName, mapping dpes) {

    dyn_dyn_anytype ddaAttrArray;
    mapping         attributes, configs;
    float           archiveStdTol, archiveStdTime;
    int             archiveSettingExist, archiveType, archiveInterv, archiveIntervtype, archiveStdType, elementType, archiveRoundVal;//
    uint            numranges;
    string          archiveClass, dpe;
    bool            archiveArchive, archiveRoundInv;//
    shape           table;

    table = getShape(shapeName);

    for (int i = 1; i <= mappinglen(dpes); i++) {

        attributes.clear();
        configs.clear();

        dpe = mappingGetKey(dpes, i);

        if (dpe == DP_DPTYPE || dpe == CONFIG_COMMON_NAME || dpe == DP_NUMBER) {
            continue;
        }

        configs = mappingGetValue(dpes, i);

        if (!mappingHasKey(configs, DPE_ELEMENTTYPE)) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
            addLogEntry(genText("Point has no data type and will be skipped ", "у точки нет типа данных заполнять ее не будем ") + dpe);
            continue;
        }

        elementType = configs[DPE_ELEMENTTYPE];

        /*def value*/
        archiveStdTol     = 0.0;
        archiveStdTime    = 0.0;
        archiveType       = 0;
        archiveInterv     = 0;
        archiveIntervtype = 0;
        archiveStdType    = 0;
        archiveRoundVal   = 0;
        archiveType       = 0;
        archiveClass      = "";
        archiveRoundInv   = false;
        archiveArchive    = false;

        if (!mappingHasKey(configs, CONFIG_ARCHIVE_NAME)) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
            DebugTN(__FUNCTION__, dpe, genText("Missing _address configuration", "Нет конфигурационного элемента _address"));
            continue;
        }

        attributes = configs[CONFIG_ARCHIVE_NAME];

        if (mappinglen(attributes) == 0) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
            DebugTN(__FUNCTION__, dpe, genText("The _address configuration has no attributes.", "У конфигурационного элемента _address нет атрибутов."));
            continue;
        }

        numranges = 0;

        for (uint i = 1; i <= 4; i++) {

            if (!mappingHasKey(attributes, "." + (string)i + "." + ARCHIVE_CLASS)) {
                break;
            }
            numranges++;
        }

        for (uint i = 1; i <= numranges; i++) {

            if (mappingHasKey(attributes, "." + (string)i + "." + ARCHIVE_TYPE)) {
                archiveType = (int)attributes["." + (string)i + "." + ARCHIVE_TYPE];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ARCHIVE_CLASS)) {
                archiveClass = (string)attributes["." + (string)i + "." + ARCHIVE_CLASS];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ARCHIVE_INTERV)) {
                archiveInterv = (int)attributes["." + (string)i + "." + ARCHIVE_INTERV];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ARCHIVE_INTERV_TYPE)) {
                archiveIntervtype = (int)attributes["." + (string)i + "." + ARCHIVE_INTERV_TYPE];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ARCHIVE_STD_TYPE)) {
                archiveStdType = (int)attributes["." + (string)i + "." + ARCHIVE_STD_TYPE];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ARCHIVE_STD_TOL)) {
                archiveStdTol = (float)attributes["." + (string)i + "." + ARCHIVE_STD_TOL];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ARCHIVE_STD_TIME)) {
                archiveStdTime = (float)attributes["." + (string)i + "." + ARCHIVE_STD_TIME];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ARCHIVE_ROUND_INV)) {
                archiveRoundInv = (bool)attributes["." + (string)i + "." + ARCHIVE_ROUND_INV];
            }
            if (mappingHasKey(attributes, "." + (string)i + "." + ARCHIVE_ROUND_VAL)) {
                archiveRoundVal = (int)attributes["." + (string)i + "." + ARCHIVE_ROUND_VAL];
            }
            ddaAttrArray[i] = makeDynAnytype(archiveType, archiveClass, archiveInterv, archiveIntervtype, archiveStdType, archiveStdTol, archiveStdTime, archiveRoundVal, archiveRoundInv);
        }

        attributes.clear();
        /*Придумать как запихнуть i-ые данные в таблицу при условии что заранее неизвестно скок их*/
        table.appendLine(DPE,                 dpe,
                         ADDRESS_TYPE,        addressType,
                         ADDRESS_IDENT,       addressDriverIdent,
                         ADDRESS_REFERENCE,   addressReference,
                         ADDRESS_POLL_GROUP,  addressPollGroup,
                         ADDRESS_DIRECTION,   addressDirection,
                         ADDRESS_DATATYPE,    addressDataType,
                         ADDRESS_LOWLEVEL,    addressLowLevel,
                         ADDRESS_OFFSET,      addressOffset,
                         ADDRESS_INTERNAL,    addressInternal,
                         ADDRESS_CONNECTION,  addressConnection,
                         ADDRESS_SUBINDEX,    addressSubIndex,
                         ADDRESS_ACTIVE,      addressActive);
    }
}
/*
 * \brief           Fills data into the distribTable
 * \param[in]       shapeName:  name of Table
 * \param[in]       dpes:  mapping of the dpes
 * \note            @
 */
void fillDistribTable(string shapeName, mapping dpes) {

    mapping attributes, configs;
    int     distribDriver, distribType, elementType;
    string  dpe;
    shape   table;

    table = getShape(shapeName);

    for (int i = 1; i <= mappinglen(dpes); i++) {

        attributes.clear();
        configs.clear();

        dpe = mappingGetKey(dpes, i);

        if (dpe == DP_DPTYPE || dpe == CONFIG_COMMON_NAME || dpe == DP_NUMBER) {
            continue;
        }

        configs = mappingGetValue(dpes, i);

        if (!mappingHasKey(configs, DPE_ELEMENTTYPE)) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
//             addLogEntry("у точки нет типа данных заполнять ее не будем " + dpe);
            continue;
        }

        elementType = configs[DPE_ELEMENTTYPE];

        /*def value*/
        distribDriver   = 0;
        distribType     = 0;

        if (!mappingHasKey(configs, CONFIG_DISTRIB_NAME)) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
//             DebugTN(__FUNCTION__, dpe, "Нет конфигурационного элемента _distrib");
            continue;
        }

        attributes = configs[CONFIG_DISTRIB_NAME];

        if (mappinglen(attributes) == 0) {
            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "";
            messagelist.addMessage(Message(smsg, MessageType::error));
//             DebugTN(__FUNCTION__, dpe, "У конфигурационного элемента _distrib нет атрибутов.");
            continue;
        }

        if (mappingHasKey(attributes, DISTRIB_DRIVER)) {
            distribDriver   = (int)attributes[DISTRIB_DRIVER];
            distribType     = DPCONFIG_DISTRIBUTION_INFO;
        }

        table.appendLine(DPE,             dpe,
                         DISTRIB_TYPE,    distribType,
                         DISTRIB_DRIVER,  distribDriver);
    }
}
/***********************************************************/
/*              End of the  function block                 */
/***********************************************************/




/***********************************************************/
/*             Start of the function block                 */
/***********************************************************/

/*
 * \brief           Fills catalogs and files from project path into fileTree primitive
 * \note            @
 * \param[in]       shapeName:  name of fileTree primitive
 * \param[in]       formatFile: format of file(s) that should be displayed in fileTree
 * \param[in]       folderInProject: projectPath or another path at you option
 */
void projectPathInTreeView(string shapeName = "", string formatFile = FILE_FORMAT_JSON, string folderInProject = PROJ_PATH) {

    dyn_string catalogsInProjPath, filesInProjPath;
    string     pattern, projectPathWithoutSlashOnEnd;
    shape      tree;

    pattern = "*";/*default value*/
    tree = getShape(myModuleName(), myPanelName(), shapeName);

    if (folderInProject[folderInProject.length() - 1] == "/") {
        projectPathWithoutSlashOnEnd = strrtrim(folderInProject, "/");
    } else {
        projectPathWithoutSlashOnEnd = folderInProject;
    }

    catalogsInProjPath = getFileNames(projectPathWithoutSlashOnEnd, pattern, FILTER_DIRS);
    filesInProjPath = getFileNames(projectPathWithoutSlashOnEnd, "*" + formatFile, FILTER_FILES);

    for (int i = 1; i <= dynlen(filesInProjPath); i++) {

        tree.insertItem(folderInProject, folderInProject + filesInProjPath[i], filesInProjPath[i]);
        tree.setCheckable(folderInProject + filesInProjPath[i], true);
    }

    for (int j = 1; j <= dynlen(catalogsInProjPath); j++) {

        if (patternMatch(".", catalogsInProjPath[j]) || patternMatch("..", catalogsInProjPath[j]))
            continue;/*Linux directory has hiden directory like "." and ".."  See this u can with util: ls -lha*/

        tree.insertItem(folderInProject, folderInProject + catalogsInProjPath[j] + "/", catalogsInProjPath[j]);
        projectPathInTreeView(shapeName, formatFile, folderInProject + catalogsInProjPath[j] + "/");
    }
    tree.setSorting(0, true);
}
/*
 * \brief           Get all json files from project path
 * \note            @
 * \param[in]       formatFile: format of file(s) that should be displayed in fileList
 * \return          array of json files
 */
dyn_string getAllJsonFilesInProjPath(string formatFile = FILE_FORMAT_JSON) {

    dyn_string splitStr;
    string     command, _stdout, _stderr, lastFile, fileName, projPath;

    projPath = PROJ_PATH;

    if ( _WIN32 ) {

      projPath.replace("/", "\\");
      command = "where /R " + projPath + " *" + formatFile;
    } else if ( _UNIX ) {
      command = "find " + projPath + " -name " + '*' + formatFile + " -type f";
    }

    system(command, _stdout, _stderr);

    splitStr = strsplit(_stdout, "\n");

    if ( _WIN32 ) {

      for (int i = 1; i <= dynlen(splitStr); i++) {

        fileName = splitStr[i];

        if (fileName.contains('\0')) {

          fileName.remove(fileName.length() - 1, 1);
          splitStr[i] = fileName;
        }
      }
    }

    return splitStr;
}
/***********************************************************/
/*              End of the  function block                 */
/***********************************************************/
