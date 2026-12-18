#uses "generator/locale.ctl"
#uses "generator/import.ctl"

// Шестой столбец связывает строку с ответом обработчика. Седьмой содержит необязательные данные дерева.
// Поле action используется как внутренний код в дереве и отчёте, его подпись выбирает панель.
void reviewRow(dyn_dyn_string &rows, string action, string tag, string field, string before, string after, string group) {
    rows.append(makeDynString(action, tag, field, before, after, group));
}

// Коды действий хранятся одинаково в обеих локалях.
bool reviewHasErrors(dyn_dyn_string &rows) {
    for (int i = 1; i <= dynlen(rows); i++)
        if (rows[i][1] == "Ошибка") return true;
    return false;
}

string reviewValue(anytype value) {
    if (getType(value) == TIME_VAR) return formatTimeUTC("ISO", (time)value);
    if (getType(value) == BLOB_VAR) return "0x" + (string)value;
    if (getType(value) == FLOAT_VAR) {
        string number;
        sprintf(number,"%.17g",(float)value);
        return number;
    }
    if (getType(value) == ANYTYPE_VAR) return "null";
    if (getType(value) == STRING_VAR) {
        string str = value;
        if (str == "" || strpos(str,"\"") >= 0) {
            string encoded = jsonEncode(makeDynString(str),true);
            return substr(encoded,1,strlen(encoded)-2);
        }
        return str;
    }
    if (getType(value) == LANGSTRING_VAR) {
        dyn_string translations = value;
        return jsonEncode(translations,true);
    }
    if (importTypeArray(getType(value)))
        return jsonEncode((dyn_anytype)value);
    return (string)value;
}

mapping reviewConfigValues(string section, mapping attrs) {
    mapping texts;
    for (int i = 1; i <= mappinglen(attrs); i++) {
        string key = mappingGetKey(attrs,i);
        anytype value = attrs[key];
        // Для _active обработчики адреса и сигнализации читают bool, а выгрузка может вернуть 0 или 1.
        if ((section == CONFIG_ADDRESS_NAME || section == CONFIG_ALERT_HDL_NAME) && key == ADDRESS_ACTIVE &&
            (getType(value) == INT_VAR || getType(value) == UINT_VAR || getType(value) == LONG_VAR || getType(value) == ULONG_VAR) &&
            (value == 0 || value == 1))
            texts[key] = reviewValue((bool)value);
        else texts[key] = reviewValue(value);
    }
    return texts;
}

// Excel может опустить системные значения по умолчанию. Сравниваем только
// известные эквиваленты. Произвольные отсутствующие поля остаются различиями.
mapping reviewComparableFields(string section, mapping &fields) {
    mapping result;
    for (int i = 1; i <= mappinglen(fields); i++) {
        string key = mappingGetKey(fields,i);
        string value = fields[key];
        if (section == CONFIG_ARCHIVE_NAME && value == "0" &&
            regexpIndex("^[.][1-9][0-9]*[.]_std_(type|time|tol)$",key) == 0) continue;
        if (section == CONFIG_ALERT_HDL_NAME) {
            if ((key == "_min_prio" && value == "0") || (key == "_panel" && value == "\"\"")) continue;
            if (key == "_help" || regexpIndex("^([.][1-9][0-9]*[.])?_(went_)?text[01]?$",key) == 0) {
                // Убираем только добавленные в конце пустые языки. Позиции переводов значимы.
                while (strlen(value) > 4 && substr(value,strlen(value)-4) == ",\"\"]")
                    value = substr(value,0,strlen(value)-4) + "]";
            }
            if ((key == "_panel_param" || key == "_help") && (value == "[\"\"]" || value == "[]")) continue;
        }
        result[key] = value;
    }
    return result;
}

// Упорядочиваем атрибуты для чтения и повторной сверки независимо от порядка ключей JSON.
string reviewConfig(mapping texts) {
    dyn_string keys = mappingKeys(texts), lines;
    dynSort(keys);
    for (int i = 1; i <= dynlen(keys); i++)
        lines.append(keys[i] + " = " + (string)texts[keys[i]]);
    return strjoin(lines, "\n");
}

// Пустые ячейки слева в дереве DPT повторяют путь из предыдущей строки.
string reviewTypeLabel(string kind) {
    int ref = strpos(kind," → ");
    if (ref >= 0) return genText("Reference to DPT ", "Ссылка на DPT ") + substr(kind,ref+strlen(" → "));
    const mapping labels = makeMapping(DPEL_STRUCT,"STRUCT",DPEL_BOOL,"BOOL",DPEL_INT,"INT",DPEL_UINT,"UINT",
        DPEL_LONG,"LONG",DPEL_ULONG,"ULONG",DPEL_FLOAT,"FLOAT",DPEL_CHAR,"CHAR",DPEL_STRING,"STRING",
        DPEL_LANGSTRING,"LANGSTRING",DPEL_TIME,"TIME",DPEL_BIT32,"BIT32",DPEL_BIT64,"BIT64",
        DPEL_BLOB,"BLOB",DPEL_DPID,"DPID");
    return mappingHasKey(labels,(int)kind) ? (string)labels[(int)kind] + " (" + kind + ")" : genText("DPE type ", "Тип DPE ") + kind;
}

// При создании DP проверяем путь по будущему дереву, в том числе внутри ссылочного DPT.
string reviewElementKind(string typeName, string path, mapping &schemas, string prefix = getSystemName()) {
    if (!mappingHasKey(schemas,typeName)) {
        dyn_dyn_string names; dyn_dyn_int types;
        int rc = genReadType(prefix,typeName,names,types);
        dyn_errClass errors = getLastError();
        if (rc != 0 || dynlen(errors)) return "";
        eraseDataFromEndInDynDyn(names,"");
        eraseDataFromEndInDynDyn(types,0);
        schemas[typeName] = reviewTypePaths(names,types);
    }
    mapping paths = schemas[typeName];
    if (mappingHasKey(paths,path)) return paths[path];
    for (int i = 1; i <= mappinglen(paths); i++) {
        string base = mappingGetKey(paths,i), kind = paths[base];
        int ref = strpos(kind," → ");
        if (ref >= 0 && base != "." && strpos(path,base + ".") == 0)
            return reviewElementKind(substr(kind,ref+strlen(" → ")),substr(path,strlen(base)),schemas,prefix);
    }
    return "";
}

