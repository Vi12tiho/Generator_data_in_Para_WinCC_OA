#uses "generator/locale.ctl"
#uses "generator/consts.ctl"
#uses "generator/helper.ctl"
#uses "generator/configElements/address.ctl"
#uses "generator/configElements/archive.ctl"
#uses "generator/configElements/alerthdl.ctl"
#uses "classes/Log.ctl"

/*
 * \file            paraconfigelement.ctl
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
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
void setConfig(mapping dpes, bit32 configs) {

    uint _original     = getBit(configs, 0);
    uint _common       = getBit(configs, 1);
    uint _address      = getBit(configs, 2);
    uint _alert_hdl    = getBit(configs, 3);
    uint _archive      = getBit(configs, 4);
    uint _smooth       = getBit(configs, 5);
    uint _alert_class  = getBit(configs, 6);

    if (_original != 0){

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Filling _original";
        messagelist.addMessage(Message(smsg, MessageType::info));
        setOriginalConfig(dpes, 2);
    }
    if (_common != 0){

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Filling _common";
        messagelist.addMessage(Message(smsg, MessageType::info));
        setCommonConfig(dpes, 3);
    }
    if (_address != 0){

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Filling _address";
        messagelist.addMessage(Message(smsg, MessageType::info));
        setDistribAndAddressConfig(dpes, 4);
    }
    if (_alert_hdl != 0){

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Filling _alert_hdl";
        messagelist.addMessage(Message(smsg, MessageType::info));
        setAlertHdlConfig(dpes, 5);
    }
    if (_archive != 0){

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Filling _archive";
        messagelist.addMessage(Message(smsg, MessageType::info));
        setArchiveConfig(dpes, 6);
    }
    if (_smooth != 0){

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Filling _smooth";
        messagelist.addMessage(Message(smsg, MessageType::info));
        /*setSmoothConfig(dpes, 7);*/
    }
    if (_alert_class != 0){

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Filling _alert_class";
        messagelist.addMessage(Message(smsg, MessageType::info));
        /*setAlertClassConfig(dpes, 8);*/
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
// У корня DP описание исторически записывается перед псевдонимом. Для DPE первым идёт Alias.
dyn_string importCommonKeys(int kind, bool root) {
    if (root) return makeDynString(COMMON_DESCRIPTION, COMMON_ALIAS);
    dyn_string keys = makeDynString(COMMON_ALIAS, COMMON_DESCRIPTION);
    if (kind == DPEL_INT || kind == DPEL_UINT || kind == DPEL_FLOAT || kind == DPEL_LONG || kind == DPEL_ULONG) {
        keys.append(COMMON_FORMAT);
        keys.append(COMMON_UNIT);
    }
    return keys;
}

string importCommonValue(mapping &attrs, string key) {
    if (!mappingHasKey(attrs,key)) return "";
    string value = attrs[key];
    if (key == COMMON_FORMAT && substr(value,0,1) != "%") return "";
    return value;
}

string commonAliasTarget(string address) {
    if (strpos(address,":") < 0) address = getSystemName() + address;
    if (strpos(address,".") < 0) address += ".";
    return address;
}

// Владелец может измениться после предпросмотра. Проверяем его также непосредственно перед dpSetAlias.
string commonAliasConflict(string target, string alias) {
    string system = substr(target,0,strpos(target,":")+1);
    string owner = dpAliasToName(system + "@" + alias);
    dyn_errClass errors = getLastError();
    if (dynlen(errors)) return genText("Could not check alias «", "Не удалось проверить псевдоним «") + alias + "»: " + getErrorText(errors);
    if (owner != "" && commonAliasTarget(owner) != target)
        return genText("Alias «", "Псевдоним «") + alias + genText("» is already assigned to ", "» уже назначен ") + owner;
    return "";
}

string writeCommonField(string address, string key, string value) {
    int rc;
    if (key == COMMON_ALIAS) {
        string current = dpGetAlias(address);
        dyn_errClass readErrors = getLastError();
        if (dynlen(readErrors)) return genText("Could not read the current alias of ", "Не удалось прочитать текущий псевдоним ") + address + ": " + getErrorText(readErrors);
        if (current == value) return "";
        string conflict = commonAliasConflict(commonAliasTarget(address),value);
        if (conflict != "") return conflict;
        rc = dpSetAlias(address,value);
    } else if (key == COMMON_DESCRIPTION) rc = dpSetDescription(address,value);
    else if (key == COMMON_FORMAT) rc = dpSetFormat(address,value);
    else rc = dpSetUnit(address,value);
    dyn_errClass errors = getLastError();
    if (rc == 0 && !dynlen(errors)) return "";
    if (key == COMMON_ALIAS) {
        string conflict = commonAliasConflict(commonAliasTarget(address),value);
        if (conflict != "") return conflict;
    }
    string detail = dynlen(errors) ? getErrorText(errors) : "";
    if (rc != 0) detail = "rc=" + (string)rc + (detail == "" ? "" : ", " + detail);
    return genText("Write failed for ", "Ошибка записи ") + key + ": " + detail;
}

// Один ключ результата соответствует ровно одному полю в дереве и одной записи журнала.
void importIssue(string objectName, string reason, dyn_string &issues) {
    issues.append(objectName + " — " + reason);
    messagelist.addMessage(Message((string)getCurrentTime() + genText("|JSON import|", "|Загрузка JSON|") + objectName + "|" + reason, MessageType::error));
}

bool writeImportCommon(string tag, mapping &attrs, int kind, bool root, bool strict,
                       mapping &handled, mapping &blocked, dyn_string &issues, bool report, string prefix = "") {
    string address = prefix + tag + (root ? "." : "");
    string group = (root ? "DP " : "DPE ") + tag + " / _common.";
    dyn_string keys = importCommonKeys(kind,root);
    bool ok = true;
    for (int i = 1; i <= dynlen(keys); i++) {
        string key = keys[i], value = importCommonValue(attrs,key);
        if (value == "") continue;
        string field = group + key;
        string reason = mappingHasKey(blocked,field) ? (string)blocked[field] : writeCommonField(address,key,value);
        if (report) handled[field] = reason;
        if (reason == "") continue;
        importIssue(field,reason,issues);
        ok = false;
        if (strict) break;
    }
    return ok;
}

bool setDpCommonConfig(mapping dp, int numConfig = -1) {
    bool ok = true;

    mapping attributes, values, handled, blocked;
    dyn_string issues;
    string dpName;

    for (int i = 1; i <= mappinglen(dp); i++) {

        values.clear();
        attributes.clear();

        if (isFunctionDefined("onProgressBars"))
            onProgressBars(pLoadBars, pLoadBarMain, 1);

        dpName = mappingGetKey(dp, i);
        values = mappingGetValue(dp, i);

        if (!dpExists(dpName)) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpName + "|" + genText("Point not found", "Не существует точки");
            messagelist.addMessage(Message(smsg, MessageType::info));
            continue;
        }

        if (!mappingHasKey(values, CONFIG_COMMON_NAME)) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpName + "|" + genText("Missing _common configuration.", "Нет конфигурационного элемента _common.");
            messagelist.addMessage(Message(smsg, MessageType::info));
            continue;
        }

        if (getType(values[CONFIG_COMMON_NAME]) != MAPPING_VAR) {
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpName + genText("|_common must be a JSON object", "|_common должен быть объектом JSON"), MessageType::warning));
            continue;
        }
        attributes = values[CONFIG_COMMON_NAME];

        if (mappinglen(attributes) == 0) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpName + "|" + genText("The _common configuration has no attributes", "У конфигурационного элемента _common нет атрибутов");
            messagelist.addMessage(Message(smsg, MessageType::info));
            continue;
        }
        if (!writeImportCommon(dpName,attributes,0,true,false,handled,blocked,issues,false)) ok = false;
    }
    return ok;
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
// Проверяем весь текст до записи в DP. Префикс 0x также позволяет передать пустой BLOB через ячейку Excel.
string decodeOriginalBlob(anytype value, blob &bytes) {
    if (getType(value) != STRING_VAR)
        return genText("Enter BLOB bytes as a hex string, e.g. 0x0012", "Для BLOB нужна строка с HEX-байтами, например 0x0012");
    string hex = value;
    if (strtolower(substr(hex, 0, 2)) == "0x")
        hex = substr(hex, 2);
    else if (hex == "")
        return genText("Use 0x for an empty BLOB", "Для пустого BLOB укажите строку 0x");
    if (strlen(hex) % 2 != 0 || regexpIndex("[^0-9A-Fa-f]", hex) != -1)
        return genText("A BLOB requires two hex digits per byte with no spaces", "В BLOB нужны две шестнадцатеричные цифры на байт, без пробелов");
    bytes = hex;
    return "";
}

