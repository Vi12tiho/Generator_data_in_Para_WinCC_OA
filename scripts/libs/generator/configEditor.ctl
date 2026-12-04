#uses "generator/preview.ctl"
#uses "mp.ctl"

const dyn_string ceDriverConfigs = makeDynString("_smooth","_address","_cmd_conv","_msg_conv");

// Список локальных пользовательских типов совпадает со списком основной панели.
dyn_string ceTypes() {
    return getDpType();
}

dyn_string ceFieldKeys() {
    return makeDynString("original","description","unit","archive1","archive2");
}

string ceLegacyLabel(string key) {
    const mapping labels = makeMapping("original","Original value","description","Описание","unit","Единица",
        "archive1","Архивная группа 1","archive2","Архивная группа 2");
    return mappingHasKey(labels,key) ? (string)labels[key] : "";
}

string ceNativeKey(string key) {
    const mapping keys = makeMapping("original","_original.._value","description","_common.._description",
        "unit","_common.._unit","archive1","_archive.1._class","archive2","_archive.2._class");
    return mappingHasKey(keys,key) ? (string)keys[key] : key;
}

string ceConfig(string key) { return substr(key,0,strpos(key,".")); }

int ceDetail(string key) {
    string tail = substr(key,strpos(key,".")+1);
    return (int)substr(tail,0,strpos(tail,"."));
}

string ceAttribute(string key) {
    string tail = substr(key,strpos(key,".")+1);
    return substr(tail,strpos(tail,".")+1);
}

string ceGroup(string key) {
    int n = ceDetail(key);
    if (!n) return "";
    return (ceConfig(key) == "_alert_hdl" ? "Диапазон " : ceConfig(key) == "_archive" ? "Группа " : "Деталь ") + (string)n;
}

string ceLeafLabel(string key) {
    const mapping labels = makeMapping("_value","Значение","_description","Описание","_unit","Единица","_alias","Псевдоним",
        "_format","Формат","_type","Тип","_active","Активность","_archive","Архивация","_text","Текст тревоги",
        "_went_text","Текст ухода тревоги","_l_limit","Нижняя граница","_u_limit","Верхняя граница",
        "_l_incl","Включая нижнюю границу","_u_incl","Включая верхнюю границу","_num_ranges","Число диапазонов",
        "_std_type","Тип сглаживания","_std_tol","Допуск сглаживания","_std_time","Время сглаживания");
    string attr = ceAttribute(key);
    if (attr == "_class") return ceConfig(key) == "_archive" ? "Архивная группа" : "Класс тревоги";
    return mappingHasKey(labels,attr) ? (string)labels[attr] : attr;
}

string ceFieldLabel(string key) {
    string label = ceLegacyLabel(key);
    if (label != "") return label;
    string group = ceGroup(key);
    return ceConfig(key) + " / " + (group == "" ? "" : group + " / ") + ceLeafLabel(key);
}

bool ceScalar(int kind) {
    return kind == DPEL_BOOL || kind == DPEL_INT || kind == DPEL_UINT || kind == DPEL_LONG ||
           kind == DPEL_ULONG || kind == DPEL_FLOAT || kind == DPEL_STRING;
}

string ceScalarText(int kind, anytype value) {
    if (kind == DPEL_BOOL) return (bool)value ? "1" : "0";
    if (kind == DPEL_FLOAT) {
        string number;
        sprintf(number,"%.17g",(float)value);
        number.replace(",",".");
        return number;
    }
    return (string)value;
}

string ceError(int rc, dyn_errClass errors) {
    if (dynlen(errors)) return getErrorText(errors);
    return rc == 0 ? "" : "rc=" + (string)rc;
}

string ceDisplay(anytype value) {
    if (getType(value) == STRING_VAR) return (string)value;
    if (getType(value) == BOOL_VAR) return (bool)value ? "1" : "0";
    if (getType(value) == FLOAT_VAR) return ceScalarText(DPEL_FLOAT,value);
    return reviewValue(value);
}

bool ceNumeric(int kind) {
    return kind == DPEL_INT || kind == DPEL_UINT || kind == DPEL_LONG || kind == DPEL_ULONG || kind == DPEL_FLOAT;
}

string ceAlarmStateReason(int state) {
    if (state == DPATTR_ALERTSTATE_NONE) return "";
    if (state == DPATTR_ALERTSTATE_APP_NOT_ACK || state == DPATTR_ALERTSTATE_DISAPP_NOT_ACK ||
        state == DPATTR_ALERTSTATE_APP_DISAPP_NOT_ACK)
        return "В Para осталась неквитированная тревога. Граница доступна для просмотра";
    return "В Para осталась незавершённая тревога. Граница доступна для просмотра";
}

