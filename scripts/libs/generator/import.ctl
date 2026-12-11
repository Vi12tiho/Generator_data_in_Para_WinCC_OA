#uses "generator/locale.ctl"
#uses "generator/parapoints.ctl"
#uses "generator/paraconfigelement.ctl"
#uses "generator/remoteImport.ctl"
#uses "generator/remoteAddress.ctl"

// Для частей документа DPT и версия читаются один раз. Список DP не копируется в заголовок.
string readParaHeader(mapping &root, mapping &types, string &versionWarning) {
    versionWarning = "";
    // Версия пока служит подсказкой. Ошибки в данных проверяются по обычным правилам.
    if (!mappingHasKey(root,KEY_FORMAT_VERSION))
        versionWarning = genText("Missing JSON version", "Версия JSON не указана");
    else if (getType(root[KEY_FORMAT_VERSION]) != STRING_VAR)
        versionWarning = genText("formatVersion must be a string", "Поле formatVersion должно быть строкой");
    else if (root[KEY_FORMAT_VERSION] != PARA_JSON_VERSION)
        versionWarning = genText("JSON version «", "Версия JSON «") + (string)root[KEY_FORMAT_VERSION] + genText("» is unknown", "» не распознана");
    if (versionWarning != "") versionWarning += genText(". Using the rules for version ", ". Используются правила ") + PARA_JSON_VERSION + ".";
    if (mappingHasKey(root,KEY_DPT)) {
        if (getType(root[KEY_DPT]) != MAPPING_VAR) return genText("DPT must be a JSON object", "Раздел DPT должен быть объектом JSON");
        types = root[KEY_DPT];
    } else types = makeMapping();
    return "";
}

// Принимаем частичную выгрузку с одним разделом. Списки заполняем только после проверки всего заголовка.
string readParaJsonDocument(anytype document, mapping &types, mapping &points, string &versionWarning) {
    versionWarning = "";
    if (getType(document) != MAPPING_VAR) return genText("Expected a top-level JSON object", "Ожидается объект JSON верхнего уровня");
    mapping root = document, fileTypes;
    string reason = readParaHeader(root,fileTypes,versionWarning);
    if (reason != "") return reason;
    if (mappingHasKey(root,KEY_DP) && getType(root[KEY_DP]) != MAPPING_VAR)
        return genText("DP must be a JSON object", "Раздел DP должен быть объектом JSON");
    if (!mappinglen(fileTypes) && (!mappingHasKey(root,KEY_DP) || !mappinglen(root[KEY_DP])))
        return genText("The file contains no types or points", "В файле нет типов и точек");
    types = fileTypes;
    if (mappingHasKey(root,KEY_DP)) points = root[KEY_DP];
    else points = makeMapping();
    return "";
}

