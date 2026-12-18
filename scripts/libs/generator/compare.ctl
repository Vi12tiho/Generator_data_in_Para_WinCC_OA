#uses "generator/preview.ctl"

// Сравнение читает только текущее состояние. Проверки возможности записи,
// создание отсутствующих объектов и запросы приёмнику DPT здесь не нужны.
string cmpMissing() {
    return genText("Missing", "Отсутствует");
}

void cmpError(dyn_dyn_string &rows, string tag, string field, string reason, string group) {
    reviewRow(rows,"Ошибка",tag,field,"—",reason,group);
}

void cmpValue(dyn_dyn_string &rows, string tag, string field, string group, bool exists, string actual, string expected) {
    string status = !exists ? "Только JSON" : (actual == expected ? "Совпадает" : "Различие");
    reviewRow(rows,status,tag,field,exists ? actual : cmpMissing(),expected,group);
}

// Обе стороны дают дерево путей. В Dist его читаем по экземпляру указанного DPT.
// Изменения структуры не мешают сравнению доступных полей отдельных точек.
void cmpType(string prefix, string name, anytype definition, dyn_dyn_string &rows) {
    dyn_dyn_string jsonNames, paraNames;
    dyn_dyn_int jsonKinds, paraKinds;
    dyn_string refs;
    string group = "DPT " + name;
    string why = getType(definition) == MAPPING_VAR ? readImportType(name,definition,jsonNames,jsonKinds,refs) :
                 genText("Expected a DPT object", "Ожидается объект DPT");
    if (why != "") { cmpError(rows,name,"DPT",why,group); return; }
    if (importTypeExists(name,getSystemId(prefix))) {
        int rc = genReadType(prefix,name,paraNames,paraKinds);
        dyn_errClass errors = getLastError();
        if (rc != 0 || dynlen(errors)) {
            cmpError(rows,name,"DPT",prefix == getSystemName() ? genText("Cannot read DPT", "Не удалось прочитать DPT") :
                genText("Cannot read remote DPT. Dist needs an existing DP of this type.",
                        "Не удалось прочитать удалённый DPT. Для Dist нужна DP этого типа."),group);
            return;
        }
        eraseDataFromEndInDynDyn(paraNames,"");
        eraseDataFromEndInDynDyn(paraKinds,0);
    }
    mapping actual = reviewTypePaths(paraNames,paraKinds), expected = reviewTypePaths(jsonNames,jsonKinds);
    dyn_string keys = mappingKeys(expected);
    for (int i = 1; i <= mappinglen(actual); i++) {
        string path = mappingGetKey(actual,i);
        if (!mappingHasKey(expected,path)) keys.append(path);
    }
    dynSort(keys);
    for (int i = 1; i <= dynlen(keys); i++) {
        string path = keys[i];
        bool had = mappingHasKey(actual,path), has = mappingHasKey(expected,path);
        string kind = has ? expected[path] : actual[path];
        if (has) cmpValue(rows,name,"DPT " + path,group,had,had ? reviewTypeLabel(actual[path]) : "",reviewTypeLabel(kind));
        else reviewRow(rows,"Только Para",name,"DPT " + path,reviewTypeLabel(kind),cmpMissing(),group);
        int icon = strpos(kind," → ") < 0 ? (int)kind : DPEL_TYPEREF;
        rows[dynlen(rows)][7] = jsonEncode(makeMapping("elementType",icon),true);
    }
}