// Два смежных диапазона без гистерезиса задают одну границу двумя атрибутами.
// Для проверки порядка сохраняем также внешние границы, где они определены.
string ceReadBoundary(string tag, int kind, int n, mapping &cell) {
    string base = tag + ":_alert_hdl.", prev = base + (string)(n-1) + ".", curr = base + (string)n + ".";
    int count, cfg, prevMode, currMode, state;
    bool discrete, multi, active, prevIncl, currIncl;
    anytype prevHi, currLo;
    int rc = dpGet(base + "._type",cfg,base + "._num_ranges",count,base + "._multi_instance",multi,
                   base + "._discrete_states",discrete,base + "._active",active,base + "._act_state",state);
    string reason = ceError(rc,getLastError());
    if (reason != "") return reason;
    if (!ceNumeric(kind) || cfg != DPCONFIG_ALERT_NONBINARYSIGNAL || discrete || multi || n <= 1 || n > count)
        return "Доступно только для общей границы непрерывных диапазонов";
    if (active)
        return "Сначала отключите сигнализацию в Para или отдельной подтверждённой правкой поля _alert_hdl.._active";
    reason = ceAlarmStateReason(state);
    if (reason != "") return reason;
    // Ранее возникшая тревога может ждать квитирования в другом диапазоне.
    // Проверяем его состояние вместе со всеми остальными, одним чтением.
    dyn_string statePaths;
    dyn_anytype states;
    for (int i = 1; i <= count; i++) statePaths.append(base + (string)i + "._act_state");
    rc = dpGet(statePaths,states);
    reason = ceError(rc,getLastError());
    if (reason != "") return reason;
    if (dynlen(states) != count) return "Не удалось прочитать состояние всех диапазонов";
    for (int i = 1; i <= count; i++) {
        reason = ceAlarmStateReason((int)states[i]);
        if (reason != "") return reason;
    }
    rc = dpGet(prev + "_hyst_type",prevMode,curr + "_hyst_type",currMode,
               prev + "_u_limit",prevHi,curr + "_l_limit",currLo,prev + "_u_incl",prevIncl,curr + "_l_incl",currIncl);
    reason = ceError(rc,getLastError());
    if (reason != "") return reason;
    if (prevMode != 0 || currMode != 0 || prevHi != currLo || prevIncl == currIncl)
        return "Границы диапазонов заданы раздельно или используется гистерезис";
    cell["count"] = count;
    cell["lowerInclusive"] = currIncl;
    cell["coupled"] = "_alert_hdl." + (string)(n-1) + "._u_limit";
    cell["text"] = ceScalarText(kind,currLo);
    if (n > 2) {
        anytype lower;
        rc = dpGet(prev + "_l_limit",lower);
        reason = ceError(rc,getLastError());
        if (reason != "") return reason;
        cell["min"] = lower;
    }
    if (n < count) {
        anytype upper;
        rc = dpGet(curr + "_u_limit",upper);
        reason = ceError(rc,getLastError());
        if (reason != "") return reason;
        cell["max"] = upper;
    }
    return "";
}

mapping ceNativeCell(string tag, int kind, string field) {
    anytype value;
    int rc = 0;
    if (field == "_common.._alias") value = dpGetAlias(tag);
    else if (field == "_common.._format") value = dpGetFormat(tag);
    else rc = dpGet(tag + ":" + field,value);
    string why = ceError(rc,getLastError());
    mapping cell = makeMapping("text","","reason",why,"slotType",0,"present",true);
    if (why != "") return cell;
    cell["text"] = ceDisplay(value);
    if (field == "_alert_hdl.._active") {
        cell["text"] = ceScalarText(DPEL_BOOL,value);
        int cfg;
        rc = dpGet(tag + ":_alert_hdl.._type",cfg);
        cell["slotType"] = cfg;
        cell["reason"] = ceError(rc,getLastError());
        if (cfg == DPCONFIG_NONE) cell["reason"] = "Сигнализация не настроена";
    } else if (ceConfig(field) == "_alert_hdl" && ceAttribute(field) == "_l_limit" && ceDetail(field) > 1) {
        string whyBound = ceReadBoundary(tag,kind,ceDetail(field),cell);
        cell["reason"] = whyBound;
    } else if (ceConfig(field) == "_alert_hdl" && ceAttribute(field) == "_u_limit" && ceNumeric(kind)) {
        cell["reason"] = "Только для просмотра. Общая граница меняется через нижний порог следующего диапазона";
    } else cell["reason"] = "Только для просмотра";
    return cell;
}