// Обратное преобразование ID в имя отличает всю DP от корневого DPE с точкой в конце.
// Оно также отсекает адреса конфигов, у которых dpGetId может вернуть ID родительского элемента.
// Предпросмотр отличает ещё не созданную цель от прочих ошибок DPID в обоих языках.
string missingDpidTarget(string name) {
    return genText("DPID target «", "Цель DPID «") + name + genText("» not found by exact name", "» не найдена по точному имени");
}

string resolveDpidName(string name, string &target, mapping skippedPoints = makeMapping(), string prefix = getSystemName()) {
    int sep = strpos(name, ":");
    string systemName = sep < 0 ? prefix : substr(name, 0, sep + 1);
    string path = sep < 0 ? name : substr(name, sep + 1);
    if (systemName == ":" || path == "" || strpos(path, ":") >= 0)
        return genText("Expected a DP or DPE name, received «", "Ожидается имя DP или DPE, получено «") + name + "»";
    target = systemName + path;
    int sys = getSystemId(systemName), element;
    unsigned number;
    if (sys < 1 || !dpGetId(target, number, element) || dpGetName(number, element, sys) != target)
        return missingDpidTarget(name);
    if (mappinglen(skippedPoints) && systemName == prefix) {
        string dp = substr(dpGetName(number, 0, sys), strlen(systemName));
        if (mappingHasKey(skippedPoints, dp)) return genText("Target DP «", "Целевая DP «") + dp + genText("» was skipped during import", "» пропущена при загрузке");
    }
    return "";
}

// CTRL при переполнении может присвоить предел типа или обернуть отрицательное число в ulong.
// Сверяем все десятичные разряды до записи. Обычные целые из jsonDecode не проходят через float.
string prepareOriginalInt64(anytype raw, int elementType, anytype &value) {
    bool signedType = elementType == DPEL_LONG;
    string reason = signedType ? genText("Expected an integer from -9223372036854775808 to 9223372036854775807", "Ожидается целое от -9223372036854775808 до 9223372036854775807") :
                                 genText("Expected an integer from 0 to 18446744073709551615", "Ожидается целое от 0 до 18446744073709551615");
    string digits;
    switch (getType(raw)) {
        case INT_VAR:
        case UINT_VAR:
        case LONG_VAR:
        case ULONG_VAR: digits = (string)raw; break;
        case STRING_VAR: {
            digits = strrtrim(strltrim((string)raw));
            if (regexpIndex("^[+-]?[0-9]+$",digits) != 0) return reason;
            bool negative = substr(digits,0,1) == "-";
            if (negative || substr(digits,0,1) == "+") digits = substr(digits,1);
            digits = strltrim(digits,"0");
            if (digits == "") digits = "0";
            else if (negative) digits = "-" + digits;
            break;
        }
        case FLOAT_VAR: {
            // Для экспоненциальной записи принимаем целые, пока float различает соседние значения.
            float number = (float)raw;
            if (fabs(number) > 9007199254740991.0) return reason + genText(". Enter all digits without an exponent", ". Укажите все цифры без экспоненты");
            sprintf(digits,"%.0f",number);
            if ((float)digits != number) return reason;
            if (number == 0.0) digits = "0";
            break;
        }
        default: return reason;
    }
    if (signedType) value = (long)digits;
    else value = (ulong)digits;
    if ((string)value != digits) return reason;
    return "";
}

// Предпросмотр и запись одинаково трактуют числа, время, байты и ссылки.
string prepareOriginalValue(mapping attrs, int elementType, bool namedDpid, mapping &skippedPoints,
                            anytype &value, bool &writeValue, string prefix = getSystemName()) {
    writeValue = false;
    string key = ORIG_VALUE;
    if (mappingHasKey(attrs, "_value")) {
        if (mappingHasKey(attrs, ORIG_VALUE) &&
            jsonEncode(makeMapping("v", attrs[ORIG_VALUE])) != jsonEncode(makeMapping("v", attrs["_value"])))
            return genText("_original.value and _original._value disagree", "В _original.value и _original._value указаны разные значения");
        key = "_value";
    }
    if (!mappingHasKey(attrs, key)) return "";
    // Старый Excel записывал null для заполненных полей. Пропускаем его до преобразования к типу DPE.
    if (getType(attrs[key]) == ANYTYPE_VAR) return "";
    anytype raw = attrs[key];
    switch (elementType) {
        case DPEL_STRUCT:
        case DPEL_TYPEREF: return genText("Set the original value on a child element", "Укажите Original value у дочернего элемента");
        case DPEL_BOOL: value = (bool)raw; break;
        case DPEL_INT: {
            if (getType(raw) == INT_VAR) { value = raw; break; }
            // Прямое (int) превращает нечисловую строку в 0 и скрывает ошибку
            // даже в строгом режиме. Проверяем целое до сужения до 32 бит.
            anytype number;
            string reason = prepareOriginalInt64(raw,DPEL_LONG,number);
            if (reason != "" || (long)number < (long)"-2147483648" || (long)number > (long)"2147483647")
                return genText("Expected an integer from -2147483648 to 2147483647",
                               "Ожидается целое число от -2147483648 до 2147483647");
            value = (int)number;
            break;
        }
        case DPEL_LONG:
        case DPEL_ULONG:
        case DPEL_BIT64: {
            string reason = prepareOriginalInt64(raw,elementType,value);
            if (reason != "") return reason;
            break;
        }
        case DPEL_STRING: value = (string)raw; break;
        case DPEL_UINT: value = (uint)raw; break;
        case DPEL_BIT32: value = (ulong)raw; break;
        case DPEL_FLOAT: value = (float)raw; break;
        case DPEL_CHAR: value = (char)raw; break;
        case DPEL_LANGSTRING: {
            // Para хранит по строке на язык проекта. Одна ячейка Excel задаёт первую строку.
            dyn_string requested = (dyn_string)raw;
            langString nativeText = (langString)requested;
            dyn_string translations = nativeText;
            for (int i = dynlen(translations) + 1; i <= dynlen(requested); i++)
                if (requested[i] != "") return genText("The project has no language for the translation at position ( ", "В JSON есть перевод для отсутствующего языка проекта (позиция ") + (string)i + ")";
            value = translations;
            break;
        }
        case DPEL_BLOB: {
            blob bytes;
            string reason = decodeOriginalBlob(raw, bytes);
            if (reason != "") return reason;
            value = bytes;
            break;
        }
        case DPEL_DPID: {
            if ((string)raw == "0" ||
                (getType(raw) == STRING_VAR && ((string)raw == "" || !namedDpid))) return "";
            string target;
            string reason = getType(raw) == STRING_VAR ? resolveDpidName((string)raw, target, skippedPoints, prefix) : genText("Expected a DPID target name", "Ожидается текстовое имя цели DPID");
            if (reason != "") return reason + genText(". Local link preserved", ". Местная ссылка сохранена");
            value = target;
            break;
        }
        case DPEL_TIME: {
            time stamp;
            if (getType(raw) == STRING_VAR && strpos((string)raw, "T") == 10) {
                string iso = raw;
                bool valid = regexpIndex("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}([.][0-9]{1,3})?Z$", iso) == 0;
                if (valid) {
                    string frac = strlen(iso) > 20 ? substr(iso, 20, strlen(iso) - 21) : "";
                    string canonical = substr(iso, 0, 19) + "." + substr(frac + "000", 0, 3) + "Z";
                    stamp = scanTimeUTC(canonical);
                    valid = formatTimeUTC("ISO", stamp) == canonical;
                }
                if (!valid) return genText("Invalid UTC timestamp for TIME: ", "Некорректная дата TIME в формате UTC: ") + iso;
            } else stamp = (time)raw;
            value = stamp;
            break;
        }
        default: return genText("Writing values of this type is not supported", "Запись значения этого типа не поддерживается");
    }
    writeValue = true;
    return "";
}