// Сравниваем и пустую строку, и уже занятый псевдоним. Значение из файла
// показываем независимо от того, разрешил бы менеджер его записать.
void cmpCommon(string prefix, string tag, mapping fields, int kind, bool root, bool exists, dyn_dyn_string &rows) {
    string address = prefix + tag + (root ? "." : "");
    string group = (root ? "DP " : "DPE ") + tag + " / _common";
    dyn_string keys = importCommonKeys(kind,root);
    for (int i = 1; i <= dynlen(keys); i++) {
        string key = keys[i], field = "_common." + key;
        if (!mappingHasKey(fields,key)) continue;
        string actual;
        if (exists) {
            if (key == COMMON_ALIAS) actual = dpGetAlias(address);
            else if (key == COMMON_DESCRIPTION) actual = dpGetDescription(address);
            else if (key == COMMON_UNIT) actual = dpGetUnit(address);
            else actual = dpGetFormat(address);
            dyn_errClass errors = getLastError();
            if (dynlen(errors)) { cmpError(rows,tag,field,getErrorText(errors),group); continue; }
            // При пустом описании Para может показать адрес тега. Сверяем
            // собственный текст, чтобы сохранить настоящее описание с именем системы.
            if (key == COMMON_DESCRIPTION && (actual == address || actual == prefix+tag)) {
                string own = dpGetDescription(address,-2);
                errors = getLastError();
                if (dynlen(errors)) { cmpError(rows,tag,field,getErrorText(errors),group); continue; }
                if (own == "") actual = "";
            }
        }
        if (getType(fields[key]) == ANYTYPE_VAR)
            reviewRow(rows,"Пропустить",tag,field,exists ? reviewValue(actual) : cmpMissing(),"null",group);
        else cmpValue(rows,tag,field,group,exists,reviewValue(actual),reviewValue((string)fields[key]));
    }
}

// Сравниваем перечисленные в JSON параметры. Отсутствие ключа в частичной
// выгрузке не означает удаления. Отдельно показываем явный маркер $remove.
void cmpConfig(string prefix, string tag, string section, mapping fields, int kind, bool exists, dyn_dyn_string &rows) {
    string group = "DPE " + tag + " / " + section;
    string address = prefix + tag;
    int configType = exists ? readImportConfigType(address + ":" + section + ".._type") : DPCONFIG_NONE;
    if (configType < 0) { cmpError(rows,tag,section,genText("Cannot read config type", "Не удалось прочитать тип конфига"),group); return; }
    bool present = configType != DPCONFIG_NONE;
    if (mappingHasKey(fields,"$remove")) {
        if (!isConfigRemoval(fields)) { cmpError(rows,tag,section,genText("Invalid $remove", "Ошибка в $remove"),group); return; }
        reviewRow(rows,present ? "Только Para" : "Совпадает",tag,section,
                  present ? genText("Configured, type ", "Настроен, тип ") + (string)configType : cmpMissing(),
                  "$remove: true",group);
        return;
    }
    mapping actual;
    if (present) {
        // Те же имена полей, единицы и представления значений, что при выгрузке.
        mapping elem = makeMapping(tag,makeMapping(DPE_ELEMENTTYPE,kind));
        if (section == CONFIG_ADDRESS_NAME) getAddressConfig(elem,-1,prefix);
        else if (section == CONFIG_DISTRIB_NAME) getDistribConfig(elem,-1,prefix);
        else if (section == CONFIG_ALERT_HDL_NAME) getAlertHdlConfig(elem,-1,prefix);
        else getArchiveConfig(elem,-1,prefix);
        dyn_errClass errors = getLastError();
        if (dynlen(errors) || !mappingHasKey(elem[tag],section)) {
            cmpError(rows,tag,section,genText("Cannot read config fields", "Не удалось прочитать поля конфига"),group);
            return;
        }
        actual = reviewConfigValues(section,elem[tag][section]);
    }
    mapping expected = reviewConfigValues(section,fields);
    mapping left = reviewComparableFields(section,actual), right = reviewComparableFields(section,expected);
    dyn_string keys = mappingKeys(expected);
    dynSort(keys);
    for (int i = 1; i <= dynlen(keys); i++) {
        string key = keys[i];
        bool had = mappingHasKey(actual,key);
        string a = had ? (string)actual[key] : "", b = expected[key];
        // При нормализации не теряем явно указанный ноль и отсутствующую группу.
        if (had && mappingHasKey(left,key) && mappingHasKey(right,key)) { a = left[key]; b = right[key]; }
        else if (had && !mappingHasKey(left,key) && !mappingHasKey(right,key)) b = a;
        cmpValue(rows,tag,section+(strpos(key,".") == 0 ? "" : ".")+key,group,had,a,b);
    }
}