// Одинаковые проверки выполняются при сравнении и непосредственно перед записью.
string prepareImportSection(string dpe, mapping &values, string section, int bit, mapping &catalogs,
                            mapping &attrs, mapping &distrib, bool pendingElement = false) {
    if (!mappingHasKey(values, section) && (bit != 2 || !mappingHasKey(values, CONFIG_DISTRIB_NAME))) return "";
    if (mappingHasKey(values, section)) {
        if (getType(values[section]) != MAPPING_VAR) return genText("Expected a JSON object", "Ожидался объект JSON");
        attrs = values[section];
    }
    if (bit == 2 && mappingHasKey(values, CONFIG_DISTRIB_NAME)) {
        if (getType(values[CONFIG_DISTRIB_NAME]) != MAPPING_VAR) return genText("_distrib must be a JSON object", "_distrib должен быть объектом JSON");
        distrib = values[CONFIG_DISTRIB_NAME];
    }
    if (mappinglen(attrs) == 0 && mappinglen(distrib) == 0) return "";

    if (!pendingElement && !dpExists(dpe)) return genText("DPE not found in the project", "DPE отсутствует в проекте");
    if (!mappingHasKey(values, DPE_ELEMENTTYPE)) return genText("Missing dpElementType", "Не указан dpElementType");
    int actual = pendingElement ? (int)values[DPE_ELEMENTTYPE] : dpElementType(dpe);
    if (!importElementTypeMatches(dpe,(string)values[DPE_ELEMENTTYPE],actual,section))
        return genText("dpElementType in JSON ", "dpElementType в JSON ") + (string)values[DPE_ELEMENTTYPE] + genText(", in the project ", ", в проекте ") + (string)actual;

    // Список драйверов PMON относится только к местной системе.
    bool remote = genOwner(dpe) != getSystemName();

    // Маркер удаления не требует существования драйвера, группы архива или класса аларма из старого JSON.
    if (mappingHasKey(attrs, "$remove") || mappingHasKey(distrib, "$remove")) {
        if (bit < 2 || !isConfigRemoval(attrs)) return genText("Invalid $remove command", "Некорректная команда $remove");
        if (bit == 2 && !isConfigRemoval(distrib)) return genText("Removal requires $remove in both _address and _distrib", "Для удаления нужны $remove в _address и _distrib");
    } else if (remote && bit >= 2) {
        if (bit == 2 && (!mappinglen(attrs) || !mappinglen(distrib))) return distInvalid("_address / _distrib");
        // Классы и группы проверяет distPlan на стороне выбранной системы.
        return "";
    } else if (bit == 2) {
        if (mappinglen(attrs) == 0 || mappinglen(distrib) == 0) return genText("An address requires both _address and _distrib", "Для адреса нужны оба раздела _address и _distrib");
        if (!mappingHasKey(catalogs, "drivers")) catalogs["drivers"] = createMappingOfDriversManager();
        if (!mappingHasKey(attrs, ADDRESS_IDENT) || !mappingHasKey(distrib, DISTRIB_DRIVER))
            return genText("Missing _address._drv_ident or _distrib._driver", "Не указан _address._drv_ident или _distrib._driver");
        string ident = attrs[ADDRESS_IDENT];
        int driver = (int)distrib[DISTRIB_DRIVER];
        mapping drivers = catalogs["drivers"];
        if ((string)driver != (string)distrib[DISTRIB_DRIVER]) return genText("Invalid driver number", "Некорректный номер драйвера");
        if (driver < 1 || !mappingHasKey(PROTOCOL_DRIVER, ident) ||
            !mappingHasKey(drivers, PROTOCOL_DRIVER[ident]) || !drivers[PROTOCOL_DRIVER[ident]]["num"].contains(driver))
            return genText("Driver not found in the project: ", "В проекте отсутствует драйвер ") + ident + " №" + (string)driver;
        // В CTRL 3.18 метод contains работает с переменной массива.
        dyn_string supportedProtocols = makeDynString("MODBUS", "OPC", "OPCUA", "SNMP");
        if (!supportedProtocols.contains(ident))
            return genText("Importing addresses for ", "Загрузка адресов для ") + ident + genText(" is not supported", " не поддерживается");
        if (ident == "MODBUS" && !mappingHasKey(catalogs, "modbusPlcs")) {
            dyn_string plcs;
            mapping driversByPlc;
            getModPlkServers(plcs);
            if (!readModbusPlcs(dpe, plcs, driversByPlc)) return genText("Could not read MODBUS PLC settings", "Ошибка чтения настроек ПЛК MODBUS");
            catalogs["modbusPlcs"] = driversByPlc;
        }
    } else if (bit == 3) {
        // Пустой класс допустим для нормального диапазона. Любой заданный класс должен быть корневой DP типа _AlertClass.
        for (int i = 1; i <= mappinglen(attrs); i++) {
            string key = mappingGetKey(attrs, i);
            if (key != ALERT_HDL_CLASS && !patternMatch(".*._class", key)) continue;
            string alertClass = attrs[key];
            if (alertClass == "" && key != ALERT_HDL_CLASS) continue;
            if (!importReferenceExists(alertClass, "_AlertClass"))
                return key + genText(": missing alert class _AlertClass «", ": отсутствует класс аларма _AlertClass «") + alertClass + "»";
        }
    } else if (bit == 4) {
        // У HDB и RDB свои группы. Сначала определяем, поддерживается ли загрузка архива.
        if (!useNGA()) return genText("Importing _archive requires NGA", "Загрузка _archive поддерживается только для NGA");
        for (int i = 1; i <= mappinglen(attrs); i++) {
            string key = mappingGetKey(attrs, i);
            if (!patternMatch(".*._class", key)) continue;
            string group = attrs[key];
            if (!importReferenceExists(group, "_NGA_Group"))
                return key + genText(": missing archive group _NGA_Group «", ": отсутствует архивная группа _NGA_Group «") + group + "»";
            attrs[key] = dpSubStr(group, DPSUB_DP);
        }
    }

    return "";
}