// Для просмотра возвращаем также причину недоступности. Отсутствующий слот архива нельзя создать правкой ячейки.
mapping ceCell(string tag, int kind, string key) {
    string field = ceNativeKey(key);
    string shown, reason;
    int slotType = 0, language = -1;
    dyn_string translations;
    if (field == "_common.._description" || field == "_common.._unit") {
        langString localized;
        if (field == "_common.._description") localized = dpGetDescription(tag);
        else localized = dpGetUnit(tag);
        dyn_errClass errors = getLastError();
        language = getActiveLang();
        translations = (dyn_string)localized;
        shown = (string)localized;
        if (dynlen(errors)) reason = getErrorText(errors);
        else if (field == "_common.._description") reason = "Только для просмотра";
        else if (language < 0) reason = "Не определён текущий язык";
    } else if (field == "_original.._value") {
        anytype value;
        int rc = dpGet(tag + ":_original.._value",value);
        reason = ceError(rc,getLastError());
        if (reason == "") {
            shown = ceScalar(kind) ? ceScalarText(kind,value) : ceDisplay(value);
            if (!ceScalar(kind)) reason = "Только для просмотра";
        }
    } else if (ceConfig(field) == "_archive" && ceDetail(field) > 0 && ceAttribute(field) == "_class") {
        int cfg;
        int rc = dpGet(tag + ":_archive.._type",cfg);
        reason = ceError(rc,getLastError());
        if (reason == "" && cfg == DPCONFIG_NONE) reason = "Архив не настроен";
        if (reason == "" && cfg != DPCONFIG_DB_ARCHIVEINFO) reason = "Тип архива не поддерживается";
        if (reason == "") {
            string group, addr = tag + ":_archive." + (string)ceDetail(field) + ".";
            rc = dpGet(addr + "_type",slotType,addr + "_class",group);
            reason = ceError(rc,getLastError());
            if (reason == "" && (slotType == 0 || group == "")) reason = "Группа не настроена";
            if (reason == "") {
                shown = dpSubStr(group,DPSUB_DP);
                if (!useNGA()) reason = "Для записи группы требуется NGA";
            }
        }
    } else return ceNativeCell(tag,kind,field);
    mapping cell = makeMapping("text",shown,"reason",reason,"slotType",slotType,"present",true);
    if (field == "_common.._unit") {
        cell["language"] = language;
        cell["translations"] = translations;
    }
    return cell;
}

// Один и тот же отбор для дерева конфигов и таблицы исключает расхождения счётчиков.
string ceScope(dyn_string dpts, string mask, mapping &loaded) {
    if (!dynlen(dpts)) return "Выберите хотя бы один DPT";
    mask = strrtrim(strltrim(mask));
    if (mask == "" || strpos(mask,":") >= 0 || strpos(mask,"@") >= 0) return "Укажите маску локального DP/DPE без имени системы или конфига";
    dyn_string types = ceTypes();
    string system = getSystemName();
    for (int i = 1; i <= dynlen(dpts); i++) {
        if (!types.contains(dpts[i])) return "Тип отсутствует в локальном проекте: " + dpts[i];
        // dpNames("*") выбирает только корни DP. Для одиночной звёздочки нужны также вложенные DPE.
        dyn_string names = dpNames(system + (mask == "*" ? "*.**" : mask),dpts[i],false);
        dyn_errClass errors = getLastError();
        if (dynlen(errors)) return getErrorText(errors);
        for (int n = 1; n <= dynlen(names); n++) {
            string tag = dpSubStr(names[n],DPSUB_DP_EL);
            if (mappingHasKey(loaded,tag)) continue;
            int kind = dpElementType(names[n]);
            if (kind == DPEL_STRUCT || kind == DPEL_TYPEREF) continue;
            unsigned dpId;
            int elId;
            if (!dpGetId(names[n],dpId,elId)) return "Элемент исчез во время чтения: " + tag;
            loaded[tag] = makeMapping("dpt",dpts[i],"kind",kind,"dpId",dpId,"elId",elId);
        }
    }
    return "";
}