// Область сравнения задаёт JSON. Маска применяется к пути внутри точки
// (например Settings.Speed) или ко всему тегу (NPS1_*.Speed).
dyn_dyn_string buildJsonComparison(string prefix, int sysId, mapping &types, mapping &points, dyn_string names,
                                    bool checkTypes, bool checkPoints, bit32 mask, string pattern, bool namedDpid) {
    dyn_dyn_string rows;
    if (!genSystemReady(prefix,sysId)) {
        cmpError(rows,"Para",genText("System","Система"),genOffline(prefix),"Para");
        return rows;
    }
    bool tracked = isFunctionDefined("genJobStep");
    if (checkTypes)
        for (int i = 1; i <= mappinglen(types); i++) {
            if (tracked && !genJobStep("DPT",i-1,mappinglen(types),mappingGetKey(types,i))) return rows;
            cmpType(prefix,mappingGetKey(types,i),mappingGetValue(types,i),rows);
        }

    dyn_string sections = genDpeSections();
    sections.append(CONFIG_DISTRIB_NAME);
    dyn_string addresses;
    dyn_int indices;
    mapping unread, scheduled, skipped, schemas;
    int batchSize = prefix == getSystemName() ? REVIEW_ORIGINAL_BATCH_SIZE : REVIEW_DIST_ORIGINAL_BATCH_SIZE;
    bool all = pattern == "" || pattern == "*";
    for (int i = 1; (checkPoints || mask != 0) && i <= dynlen(names); i++) {
        string name = names[i], group = "DP " + name;
        if (tracked && !genJobStep("DP",i-1,dynlen(names),name)) return rows;
        if (!genRelativeName(name) || strpos(name,".") >= 0 || !mappingHasKey(points,name) || getType(points[name]) != MAPPING_VAR) {
            cmpError(rows,name,"DP",genText("Invalid DP in JSON","Некорректная DP в JSON"),group);
            continue;
        }
        mapping point = points[name];
        bool found = dpExists(prefix + name);
        if (checkPoints) {
            if (!mappingHasKey(point,DP_DPTYPE) || getType(point[DP_DPTYPE]) != STRING_VAR || point[DP_DPTYPE] == "")
                cmpError(rows,name,"DP",genText("Missing dpType","Не указан dpType"),group);
            else cmpValue(rows,name,"DP",group,found,found ? dpTypeName(prefix + name) : "",point[DP_DPTYPE]);
        }
        if (mask == 0) continue;
        if (getBit(mask,1) && (all || patternMatch(pattern,name)) && mappingHasKey(point,CONFIG_COMMON_NAME)) {
            if (getType(point[CONFIG_COMMON_NAME]) == MAPPING_VAR)
                cmpCommon(prefix,name,point[CONFIG_COMMON_NAME],0,true,found,rows);
            else cmpError(rows,name,CONFIG_COMMON_NAME,genText("Expected a JSON object","Ожидается объект JSON"),group);
        }
        for (int j = 1; j <= mappinglen(point); j++) {
            string tag = mappingGetKey(point,j);
            if (tracked && j % 16 == 0 && !genJobStep("DP",i-1,dynlen(names),tag)) return rows;
            if (tag == DP_DPTYPE || tag == DP_NUMBER || tag == CONFIG_COMMON_NAME) continue;
            if (!all && !patternMatch(pattern,tag) &&
                !(strpos(tag,name+".") == 0 && patternMatch(pattern,substr(tag,strlen(name)+1)))) continue;
            string item = "DPE " + tag;
            if (!genRelativeName(tag) || (tag != name && strpos(tag,name + ".") != 0) || getType(point[tag]) != MAPPING_VAR) {
                cmpError(rows,tag,"DPE",genText("Invalid DPE in JSON", "Некорректный DPE в JSON"),item);
                continue;
            }
            mapping values = point[tag];
            if (getBit(mask,9)) dvSelect(values,namedDpid);
            if (getBit(mask,5)) sgSplit(values,mask);
            bool inspected = false, exists;
            int kind;
            for (int k = 1; k <= dynlen(sections); k++) {
                string section = sections[k];
                if (!getBit(mask,section == CONFIG_DISTRIB_NAME ? 2 : k-1) || !mappingHasKey(values,section)) continue;
                if (getType(values[section]) != MAPPING_VAR) {
                    cmpError(rows,tag,section,genText("Expected a JSON object","Ожидается объект JSON"),item);
                    continue;
                }
                mapping attrs = values[section];
                if (!mappinglen(attrs)) continue;
                if (!inspected) {
                    exists = found && dpExists(prefix + tag);
                    if (!mappingHasKey(values,DPE_ELEMENTTYPE) || regexpIndex("^[1-9][0-9]{0,2}$",(string)values[DPE_ELEMENTTYPE]) != 0) {
                        cmpError(rows,tag,"DPE",genText("Invalid dpElementType", "Некорректный dpElementType"),item);
                        break;
                    }
                    kind = values[DPE_ELEMENTTYPE];
                    if (exists) {
                        int actual = dpElementType(prefix + tag);
                        if (!importElementTypeMatches(prefix + tag,(string)kind,actual,section)) {
                            reviewRow(rows,"Различие",tag,DPE_ELEMENTTYPE,reviewTypeLabel((string)actual),reviewTypeLabel((string)kind),item);
                            break;
                        }
                    }
                    inspected = true;
                }
                if (k == 1) {
                    // Пустые контейнеры и служебные атрибуты _original не задают значение.
                    if (!mappingHasKey(attrs,ORIG_VALUE) && !mappingHasKey(attrs,"_value")) continue;
                    string op = item + " / _original";
                    if (reviewOriginal(tag,attrs,kind,kind,exists,namedDpid,scheduled,skipped,schemas,op,rows,unread,prefix,true)) {
                        addresses.append(prefix + tag + ":_original.._value");
                        indices.append(dynlen(rows));
                        if (dynlen(addresses) >= batchSize) flushReviewOriginals(addresses,indices,rows,unread);
                    } else if (rows[dynlen(rows)][1] == "Пропустить") {
                        string key = mappingHasKey(attrs,ORIG_VALUE) ? ORIG_VALUE : "_value";
                        rows[dynlen(rows)][5] = reviewValue(attrs[key]);
                    }
                } else if (k == 2) cmpCommon(prefix,tag,attrs,kind,false,exists,rows);
                else if (k == 6 || k == 7) reviewSignal(prefix,tag,kind,section,attrs,exists,item+" / "+section,rows,unread,true);
                else if (isConstraint(section) || section==smConfig || cvConfig(section)) {
                    mapping pendingPV;
                    if (section==dvConfig && getBit(mask,7) && mappingHasKey(values,CONFIG_PV_RANGE_NAME) &&
                        getType(values[CONFIG_PV_RANGE_NAME])==MAPPING_VAR) pendingPV=values[CONFIG_PV_RANGE_NAME];
                    reviewConstraint(prefix,tag,kind,section,attrs,exists,item+" / "+section,rows,unread,true,false,pendingPV);
                }
                else cmpConfig(prefix,tag,section,attrs,kind,exists,rows);
            }
        }
    }
    flushReviewOriginals(addresses,indices,rows,unread);
    if (!genSystemReady(prefix,sysId)) {
        rows.clear();
        cmpError(rows,"Para",genText("System","Система"),genOffline(prefix),"Para");
    }
    return rows;
}