bool setOriginalConfig(mapping dpes, int numConfig = -1, bool namedDpid = false, mapping skippedPoints = makeMapping()) {
    bool ok = true;

    mapping  attributes, configs;
    string   dpe;
    int      elementType, err;
    bool     isGood, result;

    isGood = true;

    for (int j = 1; j <= mappinglen(dpes); j++) {

        configs.clear();
        attributes.clear();

        if (isFunctionDefined("onProgressBars"))
            onProgressBars(pLoadBars, pLoadBarMain, numConfig);

        dpe     = mappingGetKey(dpes, j);
        configs = mappingGetValue(dpes, j);

        result = checkErrors(configs, attributes, elementType, dpe, __FUNCTION__, CONFIG_ORIGINAL_NAME, ok);

        if (result)
            continue;

        anytype value;
        bool writeValue;
        string reason = prepareOriginalValue(attributes, elementType, namedDpid, skippedPoints, value, writeValue, genOwner(dpe));
        if (reason != "") {
            messagelist.addMessage(Message((string)getCurrentTime() + "|_original|" + dpe + "|" + reason, MessageType::warning));
            ok = false;
        } else if (writeValue) {
            string address = elementType == DPEL_DPID ? dpe + ":_original.._value" : dpe;
            if (!importWriteOk(dpe, dpSetWait(address, value))) ok = false;
        } else if (elementType == DPEL_DPID && !namedDpid && mappingHasKey(attributes, ORIG_VALUE) &&
                   getType(attributes[ORIG_VALUE]) == STRING_VAR && (string)attributes[ORIG_VALUE] != "") {
            messagelist.addMessage(Message((string)getCurrentTime() + "|_original|" + dpe + genText("|DPID transfer by name is disabled. Local link preserved", "|Перенос DPID по имени выключен, местная ссылка сохранена"), MessageType::info));
        }
    }
    return ok;
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
bool setCommonConfig(mapping dpes, int numConfig = -1) {
    bool ok = true;
    mapping handled, blocked;
    dyn_string issues;
    for (int i = 1; i <= mappinglen(dpes); i++) {
        string dpe = mappingGetKey(dpes,i);
        mapping configs = dpes[dpe], attrs;
        int kind;
        if (isFunctionDefined("onProgressBars")) onProgressBars(pLoadBars,pLoadBarMain,numConfig);
        if (checkErrors(configs,attrs,kind,dpe,__FUNCTION__,CONFIG_COMMON_NAME,ok)) continue;
        if (!writeImportCommon(dpe,attrs,kind,false,false,handled,blocked,issues,false)) ok = false;
    }
    return ok;
}
/*
 * \brief           Загружает адрес и назначение драйвера для выбранных DPE.
 */
bool setDistribAndAddressConfig(mapping dpes, int numConfig = -1, mapping catalogs = makeMapping()) {
    bool ok = true;

    dyn_anytype     daAttrArray;
    mapping         attributes, distrib, configs, drivers, driversByPlc;
    dyn_string      dpsPollGroup, dpOpcUa, dpOpcUaServer, dpOpcUaSubscription, dpModPlk, dpOpcServer, dpOpcGroup;
    int             addressType, addressDataType, addressDirection, distribDriver, elementType;
    uint            addressOffset, addressSubIndex;
    string          addressDriverIdent, addressReference, addressPollGroup, addressConnection, dpe;
    bool            addressInternal, addressLowLevel, addressActive, driversLoaded, firstInModbus, firstInOpc, firstInOpcUa;

    driversLoaded = false;
    firstInModbus = false;
    firstInOpc    = false;
    firstInOpcUa  = false;

    for (int j = 1; j <= mappinglen(dpes); j++) {

        attributes.clear();
        configs.clear();

        if (isFunctionDefined("onProgressBars"))
            onProgressBars(pLoadBars, pLoadBarMain, numConfig);

        dpe     = mappingGetKey(dpes, j);
        configs = mappingGetValue(dpes, j);

        if (checkErrors(configs, distrib, elementType, dpe, __FUNCTION__, CONFIG_DISTRIB_NAME, ok))
            continue;
        if (checkErrors(configs, attributes, elementType, dpe, __FUNCTION__, CONFIG_ADDRESS_NAME, ok))
            continue;

        // Адрес связан с назначением драйвера. Требуем $remove в обоих разделах, чтобы неполный JSON не разорвал привязку.
        if (mappingHasKey(distrib, "$remove") || mappingHasKey(attributes, "$remove")) {
            if (isConfigRemoval(attributes) && isConfigRemoval(distrib)) {
                if (!clearImportConfig(dpe, CONFIG_ADDRESS_NAME, ADDRESS_ACTIVE) || !clearImportConfig(dpe, CONFIG_DISTRIB_NAME)) ok = false;
            } else {
                ok = false;
                messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("To remove an address, set $remove in both _address and _distrib", "Для удаления адреса задайте $remove в обоих разделах _address и _distrib"), MessageType::warning));
            }
            continue;
        }

        distribDriver = 0;
        if (mappingHasKey(distrib, DISTRIB_DRIVER))
            distribDriver = (int)distrib[DISTRIB_DRIVER];

        // При частичной загрузке у следующего DPE может отсутствовать поле, заполненное у предыдущего.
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
            addressOffset       = (uint)attributes[ADDRESS_OFFSET];
        }
        if (mappingHasKey(attributes, ADDRESS_SUBINDEX)) {
            addressSubIndex     = (uint)attributes[ADDRESS_SUBINDEX];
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
        if (mappingHasKey(attributes, ADDRESS_LOWLEVEL)) {
            addressLowLevel     = (bool)attributes[ADDRESS_LOWLEVEL];
        }
        if (mappingHasKey(attributes, ADDRESS_ACTIVE)) {
            addressActive       = (bool)attributes[ADDRESS_ACTIVE];
        }

        if (distribDriver <= 0 || addressDriverIdent == "" || addressType != DPCONFIG_PERIPH_ADDR_MAIN) {

            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Invalid _driver, _drv_ident or _type for the address", "Некорректные _driver, _drv_ident или _type у адреса"), MessageType::warning));
            ok = false;
            continue;
        }

        if (!driversLoaded) {
            drivers = mappingHasKey(catalogs, "drivers") ? catalogs["drivers"] : createMappingOfDriversManager();
            dpsPollGroup = getPollGroups();
            driversLoaded = true;
        }
        if (!mappingHasKey(PROTOCOL_DRIVER, addressDriverIdent) || !mappingHasKey(drivers, PROTOCOL_DRIVER[addressDriverIdent]) || !drivers[PROTOCOL_DRIVER[addressDriverIdent]]["num"].contains(distribDriver)) {

            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("No matching driver. Driver number: ", "Нет драйвера для данного протокола. Твой номер драйвера: ") + distribDriver + genText(". Protocol: ", ". Твой протокол: ") + addressDriverIdent, MessageType::warning));
            ok = false;
            continue;
        }

        if (mappingHasKey(attributes, ADDRESS_INTERNAL)) {
            anytype flag = attributes[ADDRESS_INTERNAL];
            int flagType = getType(flag);
            if (!(flagType == BOOL_VAR || flagType == INT_VAR || flagType == UINT_VAR || flagType == LONG_VAR || flagType == ULONG_VAR) ||
                ((long)flag != 0 && (long)flag != 1)) {
                messagelist.addMessage(Message((string)getCurrentTime() + "|_address|" + dpe + genText("|Set _address._internal to true, false, 1 or 0", "|Для _address._internal укажите true, false, 1 или 0"), MessageType::warning));
                ok = false;
                continue;
            }
            addressInternal = (bool)flag;
        } else {
            // Excel и старые файлы могут не содержать флаг. Считываем его до пересоздания существующего адреса.
            int currentType = readImportConfigType(dpe + ":_address.._type");
            if (currentType < 0) { ok = false; continue; }
            if (currentType != DPCONFIG_NONE) {
                string attribute = dpe + ":_address.._internal";
                int rc = dpGet(attribute, addressInternal);
                dyn_errClass errors = getLastError();
                if (!importConfigIoOk("dpGet", attribute, rc, errors)) { ok = false; continue; }
            }
        }
        daAttrArray = makeDynAnytype(addressType, addressDataType, addressDirection, addressOffset, addressSubIndex, addressDriverIdent, addressReference, addressPollGroup, addressConnection, addressInternal, addressLowLevel, addressActive);

        if (patternMatch("MODBUS", addressDriverIdent) || patternMatch("modbus", addressDriverIdent)|| patternMatch("Modbus", addressDriverIdent)) {

            if (!firstInModbus) {
                if (mappingHasKey(catalogs, "modbusPlcs")) driversByPlc = catalogs["modbusPlcs"];
                else {
                    getModPlkServers(dpModPlk);
                    if (!readModbusPlcs(dpe, dpModPlk, driversByPlc)) { ok = false; continue; }
                }
                firstInModbus = true;
            }

            if (!modbus(dpe, dpsPollGroup, distribDriver, daAttrArray, dpModPlk, driversByPlc)) ok = false;

        } else if (patternMatch("OPC", addressDriverIdent) || patternMatch("opc", addressDriverIdent)|| patternMatch("Opc", addressDriverIdent)) {

            if (!firstInOpc)
                firstInOpc = getOpcServers(dpOpcServer, dpOpcGroup);

            if (!opc(dpe, dpsPollGroup, distribDriver, daAttrArray, dpOpcServer, dpOpcGroup)) ok = false;

        } else if (patternMatch("OPCUA", addressDriverIdent) || patternMatch("opcua", addressDriverIdent)|| patternMatch("Opcua", addressDriverIdent)) {

            if (!firstInOpcUa)
                firstInOpcUa = getOpcUaServers(dpOpcUa, dpOpcUaServer, dpOpcUaSubscription);

            if (!opcua(dpe, dpsPollGroup, distribDriver, daAttrArray, dpOpcUa, dpOpcUaServer, dpOpcUaSubscription)) ok = false;

        } else if (patternMatch("SNMP", addressDriverIdent) || patternMatch("snmp", addressDriverIdent)|| patternMatch("Snmp", addressDriverIdent)) {

            /*
             * Для проверки сервера SNMP нужен список серверов из проекта.
             */

            if (!snmp(dpe, dpsPollGroup, distribDriver, daAttrArray)) ok = false;
        } else {
            messagelist.addMessage(Message((string)getCurrentTime() + "|_address|" + dpe + genText("|Unsupported protocol ", "|Не поддержан протокол ") + addressDriverIdent, MessageType::error));
            ok = false;
        }

        daAttrArray.clear();
    }
    return ok;
}
/*
 * \brief           Собирает параметры архива по диапазонам из раздела _archive выбранного DPE.
 */