string applyImportSection(string dpe, mapping &values, string section, int bit, mapping &catalogs,
                          bool namedDpid = false, mapping skippedPoints = makeMapping(), int sysId = 0, mapping reviewed = makeMapping()) {
    mapping attrs, distrib;
    string reason = prepareImportSection(dpe, values, section, bit, catalogs, attrs, distrib);
    if (reason != "" || (!mappinglen(attrs) && !mappinglen(distrib))) return reason;
    if (bit >= 2 && genOwner(dpe) != getSystemName()) {
        if (isFunctionDefined("onProgressBars")) onProgressBars(pLoadBars,pLoadBarMain,bit+2);
        if (bit == 2) return applyDistAddress(dpe,attrs,distrib,sysId,reviewed);
        return applyRemoteConfig(dpe,values[DPE_ELEMENTTYPE],section,attrs,sysId,reviewed);
    }
    mapping params = makeMapping(dpe, values);
    params[dpe][section] = attrs;
    int start = messagelist.messageCount();
    bool ok;
    switch (bit) {
        case 0: ok = setOriginalConfig(params, 2, namedDpid, skippedPoints); break;
        case 1: {
            mapping handled, blocked;
            dyn_string issues;
            if (isFunctionDefined("onProgressBars")) onProgressBars(pLoadBars,pLoadBarMain,3);
            if (!writeImportCommon(dpe,attrs,values[DPE_ELEMENTTYPE],false,false,handled,blocked,issues,false)) return issues[1];
            return "";
        }
        case 2: ok = setDistribAndAddressConfig(params, 4, catalogs); break;
        case 3: ok = setAlertHdlConfig(params, 5); break;
        case 4: ok = setArchiveConfig(params, 6); break;
    }
    if (!ok) return messagelist.issueSince(start, dpe);
    return "";
}