string reviewType(string name, mapping &definitions, mapping &selected, mapping &states, mapping &visiting,
                  mapping &schemas, dyn_dyn_string &rows, string prefix = getSystemName()) {
    if (mappingHasKey(states, name)) return states[name];
    if (mappingHasKey(visiting, name)) return genText("Circular DPT reference to ", "Циклическая ссылка на DPT ") + name;
    visiting[name] = true;
    dyn_dyn_string elems, oldElems;
    dyn_dyn_int types, oldTypes;
    dyn_string refs;
    string reason;
    if (!mappingHasKey(definitions, name) || getType(definitions[name]) != MAPPING_VAR)
        reason = genText("Missing DPT definition for ", "Отсутствует определение DPT ") + name;
    else reason = readImportType(name, definitions[name], elems, types, refs);
    for (int i = 1; reason == "" && i <= dynlen(refs); i++) {
        string ref = refs[i];
        if (mappingHasKey(selected, ref) || !importTypeExists(ref,getSystemId(prefix)) || mappingHasKey(states, ref)) {
            string problem = reviewType(ref, definitions, selected, states, visiting, schemas, rows, prefix);
            if (problem != "") reason = genText("Reference to ", "Ссылка на ") + ref + ": " + problem;
        }
    }
    bool exists = importTypeExists(name,getSystemId(prefix));
    if (reason == "" && prefix != getSystemName()) {
        reason = genRemoteTypeCheck(prefix,name,elems,types);
        if (reason == "") { oldElems = elems; oldTypes = types; }
    } else if (reason == "" && exists) {
        int rc = dpTypeGet(name, oldElems, oldTypes, false);
        dyn_errClass errors = getLastError();
        if (rc != 0 || dynlen(errors)) reason = genText("Could not read DPT ", "Не удалось прочитать DPT ") + name;
        else {
            eraseDataFromEndInDynDyn(oldElems, "");
            eraseDataFromEndInDynDyn(oldTypes, 0);
        }
    }
    string group = "DPT " + name;
    if (reason != "") reviewRow(rows, "Ошибка", name, "DPT", exists ? genText("Exists", "Существует") : genText("Missing", "Отсутствует"), reason, group);
    else {
        mapping prev = reviewTypePaths(oldElems, oldTypes), next = reviewTypePaths(elems, types);
        schemas[name] = next;
        int count = dynlen(rows);
        if (!exists) reviewRow(rows, "Создать", name, "DPT", genText("Missing", "Отсутствует"), genText("Create type", "Создать тип"), group);
        dyn_string keys = mappingKeys(next);
        for (int j = 1; j <= mappinglen(prev); j++) {
            string path = mappingGetKey(prev,j);
            if (!mappingHasKey(next,path)) keys.append(path);
        }
        dynSort(keys);
        for (int j = 1; j <= dynlen(keys); j++) {
            string path = keys[j];
            bool had = mappingHasKey(prev,path), has = mappingHasKey(next,path);
            if (had && has && prev[path] == next[path]) continue;
            reviewRow(rows, !has ? "Удалить элемент DPT" : (had ? "Изменить" : "Создать"), name,
                      "DPT " + path, had ? reviewTypeLabel(prev[path]) : genText("No element", "Нет элемента"),
                      has ? reviewTypeLabel(next[path]) : genText("Element missing from instances of this type", "Нет элемента у экземпляров типа"), group);
            string kind = has ? next[path] : prev[path];
            int elementType = strpos(kind," → ") >= 0 ? DPEL_TYPEREF : (int)kind;
            rows[dynlen(rows)][7] = jsonEncode(makeMapping("elementType",elementType),true);
        }
        if (count == dynlen(rows))
            reviewRow(rows, oldElems == elems && oldTypes == types ? "Совпадает" : "Изменить", name, "DPT",
                      genText("Type structure", "Структура типа"), oldElems == elems && oldTypes == types ? genText("Unchanged", "Без изменений") : genText("Reorder elements", "Изменить порядок элементов"), group);
    }
    visiting.remove(name);
    states[name] = reason;
    return reason;
}

// Будущие входы берём только из успешно проверенных DPT и DP. Строка
// dpElementType из файла сама по себе не подтверждает существование входа.
mapping reviewFunctionInputs(string prefix, mapping &functions, mapping &scheduled, mapping &states,
                             mapping &schemas, mapping &skipped) {
    mapping future;
    if (!mappinglen(scheduled) && !mappinglen(states) && !mappinglen(skipped)) return future;
    for (int i=1;i<=mappinglen(functions);i++) {
        string tag=mappingGetKey(functions,i);
        if (getType(functions[tag][CONFIG_DP_FCT_NAME])!=MAPPING_VAR) continue;
        mapping attrs=functions[tag][CONFIG_DP_FCT_NAME];
        dyn_string args=sgSources(attrs);
        for (int n=1;n<=dynlen(args);n++) {
            string local;
            if (sgSource(args[n],local)!="") continue;
            string input=prefix+local;
            if (mappingHasKey(future,input)) continue;
            int pos=strpos(local,".");
            string dp=pos<0 ? local : substr(local,0,pos);
            if (mappingHasKey(skipped,dp)) {future[input]=0;continue;}
            string typeName;
            bool created=mappingHasKey(scheduled,dp);
            if (created) typeName=scheduled[dp];
            else if (mappinglen(states) && dpExists(prefix+dp)) typeName=dpTypeName(prefix+dp);
            else continue;
            if (!created && !mappingHasKey(states,typeName)) continue;
            if (mappingHasKey(states,typeName) && states[typeName]!="") {future[input]=0;continue;}
            string kind=reviewElementKind(typeName,pos<0 ? "." : substr(local,pos),schemas,prefix);
            if (kind=="" || strpos(kind," → ")>=0) future[input]=0;
            else if (created || !dpExists(input) || dpElementType(input)!=(int)kind) future[input]=(int)kind;
        }
    }
    return future;
}

// В отчёте показываем каждое поле, но подтверждаем их как одну операцию над конфигом.
void reviewSignal(string prefix, string tag, int kind, string section, mapping attrs, bool exists,
                  string group, dyn_dyn_string &rows, mapping &unread, bool compare = false,
                  mapping functions=makeMapping(), mapping future=makeMapping()) {
    mapping before, after;
    string why = sgPlan(prefix+tag,kind,section,attrs,exists,before,after,functions,future);
    string cfg = section == sgFlags ? CONFIG_ORIGINAL_NAME : section;
    if (why != "") {
        unread[group] = why;
        reviewRow(rows,"Ошибка",tag,cfg,"—",why,group);
        return;
    }
    if (!compare && exists) {
        if (!mappingHasKey(unread,"_distBefore")) unread["_distBefore"] = makeMapping();
        unread["_distBefore"][group] = before;
    }
    dyn_string keys = section == sgFlags ? sgSwitches : sgFunctionFields;
    if (section==CONFIG_DP_FCT_NAME && (mappingHasKey(after,"_stat_type") || mappingHasKey(before,"_stat_type")))
        dynAppend(keys,statKeys());
    for (int i=1; i<=dynlen(keys); i++) {
        string key = keys[i];
        bool has = mappingHasKey(before,key);
        if (!mappingHasKey(after,key)) {
            if (section==CONFIG_DP_FCT_NAME && has) reviewRow(rows,compare ? "Различие" : "Удалить",tag,cfg+"."+key,sgText(before[key]),"—",group);
            continue;
        }
        string old = has ? sgText(before[key]) : "—", next = sgText(after[key]);
        string action = !has ? (compare ? "Только JSON" : "Создать") : (old == next ? "Совпадает" : (compare ? "Различие" : "Изменить"));
        reviewRow(rows,action,tag,cfg+"."+key,old,next,group);
        // Подтверждение параметров статистики не означает, что Event уже выдал новый результат.
        if (!compare && key=="_fct" && mappingHasKey(after,"_stat_type") && dynlen(after["_global"]) && !sgSame(before,after))
            rows[dynlen(rows)][7]=jsonEncode(makeMapping("statGlobals",true));
    }
}