// NGA также обслуживает архивы без HDB. Поля получаем только для реально созданных слотов.
string ceArchiveLayout(string tag, mapping &layout) {
    string base = tag + ":_archive.";
    int cfg;
    int rc = dpGet(base + "._type",cfg);
    string reason = ceError(rc,getLastError());
    if (reason != "") return reason;
    if (cfg == DPCONFIG_NONE) return "";
    layout["_archive.._type"] = cfg;
    if (cfg != DPCONFIG_DB_ARCHIVEINFO) return "";
    unsigned count;
    bool on;
    rc = dpGet(base + "._num_proc",count,base + "._archive",on);
    reason = ceError(rc,getLastError());
    if (reason != "") return reason;
    layout["_archive.._num_proc"] = count;
    layout["_archive.._archive"] = on;
    dyn_string attrs = makeDynString("_type","_class","_interv","_interv_type","_std_type","_std_tol","_std_time","_round_val","_round_inv");
    for (int n = 1; n <= count; n++) {
        string prefix = "_archive." + (string)n + ".";
        dyn_string paths;
        dyn_anytype values;
        for (int i = 1; i <= dynlen(attrs); i++) paths.append(tag + ":" + prefix + attrs[i]);
        rc = dpGet(paths,values);
        reason = ceError(rc,getLastError());
        if (reason != "") return reason;
        if (values[1] == DPCONFIG_NONE) continue;
        for (int i = 1; i <= dynlen(attrs); i++) layout[prefix + attrs[i]] = values[i];
    }
    return "";
}

// Эти четыре конфига хранит драйвер. Event может вернуть для них пустое значение
// SQL даже тогда, когда драйвер уже принял настройки из Para.
string ceReadDriverTypes(string tag, dyn_string paths, mapping &connections, dyn_anytype &types, bool &offline) {
    offline = false;
    if (!mappingHasKey(connections,"numbers")) {
        dyn_int numbers;
        int rc = dpGet(getSystemName() + "_Connections.Driver.ManNums",numbers);
        connections["error"] = ceError(rc,getLastError());
        connections["numbers"] = numbers;
    }
    if ((string)connections["error"] != "") return "Не удалось прочитать список драйверов: " + (string)connections["error"];
    int driver = 1, distrib = DPCONFIG_NONE;
    int rc = dpGet(tag + ":_distrib.._type",distrib);
    string why = ceError(rc,getLastError());
    if (why == "" && distrib != DPCONFIG_NONE) {
        rc = dpGet(tag + ":_distrib.._driver",driver);
        why = ceError(rc,getLastError());
    }
    if (why != "") return "Не удалось определить драйвер: " + why;
    dyn_int numbers = connections["numbers"];
    if (!numbers.contains(driver)) {
        offline = true;
        return "Драйвер №" + (string)driver + " не подключён";
    }
    rc = dpGet(paths,types);
    why = ceError(rc,getLastError());
    if (why != "" || dynlen(types) != dynlen(paths)) {
        // Если драйвер пропал во время чтения, следующий DPE проверит список заново.
        connections.clear();
        return "Не удалось прочитать типы конфигов у драйвера №" + (string)driver + ". " + why;
    }
    return "";
}

mapping ceUnreadField(string reason, bool offline = false) {
    return makeMapping("text","","reason",reason,"slotType",0,"present",false,"unavailable",true,"offline",offline);
}

// Набор атрибутов адреса зависит от драйвера. Отказ одного атрибута не
// скрывает остальные свойства адреса и другие конфиги того же DPE.
void ceAddressFields(string tag, mapping &layout, mapping &unavailable) {
    dyn_string attrs = dpGetAllAttributes("_address");
    dyn_errClass errors = getLastError();
    if (dynlen(errors)) {
        unavailable["_address"] = ceUnreadField(getErrorText(errors));
        return;
    }
    for (int i = 1; i <= dynlen(attrs); i++) {
        string field = "_address.." + attrs[i];
        if (attrs[i] == "_type") continue;
        anytype value;
        int rc = dpGet(tag + ":" + field,value);
        string why = ceError(rc,getLastError());
        if (why == "" && getType(value) != ANYTYPE_VAR) layout[field] = value;
        else unavailable[field] = ceUnreadField(why == "" ? "Драйвер не вернул значение " + field : why);
    }
}