// Сначала создаём выбранные типы и точки. К настройкам допускаем только подтверждённые DP этого импорта.
dyn_string importParaSelectionRecorded(mapping &definitions, mapping &selected, mapping &points, dyn_string names,
                                      bool loadTypes, bool loadPoints, bit32 configMask, bool stopOnError, bool namedDpid,
                                      mapping &handled, mapping &unread, bool report = true,
                                      string prefix = getSystemName(), int expectedId = 0) {
    dyn_string issues, ready;
    if (!genSystemReady(prefix,expectedId)) {
        importIssue("Para",genOffline(prefix),issues);
        return issues;
    }
    int sysId = getSystemId(prefix);
    mapping typeResults, visiting, catalogs, skippedPoints;
    // При загрузке всех частей учитываем отказы создания DPT из первой части.
    if (!loadTypes && mappingHasKey(unread,"_batchTypes")) typeResults = unread["_batchTypes"];
    if (loadTypes) {
        if (!mappinglen(selected)) {
            importIssue(genText("DPT import", "Загрузка DPT"), genText("The selection contains no type definitions", "В выбранных данных нет определений типов"), issues);
            if (stopOnError) return issues;
        }
        for (int i = 1; i <= mappinglen(selected); i++) {
            string name = mappingGetKey(selected, i);
            if (isFunctionDefined("onProgressBars")) onProgressBars(pLoadBars, pLoadBarMain, 0);
            string reason = importPointType(name, definitions, selected, typeResults, visiting, prefix);
            // Учитываем также ссылочные типы, созданные вместе с выбранным DPT.
            if (report) handled["DPT"] = typeResults;
            if (reason != "") {
                // В строгом режиме до цикла DP не дойдём. Перечисляем зависимые точки уже в причине остановки.
                if (stopOnError && (loadPoints || configMask != 0)) {
                    dyn_string children;
                    for (int j = 1; j <= dynlen(names); j++) {
                        string dp = names[j];
                        if (mappingHasKey(points, dp) && getType(points[dp]) == MAPPING_VAR &&
                            mappingHasKey(points[dp], DP_DPTYPE) && points[dp][DP_DPTYPE] == name) dynAppend(children, dp);
                    }
                    if (dynlen(children)) reason += genText(". Skipped DPs: ", ". Пропущены DP: ") + strjoin(children, ", ");
                }
                importIssue(genText("Skipped DPT ", "Пропущен DPT ") + name, reason, issues);
                if (stopOnError) return issues;
            }
        }
    }
    if (!loadPoints && configMask == 0) return issues;
    if (!dynlen(names)) {
        importIssue(genText("DP import", "Загрузка DP"), genText("The selection contains no points", "В выбранных данных нет точек"), issues);
        return issues;
    }
    for (int i = 1; i <= dynlen(names); i++) {
        string name = names[i];
        if (prefix != getSystemName() && !genSystemReady(prefix,sysId)) {
            importIssue("Para",genOffline(prefix),issues);
            return issues;
        }
        string reason;
        if (!mappingHasKey(points, name) || getType(points[name]) != MAPPING_VAR) reason = genText("Missing DP object in JSON", "Нет объекта DP в JSON");
        else reason = importPoint(name, points[name], loadPoints, typeResults, sysId);
        if (report) handled["DP " + name] = reason;
        if (loadPoints && isFunctionDefined("onProgressBars")) onProgressBars(pLoadBars, pLoadBarMain, 1);
        if (reason != "") {
            skippedPoints[name] = true;
            importIssue(genText("Skipped DP ", "Пропущена DP ") + name, reason, issues);
            if (stopOnError) return issues;
            continue;
        }
        dynAppend(ready, name);
        if (loadPoints && mappingHasKey(points[name], CONFIG_COMMON_NAME)) {
            string group = "DP " + name + " / _common";
            if (mappingHasKey(unread, group)) reason = unread[group];
            else if (getType(points[name][CONFIG_COMMON_NAME]) != MAPPING_VAR)
                reason = genText("_common must be a JSON object", "_common должен быть объектом JSON");
            else {
                mapping attrs = points[name][CONFIG_COMMON_NAME];
                if (isFunctionDefined("onProgressBars")) onProgressBars(pLoadBars,pLoadBarMain,1);
                if (!writeImportCommon(name,attrs,0,true,stopOnError,handled,unread,issues,report,prefix) && stopOnError) return issues;
                continue;
            }
            if (report) handled[group] = reason;
            if (reason != "") {
                importIssue("DP " + name + " / _common", reason, issues);
                if (stopOnError) return issues;
            }
        }
    }
    dyn_string sections = makeDynString(CONFIG_ORIGINAL_NAME, CONFIG_COMMON_NAME, CONFIG_ADDRESS_NAME, CONFIG_ALERT_HDL_NAME, CONFIG_ARCHIVE_NAME);
    for (int i = 1; configMask != 0 && i <= dynlen(ready); i++) {
        string name = ready[i];
        mapping row = points[name];
        for (int j = 1; j <= mappinglen(row); j++) {
            string dpe = mappingGetKey(row, j);
            if (dpe == DP_DPTYPE || dpe == DP_NUMBER || dpe == CONFIG_COMMON_NAME) continue;
            // Проверяем владельца по записи файла: ошибочный путь не должен изменить соседнюю DP.
            if (!genRelativeName(dpe) || (dpe != name && strpos(dpe, name + ".") != 0) || getType(row[dpe]) != MAPPING_VAR) {
                if (report) handled["DPE " + dpe] = genText("Invalid data point element ", "Некорректная запись элемента DP ") + name;
                importIssue(genText("Skipped DPE ", "Пропущен DPE ") + dpe, genText("Invalid data point element ", "Некорректная запись элемента DP ") + name, issues);
                if (stopOnError) return issues;
                continue;
            }
            mapping values = row[dpe];
            for (int k = 1; k <= dynlen(sections); k++) {
                if (!getBit(configMask, k - 1)) continue;
                if (!mappingHasKey(values, sections[k]) && (k != 3 || !mappingHasKey(values, CONFIG_DISTRIB_NAME))) continue;
                string group = "DPE " + dpe + " / " + sections[k];
                string reason;
                if (mappingHasKey(unread,group)) reason = unread[group];
                else if (sections[k] == CONFIG_COMMON_NAME) {
                    mapping attrs, distrib;
                    reason = prepareImportSection(prefix + dpe,values,sections[k],k-1,catalogs,attrs,distrib);
                    if (reason == "") {
                        if (mappinglen(attrs)) {
                            if (isFunctionDefined("onProgressBars")) onProgressBars(pLoadBars,pLoadBarMain,3);
                            if (!writeImportCommon(dpe,attrs,values[DPE_ELEMENTTYPE],false,stopOnError,handled,unread,issues,report,prefix) && stopOnError) return issues;
                        }
                        continue;
                    }
                } else {
                    mapping reviewed;
                    if (mappingHasKey(unread,"_distBefore") && mappingHasKey(unread["_distBefore"],group))
                        reviewed["before"] = unread["_distBefore"][group];
                    reason = applyImportSection(prefix + dpe,values,sections[k],k-1,catalogs,namedDpid,skippedPoints,sysId,reviewed);
                }
                if (report) handled[group] = reason;
                if (reason != "") {
                    importIssue("DPE " + dpe + " / " + sections[k], reason, issues);
                    if (stopOnError) return issues;
                }
            }
        }
    }
    return issues;
}

// Скрипты без панели сохраняют прежний вызов без сбора отчёта по каждому разделу.
dyn_string importParaSelection(mapping &definitions, mapping &selected, mapping &points, dyn_string names,
                               bool loadTypes, bool loadPoints, bit32 configMask, bool stopOnError, bool namedDpid = false, string prefix = getSystemName()) {
    mapping handled, unread;
    return importParaSelectionRecorded(definitions, selected, points, names, loadTypes, loadPoints, configMask,
                                       stopOnError, namedDpid, handled, unread, false, prefix);
}