void reviewConstraintFields(string tag, int kind, string cfg, mapping attrs, mapping before, mapping after,
                            string group, dyn_dyn_string &rows, bool compare, bool readBack, int stepNo=0, string driverMeta="") {
    dyn_string keys = mappingKeys(after);
    for (int i=1;i<=mappinglen(before);i++) {
        string key=mappingGetKey(before,i);
        if (!mappingHasKey(after,key)) keys.append(key);
    }
    dynSort(keys);
    for (int i=1;i<=dynlen(keys);i++) {
        string key = keys[i];
        bool has = mappingHasKey(before,key), keep = mappingHasKey(after,key);
        string old = has ? vrText(before[key]) : "—", next = keep ? vrText(after[key]) : "—";
        if (cfg==dvConfig && key=="_value" && kind==DPEL_STRING) {
            if (has) old=reviewValue(before[key]);
            if (keep) next=reviewValue(after[key]);
        }
        // При создании конфига предпросмотр включает и значения по умолчанию.
        // Для подтверждения записи повторно читаем их даже при неполном JSON.
        if (!readBack && has && keep && old == next && !mappingHasKey(attrs,key)) continue;
        string action = !has ? (compare ? "Только JSON" : "Создать") :
            (keep && old==next ? "Совпадает" : (compare ? "Различие" : "Изменить"));
        if (!keep && stepNo) action=compare ? "Только Para" : "Удалить";
        string field=stepNo ? cfg+"."+(string)stepNo+"."+key : vrName(cfg,key);
        reviewRow(rows,action,tag,field,old,next,group);
        if (driverMeta!="") rows[dynlen(rows)][7]=driverMeta;
    }
}

// В отчёте показываем только затронутые уровни, включая смену набора полей при смене режима.
void reviewConstraint(string prefix, string tag, int kind, string cfg, mapping attrs, bool exists,
                      string group, dyn_dyn_string &rows, mapping &unread, bool compare = false, bool readBack = false,
                      mapping pendingPV = makeMapping(), int pendingDriver = 0) {
    mapping before, after;
    int driver;
    string why;
    if (cfg==smConfig) why=smPlan(prefix+tag,kind,attrs,exists,before,after,driver);
    else if (cvConfig(cfg)) {
        why=cvPlan(prefix+tag,kind,cfg,attrs,exists,before,after,driver);
        if (why=="" && exists && !readBack && pendingDriver>0 && pendingDriver!=driver)
            why=genText("Driver assignment will change. Import the address first, then preview the conversion again",
                        "Меняется назначение драйвера. Сначала загрузите адрес, затем повторите предпросмотр преобразования");
    }
    else why = constraintPlan(prefix+tag,kind,cfg,attrs,exists,before,after,pendingPV);
    if (why != "") {
        unread[group] = why;
        reviewRow(rows,"Ошибка",tag,cfg,"—",why,group);
        return;
    }
    if (cfg==dvConfig && kind==DPEL_DPID && !mappinglen(after)) {
        reviewRow(rows,"Пропустить",tag,cfg,"—",genText("No local DPID default. To create it, transfer the target by name",
            "Местной подстановки DPID нет. Для создания перенесите цель по имени"),group);
        return;
    }
    if (!compare && exists) {
        if (!mappingHasKey(unread,"_distBefore")) unread["_distBefore"] = makeMapping();
        unread["_distBefore"][group] = before;
        if (cfg==smConfig || cvConfig(cfg)) unread["_distBefore"][group]["driver"]=driver;
    }
    if (!cvConfig(cfg)) {
        reviewConstraintFields(tag,kind,cfg,attrs,before,after,group,rows,compare,readBack);
        return;
    }
    // В снимке остаётся вся цепочка. В дереве шаги идут по порядку, поля внутри шага — по имени.
    // Номер драйвера входит в повторную проверку и в контрольную сумму части даже при равных шкалах.
    dyn_anytype previous, steps=after["steps"];
    if (mappingHasKey(before,"steps")) previous=before["steps"];
    string driverMeta=exists ? jsonEncode(makeMapping("driver",driver),true) : "";
    for (int i=1; i<=dynlen(previous) || i<=dynlen(steps); i++) {
        mapping oldStep, newStep;
        if (i<=dynlen(previous)) oldStep=previous[i];
        if (i<=dynlen(steps)) newStep=steps[i];
        reviewConstraintFields(tag,kind,cfg,newStep,oldStep,newStep,group,rows,compare,readBack,i,driverMeta);
    }
}

void reviewCommon(string tag, mapping attrs, int kind, bool root, bool exists, string group,
                  dyn_dyn_string &rows, mapping &unread, mapping &requestedAliases, string prefix = getSystemName()) {
    dyn_string keys = importCommonKeys(kind,root);
    string address = prefix + tag + (root ? "." : "");
    for (int i = 1; i <= dynlen(keys); i++) {
        string key = keys[i], next = importCommonValue(attrs,key);
        if (next == "") continue;
        string field = "_common." + key, operation = group + "." + key;
        string before;
        if (exists) {
            if (key == COMMON_ALIAS) before = dpGetAlias(address);
            else if (key == COMMON_DESCRIPTION) before = dpGetDescription(address);
            else if (key == COMMON_UNIT) before = dpGetUnit(address);
            else before = dpGetFormat(address);
            dyn_errClass errors = getLastError();
            if (dynlen(errors)) {
                unread[operation] = genText("Read error for ", "Ошибка чтения ") + address + " / " + key + ": " + getErrorText(errors);
                reviewRow(rows,"Ошибка",tag,field,genText("Not read", "Не прочитано"),unread[operation],operation);
                continue;
            }
        }
        string prior = exists ? reviewValue(before) : genText("No element", "Нет элемента");
        if (key == COMMON_ALIAS && before != next) {
            string target = commonAliasTarget(address);
            string aliasKey = substr(target,0,strpos(target,":")+1) + next;
            string reason = commonAliasConflict(target,next);
            // Свободный псевдоним получает первый выбранный элемент в порядке записи.
            if (reason == "" && mappingHasKey(requestedAliases,aliasKey) && requestedAliases[aliasKey] != target)
                reason = genText("Alias «", "Псевдоним «") + next + genText("» was already requested for ", "» уже запрошен для ") + (string)requestedAliases[aliasKey] + genText(" in this import", " в этой загрузке");
            if (reason != "") {
                unread[operation] = reason;
                reviewRow(rows,"Ошибка",tag,field,prior,reason,operation);
                continue;
            }
            requestedAliases[aliasKey] = target;
        }
        reviewRow(rows, !exists ? "Создать" : (before == next ? "Совпадает" : "Изменить"),tag,field,prior,reviewValue(next),operation);
    }
}

const int REVIEW_ORIGINAL_BATCH_SIZE = 64;
const int REVIEW_DIST_ORIGINAL_BATCH_SIZE = 256;