// dpGetAllConfigs перечисляет допустимые конфиги, включая ещё не созданные.
// Сначала читаем типы, затем штатная библиотека массовой параметризации раскрывает
// атрибуты каждого настроенного типа и его фактические диапазоны.
string ceLayout(string tag, dyn_string wanted, mapping &layout, mapping &connections, mapping &unavailable) {
    bool all = !dynlen(wanted);
    if (all || wanted.contains("_common")) {
        layout["_common.._description"] = (string)dpGetDescription(tag);
        layout["_common.._alias"] = dpGetAlias(tag);
        layout["_common.._unit"] = (string)dpGetUnit(tag);
        layout["_common.._format"] = (string)dpGetFormat(tag);
        dyn_errClass commonErrors = getLastError();
        if (dynlen(commonErrors)) return getErrorText(commonErrors);
    }
    if (all || wanted.contains("_original")) {
        anytype original;
        int rc = dpGet(tag + ":_original.._value",original);
        string reason = ceError(rc,getLastError());
        if (reason != "") return reason;
        layout["_original.._value"] = original;
    }
    dyn_string available = dpGetAllConfigs(tag);
    dyn_errClass errors = getLastError();
    if (dynlen(errors)) return getErrorText(errors);
    if (available.contains("_archive") && (all || wanted.contains("_archive"))) {
        string reason = ceArchiveLayout(tag,layout);
        if (reason != "") return reason;
    }
    dyn_string supported = makeDynString("_alert_hdl","_pv_range","_u_range","_dp_fct","_lock",
        "_alert_class","_logger","_distrib","_default","_auth","_general");
    dyn_string configs, columns, driverConfigs, driverPaths;
    for (int j = 1; j <= dynlen(available); j++) {
        string cfg = available[j];
        if (!all && !wanted.contains(cfg)) continue;
        if (ceDriverConfigs.contains(cfg)) {
            driverConfigs.append(cfg);
            driverPaths.append(tag + ":" + cfg + ".._type");
        } else if (supported.contains(cfg)) {
            configs.append(cfg);
            columns.append("'" + cfg + ".._type'");
        }
    }
    dyn_anytype configTypes;
    if (dynlen(configs)) {
        dyn_dyn_anytype types;
        string local = dpSubStr(tag,DPSUB_DP_EL);
        local.replace("'","''");
        int rc = dpQuery("SELECT " + strjoin(columns,",") + " FROM '" + local + "'",types);
        string reason = ceError(rc,getLastError());
        if (reason != "") return reason;
        if (dynlen(types) != 2 || dynlen(types[2]) != dynlen(configs) + 1)
            return "Не удалось прочитать типы конфигов " + tag;
        for (int j = 1; j <= dynlen(configs); j++) configTypes.append(types[2][j+1]);
    }
    if (dynlen(driverConfigs)) {
        dyn_anytype driverTypes;
        bool offline;
        string why = ceReadDriverTypes(tag,driverPaths,connections,driverTypes,offline);
        for (int j = 1; j <= dynlen(driverConfigs); j++) {
            if (why != "") unavailable[driverConfigs[j]] = ceUnreadField(why,offline);
            else if (getType(driverTypes[j]) == ANYTYPE_VAR)
                unavailable[driverConfigs[j]] = ceUnreadField("Драйвер не вернул тип конфига " + driverConfigs[j]);
            else {
                configs.append(driverConfigs[j]);
                configTypes.append(driverTypes[j]);
            }
        }
    }
    for (int j = 1; j <= dynlen(configs); j++) {
        string cfg = configs[j];
        anytype typeValue = configTypes[j];
        if (getType(typeValue) == ANYTYPE_VAR || (int)typeValue <= DPCONFIG_NONE) continue;
        string typeKey = cfg + ".._type";
        layout[typeKey] = typeValue;
        if (cfg == "_address") {
            ceAddressFields(tag,layout,unavailable);
            continue;
        }
        dyn_string paths;
        dyn_anytype values;
        int err = 0;
        mpGetAllAttributes(makeDynString(tag + ":" + typeKey),makeDynInt((int)typeValue),paths,values,err);
        errors = getLastError();
        if (err != 0 || dynlen(errors) || dynlen(paths) != dynlen(values)) {
            string why = "Не удалось прочитать " + tag + ":" + cfg + " " + ceError(err,errors);
            if (!ceDriverConfigs.contains(cfg)) return why;
            unavailable[cfg] = ceUnreadField(why);
            continue;
        }
        for (int i = 1; i <= dynlen(paths); i++) {
            string field = substr(paths[i],strlen(tag)+1);
            if (ceConfig(field) != cfg) continue;
            if (getType(values[i]) == ANYTYPE_VAR) {
                if (ceDriverConfigs.contains(cfg)) unavailable[field] = ceUnreadField("Драйвер не вернул значение " + field);
                continue;
            }
            // Первая и последняя области непрерывной сигнализации открыты с одной стороны.
            if (cfg == "_alert_hdl" && ceAttribute(field) == "_l_limit" && ceDetail(field) == 1) continue;
            if (cfg == "_alert_hdl" && ceAttribute(field) == "_u_limit" &&
                mappingHasKey(layout,"_alert_hdl.._num_ranges") && ceDetail(field) == layout["_alert_hdl.._num_ranges"]) continue;
            layout[field] = values[i];
        }
    }
    return "";
}