bool setArchiveConfig(mapping dpes, int numConfig = -1) {
    bool ok = true;

    dyn_dyn_anytype ddaAttrArray;
    dyn_string      dpNga;
    mapping         attributes, configs;
    float           archiveStdTol, archiveStdTime;
    uint            numranges;
    int             archiveSettingExist, archiveType, archiveInterv, archiveIntervtype, archiveStdType, elementType, archiveRoundVal;//
    string          archiveClass, dpe, dpPattern, dpTypePoolGroup;
    bool            archiveArchive, archiveRoundInv, isGood, ignoreCase, result, firstInNga;//

    firstInNga = false;

    for (int j = 1; j <= mappinglen(dpes); j++) {

        attributes.clear();
        configs.clear();
        ddaAttrArray.clear();

        if (isFunctionDefined("onProgressBars"))
            onProgressBars(pLoadBars, pLoadBarMain, numConfig);

        dpe     = mappingGetKey(dpes, j);
        configs = mappingGetValue(dpes, j);

        result = checkErrors(configs, attributes, elementType, dpe, __FUNCTION__, CONFIG_ARCHIVE_NAME, ok);

        if (result)
            continue;

        if (mappingHasKey(attributes, "$remove")) {
            if (!removeRequestedConfig(dpe, CONFIG_ARCHIVE_NAME, attributes, ARCHIVE_ARCHIVE)) ok = false;
            continue;
        }

        archiveSettingExist = DPCONFIG_NONE;
        archiveArchive = false;
        if (mappingHasKey(attributes, ARCHIVE_TYPE))
            archiveSettingExist = (int)attributes[ARCHIVE_TYPE];
        if (mappingHasKey(attributes, ARCHIVE_ARCHIVE)) {
            archiveArchive = (bool)attributes[ARCHIVE_ARCHIVE];
        }

        // Ищем диапазон по любому его атрибуту. Диапазон без _class тоже должен попасть на проверку в nga().
        numranges = 0;
        dyn_string rangeKeys = dynPatternMatch(".*", (dyn_string)mappingKeys(attributes));
        int matchedKeys = 0;
        for (uint i = 1; i <= 4; i++) {
            int count = dynlen(dynPatternMatch("." + (string)i + ".*", rangeKeys));
            if (count > 0) {
                numranges = i;
                matchedKeys += count;
            }
        }
        if (matchedKeys != dynlen(rangeKeys)) {
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + genText("|Invalid archive range number", "|Некорректный номер диапазона архива"), MessageType::warning));
            ok = false;
            continue;
        }

        for (uint i = 1; i <= numranges; i++) {

            archiveStdTol     = 0.0;
            archiveStdTime    = 0.0;
            archiveType       = 0;
            archiveInterv     = 0;
            archiveIntervtype = 0;
            archiveStdType    = 0;
            archiveRoundVal   = 0;
            archiveClass      = "";
            archiveRoundInv   = false;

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

        if (useNGA()) {

            if (!firstInNga)
                firstInNga = getNgaGroups(dpNga);

            if (!nga(dpe, elementType, archiveSettingExist, archiveArchive, ddaAttrArray, dpNga)) ok = false;
        } else {
            messagelist.addMessage(Message((string)getCurrentTime() + "|_archive|" + dpe + genText("|Archive import requires NGA", "|Загрузка архива поддерживается для NGA"), MessageType::error));
            ok = false;
        }
    }
    return ok;
}
/*
 * \brief           Передаёт параметры _alert_hdl обработчику по типу элемента или выполняет явное удаление.
 */