// Читаем простые значения одной системы пачкой. Индексы сохраняют порядок строк
// предпросмотра. Если общий запрос не удался, выясняем результат каждого чтения.
void flushReviewOriginals(dyn_string &addresses, dyn_int &indices, dyn_dyn_string &rows, mapping &unread) {
    int count = dynlen(addresses);
    if (!count) return;
    dyn_anytype values;
    int rc = dpGet(addresses,values);
    dyn_errClass errors = getLastError();
    bool complete = rc == 0 && !dynlen(errors) && dynlen(values) == count;
    if (!complete && count > REVIEW_ORIGINAL_BATCH_SIZE) {
        // При отказе одного DPE читаем соседние блоки целиком. По одному проверяем только проблемный блок.
        dyn_string subset;
        dyn_int positions;
        for (int i = 1; i <= count; i++) {
            subset.append(addresses[i]);
            positions.append(indices[i]);
            if (dynlen(subset) == REVIEW_ORIGINAL_BATCH_SIZE || i == count) flushReviewOriginals(subset,positions,rows,unread);
        }
        addresses.clear();
        indices.clear();
        return;
    }
    for (int i = 1; i <= count; i++) {
        int row = indices[i];
        anytype previous;
        if (complete) previous = values[i];
        if (!complete || getType(previous) == ANYTYPE_VAR) {
            rc = dpGet(addresses[i],previous);
            errors = getLastError();
            if (rc != 0 || dynlen(errors)) {
                string reason = genText("Could not read ", "Не удалось прочитать ") + addresses[i] + " " + getErrorText(errors);
                rows[row][1] = "Ошибка";
                rows[row][4] = genText("Not read", "Не прочитано");
                rows[row][5] = reason;
                unread[rows[row][6]] = reason;
                continue;
            }
        }
        string before = reviewValue(previous);
        rows[row][4] = before;
        if (before == rows[row][5]) rows[row][1] = "Совпадает";
    }
    addresses.clear();
    indices.clear();
}

// При одиночном вызове строка сразу готова. Для общего предпросмотра true означает,
// что значение «Было» в добавленной строке нужно дочитать общим запросом.
bool reviewOriginal(string dpe, mapping attrs, int kind, int priorKind, bool exists, bool namedDpid, mapping &scheduled,
                    mapping &skipped, mapping &schemas, string group, dyn_dyn_string &rows, mapping &unread,
                    string prefix = getSystemName(), bool batch = false) {
    anytype next, previous;
    bool writeValue;
    string reason = prepareOriginalValue(attrs, kind, namedDpid, skipped, next, writeValue, prefix);
    // Цель DPID может появиться позже в этом же импорте, после создания всех DP.
    if (kind == DPEL_DPID && namedDpid && reason != "") {
        string raw = mappingHasKey(attrs, ORIG_VALUE) ? (string)attrs[ORIG_VALUE] : (string)attrs["_value"];
        string local = strpos(raw,prefix) == 0 ? substr(raw,strlen(prefix)) : raw;
        int cut = strpos(local,".");
        string dp = cut < 0 ? local : substr(local,0,cut);
        if (strpos(reason, missingDpidTarget(raw)) == 0 && strpos(local,":") < 0 && mappingHasKey(scheduled,dp) &&
            (cut < 0 || reviewElementKind(scheduled[dp],substr(local,cut),schemas,prefix) != "")) {
            reason = ""; next = prefix + local; writeValue = true;
        }
    }
    if (batch && exists && kind == priorKind && reason == "" && writeValue &&
        (kind == DPEL_INT || kind == DPEL_FLOAT || kind == DPEL_BOOL || kind == DPEL_STRING)) {
        reviewRow(rows,"Изменить",dpe,"_original.value","",reviewValue(next),group);
        return true;
    }
    string before = genText("No element", "Нет элемента");
    bool skipValue = reason == "" && !writeValue;
    // У контейнера нет собственного Original value. Попытка чтения скрыла бы причину ошибки ввода.
    if (exists && (priorKind == DPEL_STRUCT || priorKind == DPEL_TYPEREF)) {
        before = genText("No value on this node", "Нет собственного значения");
    } else if (exists) {
        string attr = prefix + dpe + ":_original.._value";
        int rc;
        if (priorKind == DPEL_BLOB) { blob bytes; rc = dpGet(attr,bytes); previous = bytes; }
        else if (priorKind == DPEL_DPID) { string ref; rc = dpGet(attr,ref); previous = ref; }
        else if (priorKind == DPEL_LANGSTRING) { dyn_string translations; rc = dpGet(attr,translations); previous = translations; }
        else if (priorKind == DPEL_BIT32 || priorKind == DPEL_BIT64) { ulong bits; rc = dpGet(attr,bits); previous = bits; }
        else rc = dpGet(attr,previous);
        dyn_errClass errors = getLastError();
        if (rc != 0 || dynlen(errors)) {
            before = genText("Not read", "Не прочитано");
            // Для пропуска чтение нужно только для колонки «Было». Ошибка чтения блокирует запрошенную запись.
            if (!skipValue) {
                reason = genText("Could not read ", "Не удалось прочитать ") + attr + " " + getErrorText(errors);
                unread[group] = reason;
            }
        } else {
            before = reviewValue(previous);
        }
    }
    if (reason != "") reviewRow(rows,"Ошибка",dpe,"_original.value",before,reason,group);
    else if (!writeValue) reviewRow(rows,"Пропустить",dpe,"_original.value",before,genText("Keep current value", "Сохранить текущее значение"),group);
    else {
        string after = reviewValue(next);
        reviewRow(rows, !exists ? "Создать" : (before == after ? "Совпадает" : "Изменить"),dpe,"_original.value",before,after,group);
    }
    return false;
}

// Адрес и назначение драйвера показываем двумя строками одной операции.
void reviewDistAddress(string tag, string prefix, bool exists, mapping attrs, mapping distrib,
                       string group, dyn_dyn_string &rows, mapping &unread) {
    mapping before, after;
    string reason = distAddressPlan(prefix+tag,exists,attrs,distrib,before,after);
    if (reason != "") {
        unread[group] = reason;
        reviewRow(rows,"Ошибка",tag,CONFIG_ADDRESS_NAME,"—",reason,group);
        return;
    }
    if (!distPairEqual(before,after)) {
        if (!mappingHasKey(unread,"_distBefore")) unread["_distBefore"] = makeMapping();
        unread["_distBefore"][group] = before;
    }
    dyn_string names = makeDynString(CONFIG_DISTRIB_NAME,CONFIG_ADDRESS_NAME);
    string missing = genText("Missing","Отсутствует");
    for (int i=1; i<=2; i++) {
        string section = names[i];
        mapping oldFields = reviewConfigValues(section,before[section]), newFields = reviewConfigValues(section,after[section]);
        string action = distAddressEqual(oldFields,newFields) ? "Совпадает" : (!mappinglen(oldFields) ? "Создать" :
                        (mappinglen(newFields) ? "Изменить" : "Удалить конфиг"));
        reviewRow(rows,action,tag,section,mappinglen(oldFields) ? reviewConfig(oldFields) : missing,
                  mappinglen(newFields) ? reviewConfig(newFields) : missing,group);
        rows[dynlen(rows)][7] = jsonEncode(makeMapping("before",oldFields,"after",newFields,"dist",true),true);
    }
}

