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

// Предпросмотр и запись обходят конфиги одинаково. Новая уставка должна пройти
// уже через новые ограничения. Если есть преобразование команд, сначала проверяем
// назначение драйвера и применяем шкалу, чтобы не передать уставку в старых единицах.
dyn_int genImportOrder(bit32 mask, dyn_string sections, bool commandFirst = false) {
    dyn_int limits, driver, rest;
    for (int k=1; k<=dynlen(sections); k++) {
        if (!getBit(mask,k-1)) continue;
        string cfg=sections[k];
        if (isConstraint(cfg)) limits.append(k);
        else if (commandFirst && (cfg==CONFIG_ADDRESS_NAME || cfg=="_cmd_conv")) driver.append(k);
        else rest.append(k);
    }
    dynAppend(limits,driver);
    dynAppend(limits,rest);
    return limits;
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

    if (section == sgFlags || section == CONFIG_DP_FCT_NAME || isConstraint(section) || section==smConfig || cvConfig(section)) return "";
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
    if (isConstraint(section) || section==smConfig || cvConfig(section)) {
        if (isFunctionDefined("onProgressBars")) onProgressBars(pLoadBars,pLoadBarMain,bit+2);
        if (section==smConfig) return smApply(dpe,values[DPE_ELEMENTTYPE],attrs,sysId,reviewed);
        if (cvConfig(section)) return cvApply(dpe,values[DPE_ELEMENTTYPE],section,attrs,sysId,reviewed);
        return constraintApply(dpe,values[DPE_ELEMENTTYPE],section,attrs,sysId,reviewed);
    }
    if (section == sgFlags || section == CONFIG_DP_FCT_NAME) {
        if (isFunctionDefined("onProgressBars")) onProgressBars(pLoadBars,pLoadBarMain,bit+2);
        return sgApply(dpe,values[DPE_ELEMENTTYPE],section,attrs,sysId,reviewed);
    }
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

const int IMPORT_ORIGINAL_BATCH_SIZE = 64;

// Только эти четыре типа возвращаются через dpGet и записываются напрямую одним скаляром.
int importScalarVarType(string declared) {
    if (declared == (string)DPEL_INT) return INT_VAR;
    if (declared == (string)DPEL_FLOAT) return FLOAT_VAR;
    if (declared == (string)DPEL_BOOL) return BOOL_VAR;
    if (declared == (string)DPEL_STRING) return STRING_VAR;
    return ANYTYPE_VAR;
}

string originalWriteReason(int rc, dyn_errClass errors) {
    if (rc == 0 && !dynlen(errors)) return "";
    return "dpSetWait rc=" + (string)rc + (dynlen(errors) ? ", " + getErrorText(errors) : "");
}

string writeScalarOriginal(string address, anytype value) {
    int rc = dpSetWait(address,value);
    return originalWriteReason(rc,getLastError());
}

// Event может выполнить только часть общего запроса. Подтверждённое значение
// повторно не посылаем. Чужое изменение или неизвестный результат показываем в отчёте.
string retryOriginalAfterError(string address, anytype before, time originalTime, anytype wanted, mapping &rejected, string batchError) {
    anytype current;
    time stamp;
    int rc = dpGet(address,current,dpSubStr(address,DPSUB_SYS_DP_EL) + ":_original.._stime",stamp);
    dyn_errClass errors = getLastError();
    if (rc || dynlen(errors) || getType(current) != getType(wanted))
        return genText("Could not verify the value after a group write", "Не удалось проверить значение после групповой записи") +
               " (" + address + ", dpGet rc=" + (string)rc + ")" + (dynlen(errors) ? ". " + getErrorText(errors) : "");
    // Если Event назвал именно этот DPE, показываем отказ даже при совпадении значения.
    if (current == wanted) return mappingHasKey(rejected,address) ? (string)rejected[address] : "";
    if (current != before || stamp != originalTime)
        return genText("The value changed during the group write. Review it again.", "Значение изменилось во время групповой записи. Повторите предпросмотр.");
    // При потере ответа неизвестно, дошла ли команда до Event. Новый запрос в этом случае не посылаем.
    if (!mappinglen(rejected))
        return genText("Para returned no per-DPE acknowledgement. Review this field again. ", "Para не подтвердила результат по DPE. Повторите предпросмотр. ") + batchError;
    if (isFunctionDefined("genJobCancelled") && genJobCancelled()) return batchError;
    return writeScalarOriginal(address,wanted);
}

void flushOriginalWrites(dyn_string &addresses, dyn_anytype &values, dyn_string &groups,
                         mapping &handled, dyn_string &issues, bool report, string prefix, int sysId) {
    int count = dynlen(addresses);
    if (!count) return;
    // Буфер ещё не отправлен. Не выдаём его содержимое за записанные значения.
    bool tracked = isFunctionDefined("genJobCancelled");
    if (tracked && genJobCancelled()) return;
    dyn_anytype before;
    bool sent = false;
    string batchError;
    mapping rejected;
    bool remote = prefix != getSystemName();
    if (count > 1 && (!remote || genSystemReady(prefix,sysId))) {
        // Снимок нужен для разбора частичного отказа. Без достоверного снимка
        // используем обычную запись по одному DPE до отправки общего запроса.
        dyn_string snapshot = addresses;
        for (int i = 1; i <= count; i++)
            snapshot.append(dpSubStr(addresses[i],DPSUB_SYS_DP_EL) + ":_original.._stime");
        int rc = dpGet(snapshot,before);
        dyn_errClass errors = getLastError();
        bool complete = !rc && !dynlen(errors) && dynlen(before) == 2*count;
        for (int i = 1; complete && i <= count; i++)
            if (getType(before[i]) != getType(values[i]) || getType(before[count+i]) != TIME_VAR) complete = false;
        // Все адреса собраны с одним префиксом. После чтения перепроверяем владельца через Dist.
        if (complete && (!remote || genSystemReady(prefix,sysId))) {
            if (tracked && genJobCancelled()) return;
            sent = true;
            rc = dpSetWait(addresses,values);
            errors = getLastError();
            batchError = originalWriteReason(rc,errors);
            for (int i = 1; i <= dynlen(errors); i++) {
                string address = getErrorDpName(errors[i]);
                if (address != "" && addresses.contains(address)) rejected[address] = getErrorText(errors[i]);
            }
        }
    }
    for (int i = 1; i <= count; i++) {
        string reason = "";
        // Уже отправленный пакет разбираем до конца, одиночную запись не начинаем.
        if (!sent && tracked && genJobCancelled()) return;
        // При недоступном получателе фиксируем ошибку именно на поле, не повторяя запрос.
        if (remote && (!sent || batchError != "") && !genSystemReady(prefix,sysId)) reason = genOffline(prefix);
        else if (!sent) {
            string tag = dpSubStr(addresses[i],DPSUB_SYS_DP_EL);
            if (!dpExists(tag) || importScalarVarType((string)dpElementType(tag)) != getType(values[i]))
                reason = genText("The DPE disappeared or its type changed before writing", "Перед записью DPE исчез или изменился его тип");
            else reason = writeScalarOriginal(addresses[i],values[i]);
        } else if (batchError != "") {
            reason = retryOriginalAfterError(addresses[i],before[i],before[count+i],values[i],rejected,batchError);
        }
        if (report) handled[groups[i]] = reason;
        if (reason != "") importIssue(groups[i],reason,issues);
    }
    addresses.clear();
    values.clear();
    groups.clear();
}

// Сначала применяем функции на входах, даже если в файле они идут после выхода.
// Один общий вход нескольких формул записываем единожды. При ошибке на входе
// не подключаем зависимую формулу к прежней цепочке.
string importFunctionBranch(string tag, int sysId, mapping &functions, mapping &processed,
                            mapping &unread, mapping &skipped, mapping &handled, int depth=0) {
    string prefix=genOwner(tag), local=substr(tag,strlen(prefix));
    if (depth>64) return genText("Function chain too long","Слишком длинная цепочка функций");
    if (mappingHasKey(processed,tag)) return processed[tag];
    processed[tag]=genText("Cyclic function dependency via ","Циклическая зависимость функций через ")+local;
    string group="DPE "+local+" / "+CONFIG_DP_FCT_NAME;
    mapping values=functions[tag], attrs, distrib, catalogs, before, after;
    string why;
    if (mappingHasKey(unread,group)) why=unread[group];
    if (why=="") why=prepareImportSection(tag,values,CONFIG_DP_FCT_NAME,6,catalogs,attrs,distrib);
    if (why=="" && mappinglen(attrs)) {
        int kind=values[DPE_ELEMENTTYPE];
        why=sgPlan(tag,kind,CONFIG_DP_FCT_NAME,attrs,true,before,after,functions);
        mapping reviewed;
        if (mappingHasKey(unread,"_distBefore") && mappingHasKey(unread["_distBefore"],group)) {
            reviewed["before"]=unread["_distBefore"][group];
            if (why=="" && !sgSame(reviewed["before"],before))
                why=genText("Settings changed since preview","После предпросмотра настройки изменились");
        }
        if (why=="") {
            dyn_string args=sgSources(after);
            int live=dynlen(after["_param"]);
            for (int i=1;i<=dynlen(args);i++) {
                string name;
                why=sgSource(args[i],name);
                if (why!="") break;
                int dot=strpos(name,".");
                if (mappingHasKey(skipped,dot<0 ? name : substr(name,0,dot))) {
                    why=genText("Skipped input ","Вход пропущен ")+name;
                    break;
                }
                string original="DPE "+name+" / "+CONFIG_ORIGINAL_NAME;
                if (i>live && mappingHasKey(handled,original) && handled[original]!="") {
                    why="g"+(string)(i-live)+" · "+name+" · "+(string)handled[original];
                    break;
                }
                if (!mappingHasKey(functions,prefix+name)) continue;
                why=importFunctionBranch(prefix+name,sysId,functions,processed,unread,skipped,handled,depth+1);
                if (why!="") {why=(i<=live ? "p"+(string)i : "g"+(string)(i-live))+" · "+name+" · "+why;break;}
            }
        }
        if (why=="" && isFunctionDefined("genJobCancelled") && genJobCancelled())
            why=genText("Cancelled","Отменено");
        if (why=="") {
            // Повторно проверяем фактические входы после создания DP и записи предыдущих функций.
            if (!mappingHasKey(reviewed,"before")) reviewed["before"]=before;
            why=sgApply(tag,kind,CONFIG_DP_FCT_NAME,attrs,sysId,reviewed);
        }
    }
    processed[tag]=why;
    return why;
}

// Сначала создаём выбранные типы и точки. К настройкам допускаем только подтверждённые DP этого импорта.
dyn_string importParaSelectionRecorded(mapping &definitions, mapping &selected, mapping &points, dyn_string names,
                                      bool loadTypes, bool loadPoints, bit32 configMask, bool stopOnError, bool namedDpid,
                                      mapping &handled, mapping &unread, bool report = true,
                                      string prefix = getSystemName(), int expectedId = 0) {
    dyn_string issues, ready;
    bool tracked = isFunctionDefined("genJobStep");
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
            if (tracked && !genJobStep("DPT",i-1,mappinglen(selected),name)) return issues;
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
        if (tracked && !genJobStep("DP",i-1,dynlen(names),name)) return issues;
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
            if (tracked && genJobCancelled()) return issues;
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
    dyn_string sections = genDpeSections();
    bool local = prefix == getSystemName();
    mapping functions, functionResults;
    if (getBit(configMask,6)) functions=sgSelected(points,ready,prefix);
    // Event запоминает gN при настройке. Если файл также меняет исходные значения,
    // сначала завершаем их запись. Порядок строк в JSON тогда не влияет на gN.
    bool deferFunctions=false;
    dyn_string deferred;
    if (getBit(configMask,0)) {
        for (int j=1;j<=mappinglen(functions);j++) {
            mapping element=mappingGetValue(functions,j);
            anytype input=element[CONFIG_DP_FCT_NAME];
            if (getType(input)!=MAPPING_VAR) continue;
            mapping attrs=input;
            if (!mappingHasKey(attrs,"_global") || sgText(attrs["_global"])!="[]") {
                deferFunctions=true;
                break;
            }
        }
    }
    bool originalsOnly = configMask == (bit32)1;
    bool showProgress = isFunctionDefined("onProgressBars");
    bool trackValues=report || deferFunctions;
    dyn_string addresses, groups;
    dyn_anytype pending;
    dyn_int enabled=genImportOrder(configMask,sections), commandOrder;
    if (getBit(configMask,12)) commandOrder=genImportOrder(configMask,sections,true);
    for (int i = 1; dynlen(enabled) && i <= dynlen(ready); i++) {
        string name = ready[i];
        if (tracked && !genJobStep(genText("DP configs","Конфиги DP"),i-1,dynlen(ready),name)) return issues;
        mapping row = points[name];
        for (int j = 1; j <= mappinglen(row); j++) {
            string dpe = mappingGetKey(row, j);
            if (dpe == DP_DPTYPE || dpe == DP_NUMBER || dpe == CONFIG_COMMON_NAME) continue;
            if (tracked && j % 16 == 0 && !genJobStep(genText("DP configs","Конфиги DP"),i-1,dynlen(ready),dpe)) return issues;
            // Проверяем владельца по записи файла: ошибочный путь не должен изменить соседнюю DP.
            if (!genRelativeName(dpe) || (dpe != name && strpos(dpe, name + ".") != 0) || getType(row[dpe]) != MAPPING_VAR) {
                if (dynlen(addresses)) flushOriginalWrites(addresses,pending,groups,handled,issues,trackValues,prefix,sysId);
                if (report) handled["DPE " + dpe] = genText("Invalid data point element ", "Некорректная запись элемента DP ") + name;
                importIssue(genText("Skipped DPE ", "Пропущен DPE ") + dpe, genText("Invalid data point element ", "Некорректная запись элемента DP ") + name, issues);
                if (stopOnError) return issues;
                continue;
            }
            if (originalsOnly && !mappingHasKey(row[dpe],CONFIG_ORIGINAL_NAME)) continue;
            mapping values = row[dpe];
            if (getBit(configMask,9)) dvSelect(values,namedDpid);
            dyn_int order = enabled;
            if (dynlen(commandOrder) && mappingHasKey(values,"_cmd_conv")) order=commandOrder;
            if (getBit(configMask,5)) {
                sgSplit(values,configMask);
                order = sgOrder(order,values);
            }
            bool constraintFailed = false, addressFailed = false, commandFailed = false;
            for (int index = 1; index <= dynlen(order); index++) {
                int k = order[index];
                if (!mappingHasKey(values, sections[k]) && (k != 3 || !mappingHasKey(values, CONFIG_DISTRIB_NAME))) continue;
                string group = "DPE " + dpe + " / " + sections[k];
                string reason;
                bool blocked = mappingHasKey(unread,group);
                string declared = k == 1 && mappingHasKey(values,DPE_ELEMENTTYPE) ? (string)values[DPE_ELEMENTTYPE] : "";
                bool scalar = !blocked && declared != "" && importScalarVarType(declared) != ANYTYPE_VAR;
                if (!scalar && dynlen(addresses)) flushOriginalWrites(addresses,pending,groups,handled,issues,trackValues,prefix,sysId);
                // _address и _distrib, как и замена конфига, должны завершаться целиком.
                if (tracked && genJobCancelled()) return issues;
                if (constraintFailed && (k == 1 || sections[k]==dvConfig || sections[k]==sgFlags))
                    reason = genText("Skipped after a range or default value error","Пропущено из-за ошибки диапазона или подстановки");
                else if (addressFailed && cvConfig(sections[k]))
                    reason = genText("Skipped after an address error","Пропущено из-за ошибки адреса");
                else if (commandFailed && k == 1)
                    reason = genText("Skipped after a command conversion error","Пропущено из-за ошибки преобразования команд");
                else if (blocked) reason = unread[group];
                else if (sections[k]==CONFIG_DP_FCT_NAME) {
                    if (showProgress) onProgressBars(pLoadBars,pLoadBarMain,8);
                    if (deferFunctions) {deferred.append(dpe); continue;}
                    reason=importFunctionBranch(prefix+dpe,sysId,functions,functionResults,unread,skippedPoints,handled);
                } else if (scalar) {
                    string tag = prefix + dpe;
                    mapping attrs, distrib;
                    reason = prepareImportSection(tag,values,CONFIG_ORIGINAL_NAME,0,catalogs,attrs,distrib);
                    if (reason == "" && mappinglen(attrs)) {
                        if (showProgress) onProgressBars(pLoadBars,pLoadBarMain,2);
                        bool writeValue;
                        anytype value;
                        reason = prepareOriginalValue(attrs,(int)declared,namedDpid,skippedPoints,value,writeValue,prefix);
                        if (reason == "" && writeValue) {
                            string address = tag + ":_original.._value";
                            // При строгой загрузке следующему DPE нужен положительный ответ от Event.
                            if (tracked && genJobCancelled()) return issues;
                            if (stopOnError) {
                                // Проверка номера защищает от смены назначения. Подтверждение записи приходит от Event получателя.
                                if (!local && getSystemId(prefix) != sysId) reason = genOffline(prefix);
                                else reason = writeScalarOriginal(address,value);
                            } else {
                                if (addresses.contains(address)) flushOriginalWrites(addresses,pending,groups,handled,issues,trackValues,prefix,sysId);
                                addresses.append(address);
                                pending.append(value);
                                groups.append(group);
                                if (dynlen(addresses) >= IMPORT_ORIGINAL_BATCH_SIZE)
                                    flushOriginalWrites(addresses,pending,groups,handled,issues,trackValues,prefix,sysId);
                                continue;
                            }
                        }
                    }
                } else if (sections[k] == CONFIG_COMMON_NAME) {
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
                if (reason != "" && dynlen(addresses)) flushOriginalWrites(addresses,pending,groups,handled,issues,trackValues,prefix,sysId);
                if (report || (deferFunctions && k==1)) handled[group] = reason;
                if (reason != "") {
                    if (isConstraint(sections[k])) constraintFailed = true;
                    if (sections[k]==CONFIG_ADDRESS_NAME) addressFailed = true;
                    if (sections[k]=="_cmd_conv") commandFailed = true;
                    importIssue("DPE " + dpe + " / " + sections[k], reason, issues);
                    if (stopOnError) return issues;
                }
            }
        }
    }
    flushOriginalWrites(addresses,pending,groups,handled,issues,trackValues,prefix,sysId);
    for (int j=1;j<=dynlen(deferred);j++) {
        string dpe=deferred[j], group="DPE "+dpe+" / "+CONFIG_DP_FCT_NAME;
        if (tracked && !genJobStep(genText("DP functions","Функции DP"),j-1,dynlen(deferred),dpe)) return issues;
        string reason=importFunctionBranch(prefix+dpe,sysId,functions,functionResults,unread,skippedPoints,handled);
        if (report) handled[group]=reason;
        if (reason!="") {
            importIssue(group,reason,issues);
            if (stopOnError) return issues;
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