bool setAlertHdlConfig(mapping dpes, int numConfig = -1) {
    bool ok = true;

    dyn_string      alerthdlPanelParam;
    mapping         attributes, configs;
    langString      alerthdlHelp;
    int             alerthdlMinPrio, alerthdlType, elementType, err;
    string          alerthdlPanel, dpe;
    bool            alerthdlActive, alerthdlDiscreteStates, alerthdlMultiInstance, isGood, result;

    isGood = true;

    for (int j = 1; j <= mappinglen(dpes); j++) {

        configs.clear();
        attributes.clear();

        if (isFunctionDefined("onProgressBars"))
            onProgressBars(pLoadBars, pLoadBarMain, numConfig);

        dpe     = mappingGetKey(dpes, j);
        configs = mappingGetValue(dpes, j);

        result = checkErrors(configs, attributes, elementType, dpe, __FUNCTION__, CONFIG_ALERT_HDL_NAME, ok);

        if (result)
            continue;
        if (mappingHasKey(attributes, "$remove")) {
            if (!removeRequestedConfig(dpe, CONFIG_ALERT_HDL_NAME, attributes, ALERT_HDL_ACTIVE)) ok = false;
            continue;
        }

        // Параметры панели и обработчика аларма относятся только к текущему DPE.
        alerthdlPanelParam.clear();
        alerthdlType            = 0;
        alerthdlMinPrio         = 0;
        alerthdlPanel           = "";
        alerthdlHelp            = "";
        alerthdlDiscreteStates  = false;
        alerthdlMultiInstance   = false;
        alerthdlActive          = false;

        if (mappingHasKey(attributes, ALERT_HDL_TYPE)) {
            alerthdlType              = (int)attributes[ALERT_HDL_TYPE];
        }
        if (mappingHasKey(attributes, ALERT_HDL_MIN_PRIO)) {
            alerthdlMinPrio           = (int)attributes[ALERT_HDL_MIN_PRIO];
        }
        if (mappingHasKey(attributes, ALERT_HDL_HELP)) {
            alerthdlHelp              = (langString)((dyn_string)attributes[ALERT_HDL_HELP]);
        }
        if (mappingHasKey(attributes, ALERT_HDL_PANEL)) {
            alerthdlPanel             = (string)attributes[ALERT_HDL_PANEL];
        }
        if (mappingHasKey(attributes, ALERT_HDL_PANEL_PARAM)) {
            alerthdlPanelParam        = (dyn_string)attributes[ALERT_HDL_PANEL_PARAM];
        }
        if (mappingHasKey(attributes, ALERT_HDL_ACTIVE)) {
            alerthdlActive            = (bool)attributes[ALERT_HDL_ACTIVE];
        }
        if (mappingHasKey(attributes, ALERT_HDL_MULTI_INSTANCE)) {
            alerthdlMultiInstance     = (bool)attributes[ALERT_HDL_MULTI_INSTANCE];
        }
        if (mappingHasKey(attributes, ALERT_HDL_DISCRETE_STATES)) {
            alerthdlDiscreteStates    = (bool)attributes[ALERT_HDL_DISCRETE_STATES];
        }

        if (alerthdlType == DPCONFIG_NONE) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + genText("Invalid _alert_hdl.._type: ", "Некорректное значение у _alert_hdl.._type: ") + alerthdlType;
            messagelist.addMessage(Message(smsg, MessageType::warning));
            ok = false;
            continue;
        }

        if (alerthdlPanel != "") {

            if (!isfile(PROJ_PATH + "panels/" + alerthdlPanel)) {

                alerthdlPanel = "";
                alerthdlPanelParam.clear();
            }
        }

        if (elementType == DPEL_BOOL) {
            ok = setAlerthdlBoolDataType(dpe, attributes, alerthdlMinPrio, alerthdlHelp, alerthdlPanel, alerthdlPanelParam, alerthdlActive, alerthdlMultiInstance, alerthdlDiscreteStates) && ok;
        } else if (elementType == DPEL_UINT || elementType == DPEL_INT || elementType == DPEL_ULONG || elementType == DPEL_LONG || elementType == DPEL_FLOAT) {
            ok = setAlerthdlRealNumbers(dpe, attributes, elementType, alerthdlMinPrio, alerthdlHelp, alerthdlPanel, alerthdlPanelParam, alerthdlActive, alerthdlMultiInstance, alerthdlDiscreteStates) && ok;
        } else if (elementType == DPEL_STRING || elementType == DPEL_BLOB || elementType == DPEL_CHAR || elementType == DPEL_DPID || elementType == DPEL_LANGSTRING  || elementType == DPEL_STRUCT || elementType == DPEL_TIME) {
            ok = setAlerthdlGroupDataType(dpe, attributes, alerthdlMinPrio, alerthdlHelp, alerthdlPanel, alerthdlPanelParam, alerthdlActive) && ok;
        } else if (elementType == DPEL_BIT32 || elementType == DPEL_BIT64) {

            if (alerthdlDiscreteStates || alerthdlMultiInstance)
                ok = setAlerthdlRealNumbers(dpe, attributes, elementType, alerthdlMinPrio, alerthdlHelp, alerthdlPanel, alerthdlPanelParam, alerthdlActive, alerthdlMultiInstance, alerthdlDiscreteStates) && ok;
            else
                ok = setAlerthdlGroupDataType(dpe, attributes, alerthdlMinPrio, alerthdlHelp, alerthdlPanel, alerthdlPanelParam, alerthdlActive) && ok;
        } else {
            messagelist.addMessage(Message((string)getCurrentTime() + "|_alert_hdl|" + dpe + genText("|Unsupported DPE type ", "|Не поддержан тип DPE ") + (string)elementType, MessageType::error));
            ok = false;
        }
    }
    return ok;
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
/*
void setSmoothConfig(mapping dpes, int numConfig = -1) {

    mapping  attributes, configs;
    string   dpe;
    int      elementType, err;
    bool     isGood, result;

    isGood = true;

    for (int j = 1; j <= mappinglen(dpes); j++) {

        configs.clear();
        attributes.clear();

        if (isFunctionDefined("onProgressBars")){
            onProgressBars(pLoadBars, pLoadBarMain, numConfig);
        }

        result = checkErrors(dpes, j, dpe, __FUNCTION__, CONFIG_ADDRESS_NAME, elementType, configs, attributes);

        if (result)
            continue;

        dpGet(dpe + ":" + CONFIG_SMOOTH_NAME + ".." + SMOOTH_TYPE, archiveType);

        if (archiveType != DPCONFIG_NONE) {

            dpSetWait(dpe + ":" + CONFIG_SMOOTH_NAME + ".." + ARCHIVE_ARCHIVE, false);
            dpSetWait(dpe + ":" + CONFIG_SMOOTH_NAME + ".." + ARCHIVE_TYPE, DPCONFIG_NONE);
        }
    }
}
*/
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
/*
void setAlertClassConfig(mapping dpes, int numConfig = -1) {
}
*/
/*
 * \brief           Дополняет переданные DPE выбранными конфигурациями из Para перед выгрузкой в JSON.
 */