void reviewComplex(string dpe, int kind, string section, mapping attrs, bool exists, bool removal,
                   string group, dyn_dyn_string &rows, mapping &unread, string prefix = getSystemName()) {
    string address = prefix + dpe;
    if (prefix != getSystemName() && (section == CONFIG_ALERT_HDL_NAME || section == CONFIG_ARCHIVE_NAME)) {
        mapping previous, next, changes;
        string reason = distPlan(address,kind,section,attrs,exists,previous,next,changes);
        string missing = genText("Missing", "Отсутствует");
        mapping oldFields = reviewConfigValues(section,previous), newFields = reviewConfigValues(section,next);
        string oldValue = mappinglen(previous) ? reviewConfig(oldFields) : missing;
        if (reason != "") {
            unread[group] = reason;
            reviewRow(rows,"Ошибка",dpe,section,mappinglen(previous) ? oldValue : "—",reason,group);
            return;
        }
        // Помимо ошибок чтения передаём снимок для защиты от изменения во время длинной загрузки.
        if (mappinglen(changes)) {
            if (!mappingHasKey(unread,"_distBefore")) unread["_distBefore"] = makeMapping();
            unread["_distBefore"][group] = previous;
        }
        string action = !mappinglen(changes) ? "Совпадает" :
                         (removal ? "Удалить конфиг" : (mappinglen(previous) ? "Изменить" : "Создать"));
        reviewRow(rows,action,dpe,section,oldValue,removal ? missing : reviewConfig(newFields),group);
        rows[dynlen(rows)][7] = jsonEncode(makeMapping("before",oldFields,"after",newFields,"dist",true),true);
        return;
    }
    int current = exists ? readImportConfigType(address + ":" + section + ".._type") : DPCONFIG_NONE;
    if (current < 0) {
        unread[group] = genText("Could not read the type of ", "Не удалось прочитать тип ") + section;
        reviewRow(rows,"Ошибка",dpe,section,genText("Not read", "Не прочитано"),unread[group],group);
        return;
    }
    bool present = current != DPCONFIG_NONE;
    string before = present ? genText("Configured, type ", "Настроен, тип ") + (string)current : genText("Missing", "Отсутствует");
    mapping oldText, newText;
    if (removal) {
        if (present && section == CONFIG_ALERT_HDL_NAME) {
            string reason = importAlarmChangeBlock(address);
            if (reason != "") {
                unread[group] = reason;
                reviewRow(rows,"Ошибка",dpe,section,before,reason,group);
                return;
            }
        }
        reviewRow(rows,present ? "Удалить конфиг" : "Совпадает",dpe,section,before,genText("Missing", "Отсутствует"),group);
        return;
    }
    if (present) {
        mapping elem = makeMapping(address, makeMapping(DPE_ELEMENTTYPE,kind));
        if (section == CONFIG_ADDRESS_NAME) getAddressConfig(elem);
        else if (section == CONFIG_DISTRIB_NAME) getDistribConfig(elem);
        else if (section == CONFIG_ALERT_HDL_NAME) getAlertHdlConfig(elem);
        else getArchiveConfig(elem);
        if (!mappingHasKey(elem[address],section)) {
            unread[group] = genText("Could not read attributes of ", "Не удалось прочитать атрибуты ") + section;
            reviewRow(rows,"Ошибка",dpe,section,before,unread[group],group);
            return;
        }
        oldText = reviewConfigValues(section,elem[address][section]);
        before = reviewConfig(oldText);
    }
    newText = reviewConfigValues(section,attrs);
    string after = reviewConfig(newText);
    bool same = present && before == after;
    if (present && !same && (section == CONFIG_ALERT_HDL_NAME || section == CONFIG_ARCHIVE_NAME)) {
        mapping oldFields = reviewComparableFields(section,oldText);
        mapping newFields = reviewComparableFields(section,newText);
        same = mappinglen(oldFields) == mappinglen(newFields);
        for (int i = 1; same && i <= mappinglen(oldFields); i++) {
            string key = mappingGetKey(oldFields,i);
            same = mappingHasKey(newFields,key) && oldFields[key] == newFields[key];
        }
        // При совпадении запись не планируется. Показываем действительные значения Para.
        if (same) { after = before; newText = oldText; }
    }
    if (!same && present && section == CONFIG_ALERT_HDL_NAME) {
        string reason = importAlarmChangeBlock(address);
        if (reason != "") {
            unread[group] = reason;
            reviewRow(rows,"Ошибка",dpe,section,before,reason,group);
            return;
        }
    }
    reviewRow(rows,same ? "Совпадает" : (present ? "Пересоздать конфиг" : "Создать"),
              dpe,section,before,after,group);
    // Атрибуты передаются независимо. Переводы строк внутри значения не разделяют поля.
    rows[dynlen(rows)][7] = jsonEncode(makeMapping("before",oldText,"after",newText),true);
}