bool ceCanEdit(string field, string tag, int kind, anytype value) {
    if (field == "_original.._value") return ceScalar(kind);
    if (field == "_common.._unit") return getActiveLang() >= 0;
    if (field == "_alert_hdl.._active") return true;
    if (ceConfig(field) == "_archive" && ceAttribute(field) == "_class") return (string)value != "" && useNGA();
    if (ceConfig(field) == "_alert_hdl" && ceAttribute(field) == "_l_limit" && ceDetail(field) > 1) {
        mapping cell;
        return ceReadBoundary(tag,kind,ceDetail(field),cell) == "";
    }
    return false;
}

string ceDiscoverWithStatus(dyn_string dpts, string mask, mapping &catalog, int &rows, string &notice) {
    mapping scope, found, connections;
    int incomplete = 0;
    string firstIssue;
    notice = "";
    string reason = ceScope(dpts,mask,scope);
    if (reason != "") return reason;
    for (int i = 1; i <= mappinglen(scope); i++) {
        string tag = getSystemName() + (string)mappingGetKey(scope,i);
        mapping row = mappingGetValue(scope,i), layout, unavailable;
        reason = ceLayout(tag,makeDynString(),layout,connections,unavailable);
        if (reason != "") return reason;
        if (mappinglen(unavailable)) {
            incomplete++;
            if (firstIssue == "") {
                mapping issue = mappingGetValue(unavailable,1);
                firstIssue = issue["reason"];
            }
        }
        for (int j = 1; j <= mappinglen(layout); j++) {
            string field = mappingGetKey(layout,j);
            if (!mappingHasKey(found,field)) {
                found[field] = makeMapping("config",ceConfig(field),"group",ceGroup(field),"label",ceLeafLabel(field),
                    "count",0,"sample",ceDisplay(layout[field]),"editable",false);
            }
            found[field]["count"] = (int)found[field]["count"] + 1;
            if (!found[field]["editable"] && ceCanEdit(field,tag,row["kind"],layout[field])) found[field]["editable"] = true;
        }
    }
    catalog = found;
    rows = mappinglen(scope);
    if (incomplete) notice = "Драйверные свойства прочитаны не полностью у " + (string)incomplete +
        " из " + (string)rows + " DPE. " + firstIssue;
    return "";
}

string ceDiscover(dyn_string dpts, string mask, mapping &catalog, int &rows) {
    string notice;
    return ceDiscoverWithStatus(dpts,mask,catalog,rows,notice);
}

// Пустое прочитанное значение и поле, которого нет у этого DPE, различаются в снимке.
string ceRead(dyn_string dpts, string mask, dyn_string fields, mapping &snapshot) {
    if (!dynlen(fields)) return "Выберите поля таблицы";
    dyn_string wanted;
    for (int j = 1; j <= dynlen(fields); j++) {
        string field = ceNativeKey(fields[j]);
        if (regexpIndex("^_[a-z0-9_]+[.][0-9]*[.]_[a-z0-9_]+$",field) != 0) return "Неизвестное поле: " + fields[j];
        string cfg = ceConfig(field);
        if (!wanted.contains(cfg)) wanted.append(cfg);
    }
    mapping loaded, connections;
    string reason = ceScope(dpts,mask,loaded);
    if (reason != "") return reason;
    for (int i = 1; i <= mappinglen(loaded); i++) {
        string local = mappingGetKey(loaded,i), tag = getSystemName() + local;
        int kind = loaded[local]["kind"];
        mapping layout, cells, unavailable;
        reason = ceLayout(tag,wanted,layout,connections,unavailable);
        if (reason != "") return reason;
        for (int j = 1; j <= dynlen(fields); j++) {
            string key = fields[j], field = ceNativeKey(key);
            string cfg = ceConfig(field);
            if (mappingHasKey(layout,field)) {
                // Для драйверных свойств значение уже прочитано у их владельца.
                if (ceDriverConfigs.contains(cfg))
                    cells[key] = makeMapping("text",ceDisplay(layout[field]),"reason","Только для просмотра","slotType",0,"present",true);
                else cells[key] = ceCell(tag,kind,field);
            } else if (mappingHasKey(unavailable,field) || mappingHasKey(unavailable,cfg)) {
                cells[key] = mappingHasKey(unavailable,field) ? unavailable[field] : unavailable[cfg];
            } else cells[key] = makeMapping("text","","reason","Не настроено","slotType",0,"present",false);
        }
        loaded[local]["cells"] = cells;
    }
    snapshot = loaded;
    return "";
}