void getConfig(mapping &dpes, bit32 configs, bool portable = false, bool namedDpid = false, string prefix = "") {

    uint _original     = getBit(configs, 0);
    uint _common       = getBit(configs, 1);
    uint _address      = getBit(configs, 2);
    uint _alert_hdl    = getBit(configs, 3);
    uint _archive      = getBit(configs, 4);
    uint _smooth       = getBit(configs, 5);
    uint _alert_class  = getBit(configs, 6);

    if (_original != 0) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Getting _original";
        messagelist.addMessage(Message(smsg, MessageType::info));
        getOriginalConfig(dpes, 2, portable, namedDpid, prefix);
    }
    if (_common != 0) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Getting _common";
        messagelist.addMessage(Message(smsg, MessageType::info));
        getCommonConfig(dpes, 3, prefix);
    }
    if (_address != 0) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Getting _address";
        messagelist.addMessage(Message(smsg, MessageType::info));
        getDistribConfig(dpes, 4, prefix);
        getAddressConfig(dpes, 4, prefix);
    }
    if (_alert_hdl != 0) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Getting _alert_hdl";
        messagelist.addMessage(Message(smsg, MessageType::info));
        getAlertHdlConfig(dpes, 5, prefix);
    }
    if (_archive != 0) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Getting _archive";
        messagelist.addMessage(Message(smsg, MessageType::info));
        getArchiveConfig(dpes, 6, prefix);
    }
    if (_smooth != 0) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Getting _smooth";
        messagelist.addMessage(Message(smsg, MessageType::info));
        /*getSmoothConfig(dpes, 7);*/
    }
    if (_alert_class != 0) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Getting _alert_class";
        messagelist.addMessage(Message(smsg, MessageType::info));
        /*getAlertClassConfig(dpes, 8);*/
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
void getDpCommonConfig(mapping &dp, int numConfig = -1, string prefix = "") {

    mapping  attributes, values;
    string   alias, desc, dpName;
    bool     isGood;

    isGood = true;

    bool tracked = isFunctionDefined("genJobStep");
    for (int i = 1; i <= mappinglen(dp); i++) {
        if (tracked && !genJobStep("DP · _common",i-1,mappinglen(dp),mappingGetKey(dp,i))) return;

        if (isFunctionDefined("onProgressBars"))
            onProgressBars(pUploadBars, pUploadBarMain, 1);

        string localName = mappingGetKey(dp, i);
        dpName = prefix + localName;
        values = mappingGetValue(dp, i);

        /*def value*/

        alias   = "";
        desc    = "";

        if (!mappingHasKey(values, CONFIG_COMMON_NAME)) {

              alias = dpGetAlias(dpName + ".");
              desc  = dpGetDescription(dpName + ".");

              if (desc.contains(genOwner(dpName)))
                  desc = "";

              attributes.insert(COMMON_ALIAS,       alias);
              attributes.insert(COMMON_DESCRIPTION, (string)desc);
              dp[localName].insert(CONFIG_COMMON_NAME,  attributes);
              attributes.clear();
        }
        values.clear();
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
void getOriginalConfig(mapping &dpes, int numConfig = -1, bool portable = false, bool namedDpid = false, string prefix = "") {

    mapping  attributes, configs;
    string   dpe;
    int      elementType, err;

    bool tracked = isFunctionDefined("genJobStep");
    for (int j = 1; j <= mappinglen(dpes); j++) {
        if (tracked && !genJobStep("_original",j-1,mappinglen(dpes),mappingGetKey(dpes,j))) return;

        if (isFunctionDefined("onProgressBars"))
            onProgressBars(pUploadBars, pUploadBarMain, numConfig);

        string localTag = mappingGetKey(dpes, j);
        dpe = prefix + localTag;
        configs     = mappingGetValue(dpes, j);
        elementType = configs[DPE_ELEMENTTYPE];

        if (elementType == DPEL_DPID) {
            mapping original;
            if (mappingHasKey(configs, CONFIG_ORIGINAL_NAME))
                original = configs[CONFIG_ORIGINAL_NAME];
            if (mappingHasKey(original, ORIG_VALUE)) original.remove(ORIG_VALUE);
            if (mappingHasKey(original, "_value")) original.remove("_value");
            if (namedDpid) {
                string value, target;
                int rc = dpGet(dpe + ":_original.._value", value);
                dyn_errClass errors = getLastError();
                if (importConfigIoOk(genText("DPID export", "Выгрузка DPID"), dpe, rc, errors) && value != "") {
                    string reason = resolveDpidName(value, target, makeMapping(), genOwner(dpe));
                    if (reason != "")
                        messagelist.addMessage(Message((string)getCurrentTime() + genText("|DPID export|", "|Выгрузка DPID|") + dpe + "|" + reason, MessageType::warning));
                    else {
                        // Местную цель ищем в проекте назначения. Явное имя другой системы сохраняем целиком.
                        string systemName = genOwner(dpe);
                        original[ORIG_VALUE] = strpos(target, systemName) == 0 ? substr(target, strlen(systemName)) : target;
                    }
                }
            } else if (!portable) original[ORIG_VALUE] = 0;
            dpes[localTag][CONFIG_ORIGINAL_NAME] = original;
            continue;
        }

        anytype value;

        if (!mappingHasKey(configs, CONFIG_ORIGINAL_NAME)) { /*Проверка есть ли конфиг элемент Original у dpe*/

            // Читаем именно байты. Строка с префиксом сохраняет в JSON и Excel ведущие нули и пустой буфер.
            if (elementType == DPEL_BLOB) {
                blob bytes;
                int rc = dpGet(dpe + ":_original.._value", bytes);
                dyn_errClass errors = getLastError();
                if (importConfigIoOk(genText("BLOB export", "Выгрузка BLOB"), dpe, rc, errors))
                    dpes[localTag][CONFIG_ORIGINAL_NAME] = makeMapping(ORIG_VALUE, "0x" + (string)bytes);
                continue;
            }
            if (dpGet(dpe + ":_original.._value", value) != 0)
                continue;

            switch (elementType)
            {
              case DPEL_BOOL:
              case DPEL_INT:
                attributes.insert(ORIG_VALUE, (int)value);
                break;
              case DPEL_LONG:
                attributes.insert(ORIG_VALUE, (long)value);
                break;
              case DPEL_STRING:
                attributes.insert(ORIG_VALUE, (string)value);
                break;
              case DPEL_UINT:
                attributes.insert(ORIG_VALUE, (uint)value);
                break;
              case DPEL_ULONG:
                attributes.insert(ORIG_VALUE, (ulong)value);
                break;
              case DPEL_FLOAT:
                attributes.insert(ORIG_VALUE, (float)value);
                break;
              case DPEL_BIT32:
                attributes.insert(ORIG_VALUE, (ulong)value);
                break;
              case DPEL_BIT64:
                attributes.insert(ORIG_VALUE, (ulong)value);
                break;
              case DPEL_CHAR:
                attributes.insert(ORIG_VALUE, (char)value);
                break;
              case DPEL_LANGSTRING:
                attributes.insert(ORIG_VALUE, (dyn_string)value);
                break;
              case DPEL_TIME:
                attributes.insert(ORIG_VALUE, (time)value);
                break;
              default:
                break;
            }

            dpes[localTag].insert(CONFIG_ORIGINAL_NAME, attributes);
            attributes.clear();
        }

        configs.clear();
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
void getCommonConfig(mapping &dpes, int numConfig = -1, string prefix = ""){

      mapping     attributes, configs;
      langString  unit, format;
      string      alias, desc, dpe;
      int         elementType, err;

      bool tracked = isFunctionDefined("genJobStep");
      for (int j = 1; j <= mappinglen(dpes); j++) {
          if (tracked && !genJobStep("_common",j-1,mappinglen(dpes),mappingGetKey(dpes,j))) return;

          if (isFunctionDefined("onProgressBars"))
              onProgressBars(pUploadBars, pUploadBarMain, numConfig);

          string localTag = mappingGetKey(dpes, j);
          dpe = prefix + localTag;
          configs     = mappingGetValue(dpes, j);
          elementType = configs[DPE_ELEMENTTYPE];

          /*def value*/
          alias   = "";
          desc    = "";
          format  = "";
          unit    = "";

          if (!mappingHasKey(configs, CONFIG_COMMON_NAME)) { /*Проверка есть ли конфиг элемент Common у dpe*/

              alias = dpGetAlias(dpe);
              desc  = dpGetDescription(dpe);

              if (desc.contains(genOwner(dpe)))
                  desc = "";

              if (elementType == DPEL_UINT ||
                  elementType == DPEL_INT ||
                  elementType == DPEL_FLOAT ||
                  elementType == DPEL_ULONG ||
                  elementType == DPEL_LONG) {

                  format  = dpGetFormat(dpe);
                  unit    = dpGetUnit(dpe);
              }

              attributes.insert(COMMON_ALIAS,       alias);
              attributes.insert(COMMON_DESCRIPTION, (string)desc);
              attributes.insert(COMMON_FORMAT,      (string)format);
              attributes.insert(COMMON_UNIT,        (string)unit);

              dpes[localTag].insert(CONFIG_COMMON_NAME,  attributes);
              attributes.clear();
          }
          configs.clear();
      }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
void getDistribConfig(mapping &dpes, int numConfig = -1, string prefix = "") {

      dyn_string  dsConfigs;
      mapping     attributes, configs;
      int         distribDriver, distribType;//
      string      dpe, dpPattern;

      bool tracked = isFunctionDefined("genJobStep");
      for (int j = 1; j <= mappinglen(dpes); j++) {
          if (tracked && !genJobStep("_distrib",j-1,mappinglen(dpes),mappingGetKey(dpes,j))) return;

          if (isFunctionDefined("onProgressBars"))
              onProgressBars(pUploadBars, pUploadBarMain, numConfig);

          string localTag = mappingGetKey(dpes, j);
          dpe = prefix + localTag;
          configs       = mappingGetValue(dpes, j);
          dsConfigs     = dpGetAllConfigs(dpe);
          distribType   = 0;

          if (!dsConfigs.contains(CONFIG_DISTRIB_NAME))
              continue;

          dpGet(dpe + ":" + CONFIG_DISTRIB_NAME + ".." + DISTRIB_TYPE, distribType);

          if (distribType == DPCONFIG_NONE)
              continue;

          /*def value*/
          distribDriver  = 0;

          if (!mappingHasKey(configs, CONFIG_DISTRIB_NAME)) {

              dpGet(dpe + ":" + CONFIG_DISTRIB_NAME + ".." + DISTRIB_DRIVER, distribDriver);

              attributes.insert(DISTRIB_DRIVER, distribDriver);
              dpes[localTag].insert(CONFIG_DISTRIB_NAME, attributes);
              attributes.clear();
          }

          configs.clear();
      }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
void getAddressConfig(mapping &dpes, int numConfig = -1, string prefix = "") {

      dyn_string  dsConfigs;
      mapping     attributes, configs;
      uint        addressOffset, addressSubIndex;
      int         addressType, addressDataType, addressDirection;//
      string      addressDriverIdent, addressReference, addressPollGroup, addressConnection, dpe;
      bool        addressInternal, addressLowLevel, addressActive;//

      // Не посылаем отдельный запрос к отсутствующему драйверу для каждой удалённой точки.
      dyn_int connected;
      mapping warned;
      bool remote = prefix != "" && prefix != getSystemName();
      if (remote) {
          int rc = dpGet(prefix + "_Connections.Driver.ManNums",connected);
          if (!importConfigIoOk("dpGet",prefix + "_Connections.Driver.ManNums",rc,getLastError())) return;
      }
      bool tracked = isFunctionDefined("genJobStep");
      for (int j = 1; j <= mappinglen(dpes); j++) {
          if (tracked && !genJobStep("_address",j-1,mappinglen(dpes),mappingGetKey(dpes,j))) return;

          if (isFunctionDefined("onProgressBars"))
              onProgressBars(pUploadBars, pUploadBarMain, numConfig);

          string localTag = mappingGetKey(dpes, j);
          dpe = prefix + localTag;
          configs       = mappingGetValue(dpes, j);
          dsConfigs     = dpGetAllConfigs(dpe);
          addressType   = 0;

          if (!dsConfigs.contains(CONFIG_ADDRESS_NAME))
              continue;

          if (remote) {
              int driver = mappingHasKey(configs,CONFIG_DISTRIB_NAME) ? (int)configs[CONFIG_DISTRIB_NAME][DISTRIB_DRIVER] : 1;
              if (!connected.contains(driver)) {
                  if (!mappingHasKey(warned,driver))
                      messagelist.addMessage(Message((string)getCurrentTime() + "|_address|" + prefix +
                          genText("|Skipped addresses for offline driver #", "|Пропущены адреса отключённого драйвера №") + (string)driver, MessageType::warning));
                  warned[driver] = true;
                  continue;
              }
          }
          addressType = readImportConfigType(dpe + ":" + CONFIG_ADDRESS_NAME + ".." + ADDRESS_TYPE);
          if (addressType <= DPCONFIG_NONE)
              continue;

          /*def value*/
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

              int rc = dpGet(dpe + ":" + CONFIG_ADDRESS_NAME + ".." + ADDRESS_DATATYPE,    addressDataType,
                    dpe + ":" + CONFIG_ADDRESS_NAME + ".." + ADDRESS_DIRECTION,   addressDirection,
                    dpe + ":" + CONFIG_ADDRESS_NAME + ".." + ADDRESS_OFFSET,      addressOffset,
                    dpe + ":" + CONFIG_ADDRESS_NAME + ".." + ADDRESS_SUBINDEX,    addressSubIndex,
                    dpe + ":" + CONFIG_ADDRESS_NAME + ".." + ADDRESS_IDENT,       addressDriverIdent,
                    dpe + ":" + CONFIG_ADDRESS_NAME + ".." + ADDRESS_REFERENCE,   addressReference,
                    dpe + ":" + CONFIG_ADDRESS_NAME + ".." + ADDRESS_POLL_GROUP,  addressPollGroup,
                    dpe + ":" + CONFIG_ADDRESS_NAME + ".." + ADDRESS_INTERNAL,    addressInternal,
                    dpe + ":" + CONFIG_ADDRESS_NAME + ".." + ADDRESS_LOWLEVEL,    addressLowLevel,
                    dpe + ":" + CONFIG_ADDRESS_NAME + ".." + ADDRESS_ACTIVE,      addressActive);
              dyn_errClass errors = getLastError();
              if (!importConfigIoOk(genText("Address export", "Выгрузка _address"), dpe, rc, errors)) continue;

              addressPollGroup = dpSubStr(addressPollGroup, DPSUB_DP);
              addressPollGroup.remove(0, 1);

              attributes.insert(ADDRESS_TYPE,        addressType);
              attributes.insert(ADDRESS_DATATYPE,    addressDataType);
              attributes.insert(ADDRESS_DIRECTION,   addressDirection);
              attributes.insert(ADDRESS_OFFSET,      addressOffset);
              attributes.insert(ADDRESS_SUBINDEX,    addressSubIndex);
              attributes.insert(ADDRESS_IDENT,       addressDriverIdent);
              attributes.insert(ADDRESS_REFERENCE,   addressReference);
              attributes.insert(ADDRESS_POLL_GROUP,  addressPollGroup);
              attributes.insert(ADDRESS_INTERNAL,    (int)addressInternal);
              attributes.insert(ADDRESS_LOWLEVEL,    (int)addressLowLevel);
              attributes.insert(ADDRESS_ACTIVE,      (int)addressActive);

              dpes[localTag].insert(CONFIG_ADDRESS_NAME, attributes);
              attributes.clear();
          }

          configs.clear();
      }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
void getArchiveConfig(mapping &dpes, int numConfig = -1, string prefix = "") {

    dyn_dyn_anytype ddaAttrArray;
    dyn_string      dsConfigs;
    mapping         attributes, configs;
    float           archiveStdTol, archiveStdTime;
    int             archiveSettingExist, archiveType, archiveInterv, archiveIntervtype, archiveStdType, archiveRoundVal, elementType;//
    string          archiveClass, dpe, dpPattern;
    bool            archiveArchive, archiveRoundInv, ignoreCase;


    bool tracked = isFunctionDefined("genJobStep");
    for (int j = 1; j <= mappinglen(dpes); j++) {
        if (tracked && !genJobStep("_archive",j-1,mappinglen(dpes),mappingGetKey(dpes,j))) return;

        if (isFunctionDefined("onProgressBars"))
            onProgressBars(pUploadBars, pUploadBarMain, numConfig);

        string localTag = mappingGetKey(dpes, j);
        dpe = prefix + localTag;
        configs       = mappingGetValue(dpes, j);
        dsConfigs     = dpGetAllConfigs(dpe);
        elementType   = configs[DPE_ELEMENTTYPE];
        archiveType   = 0;

        if (!dsConfigs.contains(CONFIG_ARCHIVE_NAME))
            continue;

        dpGet(dpe + ":" + CONFIG_ARCHIVE_NAME + ".." + ARCHIVE_TYPE, archiveType);

        if (archiveType == DPCONFIG_NONE)
            continue;

        attributes.insert(ARCHIVE_TYPE, archiveType);

        /*def value*/
        archiveStdTol     = 0.0;
        archiveStdTime    = 0.0;
        archiveInterv     = 0;
        archiveIntervtype = 0;
        archiveStdType    = 0;
        archiveRoundVal   = 0;
        archiveClass      = "";
        archiveRoundInv   = false;
        archiveArchive    = false;

        if (elementType == DPEL_UINT ||
            elementType == DPEL_INT ||
            elementType == DPEL_FLOAT ||
            elementType == DPEL_ULONG ||
            elementType == DPEL_LONG ||
            elementType == DPEL_BOOL ||
            elementType == DPEL_STRING ||
            elementType == DPEL_CHAR ||
            elementType == DPEL_BLOB ||
            elementType == DPEL_DPID ||
            elementType == DPEL_LANGSTRING  ||
            elementType == DPEL_STRUCT ||
            elementType == DPEL_BIT32 ||
            elementType == DPEL_BIT64 ||
            elementType == DPEL_TIME) {

            if (!mappingHasKey(configs, CONFIG_ARCHIVE_NAME)) {

                dpGet(dpe + ":" + CONFIG_ARCHIVE_NAME + ".." + ARCHIVE_ARCHIVE,    archiveArchive);

                attributes.insert(ARCHIVE_ARCHIVE,  (int)archiveArchive);

                for (int i = 1; i <= 4; i++) {

                    time t;
                    archiveStdTol     = 0.0;
                    archiveStdTime    = 0.0;
                    archiveInterv     = 0;
                    archiveIntervtype = 0;
                    archiveStdType    = 0;
                    archiveRoundVal   = 0;
                    archiveClass      = "";
                    archiveRoundInv   = false;

                    dpGet(dpe + ":" + CONFIG_ARCHIVE_NAME + "." + (string)i + "." + ARCHIVE_CLASS,  archiveClass,
                          dpe + ":" + CONFIG_ARCHIVE_NAME + "." + (string)i + "." + ARCHIVE_TYPE,   archiveType);

                    if ((archiveClass == "" && archiveType == 0) || archiveClass.length() < 3)
                        break;

                    dpGet(dpe + ":" + CONFIG_ARCHIVE_NAME + "." + (string)i + "." + ARCHIVE_INTERV,       archiveInterv,
                          dpe + ":" + CONFIG_ARCHIVE_NAME + "." + (string)i + "." + ARCHIVE_INTERV_TYPE,  archiveIntervtype,
                          dpe + ":" + CONFIG_ARCHIVE_NAME + "." + (string)i + "." + ARCHIVE_STD_TYPE,     archiveStdType,
                          dpe + ":" + CONFIG_ARCHIVE_NAME + "." + (string)i + "." + ARCHIVE_STD_TOL,      archiveStdTol,
                          dpe + ":" + CONFIG_ARCHIVE_NAME + "." + (string)i + "." + ARCHIVE_STD_TIME,     archiveStdTime,
                          dpe + ":" + CONFIG_ARCHIVE_NAME + "." + (string)i + "." + ARCHIVE_ROUND_INV,    archiveRoundInv,
                          dpe + ":" + CONFIG_ARCHIVE_NAME + "." + (string)i + "." + ARCHIVE_ROUND_VAL,    archiveRoundVal);

                    archiveClass = dpSubStr(archiveClass, DPSUB_DP);
                    archiveStdTime -= (float)t;

                    attributes.insert("." + (string)i + "." + ARCHIVE_CLASS,        archiveClass);
                    attributes.insert("." + (string)i + "." + ARCHIVE_TYPE,         archiveType);
                    /*attributes.insert("." + (string)i + "." + ARCHIVE_INTERV,       archiveInterv);
                    attributes.insert("." + (string)i + "." + ARCHIVE_INTERV_TYPE,  archiveIntervtype);*/
                    attributes.insert("." + (string)i + "." + ARCHIVE_STD_TYPE,     archiveStdType);
                    attributes.insert("." + (string)i + "." + ARCHIVE_STD_TOL,      archiveStdTol);
                    attributes.insert("." + (string)i + "." + ARCHIVE_STD_TIME,     archiveStdTime);
                    /*attributes.insert("." + (string)i + "." + ARCHIVE_ROUND_INV,    (int)archiveRoundInv);
                    attributes.insert("." + (string)i + "." + ARCHIVE_ROUND_VAL,    archiveRoundVal);*/
                }

                dpes[localTag].insert(CONFIG_ARCHIVE_NAME, attributes);
                attributes.clear();
            }

            configs.clear();
        }
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 */
void getAlertHdlConfig(mapping &dpes, int numConfig = -1, string prefix = "") {

    dyn_string      alerthdlPanelParam, dsConfigs;
    mapping         attributes, configs;
    langString      alerthdlHelp;
    int             alerthdlMinPrio, alerthdlOrigHdl, alerthdlType, elementType; // maybe alerthdlHystType
    string          alerthdlPanel, alerthdlStatus64Match, dpe;
    bool            alerthdlActive, alerthdlDiscreteStates, alerthdlMultiInstance, alerthdlOrigHdl; // maybe alerthdlOrigHdl

    bool tracked = isFunctionDefined("genJobStep");
    for (int j = 1; j <= mappinglen(dpes); j++) {
        if (tracked && !genJobStep("_alert_hdl",j-1,mappinglen(dpes),mappingGetKey(dpes,j))) return;

        if (isFunctionDefined("onProgressBars"))
            onProgressBars(pUploadBars, pUploadBarMain, numConfig);

        string localTag = mappingGetKey(dpes, j);
        dpe = prefix + localTag;
        configs       = mappingGetValue(dpes, j);
        dsConfigs     = dpGetAllConfigs(dpe);
        elementType   = configs[DPE_ELEMENTTYPE];

        alerthdlType  = 0;

        if (!dsConfigs.contains(CONFIG_ALERT_HDL_NAME))
            continue;

        dpGet(dpe + ":" + CONFIG_ALERT_HDL_NAME + ".." + "_type", alerthdlType);

        if (alerthdlType == DPCONFIG_NONE)
            continue;

        attributes.insert("_type",  alerthdlType);

        if (!mappingHasKey(configs, CONFIG_ALERT_HDL_NAME)) {

            alerthdlPanelParam.clear();
            alerthdlOrigHdl           = 0;
            alerthdlMinPrio           = 0;
            alerthdlHelp              = "";
            alerthdlPanel             = "";
            alerthdlMultiInstance     = false;
            alerthdlActive            = false;
            alerthdlDiscreteStates    = false;

            if (elementType == DPEL_BOOL) {
                getAlerthdlBoolDataType(dpe, attributes, alerthdlMinPrio, alerthdlHelp, alerthdlPanel, alerthdlPanelParam, alerthdlActive, alerthdlMultiInstance, alerthdlDiscreteStates);
            } else if (elementType == DPEL_UINT || elementType == DPEL_ULONG || elementType == DPEL_LONG || elementType == DPEL_INT|| elementType == DPEL_FLOAT) {
                getAlerthdlRealNumbers(dpe, attributes, elementType, alerthdlMinPrio, alerthdlHelp, alerthdlPanel, alerthdlPanelParam, alerthdlActive, alerthdlMultiInstance, alerthdlDiscreteStates);
            } else if (elementType == DPEL_STRING || elementType == DPEL_BLOB || elementType == DPEL_CHAR || elementType == DPEL_DPID || elementType == DPEL_LANGSTRING  || elementType == DPEL_STRUCT || elementType == DPEL_TIME) {
                getAlerthdlGroupDataType(dpe, attributes, alerthdlMinPrio, alerthdlHelp, alerthdlPanel, alerthdlPanelParam, alerthdlActive);
            } else if (elementType == DPEL_BIT32 || elementType == DPEL_BIT64) {

                if (alerthdlDiscreteStates || alerthdlMultiInstance)
                    getAlerthdlRealNumbers(dpe, attributes, elementType, alerthdlMinPrio, alerthdlHelp, alerthdlPanel, alerthdlPanelParam, alerthdlActive, alerthdlMultiInstance, alerthdlDiscreteStates);
                else
                    getAlerthdlGroupDataType(dpe, attributes, alerthdlMinPrio, alerthdlHelp, alerthdlPanel, alerthdlPanelParam, alerthdlActive);
            }

            dpes[localTag].insert(CONFIG_ALERT_HDL_NAME, attributes);
            attributes.clear();
        }

        configs.clear();
    }
}
/***********************************************************/
/*              End of the  function block                 */
/***********************************************************/