dyn_dyn_string buildImportReview(mapping &defs, mapping &selected, mapping &points, dyn_string names,
                                 bool loadTypes, bool loadPoints, bit32 mask, bool namedDpid, mapping &unread,
                                 string prefix = getSystemName(), int expectedId = 0, bool readBack = false) {
    dyn_dyn_string rows;
    bool tracked = isFunctionDefined("genJobStep");
    mapping states, visiting, schemas, scheduled, skipped, catalogs, requestedAliases;
    dyn_string ready;
    unread.clear();
    if (!genSystemReady(prefix,expectedId)) {
        reviewRow(rows,"Ошибка","Para",genText("Target system","Система назначения"),"—",genOffline(prefix),"Para");
        return rows;
    }
    if (loadTypes) {
        if (!mappinglen(selected))
            reviewRow(rows,"Ошибка","DPT",genText("Type selection", "Выбор типов"),"—",genText("The selection contains no type definitions", "В выбранных данных нет определений типов"),genText("DPT import", "Загрузка DPT"));
        for (int i = 1; i <= mappinglen(selected); i++) {
            if (tracked && !genJobStep("DPT",i-1,mappinglen(selected),mappingGetKey(selected,i))) return rows;
            reviewType(mappingGetKey(selected,i),defs,selected,states,visiting,schemas,rows,prefix);
        }
    }
    if (!loadPoints && mask == 0) return rows;
    if (!dynlen(names)) reviewRow(rows,"Ошибка","DP",genText("Point selection", "Выбор точек"),"—",genText("The selection contains no points", "В выбранных данных нет точек"),genText("DP import", "Загрузка DP"));
    for (int i = 1; i <= dynlen(names); i++) {
        string name = names[i], group = "DP " + name, reason;
        if (tracked && !genJobStep("DP",i-1,dynlen(names),name)) return rows;
        bool exists = genRelativeName(name) && dpExists(prefix + name);
        if (!mappingHasKey(points,name) || getType(points[name]) != MAPPING_VAR) reason = genText("Missing DP object in JSON", "Нет объекта DP в JSON");
        else reason = importPoint(name,points[name],loadPoints,states,getSystemId(prefix),true);
        if (reason != "") {
            skipped[name] = true;
            reviewRow(rows,"Ошибка",name,"DP",exists ? dpTypeName(prefix + name) : genText("Missing", "Отсутствует"),reason,group);
            continue;
        }
        ready.append(name);
        mapping point = points[name];
        if (loadPoints) {
            string typeName = point[DP_DPTYPE];
            string target = typeName;
            if (!exists && mappingHasKey(point,DP_NUMBER)) target += ", dpNo " + (string)point[DP_NUMBER];
            reviewRow(rows,exists ? "Совпадает" : "Создать",name,"DP",exists ? typeName : genText("Missing", "Отсутствует"),target,group);
            if (!exists) scheduled[name] = typeName;
            if (mappingHasKey(point,CONFIG_COMMON_NAME)) {
                group += " / _common";
                if (getType(point[CONFIG_COMMON_NAME]) == MAPPING_VAR)
                    reviewCommon(name,point[CONFIG_COMMON_NAME],0,true,exists,group,rows,unread,requestedAliases,prefix);
                else reviewRow(rows,"Ошибка",name,"_common","—",genText("Expected a JSON object", "Ожидается объект JSON"),group);
            }
        }
    }
    mapping functions, future;
    if (getBit(mask,6)) {
        functions=sgSelected(points,ready,prefix);
        future=reviewFunctionInputs(prefix,functions,scheduled,states,schemas,skipped);
    }
    bool originalsOnly = mask == (bit32)1;
    int readBatchSize = prefix == getSystemName() ? REVIEW_ORIGINAL_BATCH_SIZE : REVIEW_DIST_ORIGINAL_BATCH_SIZE;
    dyn_string sections = genDpeSections();
    dyn_string addresses;
    dyn_int indices;
    dyn_int enabled=genImportOrder(mask,sections), commandOrder;
    if (getBit(mask,12)) commandOrder=genImportOrder(mask,sections,true);
    for (int i = 1; dynlen(enabled) && i <= dynlen(ready); i++) {
        string name = ready[i]; mapping point = points[name];
        if (tracked && !genJobStep(genText("DP configs","Конфиги DP"),i-1,dynlen(ready),name)) return rows;
        for (int j = 1; j <= mappinglen(point); j++) {
            string dpe = mappingGetKey(point,j);
            if (tracked && j % 16 == 0 && !genJobStep(genText("DP configs","Конфиги DP"),i-1,dynlen(ready),dpe)) return rows;
            if (dpe == DP_DPTYPE || dpe == DP_NUMBER || dpe == CONFIG_COMMON_NAME) continue;
            if (!genRelativeName(dpe) || (dpe != name && strpos(dpe,name + ".") != 0) || getType(point[dpe]) != MAPPING_VAR) {
                reviewRow(rows,"Ошибка",dpe,"DPE","—",genText("Invalid data point element ", "Некорректная запись элемента DP ") + name,"DPE " + dpe);
                continue;
            }
            // Полный JSON содержит и невыбранные конфиги. Не копируем их для проверки одного Original value.
            if (originalsOnly && !mappingHasKey(point[dpe],CONFIG_ORIGINAL_NAME)) continue;
            mapping values = point[dpe];
            if (getBit(mask,9)) dvSelect(values,namedDpid);
            dyn_int order = enabled;
            if (dynlen(commandOrder) && mappingHasKey(values,"_cmd_conv")) order=commandOrder;
            if (getBit(mask,5)) {
                sgSplit(values,mask);
                order = sgOrder(order,values);
            }
            bool inspected = false, exists, pending, checkSchema;
            string futureKind;
            for (int nSection = 1; nSection <= dynlen(order); nSection++) {
                int k = order[nSection];
                string section = sections[k];
                if (!mappingHasKey(values,section) && (k != 3 || !mappingHasKey(values,CONFIG_DISTRIB_NAME))) continue;
                string group = "DPE " + dpe + " / " + section;
                if (!inspected) {
                    exists = dpExists(prefix + dpe);
                    string typ = point[DP_DPTYPE];
                    pending = mappingHasKey(scheduled,name);
                    checkSchema = pending || mappingHasKey(states,typ);
                    if (checkSchema) {
                        string path = substr(dpe,strlen(name));
                        futureKind = reviewElementKind(typ,path == "" ? "." : path,schemas,prefix);
                        if (futureKind != "" && (!exists || (string)dpElementType(prefix + dpe) != futureKind)) pending = true;
                    }
                    inspected = true;
                }
                mapping attrs, distrib;
                string reason = prepareImportSection(prefix + dpe,values,section,k-1,catalogs,attrs,distrib,pending);
                if (checkSchema && (mappinglen(attrs) || mappinglen(distrib)) && futureKind == "")
                    reason = genText("The imported DPT does not contain this element", "После загрузки DPT в нём нет такого элемента");
                else if (pending && futureKind != "" && strpos(futureKind," → ") < 0 &&
                         mappingHasKey(values,DPE_ELEMENTTYPE) && (string)values[DPE_ELEMENTTYPE] != futureKind)
                    reason = genText("Element type in JSON differs from the DPT", "Тип элемента в JSON отличается от типа в DPT");
                if (reason != "") {
                    if (cvConfig(section)) unread[group]=reason;
                    reviewRow(rows,"Ошибка",dpe,section,"—",reason,group);
                    continue;
                }
                if (!mappinglen(attrs) && !mappinglen(distrib)) continue;
                int kind = values[DPE_ELEMENTTYPE];
                int previousCount = dynlen(rows);
                int priorKind = pending && exists ? dpElementType(prefix + dpe) : kind;
                if (k == 1) {
                    if (!readBack && getBit(mask,12) && mappingHasKey(unread,"DPE "+dpe+" / _cmd_conv")) {
                        reviewRow(rows,"Пропустить",dpe,"_original.value","—",
                                  genText("Command conversion error","Ошибка преобразования команд"),group);
                        continue;
                    }
                    bool checkActive = exists && mappingHasKey(attrs,"_active") &&
                        !(getBit(mask,5) && sgFlag(attrs["_active"]) && (int)attrs["_active"] == 1);
                    if (reviewOriginal(dpe,attrs,kind,priorKind,exists,namedDpid,scheduled,skipped,schemas,group,rows,unread,prefix,!checkActive)) {
                        addresses.append(prefix + dpe + ":_original.._value");
                        indices.append(dynlen(rows));
                        if (dynlen(addresses) >= readBatchSize) flushReviewOriginals(addresses,indices,rows,unread);
                    } else if (checkActive && rows[dynlen(rows)][1] == "Изменить") {
                        mapping status;
                        string why = sgReadFlags(prefix+dpe,status);
                        if (why == "" && !status["_active"]) why = sgInactive();
                        if (why != "") {
                            unread[group] = why;
                            rows[dynlen(rows)][1] = "Ошибка";
                            rows[dynlen(rows)][5] = why;
                        }
                    }
                } else if (k == 2) reviewCommon(dpe,attrs,kind,false,exists,group,rows,unread,requestedAliases,prefix);
                else if (isConstraint(section) || section==smConfig || cvConfig(section)) {
                    mapping pendingPV;
                    if (section==dvConfig && getBit(mask,7) && mappingHasKey(values,CONFIG_PV_RANGE_NAME) &&
                        getType(values[CONFIG_PV_RANGE_NAME])==MAPPING_VAR) pendingPV=values[CONFIG_PV_RANGE_NAME];
                    int pendingDriver=0;
                    if (cvConfig(section) && getBit(mask,2) && mappingHasKey(values,CONFIG_DISTRIB_NAME) &&
                        getType(values[CONFIG_DISTRIB_NAME])==MAPPING_VAR) {
                        mapping assignment=values[CONFIG_DISTRIB_NAME];
                        if (isConfigRemoval(assignment)) pendingDriver=1;
                        else if (mappingHasKey(assignment,DISTRIB_DRIVER)) pendingDriver=(int)assignment[DISTRIB_DRIVER];
                    }
                    reviewConstraint(prefix,dpe,kind,section,attrs,exists && !pending,group,rows,unread,false,readBack,pendingPV,pendingDriver);
                    // Если совместная правка некорректна, не оставляем новую границу со старой подстановкой.
                    if (mappinglen(pendingPV) && mappingHasKey(unread,group))
                        unread["DPE "+dpe+" / "+CONFIG_PV_RANGE_NAME]=unread[group];
                }
                else if (k >= 6) reviewSignal(prefix,dpe,kind,section,attrs,exists && !pending,group,rows,unread,false,functions,future);
                else if (k == 3 && prefix != getSystemName()) reviewDistAddress(dpe,prefix,exists,attrs,distrib,group,rows,unread);
                else {
                    bool removal = isConfigRemoval(attrs);
                    reviewComplex(dpe,priorKind,section,attrs,exists,removal,group,rows,unread,prefix);
                    if (k == 3) {
                        reviewComplex(dpe,priorKind,CONFIG_DISTRIB_NAME,distrib,exists,removal,group,rows,unread,prefix);
                        int n = dynlen(rows);
                        if (!removal && rows[n-1][1] != "Ошибка" && rows[n][1] != "Ошибка" && rows[n-1][1] != rows[n][1]) {
                            if (rows[n-1][1] == "Совпадает") rows[n-1][1] = "Пересоздать конфиг";
                            if (rows[n][1] == "Совпадает") rows[n][1] = "Пересоздать конфиг";
                        }
                    }
                }
                // Замена типа DPE может сбросить значение даже при совпадении текста до загрузки.
                if (exists && priorKind != kind && !isConfigRemoval(attrs))
                    for (int z = previousCount+1; z <= dynlen(rows); z++)
                        if (rows[z][1] == "Совпадает") rows[z][1] = "Записать после изменения DPT";
            }
        }
    }
    flushReviewOriginals(addresses,indices,rows,unread);
    return rows;
}