string ceParse(int kind, string proposed, anytype &value) {
    if (kind == DPEL_STRING) { value = proposed; return ""; }
    string input = strrtrim(strltrim(proposed));
    if (kind == DPEL_BOOL) {
        input = strtolower(input);
        if (input != "0" && input != "1" && input != "true" && input != "false") return "Для BOOL введите 0, 1, false или true";
        value = input == "1" || input == "true";
        return "";
    }
    if (kind == DPEL_FLOAT) {
        input.replace(",",".");
        string syntax = "^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)([eE][+-]?[0-9]+)?$";
        if (regexpIndex(syntax,input) != 0) return "Введите конечное число";
        // В русской локали приведение (float)"1.25" молча даёт 1. JSON читает десятичную точку независимо от локали.
        bool negative = substr(input,0,1) == "-";
        if (negative || substr(input,0,1) == "+") input = substr(input,1);
        int expPos = strpos(strtolower(input),"e");
        string mantissa = expPos < 0 ? input : substr(input,0,expPos);
        string exponent = expPos < 0 ? "" : substr(input,expPos);
        int dot = strpos(mantissa,".");
        string whole = dot < 0 ? mantissa : substr(mantissa,0,dot);
        string fraction = dot < 0 ? "" : substr(mantissa,dot+1);
        whole = strltrim(whole,"0");
        string token = (negative ? "-" : "") + (whole == "" ? "0" : whole) + "." +
                       (fraction == "" ? "0" : fraction) + exponent;
        anytype decoded = jsonDecode("{\"v\":" + token + "}");
        dyn_errClass errors = getLastError();
        if (dynlen(errors) || getType(decoded) != MAPPING_VAR) return "Число вне диапазона FLOAT";
        mapping number = decoded;
        if (!mappingHasKey(number,"v")) return "Число вне диапазона FLOAT";
        int valueType = getType(number["v"]);
        if (valueType != FLOAT_VAR && valueType != INT_VAR && valueType != UINT_VAR &&
            valueType != LONG_VAR && valueType != ULONG_VAR) return "Число вне диапазона FLOAT";
        value = (float)number["v"];
        string rendered = ceScalarText(kind,value);
        if (regexpIndex(syntax,rendered) != 0) return "Число вне диапазона FLOAT";
        if ((float)value == 0.0 && regexpIndex("[1-9]",mantissa) >= 0) return "Число слишком мало для FLOAT";
        return "";
    }
    if (!ceScalar(kind)) return "Тип значения не поддерживается";
    // Проверка 64-битного ввода из JSON сохраняет все десятичные цифры и отвергает переполнение.
    anytype wide;
    string reason = prepareOriginalInt64(input,kind == DPEL_INT || kind == DPEL_LONG ? DPEL_LONG : DPEL_ULONG,wide);
    if (reason != "") return reason;
    if (kind == DPEL_INT) value = (int)wide;
    else if (kind == DPEL_UINT) value = (uint)wide;
    else value = wide;
    if ((string)value != (string)wide) return "Число вне диапазона " + (kind == DPEL_INT ? "INT" : "UINT");
    return "";
}