// Для подтверждённых скалярных строк достаточно заново прочитать значения с получателя.
// Если схема или состав плана изменились, результат строится обычным полным обходом.
bool readConfirmedOriginals(dyn_dyn_string &plan, mapping &points, string prefix, int sysId,
                            dyn_dyn_string &observed, mapping &unread) {
    string lastDp;
    for (int i = 1; i <= dynlen(plan); i++) {
        dyn_string row = plan[i];
        if (row[3] != "_original.value" || (row[1] != "Изменить" && row[1] != "Совпадает")) return false;
        string tag = row[2];
        int dot = strpos(tag,".");
        string dp = dot < 0 ? tag : substr(tag,0,dot);
        if (dp != lastDp) {
            if (!dpExists(prefix + dp) || dpTypeName(prefix + dp) != (string)points[dp][DP_DPTYPE]) return false;
            lastDp = dp;
        }
        int kind = points[dp][tag][DPE_ELEMENTTYPE];
        if (importScalarVarType((string)kind) == ANYTYPE_VAR || !dpExists(prefix + tag) || dpElementType(prefix + tag) != kind)
            return false;
    }
    observed = plan;
    unread.clear();
    dyn_string addresses;
    dyn_int indices;
    for (int i = 1; i <= dynlen(observed); i++) {
        if (i % REVIEW_DIST_ORIGINAL_BATCH_SIZE == 1 && isFunctionDefined("genJobStep"))
            genJobStep("DPE",i-1,dynlen(observed),observed[i][2]);
        observed[i][1] = "Изменить";
        addresses.append(prefix + observed[i][2] + ":_original.._value");
        indices.append(i);
        if (dynlen(addresses) >= REVIEW_DIST_ORIGINAL_BATCH_SIZE) flushReviewOriginals(addresses,indices,observed,unread);
    }
    flushReviewOriginals(addresses,indices,observed,unread);
    return genSystemReady(prefix,sysId);
}

dyn_dyn_string buildImportReviewAfterWrite(dyn_dyn_string &plan, mapping &defs, mapping &selected, mapping &points,
                                           dyn_string &names, bool loadTypes, bool loadPoints, bit32 mask, bool namedDpid,
                                           mapping &unread, string prefix, int sysId) {
    dyn_dyn_string observed;
    if (prefix != getSystemName() && !loadTypes && !loadPoints && mask == (bit32)1 && genSystemReady(prefix,sysId) &&
        readConfirmedOriginals(plan,points,prefix,sysId,observed,unread)) return observed;
    return buildImportReview(defs,selected,points,names,loadTypes,loadPoints,mask,namedDpid,unread,prefix,sysId,true);
}

// После остановки не читаем весь файл через Dist заново. Оставляем только
// типы и теги, для которых обработчик уже получил результат, включая ошибки.
dyn_dyn_string verifyStoppedImport(dyn_dyn_string &plan, mapping &handled, mapping &defs, mapping &selected,
                                  mapping &points, bool loadTypes, bool loadPoints, bit32 mask,
                                  bool namedDpid, mapping &unread, string prefix, int sysId) {
    mapping types, subset;
    dyn_dyn_string sent;
    for (int i = 1; i <= dynlen(plan); i++) {
        dyn_string row = plan[i];
        string group = row[6], tag = row[2];
        if (strpos(group,"DPT ") == 0) {
            string typeName = substr(group,4);
            if (mappingHasKey(handled,"DPT") && mappingHasKey(handled["DPT"],typeName) && mappingHasKey(selected,typeName))
                types[typeName] = selected[typeName];
            continue;
        }
        if (!mappingHasKey(handled,group)) continue;
        int dot = strpos(tag,".");
        string dp = dot < 0 ? tag : substr(tag,0,dot);
        if (!mappingHasKey(points,dp) || getType(points[dp]) != MAPPING_VAR || !mappingHasKey(points[dp],DP_DPTYPE)) continue;
        if (!mappingHasKey(subset,dp)) subset[dp] = makeMapping(DP_DPTYPE,points[dp][DP_DPTYPE]);
        if (strpos(group,"DPE ") == 0 && mappingHasKey(points[dp],tag)) subset[dp][tag] = points[dp][tag];
        else if (mappingHasKey(points[dp],CONFIG_COMMON_NAME)) subset[dp][CONFIG_COMMON_NAME] = points[dp][CONFIG_COMMON_NAME];
        sent.append(row);
    }
    if (!mappinglen(types) && !mappinglen(subset)) return sent;
    dyn_string names = mappingKeys(subset);
    return buildImportReviewAfterWrite(sent,defs,types,subset,names,loadTypes && mappinglen(types)>0,
                                       loadPoints,mask,namedDpid,unread,prefix,sysId);
}

// Не отправляем повторную запись уже совпавших значений. Настройки адреса и драйвера образуют одну операцию.
mapping changedImportPoints(mapping points, dyn_dyn_string &rows) {
    mapping active, pairs;
    bool tracked = isFunctionDefined("genJobStep");
    for (int i = 1; i <= dynlen(rows); i++) {
        if (tracked && i % 128 == 1 && !genJobStep(genText("Fields","Поля"),i-1,dynlen(rows))) return makeMapping();
        dyn_string row = rows[i];
        string tag = row[2], field = row[3], group = row[6];
        bool same = row[1] == "Совпадает" || row[1] == "Пропустить";
        int dot = strpos(tag,".");
        string dp = dot < 0 ? tag : substr(tag,0,dot);
        if (!mappingHasKey(points,dp)) continue;
        if (!same) active[group] = true;
        if (field == CONFIG_ADDRESS_NAME || field == CONFIG_DISTRIB_NAME) {
            pairs[group] = makeDynString(dp,tag);
        } else if (same && field == "_original.value") {
            mapping orig = points[dp][tag][CONFIG_ORIGINAL_NAME];
            if (mappingHasKey(orig,ORIG_VALUE)) orig.remove(ORIG_VALUE);
            if (mappingHasKey(orig,"_value")) orig.remove("_value");
            if (mappinglen(orig)) points[dp][tag][CONFIG_ORIGINAL_NAME] = orig;
            else points[dp][tag].remove(CONFIG_ORIGINAL_NAME);
        } else if (same && strpos(field,"_common.") == 0) {
            string key = substr(field,strlen("_common."));
            if (strpos(group,"DP ") == 0) points[dp][CONFIG_COMMON_NAME].remove(key);
            else points[dp][tag][CONFIG_COMMON_NAME].remove(key);
        } else if (same && (field == CONFIG_ALERT_HDL_NAME || field == CONFIG_ARCHIVE_NAME))
            points[dp][tag].remove(field);
    }
    for (int i = 1; i <= mappinglen(pairs); i++) {
        string group = mappingGetKey(pairs,i);
        if (mappingHasKey(active,group)) continue;
        dyn_string address = pairs[group];
        points[address[1]][address[2]].remove(CONFIG_ADDRESS_NAME);
        points[address[1]][address[2]].remove(CONFIG_DISTRIB_NAME);
    }
    return points;
}

// Сохраняем очередность реального обработчика, включая остановку на первой ошибке.
// Непосещённая операция не может появиться в результате как применённая.
dyn_dyn_string importReviewResults(dyn_dyn_string rows, mapping &handled, dyn_string issues,
                                  dyn_dyn_string &observed, bool stopped = false) {
    dyn_dyn_string result; mapping reported, actual, actualAttrs;
    for (int i = 1; i <= dynlen(observed); i++) {
        dyn_string item = observed[i];
        if (item[1] == "Ошибка" && (item[4] == "—" || item[4] == genText("Not read", "Не прочитано"))) continue;
        if (!mappingHasKey(actual,item[6])) actual[item[6]] = makeMapping();
        actual[item[6]][item[3]] = item[4];
        if (dynlen(item) > 6) {
            mapping parts = jsonDecode(item[7]);
            if (mappingHasKey(parts,"before")) {
                if (!mappingHasKey(actualAttrs,item[6])) actualAttrs[item[6]] = makeMapping();
                actualAttrs[item[6]][item[3]] = parts["before"];
            }
        }
    }
    for (int i = 1; i <= dynlen(rows); i++) {
        dyn_string row = rows[i];
        string plannedAction = row[1];
        string group = row[6], reason; bool visited = mappingHasKey(handled,group);
        if (visited) reason = handled[group];
        else if (strpos(group,"DPT ") == 0 && mappingHasKey(handled,"DPT")) {
            string name = substr(group,4);
            visited = mappingHasKey(handled["DPT"],name);
            if (visited) reason = handled["DPT"][name];
        }
        bool readBack = mappingHasKey(actual,group) && mappingHasKey(actual[group],row[3]);
        string now = readBack ? (string)actual[group][row[3]] : "";
        bool change = row[1] != "Совпадает" && row[1] != "Пропустить" && row[1] != "Ошибка";
        // Для значения и общих свойств подтверждаем запись чтением именно этого поля.
        bool verifyField = strpos(row[3],"_original.") == 0 || (strpos(row[3],"_dp_fct.") == 0 && row[5]!="—") || strpos(row[3],"_common.") == 0;
        if (strpos(row[3],"_pv_range.") == 0 || strpos(row[3],"_u_range.") == 0 || strpos(row[3],"_default.") == 0 || strpos(row[3],"_smooth.") == 0 ||
            strpos(row[3],"_msg_conv.") == 0 || strpos(row[3],"_cmd_conv.") == 0)
            verifyField = row[5] != "—";
        if (visited && reason == "" && change && verifyField && (!readBack || now != row[5]))
            reason = readBack ? genText("The value in Para differs from the expected value after writing", "После записи значение в Para отличается от ожидаемого") : genText("Could not read back the value from Para", "Не удалось прочитать значение в Para после записи");
        mapping meta;
        if (dynlen(row) > 6) meta = jsonDecode(row[7]);
        // Значение мог изменить другой менеджер. Явную ошибку записи _original показываем и при совпадении.
        if (visited && reason != "" && (row[3] == "_original.value" || mappingHasKey(meta,"dist") || !(change && readBack && now == row[5]))) {
            row[1] = "Ошибка"; row[5] = reason + (readBack ? genText("\nIn Para: ", "\nВ Para: ") + now : ""); reported[group] = true;
        } else if (!visited || !change) {
            row[1] = "Пропущено";
            if (stopped && !visited && change)
                row[5] = genText("Not written · stopped by user", "Без записи · остановлено пользователем");
            else row[5] = readBack ? now : genText("Not written", "Без записи");
        } else {
            row[1] = "Применено";
            if (readBack) row[5] = now;
        }
        if (mappingHasKey(meta,"before")) {
            if (mappingHasKey(actualAttrs,group) && mappingHasKey(actualAttrs[group],row[3])) {
                meta["after"] = actualAttrs[group][row[3]];
            } else {
                meta.remove("before"); meta.remove("after");
            }
        }
        // После записи сохраняем вид подтверждённого изменения отдельно от результата операции.
        meta["plannedAction"] = plannedAction;
        row[7] = jsonEncode(meta,true);
        result.append(row);
    }
    for (int i = 1; i <= dynlen(issues); i++) {
        string issue = issues[i];
        int pos = strpos(issue," — ");
        string group = pos >= 0 ? substr(issue,0,pos) : issue;
        if (strpos(group,genText("Skipped DPT ", "Пропущен DPT ")) == 0) group = "DPT " + substr(group,strlen(genText("Skipped DPT ", "Пропущен DPT ")));
        if (strpos(group,genText("Skipped DP ", "Пропущена DP ")) == 0) group = "DP " + substr(group,strlen(genText("Skipped DP ", "Пропущена DP ")));
        if (strpos(group,genText("Skipped DPE ", "Пропущен DPE ")) == 0) group = "DPE " + substr(group,strlen(genText("Skipped DPE ", "Пропущен DPE ")));
        if (!mappingHasKey(reported,group)) reviewRow(result,"Ошибка",group,"","—",issue,group);
    }
    return result;
}