// Предпросмотр и применение проверяют одни и те же имя, тип, старое значение и новую величину.
// При перемещении общей границы оба конца записываются одним запросом к Event Manager.
string ceEdit(mapping &snapshot, string tag, string key, string proposed, bool apply, string &actual) {
    actual = "";
    string field = ceNativeKey(key);
    if (!mappingHasKey(snapshot,tag) || strpos(tag,":") >= 0) return "Ячейка вне прочитанной выборки";
    mapping row = snapshot[tag], cells = row["cells"];
    if (!mappingHasKey(cells,key)) return "Поле не было прочитано";
    mapping old = cells[key];
    if (old["reason"] != "") return old["reason"];
    string address = getSystemName() + tag;
    unsigned dpId;
    int elId, kind = row["kind"];
    if (!dpGetId(address,dpId,elId) || dpId != row["dpId"] || elId != row["elId"] ||
        dpElementType(address) != kind || dpTypeName(dpSubStr(address,DPSUB_SYS_DP)) != row["dpt"])
        return "Элемент изменился или удалён. Прочитайте выборку заново";

    anytype value;
    string expected, target;
    bool bound = mappingHasKey(old,"coupled"), active = field == "_alert_hdl.._active";
    if (field == "_original.._value" || bound || active) {
        int valueKind = active ? DPEL_BOOL : kind;
        string reason = ceParse(valueKind,proposed,value);
        if (reason != "") return reason;
        expected = ceScalarText(valueKind,value);
        target = address + ":" + field;
    } else if (ceConfig(field) == "_archive" && ceDetail(field) > 0 && ceAttribute(field) == "_class") {
        string group = strrtrim(strltrim(proposed));
        if (group == "" || strpos(group,":") >= 0 || !importReferenceExists(getSystemName() + group,"_NGA_Group"))
            return "Укажите имя существующей локальной группы NGA";
        expected = dpSubStr(getSystemName() + group,DPSUB_DP);
        value = expected;
        target = address + ":" + field;
    } else if (field == "_common.._unit") expected = proposed;
    else return "Только для просмотра";

    mapping current = ceCell(address,kind,field);
    actual = current["text"];
    if (current["reason"] != "") return current["reason"];
    if (field == "_common.._unit" && current["language"] != old["language"])
        return "Язык интерфейса изменился. Прочитайте выборку заново";
    if (current["slotType"] != old["slotType"] || current["text"] != old["text"])
        return "После чтения значение в Para изменилось. Прочитайте выборку заново";
    if (bound) {
        if (!mappingHasKey(current,"coupled") || current["count"] != old["count"] ||
            current["lowerInclusive"] != old["lowerInclusive"])
            return "Диапазоны изменились. Прочитайте выборку заново";
        if ((mappingHasKey(current,"min") && current["min"] != old["min"]) ||
            (mappingHasKey(current,"max") && current["max"] != old["max"]))
            return "Соседняя граница изменилась. Прочитайте выборку заново";
        if ((mappingHasKey(current,"min") && value <= current["min"]) ||
            (mappingHasKey(current,"max") && value >= current["max"]))
            return "Граница должна лежать строго между соседними порогами";
    }
    if (!apply || expected == (string)current["text"]) { actual = expected; return ""; }
    int rc;
    if (field == "_common.._unit") {
        // dpSetUnit принимает сразу все переводы. Копируем их из свежего чтения перед заменой текущего языка.
        langString localized = (langString)((dyn_string)current["translations"]);
        if (setLangString(localized,(int)current["language"],expected) != 0) return "Ошибка выбора языка единицы";
        rc = dpSetUnit(address,localized);
    } else if (bound) rc = dpSetWait(address + ":" + (string)current["coupled"],value,target,value);
    else rc = dpSetWait(target,value);
    string reason = ceError(rc,getLastError());
    if (reason != "") {
        if (!bound) return reason;
        // OA не гарантирует атомарность нескольких атрибутов _alert_hdl. После
        // отказа сообщаем, где фактически оказались оба конца общей границы.
        anytype left, right;
        string paired = current["coupled"];
        int readRc = dpGet(address + ":" + paired,left,target,right);
        string readError = ceError(readRc,getLastError());
        if (readError != "") return reason + ". Не удалось сверить границы: " + readError;
        actual = ceScalarText(kind,right);
        return reason + ". В Para: " + paired + " = " + ceScalarText(kind,left) + ", " + field + " = " + actual;
    }
    mapping observed = ceCell(address,kind,field);
    actual = observed["text"];
    if (observed["reason"] != "") return "Не удалось подтвердить запись: " + (string)observed["reason"];
    if (actual != expected) return "Прочитанное после записи значение отличается от предложенного";
    snapshot[tag]["cells"][key] = observed;
    if (bound && mappingHasKey(cells,(string)current["coupled"])) {
        string paired = current["coupled"];
        snapshot[tag]["cells"][paired] = ceCell(address,kind,paired);
    }
    if (active) {
        // Доступность численных порогов меняется вместе с состоянием обработчика.
        for (int i = 1; i <= mappinglen(cells); i++) {
            string name = mappingGetKey(cells,i), native = ceNativeKey(name);
            if (ceConfig(native) == "_alert_hdl" && ceAttribute(native) == "_l_limit" && cells[name]["present"])
                snapshot[tag]["cells"][name] = ceCell(address,kind,native);
        }
    }
    return "";
}
