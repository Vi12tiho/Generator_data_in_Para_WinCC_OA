#uses "generator/locale.ctl"
#uses "generator/preview.ctl"
#uses "mp.ctl"
#uses "CtrlPv2Admin"

const dyn_string ceDriverConfigs = makeDynString("_smooth","_address","_cmd_conv","_msg_conv");
const string ceReferenceField = "_address.._reference";
const string cePollField = "_address.._poll_group";
const dyn_string ceAddressKeys = makeDynString(ceReferenceField,cePollField);
const string ceDescriptionField = "_common.._description";
const string ceFormatField = "_common.._format";
const string ceAliasField = "_common.._alias";

// Окно редактора привязано к системе, из которой открыта таблица.
dyn_string ceTypes(string prefix = getSystemName()) {
    if (!genSystemReady(prefix)) return makeDynString();
    return getDpType(makeDynString("*"),getSystemId(prefix));
}

// У каждого проекта, пользователя OA и выбранной системы своя последняя выборка.
// Сохраняем только параметры чтения. Имена DPT и полей не попадают в путь к файлу.
string ceSelectionId(string system, int systemId) {
    dyn_string owner = makeDynString(PROJ_PATH,PROJ,getSystemName(),(string)getSystemId(),
        getUserName(),(string)getUserId(),system,(string)systemId);
    return cryptoHash(jsonEncode(owner),"SHA256");
}

string ceSelectionDir() {
    string dir = getenv("LOCALAPPDATA");
    if (dir != "") return dir + "/ParaGenerator";
    dir = getenv("HOME");
    if (dir == "") dir = getenv("USERPROFILE");
    return dir == "" ? "" : dir + "/.para-generator";
}

string ceSelectionFile(string id) {
    string dir = ceSelectionDir();
    if (dir == "" || regexpIndex("^[a-fA-F0-9]{64}$",id) != 0) return "";
    return dir + "/editor-" + id + ".json";
}

bool ceValidMask(string mask) {
    return strrtrim(strltrim(mask)) != "" && strpos(mask,":") < 0 && strpos(mask,"@") < 0;
}

bool ceValidField(string field) {
    return regexpIndex("^_[a-z0-9_]+[.][0-9]*[.]_[a-z0-9_]+$",field) == 0;
}

bool ceSelectionList(mapping &doc, string key, dyn_string &values) {
    if (!mappingHasKey(doc,key)) return false;
    int kind = getType(doc[key]);
    if (kind != DYN_ANYTYPE_VAR && kind != DYN_STRING_VAR) return false;
    dyn_anytype items = doc[key];
    if (!dynlen(items)) return false;
    mapping seen;
    for (int i = 1; i <= dynlen(items); i++) {
        if (getType(items[i]) != STRING_VAR) return false;
        string name = items[i];
        if (name == "" || mappingHasKey(seen,name) || (key == "fields" && !ceValidField(name))) return false;
        seen[name] = true;
        values.append(name);
    }
    return true;
}

// Не восстанавливаем выборку частично из повреждённого файла или файла другой системы.
string ceLoadSelection(string id, dyn_string &types, string &mask, dyn_string &fields) {
    string path = ceSelectionFile(id);
    if (path == "") return genText("Local settings are unavailable.", "Локальные настройки недоступны.");
    if (!isfile(path)) {
        if (!isfile(path+".bak")) return "";
        path += ".bak";
    }
    string bad = genText("Could not restore the last selection. Select the DPTs and fields again.",
                         "Не удалось восстановить выборку. Выберите DPT и поля заново.");
    string raw;
    if (getFileSize(path) > 1048576 || !fileToString(path,raw)) return bad;
    anytype decoded = jsonDecode(raw);
    dyn_errClass errors = getLastError();
    if (dynlen(errors) || getType(decoded) != MAPPING_VAR) return bad;
    mapping doc = decoded;
    dyn_string savedTypes, savedFields;
    if (!mappingHasKey(doc,"version") || getType(doc["version"]) != INT_VAR || doc["version"] != 1 ||
        !mappingHasKey(doc,"profile") || getType(doc["profile"]) != STRING_VAR || doc["profile"] != id ||
        !mappingHasKey(doc,"mask") || getType(doc["mask"]) != STRING_VAR || !ceValidMask(doc["mask"]) ||
        !ceSelectionList(doc,"types",savedTypes) || !ceSelectionList(doc,"fields",savedFields)) return bad;
    types = savedTypes;
    mask = doc["mask"];
    fields = savedFields;
    return "";
}

// В 3.18 rename не заменяет существующий файл. Сначала проверяем новый JSON,
// затем оставляем прежний файл для восстановления на время переименования.
bool ceSaveSelection(string id, dyn_string types, string mask, dyn_string fields) {
    string path = ceSelectionFile(id);
    if (path == "" || !dynlen(types) || !dynlen(fields) || !ceValidMask(mask)) return false;
    string dir = ceSelectionDir();
    if (!isdir(dir)) mkdir(dir);
    if (!isdir(dir) || access(dir,W_OK) != 0) return false;
    string raw = jsonEncode(makeMapping("version",1,"profile",id,"types",types,"mask",mask,"fields",fields));
    if (strlen(raw) > 1048576) return false;
    string tmp = path + "." + (string)myManNum() + ".tmp", backup = path+".bak", check;
    if (isfile(path) && getFileSize(path) <= 1048576 && fileToString(path,check) && check == raw) return true;
    file out = fopen(tmp,"wb");
    if (ferror(out) != 0) return false;
    bool ok = fputs(raw,out) >= 0;
    fclose(out);
    ok = ok && fileToString(tmp,check) && check == raw;
    if (ok && isfile(path)) {
        if (isfile(backup)) remove(backup);
        ok = rename(path,backup) == 0;
    }
    if (ok && rename(tmp,path) == 0) {
        if (isfile(backup)) remove(backup);
        return true;
    }
    if (!isfile(path) && isfile(backup)) rename(backup,path);
    if (isfile(tmp)) remove(tmp);
    return false;
}

dyn_string ceFieldKeys() {
    return makeDynString("original","description","unit","archive1","archive2");
}

string ceLegacyLabel(string key) {
    const mapping labels = makeMapping("original","Original value","description",genText("Description", "Описание"),"unit",genText("Unit", "Единица"),
        "archive1",genText("Archive group 1", "Архивная группа 1"),"archive2",genText("Archive group 2", "Архивная группа 2"));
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

// Для таблицы оставляем отдельные столбцы по шагам. Тип, число точек и
// степень задают состав полей — их меняем вместе со всей цепочкой через JSON.
bool ceConvParameter(string field) {
    string attr=ceAttribute(field);
    return ceDetail(field)>0 && attr!="_type" && attr!="_linint_num" && attr!="_poly_grade";
}

string ceConvLabel(string key) {
    string attr=ceAttribute(key);
    if(strpos(attr,"_linint")==0 && (attr.endsWith("_x") || attr.endsWith("_y"))) {
        bool x=attr.endsWith("_x"), plc=x==(ceConfig(key)=="_msg_conv");
        return (x?"X":"Y")+substr(attr,7,1)+" · "+(plc?genText("PLC","ПЛК"):"OA");
    }
    const mapping labels=makeMapping("_num_conv",genText("Steps","Число шагов"),"_list_conv",genText("Sequence","Порядок шагов"),
        "_type",genText("Type","Тип"),"_linint_num",genText("Points","Число точек"),"_log_base",genText("Base","Основание"),
        "_poly_grade",genText("Degree","Степень"),"_null_from",genText("From","От"),"_null_to",genText("To","До"),
        "_null_res",genText("Replacement","Замена"),"_trig_lim",genText("Threshold","Порог"),"_trig_up",genText("Above","Выше"),
        "_round_val",genText("Rounding","Округление"),"_round_inv",genText("Reciprocal","Обратный шаг"),
        "_imp_edge",genText("Pulse mode","Режим счёта"),"_imp_rstval",genText("Reset value","Значение сброса"));
    if(strpos(attr,"_poly_")==0 && attr!="_poly_grade") return genText("Coefficient ","Коэффициент ")+substr(attr,6);
    return mappingHasKey(labels,attr)?(string)labels[attr]:attr;
}

string ceEditConversion(mapping &snapshot, string tag, string address, string field, mapping proposed, bool apply, string &actual) {
    string cfg=ceConfig(field);
    mapping row=snapshot[tag], original=row["conversions"][cfg];
    // Не объединяем правки с посторонними изменениями соседних шагов.
    dyn_anytype steps=original["steps"];
    for(int i=1;i<=mappinglen(proposed);i++) {
        string name=mappingGetKey(proposed,i);
        if(ceConfig(name)!=cfg || !mappingHasKey(row["cells"],name) || row["cells"][name]["reason"]!="")
            return genText("Field outside the selection","Поле вне выборки");
        steps[ceDetail(name)][ceAttribute(name)]=proposed[name];
    }
    mapping changes=makeMapping("steps",steps), before, after;
    int driver;
    string why=cvPlan(address,row["kind"],cfg,changes,true,before,after,driver);
    if(why!="") return why;
    if(original["driver"]!=driver || !cvSame(before,original))
        return genText("Driver or conversion changed. Reload the table","Драйвер или преобразование изменились. Перечитайте таблицу");
    actual=vrText(after["steps"][ceDetail(field)][ceAttribute(field)]);
    if(!apply) return "";
    why=cvApply(address,row["kind"],cfg,after,row["sysId"],makeMapping("before",original));
    if(why!="") return why;
    after["driver"]=driver;
    snapshot[tag]["conversions"][cfg]=after;
    for(int i=1;i<=mappinglen(proposed);i++) {
        string name=mappingGetKey(proposed,i);
        snapshot[tag]["cells"][name]["text"]=vrText(after["steps"][ceDetail(name)][ceAttribute(name)]);
    }
    return "";
}

string ceGroup(string key) {
    int n = ceDetail(key);
    if (!n) return "";
    if (cvConfig(ceConfig(key))) return genText("Step ","Шаг ")+(string)n;
    if (ceConfig(key)==CONFIG_U_RANGE_NAME) return genText("Access level ","Уровень доступа ")+(string)n;
    return (ceConfig(key) == "_alert_hdl" ? genText("Range ", "Диапазон ") : ceConfig(key) == "_archive" ? genText("Group ", "Группа ") : genText("Detail ", "Деталь ")) + (string)n;
}

string ceLeafLabel(string key) {
    const mapping labels = makeMapping("_value",genText("Value", "Значение"),"_description",genText("Description", "Описание"),"_unit",genText("Unit", "Единица"),"_alias",genText("Alias", "Псевдоним"),
        "_format",genText("Format", "Формат"),"_type",genText("Type", "Тип"),"_active",genText("Active", "Активность"),"_archive",genText("Archiving", "Архивация"),"_text",genText("Alert text", "Текст тревоги"),
        "_went_text",genText("Alert cleared text", "Текст ухода тревоги"),"_l_limit",genText("Lower limit", "Нижняя граница"),"_u_limit",genText("Upper limit", "Верхняя граница"),
        "_l_incl",genText("Include lower limit", "Включая нижнюю границу"),"_u_incl",genText("Include upper limit", "Включая верхнюю границу"),"_num_ranges",genText("Range count", "Число диапазонов"),
        "_std_type",genText("Smoothing type", "Тип сглаживания"),"_std_tol",genText("Smoothing tolerance", "Допуск сглаживания"),"_std_time",genText("Smoothing time", "Время сглаживания"));
    string attr = ceAttribute(key);
    if (cvConfig(ceConfig(key))) return ceConvLabel(key);
    if (ceConfig(key)==dvConfig) {
        if (attr=="_value") return genText("Default value","Подстановка");
        if (attr=="_set_ibit") return genText("If invalid","При недостоверности");
        if (attr=="_set_pvrange") return genText("If outside PV","При выходе за PV");
    }
    if (vrSection(ceConfig(key))) {
        if (attr=="_min") return genText("Minimum","Минимум");
        if (attr=="_max") return genText("Maximum","Максимум");
        if (attr=="_incl_min") return genText("Include minimum","Включать минимум");
        if (attr=="_incl_max") return genText("Include maximum","Включать максимум");
        if (attr=="_neg") return genText("Invert","Инверсия");
        if (attr=="_ignor_inv") return genText("Ignore violations","Игнорировать выход");
        if (attr=="_set") return genText("Value set","Набор значений");
        if (attr=="_match") return genText("Pattern","Шаблон");
    }
    if (key == "_original.._active") return genText("Signal active","Активность сигнала");
    if (key == "_original.._exp_inv") return genText("Manually invalid","Ручная недостоверность");
    if (key == "_original.._invalid") return genText("Invalid (combined)","Недостоверность (итог)");
    if (key == "_original.._aut_inv") return genText("Automatically invalid","Автоматическая недостоверность");
    if (key == "_original.._stime_inv") return genText("Invalid time","Недостоверное время");
    if (key == "_original.._bad") return genText("Bad quality","Плохое качество");
    if (key == "_dp_fct.._param") return genText("Inputs p (JSON)","Входы p (JSON)");
    if (key == "_dp_fct.._global") return genText("Initial values g (JSON)","Начальные значения g (JSON)");
    if (key == "_dp_fct.._fct") return genText("Expression","Формула");
    if (key == "_dp_fct.._stat_type") return genText("Statistics (JSON)","Статистика (JSON)");
    if (key == "_dp_fct.._interval") return genText("Calculation interval, s","Интервал расчёта, с");
    if (key == "_dp_fct.._delay") return genText("Delay, s","Задержка, с");
    if (key == "_dp_fct.._read_archive") return genText("Initialize from archive","Загрузка из архива");
    if (key == "_dp_fct.._interm_res") return genText("Intermediate results","Промежуточные результаты");
    if (key == "_dp_fct.._interm_res_cyc") return genText("Intermediate cycle, s","Промежуточный период, с");
    if (key == "_dp_fct.._old_new_compare") return genText("Compare values","Сравнивать значения");
    if (key == "_alert_hdl.._text0") return genText("State 0 text", "Текст состояния 0");
    if (key == "_alert_hdl.._text1") return genText("State 1 text", "Текст состояния 1");
    if (ceConfig(key) == "_alert_hdl" && attr == "_text") return genText("Incoming alert text", "Текст прихода тревоги");
    if (key == ceReferenceField) return genText("Address reference", "Строка адреса");
    if (key == cePollField) return genText("Poll group", "Группа опроса");
    if (key == "_smooth.._deriv_limit") return genText("Rate threshold","Порог скорости изменения");
    if (key == "_smooth.._deriv_time") return genText("Rate interval, s","Интервал изменения, с");
    if (key == "_smooth.._deriv_tol1") return genText("Rate tolerance 1","Допуск 1");
    if (key == "_smooth.._deriv_tol2") return genText("Rate tolerance 2","Допуск 2");
    if (key == "_smooth.._flut_time") return genText("Flicker interval, s","Подавление дребезга, с");
    if (key == "_smooth.._old_new") return genText("Compare old and new","Сравнивать старое и новое");
    if (attr == "_std_time" && (ceConfig(key) == "_archive" || ceConfig(key) == "_smooth")) return genText("Smoothing time, s", "Время сглаживания, с");
    if (attr == "_class") return ceConfig(key) == "_archive" ? genText("Archive group", "Архивная группа") : genText("Alert class", "Класс тревоги");
    return mappingHasKey(labels,attr) ? (string)labels[attr] : attr;
}

string ceFieldLabel(string key) {
    string label = ceLegacyLabel(key);
    if (label != "") return label;
    string group = ceGroup(key);
    return ceConfig(key) + " / " + (group == "" ? "" : group + " / ") + ceLeafLabel(key);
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
        return genText("An alert in Para is awaiting acknowledgment. This field is read-only", "В Para осталась неквитированная тревога. Поле доступно только для просмотра");
    return genText("An alert in Para is still active. This field is read-only", "В Para осталась незавершённая тревога. Поле доступно только для просмотра");
}

// Фильтр отличает ошибку дополнительного чтения от обычного запрета записи.
// Уже полученное значение оставляем на экране вместе с причиной.
string ceReadIssue(mapping &cell, string reason) {
    cell["unavailable"] = true;
    return reason;
}

// Не открываем по одному суффиксу поля чужих конфигов, например класс архива.
// У двоичной сигнализации один класс и два текста, у диапазона — свой набор.
bool ceAlarmField(string field) {
    if (strpos(field,"_alert_hdl.") != 0) return false;
    if (field == "_alert_hdl.._class" || field == "_alert_hdl.._text0" || field == "_alert_hdl.._text1") return true;
    return regexpIndex("^_alert_hdl[.][1-9][0-9]*[.]_(class|text|went_text)$",field) == 0;
}

// Квитирования может ожидать другой диапазон. Состояния всех диапазонов
// и самого обработчика читаем у владельца одним запросом, в том числе через Dist.
string ceAlarmIdle(string base, bool active, int count, mapping &cell) {
    if (active)
        return genText("Disable alert handling in Para or apply a separate change to _alert_hdl.._active first", "Сначала отключите сигнализацию в Para или отдельной подтверждённой правкой поля _alert_hdl.._active");
    dyn_string paths = makeDynString(base + "._act_state");
    for (int i = 1; i <= count; i++) paths.append(base + (string)i + "._act_state");
    dyn_anytype states;
    int rc = dpGet(paths,states);
    string reason = ceError(rc,getLastError());
    if (reason != "") return ceReadIssue(cell,reason);
    string missing = genText("Could not read the alert state", "Не удалось прочитать состояние сигнализации");
    if (dynlen(states) != dynlen(paths)) return ceReadIssue(cell,missing);
    for (int i = 1; i <= dynlen(states); i++) {
        if (getType(states[i]) == ANYTYPE_VAR) return ceReadIssue(cell,missing);
        reason = ceAlarmStateReason((int)states[i]);
        if (reason != "") return reason;
    }
    return "";
}

string ceAlarmDisplay(string field, anytype raw, string owner) {
    if (ceAttribute(field) != "_class") return (string)((langString)raw);
    string ref = raw;
    if (ref == "" || genOwner(ref) != owner) return ref;
    return dpSubStr(ref,DPSUB_DP);
}

// Одна проверка состояния на DPE при заполнении таблицы. При предпросмотре
// и записи ceCell получает новый снимок, в том числе свежие переводы.
mapping ceAlarmCell(string tag, string field, mapping &layout, mapping &access) {
    string cfg = "_alert_hdl..", owner = genOwner(tag);
    int n = ceDetail(field);
    bool binary = n == 0;
    string part = binary ? cfg : "_alert_hdl." + (string)n + ".";
    string stale = genText("Alert configuration changed. Reload the table", "Конфиг сигнализации изменился. Прочитайте таблицу заново");
    if (!mappingHasKey(layout,field) || !mappingHasKey(layout,cfg+"_type")) return ceUnreadField(stale);
    int slot = layout[cfg+"_type"];
    mapping cell = makeMapping("slotType",slot,"present",true,"text",ceAlarmDisplay(field,layout[field],owner),
                               "reason",genText("Read-only for this alert type", "Для этого типа сигнализации доступен только просмотр"));
    if (slot != (binary ? DPCONFIG_ALERT_BINARYSIGNAL : DPCONFIG_ALERT_NONBINARYSIGNAL) ||
        !mappingHasKey(layout,cfg+"_multi_instance") || layout[cfg+"_multi_instance"]) return cell;
    if (!mappingHasKey(layout,cfg+"_active") || !mappingHasKey(layout,part+"_class") ||
        (!binary && (!mappingHasKey(layout,cfg+"_num_ranges") || !mappingHasKey(layout,part+"_type") ||
                     n > (int)layout[cfg+"_num_ranges"]))) return ceUnreadField(stale);
    if (!mappingHasKey(access,"reason")) {
        int count = binary ? 0 : (int)layout[cfg+"_num_ranges"];
        string reason = ceAlarmIdle(tag+":_alert_hdl.",layout[cfg+"_active"],count,access);
        access["reason"] = reason;
    }
    cell["reason"] = access["reason"];
    if (mappingHasKey(access,"unavailable")) cell["unavailable"] = true;
    if (cell["reason"] != "") return cell;
    string ref = layout[part+"_class"];
    if (ref != "" && genOwner(ref) != owner) {
        cell["reason"] = genText("The alert class belongs to another system", "Класс тревоги принадлежит другой системе");
        return cell;
    }
    // Тот же номер диапазона после правки в Para может означать другие пределы.
    // Проверяем привязку к классу и границы, не перезаписывая эти атрибуты.
    mapping context = makeMapping(part+"_class",ref);
    dyn_string keys = binary ? makeDynString(cfg+"_ok_range") :
        makeDynString(cfg+"_num_ranges",cfg+"_discrete_states",part+"_type",part+"_l_limit",
                      part+"_u_limit",part+"_l_incl",part+"_u_incl",part+"_hyst_type");
    for (int i = 1; i <= dynlen(keys); i++)
        if (mappingHasKey(layout,keys[i])) context[keys[i]] = layout[keys[i]];
    if (!binary && ceAttribute(field) == "_class") {
        // У числовой сигнализации должен остаться диапазон без класса (норма).
        // Перед записью проверяем также изменения классов в других диапазонах.
        for (int i = 1; i <= (int)layout[cfg+"_num_ranges"]; i++) {
            string other = "_alert_hdl." + (string)i + "._class";
            if (!mappingHasKey(layout,other)) return ceUnreadField(stale);
            context[other] = (string)layout[other];
        }
    }
    cell["alarm"] = context;
    if (ceAttribute(field) != "_class") {
        langString msg = layout[field];
        cell["language"] = getActiveLang();
        cell["translations"] = (dyn_string)msg;
        if ((int)cell["language"] < 0)
            cell["reason"] = genText("Cannot determine the current language", "Не определён текущий язык");
    }
    return cell;
}

int ceNormalRanges(mapping context) {
    int count = 0;
    for (int i = 1; i <= mappinglen(context); i++) {
        string name = mappingGetKey(context,i);
        if (ceAttribute(name) == "_class" && context[name] == "") count++;
    }
    return count;
}

string ceNormalRangeRequired() {
    return genText("Keep at least one normal range without an alert class", "Оставьте хотя бы один диапазон нормы без класса тревоги");
}

// Два смежных диапазона без гистерезиса задают одну границу двумя атрибутами.
// Для проверки порядка сохраняем также внешние границы, где они определены.
string ceReadBoundary(string tag, int kind, int n, mapping &cell) {
    string base = tag + ":_alert_hdl.", prev = base + (string)(n-1) + ".", curr = base + (string)n + ".";
    int count, cfg, prevMode, currMode;
    bool discrete, multi, active, prevIncl, currIncl;
    anytype prevHi, currLo;
    int rc = dpGet(base + "._type",cfg,base + "._num_ranges",count,base + "._multi_instance",multi,
                   base + "._discrete_states",discrete,base + "._active",active);
    string reason = ceError(rc,getLastError());
    if (reason != "") return ceReadIssue(cell,reason);
    if (!ceNumeric(kind) || cfg != DPCONFIG_ALERT_NONBINARYSIGNAL || discrete || multi || n <= 1 || n > count)
        return genText("Only shared limits between continuous ranges can be edited", "Доступно только для общей границы непрерывных диапазонов");
    reason = ceAlarmIdle(base,active,count,cell);
    if (reason != "") return reason;
    rc = dpGet(prev + "_hyst_type",prevMode,curr + "_hyst_type",currMode,
               prev + "_u_limit",prevHi,curr + "_l_limit",currLo,prev + "_u_incl",prevIncl,curr + "_l_incl",currIncl);
    reason = ceError(rc,getLastError());
    if (reason != "") return ceReadIssue(cell,reason);
    if (prevMode != 0 || currMode != 0 || prevHi != currLo || prevIncl == currIncl)
        return genText("The ranges have separate limits or use hysteresis", "Границы диапазонов заданы раздельно или используется гистерезис");
    cell["count"] = count;
    cell["lowerInclusive"] = currIncl;
    cell["coupled"] = "_alert_hdl." + (string)(n-1) + "._u_limit";
    cell["text"] = ceScalarText(kind,currLo);
    if (n > 2) {
        anytype lower;
        rc = dpGet(prev + "_l_limit",lower);
        reason = ceError(rc,getLastError());
        if (reason != "") return ceReadIssue(cell,reason);
        cell["min"] = lower;
    }
    if (n < count) {
        anytype upper;
        rc = dpGet(curr + "_u_limit",upper);
        reason = ceError(rc,getLastError());
        if (reason != "") return ceReadIssue(cell,reason);
        cell["max"] = upper;
    }
    return "";
}

mapping ceNativeCell(string tag, int kind, string field) {
    anytype value;
    int rc = 0;
    if (field == ceAliasField) value = dpGetAlias(tag);
    else rc = dpGet(tag + ":" + field,value);
    string why = ceError(rc,getLastError());
    mapping cell = makeMapping("text","","reason",why,"slotType",0,"present",true);
    if (why != "") return ceUnreadField(why);
    cell["text"] = ceDisplay(value);
    if (field == ceAliasField) return cell;
    if (ceConfig(field) == "_original" && sgStatus.contains(ceAttribute(field))) {
        cell["text"] = ceScalarText(DPEL_BOOL,value);
        if (!sgSwitches.contains(ceAttribute(field))) cell["reason"] = genText("Read-only","Только для просмотра");
        return cell;
    }
    if (ceConfig(field) == CONFIG_DP_FCT_NAME) {
        mapping fn;
        string reason = sgReadFunction(tag,fn);
        string attr = ceAttribute(field);
        if (reason != "") cell["reason"] = reason;
        else if (!mappingHasKey(fn,attr)) cell["reason"] = genText("Not configured","Не настроено");
        else {
            cell["text"] = sgText(fn[attr]);
            cell["function"] = fn;
            dyn_string statistical=statKeys();
            if ((attr != "_fct" && attr != "_param" && attr != "_global" && attr != "_old_new_compare" && !statistical.contains(attr)) ||
                !sgFunctionKind(kind))
                cell["reason"] = genText("Read-only","Только для просмотра");
        }
        return cell;
    }
    if (field == "_alert_hdl.._active") {
        cell["text"] = ceScalarText(DPEL_BOOL,value);
        int cfg;
        rc = dpGet(tag + ":_alert_hdl.._type",cfg);
        cell["slotType"] = cfg;
        cell["reason"] = ceError(rc,getLastError());
        if (cell["reason"] != "") cell["unavailable"] = true;
        else if (cfg == DPCONFIG_NONE) cell["reason"] = genText("Alert handling is not configured", "Сигнализация не настроена");
    } else if (ceConfig(field) == "_alert_hdl" && ceAttribute(field) == "_l_limit" && ceDetail(field) > 1) {
        string whyBound = ceReadBoundary(tag,kind,ceDetail(field),cell);
        cell["reason"] = whyBound;
    } else if (ceConfig(field) == "_alert_hdl" && ceAttribute(field) == "_u_limit" && ceNumeric(kind)) {
        cell["reason"] = genText("Read-only. Edit the lower limit of the next range to change this shared limit", "Только для просмотра. Общая граница меняется через нижний порог следующего диапазона");
    } else cell["reason"] = genText("Read-only", "Только для просмотра");
    return cell;
}

// Изменяем только поля уже настроенной группы значений. Тип архива,
// тип процедуры, число групп и активность в редакторе не записываются.
const string ceArchiveSwitch = "_archive.._archive";
const dyn_string ceArchiveAttrs = makeDynString("_class","_std_type","_std_tol","_std_time");

bool ceArchiveField(string field) {
    return field == ceArchiveSwitch ||
           (ceConfig(field) == "_archive" && ceDetail(field) > 0 && ceArchiveAttrs.contains(ceAttribute(field)));
}

// Архив и драйвер используют одни и те же типы для параметров стандартного сглаживания.
string ceSettingText(string field, anytype value) {
    string attr = ceAttribute(field);
    if (field == ceArchiveSwitch) return ceScalarText(DPEL_BOOL,value);
    if (attr == "_class") return (string)value == "" ? "" : dpSubStr((string)value,DPSUB_DP);
    if (!smInterval(attr)) return ceDisplay(value);
    // OA хранит длительность в time. Пользователь вводит секунды, без даты и часового пояса.
    string seconds;
    sprintf(seconds,"%.9f",(float)value);
    seconds.replace(",",".");
    return strrtrim(strrtrim(seconds,"0"),".");
}

// У групп значений и тревог один тип DP. Для проверки ячейки достаточно
// isAlert. Остальные поля читаем только при открытии меню, одним dpGet.
string ceReadGroupFields(dyn_string groups, dyn_anytype &fields, bool menu = false) {
    dyn_string paths;
    int count = dynlen(groups);
    for (int i = 1; i <= count; i++) paths.append(groups[i]+".isAlert");
    if (menu) {
        for (int i = 1; i <= count; i++) paths.append(groups[i]+".active");
        for (int i = 1; i <= count; i++) paths.append(groups[i]+".groupName");
    }
    if (!count) return "";
    int rc = dpGet(paths,fields);
    string why = ceError(rc,getLastError());
    if (why != "") return why;
    string missing = genText("Cannot read the NGA group settings", "Не удалось прочитать параметры групп NGA");
    if (dynlen(fields) != dynlen(paths)) return missing;
    for (int i = 1; i <= count; i++) {
        if (getType(fields[i]) != BOOL_VAR) return missing;
        if (menu && (getType(fields[count+i]) != BOOL_VAR || getType(fields[2*count+i]) != STRING_VAR)) return missing;
    }
    return "";
}

// NGA резервирует суффикс _2 в имени DP для второго узла пары.
// groupName в БД может совпадать у обоих узлов и сам может оканчиваться на _2.
// Принадлежность узлу не говорит о том, какой сервер сейчас активен.
string ceArchiveGroupLabel(string name, string dbName, bool enabled) {
    dbName.replace("\r"," ");
    dbName.replace("\n"," ");
    dbName.replace("\t"," ");
    if (dbName == "") dbName = genText("(not set)","(не задано)");
    string node = patternMatch("*_2",name) ? genText("Node 2 (redundant peer)","Узел 2 (резерв)") : genText("Node 1","Узел 1");
    return name + genText(" · DB group — "," · Имя в БД — ") + dbName + " · " + node +
           (enabled ? "" : genText(" · Disabled"," · Отключена"));
}

string ceArchiveGroups(string owner, dyn_string &choices, dyn_string &labels, dyn_bool &enabled) {
    choices.clear();
    labels.clear();
    enabled.clear();
    dyn_string names = dpNames(owner+"*","_NGA_Group",false), groups;
    string reason = ceError(0,getLastError());
    if (reason != "") return reason;
    for (int i = 1; i <= dynlen(names); i++)
        if (genOwner(names[i]) == owner) groups.append(names[i]);
    dyn_anytype fields;
    dynSort(groups);
    reason = ceReadGroupFields(groups,fields,true);
    if (reason != "") return reason;
    // Подпись нужна только для выбора. В поле заполнения передаём исходное имя DP.
    int count = dynlen(groups);
    for (int i = 1; i <= count; i++) {
        if ((bool)fields[i]) continue;
        string name = dpSubStr(groups[i],DPSUB_DP);
        bool active = fields[count+i];
        choices.append(name);
        enabled.append(active);
        labels.append(ceArchiveGroupLabel(name,fields[2*count+i],active));
    }
    return "";
}

// Общий флаг действует на все группы DPE. Для него сверяем все назначения,
// для параметра одной группы — её собственные настройки и общий флаг.
// useNGA() описывает только проект текущего процесса.
mapping ceArchiveCell(string tag, string field, mapping &layout) {
    bool toggle = field == ceArchiveSwitch;
    mapping cell = makeMapping("text","","slotType",0,"present",false,"reason",genText("Archive or group not configured", "Архив или группа не настроены"));
    if (!mappingHasKey(layout,field)) return cell;
    cell["present"] = true;
    cell["text"] = ceSettingText(field,layout[field]);
    string owner = genOwner(tag);
    cell["reason"] = genText("Only existing NGA value archive groups on this system can be edited",
                             "Редактировать можно только существующие группы архива значений NGA этой системы");
    if (layout["_archive.._type"] != DPCONFIG_DB_ARCHIVEINFO || (owner == getSystemName() && !useNGA()) ||
        !mappingHasKey(layout,ceArchiveSwitch) || !mappingHasKey(layout,"_archive.._num_proc")) return cell;
    int count = layout["_archive.._num_proc"], detail = ceDetail(field);
    if (count < 1 || detail > count) return cell;
    mapping state = makeMapping(ceArchiveSwitch,ceSettingText(ceArchiveSwitch,layout[ceArchiveSwitch]),
                                "_archive.._num_proc",count);
    dyn_string groups;
    for (int n = (toggle ? 1 : detail); n <= (toggle ? count : detail); n++) {
        string base = "_archive." + (string)n + ".";
        if (!mappingHasKey(layout,base+"_type") || !mappingHasKey(layout,base+"_class")) return cell;
        // Excel выгружает обычную группу с типом 15, со сглаживанием — с типом 3.
        // Оба варианта ссылаются на группу NGA. Смену типа извне считаем конфликтом.
        int proc = layout[base+"_type"];
        if (proc != DPATTR_ARCH_PROC_VALARCH && proc != DPATTR_ARCH_PROC_SIMPLESM) return cell;
        state[base+"_type"] = proc;
        string group = layout[base+"_class"];
        if (group == "" || genOwner(group) != owner || !importReferenceExists(group,"_NGA_Group")) return cell;
        groups.append(group);
        for (int i = 1; i <= dynlen(ceArchiveAttrs); i++) {
            string key = base + ceArchiveAttrs[i];
            if (!mappingHasKey(layout,key)) return cell;
            state[key] = ceSettingText(key,layout[key]);
        }
    }
    if (toggle) {
        dyn_anytype flags;
        string why = ceReadGroupFields(groups,flags);
        if (why != "") return ceUnreadField(why);
        for (int i = 1; i <= dynlen(flags); i++) if ((bool)flags[i]) return cell;
    }
    cell["slotType"] = toggle ? DPCONFIG_DB_ARCHIVEINFO : (int)state["_archive."+(string)detail+"._type"];
    cell["archive"] = state;
    cell["reason"] = "";
    return cell;
}

const dyn_string ceSmoothFields = makeDynString("_smooth.._std_type","_smooth.._std_tol","_smooth.._std_time",
    "_smooth.._deriv_limit","_smooth.._deriv_time","_smooth.._deriv_tol1","_smooth.._deriv_tol2",
    "_smooth.._flut_time","_smooth.._old_new");

mapping ceSmoothCell(int kind, string field, mapping &layout, int driver) {
    mapping cell = makeMapping("text",ceSettingText(field,layout[field]),"present",true,
                               "slotType",layout["_smooth.._type"],"driver",driver,"reason","");
    dyn_string keys = smKeys(cell["slotType"]);
    if (!keys.contains(ceAttribute(field))) {
        cell["reason"] = genText("Field unavailable for this smoothing type", "Поле недоступно для этого типа сглаживания");
        return cell;
    }
    mapping state;
    for (int i = 1; i <= dynlen(keys); i++) {
        string key = "_smooth.." + keys[i];
        if (!mappingHasKey(layout,key)) {
            cell["reason"] = genText("The driver did not return all smoothing settings", "Драйвер не вернул все параметры сглаживания");
            return cell;
        }
        state[key] = ceSettingText(key,layout[key]);
    }
    cell["smooth"] = state;
    if (cell["slotType"] == DPCONFIG_SMOOTH_SIMPLE_MAIN)
        cell["reason"] = smAccess(kind,field,(int)state["_smooth.._std_type"]);
    return cell;
}

// В _address хранится ссылка на DP вида «Система:_Группа». В редакторе и JSON
// используем короткое имя, как в distReadAddress. Снимаем только первый знак «_».
string cePollGroups(string owner, dyn_string &groups) {
    groups.clear();
    dyn_string names = dpNames(owner+"_*","_PollGroup",false);
    string why = ceError(0,getLastError());
    if (why != "") return why;
    for (int i = 1; i <= dynlen(names); i++) {
        if (genOwner(names[i]) != owner) continue;
        string name = dpSubStr(names[i],DPSUB_DP);
        if (name.length() > 1 && genRelativeName(substr(name,1))) groups.append(substr(name,1));
    }
    dynSort(groups);
    return "";
}

// Привязываем ячейку к действующему назначению драйвера и всем параметрам адреса.
// Если адрес принадлежит другому драйверу, его строка по-прежнему видна в таблице.
mapping ceAddressCell(string tag, string field, string shown = "") {
    mapping a, d;
    string why = distReadAddress(tag,a,d);
    mapping cell = makeMapping("text",shown,"present",true,"slotType",0,"reason",why);
    if (why != "") {
        cell["unavailable"] = true;
        return cell;
    }
    if (!mappinglen(a)) {
        cell["present"] = false;
        cell["reason"] = genText("Not configured", "Не настроено");
        return cell;
    }
    cell["slotType"] = a["_type"];
    cell["text"] = a[ceAttribute(field)];
    if (a["_drv_ident"] != "MODBUS")
        cell["reason"] = genText("Only MODBUS addresses can be edited", "Можно изменять только адреса MODBUS");
    else if (a["_active"])
        cell["reason"] = genText("Disable the address before editing it", "Сначала отключите адрес отдельной операцией");
    else if (field == cePollField && a["_direction"] != DPATTR_ADDR_MODE_INPUT_POLL && a["_direction"] != DPATTR_ADDR_MODE_IO_POLL)
        cell["reason"] = genText("This address does not use polling", "Этот адрес работает без опроса");
    else {
        cell["address"] = a;
        cell["distrib"] = d;
    }
    return cell;
}

// Номера преобразований из modDrvPara.ctl. Автовыбор и специальные
// преобразования, для которых драйвер сам задаёт совместимость, оставляем ему.
bool ceModbusFunction(int fc, int trafo) {
    if (trafo < 561 || trafo > 577 || trafo == 573) return true;
    switch (fc) {
        case 1: case 2: case 15: return trafo == 567; // Катушки и дискретные входы: boolean.
        case 5: return trafo == 568; // Одна катушка: boolean as byte.
        case 6: return trafo == 561 || trafo == 563 || trafo == 565 || trafo == 567;
        case 7: return trafo == 565 || trafo == 567;
        case 24: return trafo != 568 && trafo < 575; // MOD10 использует FC3, FC4 или FC16.
        default: return trafo != 568;
    }
}

string ceCheckReference(string owner, int driver, mapping &a) {
    // Формат штатного адреса MODBUS 3.18. Суффикс задаёт длину STRING/BLOB в байтах.
    string ref = a["_reference"];
    if (regexpIndex("^[MU][.][0-9]+[.][0-9]+[.][0-9]+(:[0-9]+)?$",ref) != 0)
        return genText("Invalid MODBUS reference", "Неверная строка адреса MODBUS");
    dyn_string parts = strsplit(ref,"."), reg = strsplit(parts[4],":");
    if ((float)reg[1] > 65535 || (float)parts[3] > 255)
        return genText("MODBUS register or function code out of range", "Номер регистра или код функции MODBUS вне диапазона");
    int fc = (int)parts[3], trafo = a["_datatype"];
    if (parts[1] == "M" && !ceModbusFunction(fc,trafo))
        return genText("MODBUS function code is incompatible with the address transformation",
                       "Код функции MODBUS несовместим с типом преобразования адреса");
    if (dynlen(reg) > 1) {
        if ((trafo != 569 && trafo != 570) || parts[1] != "M" || (float)reg[2] < 1 || (float)reg[2] > 240)
            return genText("Use a length of 1–240 bytes only for STRING or BLOB register transfers",
                           "Длину от 1 до 240 байт можно указать только для передачи STRING или BLOB через регистры");
    }
    if (a["_direction"] == DPATTR_ADDR_MODE_INPUT_SPONT && fc == 15 && (int)reg[1] % 16 != 0)
        return genText("Spontaneous FC15 input requires a reference number divisible by 16",
                       "Для спонтанного ввода с FC15 номер адреса должен быть кратен 16");
    return distAddressReference(owner,driver,a);
}

bool ceMissingConfigKey(int rc, dyn_errClass errors) {
    return rc == -1 && dynlen(errors) == 1 && getErrorCatalog(errors[1]) == "pv2admin" && getErrorCode(errors[1]) == 46;
}

// paCfgReadValue по имени учитывает приоритет файлов, но пропускает строки с именем хоста.
// Если такие строки могут дать другое значение, закрываем только редактирование описания.
string ceDescriptionSetting(dyn_string files,string section,string key,string fallback,string &value) {
    int rc = paCfgReadValue(files,section,key,value);
    dyn_errClass errors = getLastError();
    if (rc != 0 && !ceMissingConfigKey(rc,errors)) return ceError(rc,errors);
    if (rc != 0) value = fallback;
    for (int i = 1; i <= dynlen(files); i++) {
        if (access(files[i],R_OK) < 0) return genText("Cannot read config file ", "Не удалось прочитать файл настроек ") + files[i];
        dyn_string names, values;
        rc = paCfgReadValue(files[i],section,names,values);
        errors = getLastError();
        if (ceMissingConfigKey(rc,errors)) continue;
        if (rc != 0 || dynlen(names) != dynlen(values)) return genText("Cannot read config section ", "Не удалось прочитать раздел настроек ") + section;
        int count = 0;
        bool differs = false;
        for (int j = 1; j <= dynlen(names); j++) {
            if (strtolower(names[j]) != strtolower(key)) continue;
            count++;
            if (values[j] != value) differs = true;
        }
        if (!differs) continue;
        dyn_string unqualified;
        rc = paCfgReadValueList(files[i],section,key,unqualified);
        errors = getLastError();
        if (rc != 0 && !ceMissingConfigKey(rc,errors)) return ceError(rc,errors);
        if (count != dynlen(unqualified)) return genText("Cannot verify the host-specific setting ", "Не удалось подтвердить настройку для конкретного хоста ") + key;
    }
    return "";
}

// API описания и формата разбирает составной комментарий разделителем менеджера-клиента.
// Для удалённой системы оператор явно указывает разделитель её проекта в конфиге клиента.
string ceDescriptionSeparator(string owner, string &separator) {
    dyn_string files = paCurrentConfigFiles();
    dyn_errClass errs = getLastError();
    if (!dynlen(files) || dynlen(errs)) return genText("Cannot read the manager configuration", "Не удалось прочитать конфигурацию менеджера");
    string local;
    string why = ceDescriptionSetting(files,"general","DpCommentSeparator","@",local);
    if (why != "") return why;
    if (strlen(local) != 1) return genText("Invalid DpCommentSeparator", "Некорректный DpCommentSeparator");
    if (owner != getSystemName()) {
        string key = "descriptionSeparator_" + (string)getSystemId(owner), declaration;
        why = ceDescriptionSetting(files,"paraGenerator",key,"",declaration);
        if (why != "") return why;
        if (declaration != owner + local)
            return genText("Check the target system's DpCommentSeparator and set [paraGenerator] ", "Сверьте DpCommentSeparator целевой системы и задайте у клиента [paraGenerator] ") +
                key + genText(" to the system name, colon and separator. It must match the client.", " — имя системы, двоеточие и разделитель. Разделитель должен совпадать с клиентским.");
    }
    separator = local;
    return "";
}

// dpNames возвращает корневой DPE и без конечной точки. API конфигов требует её
// и при перечислении полей, и при чтении идентификатора элемента перед записью.
string ceDpeTag(string tag) {
    string relative = substr(tag,strpos(tag,":")+1);
    return strpos(relative,".") < 0 ? tag + "." : tag;
}

bool ceSeparatedText(string field) {
    return field == ceDescriptionField || field == ceFormatField;
}

// Для широких чисел %d выводит только младшие 32 бита. Указываем размер и знак явно.
// Диапазоны ширины и точности соответствуют полям формата в Para.
// Маску предлагаем только для чисел и строк, для которых она меняет вывод dpValToString.
string ceFormatConversions(int kind) {
    const dyn_int integers = makeDynInt(DPEL_INT,DPEL_INT_STRUCT,DPEL_DYN_INT,DPEL_DYN_INT_STRUCT);
    const dyn_int unsigneds = makeDynInt(DPEL_UINT,DPEL_UINT_STRUCT,DPEL_DYN_UINT,DPEL_DYN_UINT_STRUCT);
    const dyn_int longs = makeDynInt(DPEL_LONG,DPEL_LONG_STRUCT,DPEL_DYN_LONG,DPEL_DYN_LONG_STRUCT);
    const dyn_int ulongs = makeDynInt(DPEL_ULONG,DPEL_ULONG_STRUCT,DPEL_DYN_ULONG,DPEL_DYN_ULONG_STRUCT);
    const dyn_int floats = makeDynInt(DPEL_FLOAT,DPEL_FLOAT_STRUCT,DPEL_DYN_FLOAT,DPEL_DYN_FLOAT_STRUCT);
    const dyn_int strings = makeDynInt(DPEL_STRING,DPEL_LANGSTRING,DPEL_STRING_STRUCT,DPEL_LANGSTRING_STRUCT,
        DPEL_DYN_STRING,DPEL_DYN_LANGSTRING,DPEL_DYN_STRING_STRUCT,DPEL_DYN_LANGSTRING_STRUCT);
    if (integers.contains(kind)) return "d";
    if (unsigneds.contains(kind)) return "u";
    if (longs.contains(kind)) return "ld";
    if (ulongs.contains(kind)) return "lu";
    if (floats.contains(kind)) return "fe";
    if (strings.contains(kind)) return "s";
    return "";
}

string ceCheckFormat(int kind, string mask) {
    string conversions = ceFormatConversions(kind);
    if (conversions == "") return genText("Read-only for this DPE type", "Для этого типа DPE доступен только просмотр");
    if (mask == "") return "";
    // dpSetFormat принимает даже произвольный текст. Проверяем маску до записи.
    string syntax = conversions == "fe" ? "^%[0-9]{0,4}([.][0-9]{1,2})?[fe]$" : "^%[0-9]{0,4}" + conversions + "$";
    int last = strlen(mask)-1, dot = strpos(mask,".");
    if (regexpIndex(syntax,mask) != 0 || strpos(conversions,substr(mask,last,1)) < 0) {
        string example = conversions == "fe" ? "%8.2f, %9.3e" : "%6" + conversions;
        if (conversions != "fe" && regexpIndex("^%[0-9]{0,4}d$",mask) == 0)
            example = substr(mask,0,last) + conversions;
        return genText("Enter a format for this DPE type, e.g. ", "Введите формат для этого типа DPE, например ") + example;
    }
    int suffixLength = conversions == "fe" ? 1 : strlen(conversions);
    int digits = (dot < 0 ? strlen(mask)-suffixLength : dot)-1;
    if ((digits > 0 && (int)substr(mask,1,digits) > 1024) ||
        (dot >= 0 && (int)substr(mask,dot+1,last-dot-1) > 20))
        return genText("Maximum width is 1024 and maximum precision is 20", "Максимальная ширина — 1024, точность — 20");
    return "";
}

// Режим -2 возвращает собственный текст, включая пустой перевод без подстановки.
mapping ceCommonTextCell(langString own, string separator, string field, int kind) {
    int language = getActiveLang();
    string why;
    if (language < 0) why = genText("Cannot determine the current language", "Не определён текущий язык");
    else if (field == ceFormatField && ceFormatConversions(kind) == "")
        why = genText("Read-only for this DPE type", "Для этого типа DPE доступен только просмотр");
    return makeMapping("text",(string)own,"slotType",0,"present",true,"language",language,
                       "translations",(dyn_string)own,"separator",separator,"reason",why);
}

// Для просмотра возвращаем также причину недоступности. Отсутствующий слот архива нельзя создать правкой ячейки.
// В дереве путь _u_range.5._min означает минимум для уровня доступа 5.
string ceRangeKey(string field) {
    return vrLevel(ceDetail(field))+ceAttribute(field);
}

mapping ceRangeCell(string field, mapping &range) {
    string key = ceRangeKey(field);
    if (!mappingHasKey(range,key)) return ceUnreadField(genText("Not configured","Не настроено"));
    string reason;
    if (field=="_default.._type") reason=genText("Fixed default value","Фиксированная подстановка");
    else if (ceAttribute(field)=="_type") reason=genText("Use JSON to change the mode","Режим можно сменить через JSON");
    return makeMapping("text",vrText(range[key]),"reason",reason,"slotType",range["_type"],"present",true);
}

// Снимок диапазона или подстановки общий для полей одной строки. Изменения min и max
// проверяем и отправляем вместе, даже если интервалы не пересекаются.
string ceEditRange(mapping &snapshot, string tag, string address, string field, mapping proposed,
                   bool apply, string &actual, mapping pendingPV) {
    string cfg = ceConfig(field);
    mapping row=snapshot[tag], changes, before, after;
    if (!mappingHasKey(row,"ranges") || !mappingHasKey(row["ranges"],cfg))
        return genText("Reload the configuration","Перечитайте конфиг");
    for (int i=1; i<=mappinglen(proposed); i++) {
        string name = mappingGetKey(proposed,i), attr = ceAttribute(name);
        if (ceConfig(name)!=cfg || !mappingHasKey(row["cells"],name) || row["cells"][name]["reason"]!="")
            return genText("Field outside the selection","Поле вне выборки");
        string text = proposed[name], key=ceRangeKey(name);
        if (attr=="_set" || (attr=="_value" && (dvItemKind(row["kind"]) || row["kind"]==DPEL_LANGSTRING))) {
            anytype decoded=jsonDecode(text);
            dyn_errClass errors=getLastError();
            if (dynlen(errors) || getType(decoded)!=DYN_ANYTYPE_VAR)
                return genText("Enter a JSON array, e.g. [1,2,3]","Введите массив JSON, например [1,2,3]");
            changes[key]=decoded;
        } else if (attr=="_match" || attr=="_value") changes[key]=text;
        else {
            anytype value;
            int kind = attr=="_min" || attr=="_max" ? (int)row["kind"] : DPEL_BOOL;
            string why=ceParse(kind,text,value);
            if (why!="") return key+" · "+why;
            changes[key]=value;
        }
    }
    string why=constraintPlan(address,row["kind"],cfg,changes,true,before,after,pendingPV);
    if (why!="") return why;
    if (!vrSame(row["ranges"][cfg],before))
        return genText("Configuration changed. Reload the table","Конфиг изменился. Прочитайте таблицу заново");
    actual=vrText(after[ceRangeKey(field)]);
    if (!apply) return "";
    why=constraintApply(address,row["kind"],cfg,changes,row["sysId"],makeMapping("before",before));
    if (why!="") return why;
    snapshot[tag]["ranges"][cfg]=after;
    for (int i=1;i<=mappinglen(proposed);i++) {
        string name=mappingGetKey(proposed,i);
        snapshot[tag]["cells"][name]=ceRangeCell(name,after);
    }
    return "";
}

// Форматы таблицы отделены от ceScalar: расширение Original value не меняет
// допустимые типы границ, настроек драйвера или подстановки.
bool ceOriginalEditable(int kind) {
    return ceScalar(kind) || dvItemKind(kind)!=0 || kind==DPEL_LANGSTRING || kind==DPEL_TIME ||
           kind==DPEL_BIT32 || kind==DPEL_BIT64 || kind==DPEL_CHAR || kind==DPEL_BLOB;
}

string ceKindLabel(int kind) {
    int item = dvItemKind(kind);
    string name = reviewTypeLabel((string)(item ? item : kind));
    int pos = strpos(name," (");
    if (pos>0) name=substr(name,0,pos);
    return item ? name+"[]" : name;
}

string ceOriginalHint(int kind) {
    if (kind==DPEL_TIME) return genText("UTC, e.g. 2026-12-16T12:30:00.000Z","Время UTC, например 2026-12-16T12:30:00.000Z");
    if (kind==DPEL_BLOB) return genText("Hex bytes, e.g. 0x0012. Use 0x to clear.","HEX-байты, например 0x0012. Для очистки введите 0x.");
    if (kind==DPEL_CHAR) return genText("One ASCII character or #0 to #255","Один символ ASCII или код от #0 до #255");
    if (kind==DPEL_BIT32 || kind==DPEL_BIT64) return genText("Unsigned decimal integer","Беззнаковое целое в десятичной записи");
    if (kind==DPEL_LANGSTRING) return genText("JSON array with one string per project language","Массив JSON из строк в порядке языков проекта. Укажите все переводы.");
    if (dvItemKind(kind)) return genText("JSON array. Use [] to clear.","Массив JSON. Для очистки введите [].");
    if (kind==DPEL_DPID) return genText("Link is read-only. Transfer links by name during JSON import.",
                                       "Ссылка доступна для чтения. Для переноса по имени используйте импорт JSON.");
    return "";
}

string ceOriginalText(int kind, anytype value) {
    if (ceScalar(kind)) return ceScalarText(kind,value);
    if (kind==DPEL_BIT32 || kind==DPEL_BIT64) return (string)(ulong)value;
    if (kind==DPEL_CHAR) {
        int n=(int)(char)value;
        if (n<0) n+=256;
        return n>=33 && n<=126 ? (string)(char)value : "#"+(string)n;
    }
    if (kind==DPEL_TIME) return formatTimeUTC("ISO",(time)value);
    if (kind==DPEL_BLOB) return "0x"+(string)(blob)value;
    if (kind==DPEL_LANGSTRING) return jsonEncode((dyn_string)value);
    if (dvItemKind(kind)) {
        return jsonEncode(value);
    }
    return ceDisplay(value);
}

string ceParseOriginal(int kind, string text, anytype &value) {
    if (ceScalar(kind)) return ceParse(kind,text,value);
    if (!ceOriginalEditable(kind)) return genText("Read-only","Только для просмотра");
    if (kind==DPEL_BLOB) {
        blob bytes;
        string why=decodeOriginalBlob(text,bytes);
        if (why=="") value=bytes;
        return why;
    }
    if (kind==DPEL_CHAR) {
        if (strlen(text)==1 && regexpIndex("^[ -~]$",text)==0) { value=(char)text; return ""; }
        if (regexpIndex("^#[0-9]{1,3}$",text)!=0) return ceOriginalHint(kind);
        text=substr(text,1);
    }
    anytype raw, parsed;
    if (dvItemKind(kind) || kind==DPEL_LANGSTRING) {
        raw=jsonDecode(text);
        dyn_errClass errors=getLastError();
        if (dynlen(errors) || getType(raw)!=DYN_ANYTYPE_VAR) return ceOriginalHint(kind);
    } else raw=text;
    string why=dvParse(kind,raw,parsed);
    if (why!="") return why;
    value=dvNative(kind,parsed);
    return "";
}

mapping ceCell(string tag, int kind, string key) {
    tag = ceDpeTag(tag);
    string field = ceNativeKey(key);
    if (isConstraint(ceConfig(field))) {
        mapping range;
        string why=constraintRead(tag,ceConfig(field),range);
        if (why!="") return ceUnreadField(why);
        return ceRangeCell(field,range);
    }
    if (ceAddressKeys.contains(field)) return ceAddressCell(tag,field);
    if (ceAlarmField(field)) {
        mapping layout, connections, unavailable, access;
        string why = ceLayout(tag,makeDynString("_alert_hdl"),layout,connections,unavailable);
        if (why != "") return ceUnreadField(why);
        return ceAlarmCell(tag,field,layout,access);
    }
    string shown, reason;
    int slotType = 0, language = -1;
    dyn_string translations;
    if (ceSeparatedText(field)) {
        string separator;
        reason = ceDescriptionSeparator(genOwner(tag),separator);
        if (reason != "") return ceUnreadField(reason);
        langString own;
        if (field == ceFormatField) own = dpGetFormat(tag,-2);
        else own = dpGetDescription(tag,-2);
        dyn_errClass errors = getLastError();
        if (dynlen(errors)) return ceUnreadField(getErrorText(errors));
        return ceCommonTextCell(own,separator,field,kind);
    }
    if (field == "_common.._unit") {
        langString localized = dpGetUnit(tag);
        dyn_errClass errors = getLastError();
        language = getActiveLang();
        translations = (dyn_string)localized;
        shown = (string)localized;
        if (dynlen(errors)) return ceUnreadField(getErrorText(errors));
        if (language < 0) reason = genText("Cannot determine the current language", "Не определён текущий язык");
    } else if (field == "_original.._value") {
        anytype value;
        int rc = dpGet(tag + ":_original.._value",value);
        reason = ceError(rc,getLastError());
        if (reason != "") return ceUnreadField(reason);
        shown = ceOriginalText(kind,value);
        if (!ceOriginalEditable(kind)) reason = genText("Read-only", "Только для просмотра");
    } else if (ceArchiveField(field)) {
        mapping layout;
        reason = ceArchiveLayout(tag,layout);
        if (reason == "") return ceArchiveCell(tag,field,layout);
    } else if (ceSmoothFields.contains(field)) {
        mapping layout, connections, unavailable;
        reason = ceLayout(tag,makeDynString("_smooth"),layout,connections,unavailable);
        if (reason == "") {
            if (mappingHasKey(unavailable,"_smooth")) return unavailable["_smooth"];
            if (mappingHasKey(unavailable,field)) return unavailable[field];
            if (mappingHasKey(layout,field)) return ceSmoothCell(kind,field,layout,connections["driver"]);
            return makeMapping("text","","reason",genText("Not configured", "Не настроено"),"slotType",0,"present",false);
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
string ceScope(dyn_string dpts, string mask, mapping &loaded, string system = getSystemName()) {
    if (!genSystemReady(system)) return genOffline(system);
    if (!dynlen(dpts)) return genText("Select at least one DPT", "Выберите хотя бы один DPT");
    mask = strrtrim(strltrim(mask));
    if (!ceValidMask(mask)) return genText("Enter a DP/DPE pattern without the system name or config", "Укажите маску DP/DPE без имени системы или конфига");
    dyn_string types = ceTypes(system);
    int sysId = getSystemId(system);
    for (int i = 1; i <= dynlen(dpts); i++) {
        if (!types.contains(dpts[i])) return genText("Type not found: ", "Тип не найден: ") + system + dpts[i];
        // dpNames("*") выбирает только корни DP. Для одиночной звёздочки нужны также вложенные DPE.
        dyn_string names = dpNames(system + (mask == "*" ? "*.**" : mask),dpts[i],false);
        dyn_errClass errors = getLastError();
        if (dynlen(errors)) return getErrorText(errors);
        for (int n = 1; n <= dynlen(names); n++) {
            string tag = dpSubStr(names[n],DPSUB_DP_EL);
            if (mappingHasKey(loaded,tag)) continue;
            string address = ceDpeTag(names[n]);
            int kind = dpElementType(address);
            if (kind == DPEL_STRUCT || kind == DPEL_TYPEREF) continue;
            unsigned dpId;
            int elId;
            if (!dpGetId(address,dpId,elId)) return genText("Element disappeared while reading: ", "Элемент исчез во время чтения: ") + tag;
            loaded[tag] = makeMapping("dpt",dpts[i],"kind",kind,"dpId",dpId,"elId",elId,
                                      "system",system,"sysId",sysId);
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
        else unavailable[field] = ceUnreadField(why == "" ? genText("The driver returned no value for ", "Драйвер не вернул значение ") + field : why);
    }
}

// dpGetAllConfigs перечисляет допустимые конфиги, включая ещё не созданные.
// Сначала читаем типы, затем штатная библиотека массовой параметризации раскрывает
// атрибуты каждого настроенного типа и его фактические диапазоны.
string ceLayout(string tag, dyn_string wanted, mapping &layout, mapping &connections, mapping &unavailable) {
    tag = ceDpeTag(tag);
    bool all = !dynlen(wanted);
    connections["conversions"]=makeMapping();
    if (all || wanted.contains("_common")) {
        if (!mappingHasKey(connections,"descriptionAccess")) {
            string separator;
            connections["descriptionAccess"] = ceDescriptionSeparator(genOwner(tag),separator);
            connections["descriptionSeparator"] = separator;
        }
        dyn_string texts = makeDynString(ceDescriptionField,ceFormatField);
        for (int i = 1; i <= dynlen(texts); i++) {
            string field = texts[i];
            if (connections["descriptionAccess"] != "") { layout[field] = ""; continue; }
            langString own;
            if (field == ceFormatField) own = dpGetFormat(tag,-2);
            else own = dpGetDescription(tag,-2);
            dyn_errClass errors = getLastError();
            if (dynlen(errors)) unavailable[field] = ceUnreadField(getErrorText(errors));
            else layout[field] = own;
        }
        layout[ceAliasField] = dpGetAlias(tag);
        layout["_common.._unit"] = (string)dpGetUnit(tag);
        dyn_errClass commonErrors = getLastError();
        if (dynlen(commonErrors)) return getErrorText(commonErrors);
    }
    if (all || wanted.contains("_original")) {
        dyn_string keys = makeDynString(tag+":_original.._value");
        for (int i=1; i<=dynlen(sgStatus); i++) keys.append(tag+":_original.."+sgStatus[i]);
        dyn_anytype data;
        int rc = dpGet(keys,data);
        string reason = ceError(rc,getLastError());
        if (reason != "") return reason;
        layout["_original.._value"] = data[1];
        for (int i=1; i<=dynlen(sgStatus); i++) layout["_original.."+sgStatus[i]] = data[i+1];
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
        string owner = genOwner(tag);
        string remote = owner == getSystemName() ? "" : " REMOTE '" + owner + "'";
        int rc = dpQuery("SELECT " + strjoin(columns,",") + " FROM '" + local + "'" + remote,types);
        string reason = ceError(rc,getLastError());
        if (reason != "") return reason;
        if (dynlen(types) != 2 || dynlen(types[2]) != dynlen(configs) + 1)
            return genText("Could not read config types for ", "Не удалось прочитать типы конфигов ") + tag;
        for (int j = 1; j <= dynlen(configs); j++) configTypes.append(types[2][j+1]);
    }
    if (dynlen(driverConfigs)) {
        dyn_anytype driverTypes;
        bool offline;
        string why = readDriverConfigTypes(tag,driverPaths,connections,driverTypes,offline);
        for (int j = 1; j <= dynlen(driverConfigs); j++) {
            if (why != "") unavailable[driverConfigs[j]] = ceUnreadField(why,offline);
            else if (getType(driverTypes[j]) == ANYTYPE_VAR)
                unavailable[driverConfigs[j]] = ceUnreadField(genText("The driver returned no config type for ", "Драйвер не вернул тип конфига ") + driverConfigs[j]);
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
        if (isConstraint(cfg)) {
            mapping range;
            string issue=constraintRead(tag,cfg,range);
            if (issue!="") unavailable[cfg]=ceUnreadField(issue);
            else for (int n=1;n<=mappinglen(range);n++) {
                string key=mappingGetKey(range,n);
                layout[vrPath(cfg,key)]=range[key];
            }
            continue;
        }
        if(cvConfig(cfg)) {
            mapping chain;
            string why=cvRead(tag,cfg,chain,connections);
            if(why!="") { unavailable[cfg]=ceUnreadField(why); continue; }
            if(!mappinglen(chain)) continue;
            chain["driver"]=connections["driver"];
            connections["conversions"][cfg]=chain;
            dyn_anytype steps=chain["steps"];
            dyn_int modes;
            layout[cfg+".._type"]=typeValue;
            layout[cfg+".._num_conv"]=dynlen(steps);
            for(int k=1;k<=dynlen(steps);k++) {
                mapping step=steps[k];
                modes.append(step["_type"]);
                for(int n=1;n<=mappinglen(step);n++) {
                    string key=mappingGetKey(step,n);
                    layout[cfg+"."+(string)k+"."+key]=step[key];
                }
            }
            layout[cfg+".._list_conv"]=modes;
            continue;
        }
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
            string why = genText("Could not read ", "Не удалось прочитать ") + tag + ":" + cfg + " " + ceError(err,errors);
            if (!ceDriverConfigs.contains(cfg)) return why;
            unavailable[cfg] = ceUnreadField(why);
            continue;
        }
        for (int i = 1; i <= dynlen(paths); i++) {
            string field = substr(paths[i],strlen(tag)+1);
            if (ceConfig(field) != cfg) continue;
            if (getType(values[i]) == ANYTYPE_VAR) {
                if (ceDriverConfigs.contains(cfg)) unavailable[field] = ceUnreadField(genText("The driver returned no value for ", "Драйвер не вернул значение ") + field);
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

bool ceCanEdit(string field, string tag, int kind, mapping &layout, mapping &alertAccess) {
    if (ceAlarmField(field)) {
        mapping cell = ceAlarmCell(ceDpeTag(tag),field,layout,alertAccess);
        return cell["reason"] == "";
    }
    if (ceAddressKeys.contains(field)) {
        if ((mappingHasKey(layout,"_address.._drv_ident") && layout["_address.._drv_ident"] != "MODBUS") ||
            (mappingHasKey(layout,"_address.._active") && layout["_address.._active"])) return false;
        mapping cell = ceAddressCell(tag,field);
        return cell["reason"] == "";
    }
    if (cvConfig(ceConfig(field))) return ceConvParameter(field);
    if (isConstraint(ceConfig(field))) return ceAttribute(field)!="_type";
    if (field == "_original.._value") return ceOriginalEditable(kind);
    if (ceConfig(field) == "_original") return sgSwitches.contains(ceAttribute(field));
    if (ceConfig(field) == CONFIG_DP_FCT_NAME) {
        mapping cell = ceNativeCell(ceDpeTag(tag),kind,field);
        return cell["reason"] == "";
    }
    if (field == ceFormatField) return getActiveLang() >= 0 && ceFormatConversions(kind) != "";
    if (field == "_common.._unit" || field == ceDescriptionField) return getActiveLang() >= 0;
    if (field == ceAliasField || field == "_alert_hdl.._active") return true;
    if (ceSmoothFields.contains(field)) {
        mapping cell = ceSmoothCell(kind,field,layout,0);
        return cell["reason"] == "";
    }
    if (ceArchiveField(field)) {
        mapping cell = ceArchiveCell(tag,field,layout);
        return cell["reason"] == "";
    }
    if (ceConfig(field) == "_alert_hdl" && ceAttribute(field) == "_l_limit" && ceDetail(field) > 1) {
        mapping cell;
        return ceReadBoundary(tag,kind,ceDetail(field),cell) == "";
    }
    return false;
}

string ceDiscoverWithStatus(dyn_string dpts, string mask, mapping &catalog, int &rows, string &notice, string prefix = getSystemName()) {
    mapping scope, found, connections;
    int incomplete = 0;
    string firstIssue;
    notice = "";
    string reason = ceScope(dpts,mask,scope,prefix);
    if (reason != "") return reason;
    for (int i = 1; i <= mappinglen(scope); i++) {
        string tag = prefix + (string)mappingGetKey(scope,i);
        mapping row = mappingGetValue(scope,i), layout, unavailable, alertAccess;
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
                string sample = field=="_original.._value" ? ceOriginalText(row["kind"],layout[field]) :
                    ceAlarmField(field) ? ceAlarmDisplay(field,layout[field],prefix) :
                    ceSeparatedText(field) ? (string)layout[field] :
                    (ceArchiveField(field) || ceSmoothFields.contains(field) ? ceSettingText(field,layout[field]) : ceDisplay(layout[field]));
                // Меняем только подпись ссылки. Само значение в layout остаётся DPID.
                if (field == cePollField) {
                    if (sample == prefix) sample = "";
                    else if (strpos(sample,prefix+"_") == 0) sample = substr(sample,strlen(prefix)+1);
                }
                found[field] = makeMapping("config",ceConfig(field),"group",ceGroup(field),"label",ceLeafLabel(field),
                    "count",0,"sample",sample,"editable",false);
                if (ceSeparatedText(field) && connections["descriptionAccess"] != "") {
                    found[field]["sample"] = genText("Unavailable", "Недоступно");
                    found[field]["reason"] = connections["descriptionAccess"];
                }
            }
            found[field]["count"] = (int)found[field]["count"] + 1;
            if (!found[field]["editable"] && (!ceSeparatedText(field) || connections["descriptionAccess"] == "") &&
                ceCanEdit(field,tag,row["kind"],layout,alertAccess)) found[field]["editable"] = true;
        }
    }
    catalog = found;
    rows = mappinglen(scope);
    if (incomplete) notice = genText("Incomplete driver properties for ", "Драйверные свойства прочитаны не полностью у ") + (string)incomplete +
        genText(" of ", " из ") + (string)rows + " DPE. " + firstIssue;
    return "";
}

string ceDiscover(dyn_string dpts, string mask, mapping &catalog, int &rows) {
    string notice;
    return ceDiscoverWithStatus(dpts,mask,catalog,rows,notice);
}

// Пустое прочитанное значение и поле, которого нет у этого DPE, различаются в снимке.
string ceRead(dyn_string dpts, string mask, dyn_string fields, mapping &snapshot, string prefix = getSystemName()) {
    if (!dynlen(fields)) return genText("Select fields for the table", "Выберите поля таблицы");
    dyn_string wanted;
    for (int j = 1; j <= dynlen(fields); j++) {
        string field = ceNativeKey(fields[j]);
        if (!ceValidField(field)) return genText("Unknown field: ", "Неизвестное поле: ") + fields[j];
        string cfg = ceConfig(field);
        if (!wanted.contains(cfg)) wanted.append(cfg);
    }
    mapping loaded, connections;
    string reason = ceScope(dpts,mask,loaded,prefix);
    if (reason != "") return reason;
    for (int i = 1; i <= mappinglen(loaded); i++) {
        string local = mappingGetKey(loaded,i), tag = prefix + local;
        int kind = loaded[local]["kind"];
        mapping layout, cells, unavailable, alertAccess, ranges;
        reason = ceLayout(tag,wanted,layout,connections,unavailable);
        if (reason != "") return reason;
        if(mappinglen(connections["conversions"])) loaded[local]["conversions"]=connections["conversions"];
        if (wanted.contains(CONFIG_PV_RANGE_NAME) || wanted.contains(CONFIG_U_RANGE_NAME) || wanted.contains(dvConfig)) {
            for (int n=1; n<=mappinglen(layout); n++) {
                string field=mappingGetKey(layout,n), cfg=ceConfig(field);
                if (!isConstraint(cfg)) continue;
                if (!mappingHasKey(ranges,cfg)) ranges[cfg]=makeMapping();
                ranges[cfg][ceRangeKey(field)]=layout[field];
            }
            loaded[local]["ranges"]=ranges;
        }
        for (int j = 1; j <= dynlen(fields); j++) {
            string key = fields[j], field = ceNativeKey(key);
            string cfg = ceConfig(field);
            if (mappingHasKey(layout,field)) {
                // Для драйверных свойств значение уже прочитано у их владельца.
                if (ceSeparatedText(field)) {
                    string why = connections["descriptionAccess"];
                    cells[key] = why == "" ? ceCommonTextCell(layout[field],connections["descriptionSeparator"],field,kind) : ceUnreadField(why);
                } else if (isConstraint(cfg)) cells[key] = ceRangeCell(field,ranges[cfg]);
                else if (ceAlarmField(field)) cells[key] = ceAlarmCell(ceDpeTag(tag),field,layout,alertAccess);
                else if (ceAddressKeys.contains(field)) cells[key] = ceAddressCell(tag,field,layout[field]);
                else if (ceSmoothFields.contains(field)) cells[key] = ceSmoothCell(kind,field,layout,connections["driver"]);
                else if (cvConfig(cfg)) {
                    string access=ceConvParameter(field)?"":genText("Change the sequence via JSON","Состав цепочки меняется через JSON");
                    cells[key]=makeMapping("text",vrText(layout[field]),"reason",access,"slotType",layout[cfg+".._type"],"present",true);
                }
                else if (ceDriverConfigs.contains(cfg))
                    cells[key] = makeMapping("text",ceDisplay(layout[field]),"reason",genText("Read-only", "Только для просмотра"),"slotType",0,"present",true);
                else if (ceArchiveField(field)) cells[key] = ceArchiveCell(tag,field,layout);
                else cells[key] = ceCell(tag,kind,field);
            } else if (mappingHasKey(unavailable,field) || mappingHasKey(unavailable,cfg)) {
                cells[key] = mappingHasKey(unavailable,field) ? unavailable[field] : unavailable[cfg];
            } else cells[key] = makeMapping("text","","reason",genText("Not configured", "Не настроено"),"slotType",0,"present",false);
        }
        loaded[local]["cells"] = cells;
    }
    snapshot = loaded;
    return "";
}

// Буфер Excel содержит столбцы через табуляцию. Внутри кавычек табуляция
// и перевод строки принадлежат значению, а две кавычки обозначают одну.
string ceClipboardCell(string value) {
    if (strpos(value,"\t") < 0 && strpos(value,"\n") < 0 && strpos(value,"\r") < 0 && strpos(value,"\"") < 0)
        return value;
    value.replace("\"","\"\"");
    return "\"" + value + "\"";
}

// Сначала разбираем весь прямоугольник. При ошибке ни одна ячейка таблицы не меняется.
string ceClipboardTable(string text, int maxRows, int maxCols, dyn_dyn_string &data) {
    data.clear();
    if (text == "") return genText("The clipboard has no text.", "В буфере обмена нет текста.");
    text.replace("\r\n","\n");
    text.replace("\r","\n");
    if (substr(text,strlen(text)-1,1) != "\n") text += "\n";
    int start = 0, tab = -1, newline = -1, length = strlen(text);
    dyn_string row;
    while (start < length) {
        if (dynlen(data) >= maxRows || dynlen(row) >= maxCols)
            return genText("The pasted range exceeds the table. Choose another starting cell or copy a smaller range.",
                           "Диапазон выходит за границы таблицы. Выберите другую начальную ячейку или скопируйте меньше данных.");
        string value;
        int end;
        if (substr(text,start,1) == "\"") {
            int closing = strpos(text,"\"",start+1);
            while (closing >= 0 && substr(text,closing+1,1) == "\"")
                closing = strpos(text,"\"",closing+2);
            end = closing+1;
            if (closing < 0 || (substr(text,end,1) != "\t" && substr(text,end,1) != "\n"))
                return genText("Check the quotes in clipboard row ", "Проверьте кавычки в строке буфера ") + (string)(dynlen(data)+1);
            value = substr(text,start+1,closing-start-1);
            value.replace("\"\"","\"");
        } else {
            // Не ищем конец длинной строки заново для каждого столбца.
            if (newline < start) newline = strpos(text,"\n",start);
            if (tab < start) {
                tab = strpos(text,"\t",start);
                if (tab < 0) tab = length;
            }
            end = tab < newline ? tab : newline;
            value = substr(text,start,end-start);
        }
        row.append(value);
        if (substr(text,end,1) == "\n") {
            if (dynlen(data) && dynlen(row) != dynlen(data[1]))
                return genText("Different column count in clipboard row ", "Другое число столбцов в строке буфера ") + (string)(dynlen(data)+1);
            data.append(row);
            row.clear();
        }
        start = end+1;
    }
    return "";
}

// Имя группы разрешаем на стороне выбранной системы. Ссылку на группу
// тревог, префикс иной системы и имя отдельного DPE здесь не принимаем.
string ceParseSetting(string prefix, string field, string proposed, anytype &value, string &expected) {
    string attr = ceAttribute(field), input = strrtrim(strltrim(proposed));
    if (field == ceArchiveSwitch || field == "_smooth.._old_new") {
        string why = ceParse(DPEL_BOOL,input,value);
        if (why != "") return why;
    } else if (attr == "_class") {
        if (!genRelativeName(input) || strpos(input,".") >= 0 || !importReferenceExists(prefix + input,"_NGA_Group"))
            return genText("Enter an existing NGA group name without a system prefix", "Укажите имя существующей группы NGA без префикса системы");
        bool isAlert;
        int rc = dpGet(prefix + input + ".isAlert",isAlert);
        string why = ceError(rc,getLastError());
        if (why != "") return why;
        if (isAlert) return genText("Select a value archive group", "Выберите группу архива значений");
        value = prefix + input;
    } else if (attr == "_std_type") {
        if (regexpIndex("^[0-9]$",input) != 0)
            return genText("Enter a smoothing code from 0 to 9", "Введите код сглаживания от 0 до 9");
        value = (int)input;
    } else {
        string why = ceParse(DPEL_FLOAT,input,value);
        if (why != "") return why;
        if ((float)value < 0) return genText("Enter a non-negative number", "Укажите неотрицательное число");
        if (smInterval(attr)) {
            float seconds = value;
            time interval = (time)seconds;
            if ((float)interval != seconds)
                return genText("Cannot represent this interval in seconds", "Не удалось точно представить интервал в секундах");
            value = interval;
        }
    }
    expected = ceSettingText(field,value);
    return "";
}

// Все строки одной таблицы относятся к одной системе. Для свободного имени
// нужно проверить и будущих владельцев: в самой Para такого конфликта ещё не видно.
mapping ceDuplicateAliases(dyn_mapping edits) {
    mapping owners, conflicts;
    for (int i = 1; i <= dynlen(edits); i++) {
        if (edits[i]["field"] != ceAliasField) continue;
        string alias = edits[i]["after"], tag = edits[i]["tag"];
        if (alias == "") continue;
        if (!mappingHasKey(owners,alias)) owners[alias] = tag;
        else if (owners[alias] != tag && !mappingHasKey(conflicts,alias))
            conflicts[alias] = genText("The same alias was requested for ", "Один псевдоним запрошен для ") +
                (string)owners[alias] + genText(" and ", " и ") + tag;
    }
    return conflicts;
}

// Предпросмотр и применение проверяют одни и те же имя, тип, старое значение и новую величину.
// При перемещении общей границы оба конца записываются одним запросом к Event Manager.
string ceEdit(mapping &snapshot, string tag, string key, string proposed, bool apply, string &actual,
              mapping related = makeMapping(), mapping pendingPV = makeMapping()) {
    actual = "";
    string field = ceNativeKey(key);
    if (!mappingHasKey(snapshot,tag) || strpos(tag,":") >= 0) return genText("Cell outside the current selection", "Ячейка вне прочитанной выборки");
    mapping row = snapshot[tag], cells = row["cells"];
    if (!mappingHasKey(cells,key)) return genText("Field was not read", "Поле не было прочитано");
    mapping old = cells[key];
    if (old["reason"] != "") return old["reason"];
    // Даже при совпадении номеров DP и DPE в двух системах запись привязана к исходному снимку.
    string prefix = row["system"];
    if (!genSystemReady(prefix,row["sysId"])) return genOffline(prefix);
    string address = ceDpeTag(prefix + tag);
    unsigned dpId;
    int elId, kind = row["kind"];
    if (!dpGetId(address,dpId,elId) || dpId != row["dpId"] || elId != row["elId"] ||
        dpElementType(address) != kind || dpTypeName(dpSubStr(address,DPSUB_SYS_DP)) != row["dpt"])
        return genText("Element changed or removed. Reload the table", "Элемент изменился или удалён. Прочитайте выборку заново");

    if (cvConfig(ceConfig(field))) {
        related[field]=proposed;
        return ceEditConversion(snapshot,tag,address,field,related,apply,actual);
    }
    if (isConstraint(ceConfig(field))) {
        related[field]=proposed;
        return ceEditRange(snapshot,tag,address,field,related,apply,actual,pendingPV);
    }
    anytype value;
    string expected, target;
    mapping proposedAddress;
    bool modbus = ceAddressKeys.contains(field);
    bool archive = ceArchiveField(field), smooth = ceSmoothFields.contains(field);
    bool alarm = ceAlarmField(field), alarmText = alarm && ceAttribute(field) != "_class";
    bool separated = ceSeparatedText(field), localizedField = separated || field == "_common.._unit" || alarmText;
    bool bound = mappingHasKey(old,"coupled"), active = field == "_alert_hdl.._active";
    bool signalFlag = ceConfig(field) == "_original" && sgSwitches.contains(ceAttribute(field));
    if (ceConfig(field) == CONFIG_DP_FCT_NAME) {
        // Формула, входы и статистика зависят друг от друга. Проверяем их вместе.
        mapping change, before, after;
        dyn_string statistical=statKeys();
        related[key]=proposed;
        string why;
        for (int j=1;j<=mappinglen(related);j++) {
            string name=mappingGetKey(related,j), raw=related[name], part=ceAttribute(name);
            if (ceConfig(name)!=CONFIG_DP_FCT_NAME || !mappingHasKey(cells,name) ||
                !mappingHasKey(cells[name],"function") || cells[name]["reason"]!="")
                return genText("Read-only","Только для просмотра");
            if (part == "_param" || part == "_global" || part == "_stat_type") {
                anytype decoded = jsonDecode(raw);
                if (getType(decoded) != DYN_ANYTYPE_VAR) return genText("Expected a JSON array","Ожидается массив JSON");
                change[part] = decoded;
            } else if (part == "_old_new_compare" || statFlag(part)) {
                why = ceParse(DPEL_BOOL,raw,value);
                if (why != "") return why;
                change[part] = (int)value;
            } else if (statistical.contains(part)) {
                why=ceParse(DPEL_INT,raw,value);
                if (why!="") return why;
                change[part]=(int)value;
            } else if (part == "_fct") change[part] = raw;
            else return genText("Read-only","Только для просмотра");
        }
        string attr=ceAttribute(field);
        why = sgPlan(address,kind,CONFIG_DP_FCT_NAME,change,true,before,after);
        if (why != "") return why;
        for (int j=1;j<=mappinglen(related);j++)
            if (!sgSame(before,cells[mappingGetKey(related,j)]["function"]))
                return genText("Function changed. Reload the table","Функция изменилась. Прочитайте таблицу заново");
        actual = sgText(after[attr]);
        if (!apply) return "";
        why = sgApply(address,kind,CONFIG_DP_FCT_NAME,change,row["sysId"],makeMapping("before",before));
        if (why != "") return why;
        // Обновляем снимки и отображаемые значения всех связанных полей.
        for (int n=1; n<=mappinglen(cells); n++) {
            string name = mappingGetKey(cells,n);
            if (!mappingHasKey(cells[name],"function")) continue;
            snapshot[tag]["cells"][name]["function"] = after;
            snapshot[tag]["cells"][name]["text"] = sgText(after[ceAttribute(name)]);
        }
        return "";
    }
    if (field == "_original.._value") {
        string why = ceParseOriginal(kind,proposed,value);
        if (why != "") return why;
        expected = ceOriginalText(kind,value);
        target = address + ":" + field;
    } else if (bound || active || signalFlag) {
        int valueKind = active || signalFlag ? DPEL_BOOL : kind;
        string reason = ceParse(valueKind,proposed,value);
        if (reason != "") return reason;
        expected = ceScalarText(valueKind,value);
        target = address + ":" + field;
    } else if (modbus) {
        if (field == cePollField) {
            proposed = strrtrim(strltrim(proposed));
            if (!genRelativeName(proposed) || strpos(proposed,".") >= 0 || !importReferenceExists(prefix+"_"+proposed,"_PollGroup"))
                return genText("Select a poll group from the target system", "Выберите группу опроса из списка системы назначения");
        }
        proposedAddress = old["address"];
        proposedAddress[ceAttribute(field)] = proposed;
        mapping distrib = old["distrib"];
        int driver = mappingHasKey(distrib,"_driver") ? (int)distrib["_driver"] : 1;
        string why = ceCheckReference(prefix,driver,proposedAddress);
        if (why != "") return why;
        value = field == cePollField ? prefix+"_"+proposed : proposed;
        expected = proposed;
        target = address + ":" + field;
    } else if (alarm) {
        target = address + ":" + field;
        if (alarmText) expected = proposed;
        else {
            // Ссылка должна указывать на DP типа _AlertClass у владельца DPE.
            // Пустая ячейка не должна снять сигнализацию диапазона.
            string name = strrtrim(strltrim(proposed));
            if (name == "") return genText("Enter an alert class. A class cannot be cleared here", "Введите класс тревоги. Снять класс в редакторе нельзя");
            if (!genRelativeName(name) || distClass(prefix,"_class",false,name,value) != "")
                return genText("Select a class from the Classes menu or enter its name without the system prefix",
                               "Выберите класс кнопкой «Классы…» или введите его имя без префикса системы");
            expected = ceAlarmDisplay(field,value,prefix);
        }
    } else if (archive || smooth) {
        string why = ceParseSetting(prefix,field,proposed,value,expected);
        if (why == "" && field == "_smooth.._std_type") why = smAccess(kind,field,(int)value);
        if (why != "") return why;
        target = address + ":" + field;
    } else if (localizedField || field == ceAliasField) expected = proposed;
    else return genText("Read-only", "Только для просмотра");

    mapping current = ceCell(address,kind,field);
    actual = current["text"];
    if (current["reason"] != "") return current["reason"];
    if (modbus && (!distAddressEqual(current["address"],old["address"]) ||
        !distAddressEqual(current["distrib"],old["distrib"])))
        return genText("The address or driver assignment changed. Reload the table", "Изменился адрес или назначение драйвера. Прочитайте таблицу заново");
    if (localizedField && current["language"] != old["language"])
        return genText("The interface language changed. Reload the table", "Язык интерфейса изменился. Прочитайте выборку заново");
    if (alarm && (!mappingHasKey(old,"alarm") || !mappingHasKey(current,"alarm") || current["alarm"] != old["alarm"]))
        return genText("The alert class or range changed. Reload the table", "Класс или диапазон тревоги изменился. Прочитайте таблицу заново");
    if (archive && (!mappingHasKey(old,"archive") || current["archive"] != old["archive"]))
        return genText("Archive settings changed. Reload the table", "Настройки архива изменились. Прочитайте таблицу заново");
    if (smooth && (!mappingHasKey(old,"smooth") || current["driver"] != old["driver"] || current["smooth"] != old["smooth"]))
        return genText("The driver or its smoothing settings changed. Reload the table", "Изменился драйвер или его настройки сглаживания. Прочитайте таблицу заново");
    if (current["slotType"] != old["slotType"] || current["text"] != old["text"])
        return genText("The value in Para has changed. Reload the table", "После чтения значение в Para изменилось. Прочитайте выборку заново");
    if (alarm && !alarmText && ceDetail(field) > 0 && current["text"] == "" && ceNormalRanges(current["alarm"]) < 2)
        return ceNormalRangeRequired();
    if (field == ceFormatField && expected != (string)current["text"]) {
        string why = ceCheckFormat(kind,expected);
        if (why != "") return why;
    }
    if (bound) {
        if (!mappingHasKey(current,"coupled") || current["count"] != old["count"] ||
            current["lowerInclusive"] != old["lowerInclusive"])
            return genText("The ranges changed. Reload the table", "Диапазоны изменились. Прочитайте выборку заново");
        if ((mappingHasKey(current,"min") && current["min"] != old["min"]) ||
            (mappingHasKey(current,"max") && current["max"] != old["max"]))
            return genText("The adjacent limit changed. Reload the table", "Соседняя граница изменилась. Прочитайте выборку заново");
        if ((mappingHasKey(current,"min") && value <= current["min"]) ||
            (mappingHasKey(current,"max") && value >= current["max"]))
            return genText("The limit must lie strictly between the adjacent thresholds", "Граница должна лежать строго между соседними порогами");
    }
    langString localized;
    if (localizedField) {
        // API принимает сразу все переводы. Сохраняем свежие правки других языков.
        localized = (langString)((dyn_string)current["translations"]);
        if (setLangString(localized,(int)current["language"],expected) != 0)
            return genText("Could not select the language for this field", "Не удалось выбрать язык поля");
        if (separated) {
            string separator = current["separator"];
            if (separator != old["separator"]) return genText("The comment separator changed. Reload the table", "Изменился разделитель описания. Прочитайте таблицу заново");
            dyn_string texts = (dyn_string)localized;
            for (int i = 1; i <= dynlen(texts); i++)
                if (strpos(texts[i],separator) >= 0)
                    return genText("The text contains the separator for the description, format and unit: ", "В тексте есть разделитель описания, формата и единицы: ") + separator;
        }
    }
    if (field == ceAliasField && expected != "" && expected != (string)current["text"]) {
        // В 3.18 dpSetAlias принимает двоеточие, но dpAliasToName затем
        // читает его как разделитель системы и не может найти владельца.
        if (strpos(expected,":") >= 0)
            return genText("A colon prevents WinCC OA from resolving the alias", "По псевдониму с двоеточием WinCC OA не сможет найти элемент");
        string why = commonAliasConflict(address,expected);
        if (why != "") return why;
    }
    if (!apply || expected == (string)current["text"]) { actual = expected; return ""; }
    int rc;
    if (field == ceAliasField) rc = dpSetAlias(address,expected);
    else if (field == ceDescriptionField) rc = dpSetDescription(address,localized);
    else if (field == ceFormatField) rc = dpSetFormat(address,localized);
    else if (field == "_common.._unit") rc = dpSetUnit(address,localized);
    else if (alarmText) rc = dpSetWait(target,localized);
    else if (bound) rc = dpSetWait(address + ":" + (string)current["coupled"],value,target,value);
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
        if (readError != "") return reason + genText(". Could not verify limits: ", ". Не удалось сверить границы: ") + readError;
        actual = ceScalarText(kind,right);
        return reason + genText(". In Para: ", ". В Para: ") + paired + " = " + ceScalarText(kind,left) + ", " + field + " = " + actual;
    }
    mapping observed = ceCell(address,kind,field);
    actual = observed["text"];
    if (observed["reason"] != "") return genText("Could not verify the write: ", "Не удалось подтвердить запись: ") + (string)observed["reason"];
    if (actual != expected) return genText("The value read back differs from the proposed value", "Прочитанное после записи значение отличается от предложенного");
    if (field == ceAliasField && expected != "") {
        string owner = dpAliasToName(prefix + "@" + expected);
        string why = ceError(0,getLastError());
        if (why != "") return why;
        if (owner == "" || commonAliasTarget(owner) != address)
            return genText("The alias did not resolve to the edited element", "После записи псевдоним не указывает на изменённый элемент");
    }
    if ((separated || alarmText) && observed["translations"] != (dyn_string)localized)
        return genText("The translations read back differ from the proposed values", "Переводы после записи отличаются от предложенных");
    if (modbus) {
        if (!distAddressEqual(observed["address"],proposedAddress) || !distAddressEqual(observed["distrib"],old["distrib"]))
            return genText("Other address settings changed. Reload the table", "Изменились другие настройки адреса. Прочитайте таблицу заново");
        // Строку адреса и группу можно менять в любом порядке. Переносим в соседнюю
        // ячейку только собственную подтверждённую правку, сохраняя контроль остальных полей.
        string other = field == cePollField ? ceReferenceField : cePollField;
        if (mappingHasKey(cells,other) && mappingHasKey(cells[other],"address"))
            snapshot[tag]["cells"][other]["address"][ceAttribute(field)] = expected;
    }
    if (smooth) {
        // Сверяем драйвер и параметры выбранного типа. Собственные подтверждённые правки
        // становятся исходными значениями для следующих ячеек той же строки.
        mapping state = old["smooth"];
        state[field] = expected;
        if (observed["driver"] != old["driver"] || observed["smooth"] != state)
            return genText("Other smoothing settings changed. Reload the table", "Изменились другие настройки сглаживания. Прочитайте таблицу заново");
        for (int i = 1; i <= mappinglen(cells); i++) {
            string name = mappingGetKey(cells,i);
            if (!mappingHasKey(cells[name],"smooth")) continue;
            snapshot[tag]["cells"][name]["smooth"] = state;
            if (old["slotType"] == DPCONFIG_SMOOTH_SIMPLE_MAIN)
                snapshot[tag]["cells"][name]["reason"] = smAccess(kind,name,(int)state["_smooth.._std_type"]);
        }
    }
    if (archive) {
        mapping verified = old["archive"];
        verified[field] = expected;
        if (observed["archive"] != verified)
            return genText("Other archive settings changed. Reload the table", "Изменились другие параметры архива. Прочитайте таблицу заново");
        // После смены группы флаг должен проверяться уже с новым назначением.
        // И наоборот, не затираем неподтверждённые поля соседних групп.
        for (int i = 1; i <= mappinglen(cells); i++) {
            string name = mappingGetKey(cells,i);
            if (mappingHasKey(cells[name],"archive") && mappingHasKey(cells[name]["archive"],field))
                snapshot[tag]["cells"][name]["archive"][field] = expected;
        }
    }
    if (alarm) {
        mapping confirmed = current["alarm"];
        if (!alarmText) confirmed[field] = (string)value;
        if (observed["alarm"] != confirmed)
            return genText("Alert settings changed during the write. Reload the table", "При записи изменились настройки сигнализации. Прочитайте таблицу заново");
    }
    // Правки одного класса, его текстов и смежной границы могут идти в любом
    // порядке. Обновляем только подтверждённые поля в снимках соседних ячеек.
    if ((alarm && !alarmText) || bound) {
        for (int i = 1; i <= mappinglen(cells); i++) {
            string name = mappingGetKey(cells,i);
            if (!mappingHasKey(cells[name],"alarm")) continue;
            mapping context = cells[name]["alarm"];
            if (mappingHasKey(context,field)) context[field] = value;
            if (bound && mappingHasKey(context,(string)current["coupled"])) context[(string)current["coupled"]] = value;
            snapshot[tag]["cells"][name]["alarm"] = context;
        }
    }
    snapshot[tag]["cells"][key] = observed;
    if (bound && mappingHasKey(cells,(string)current["coupled"])) {
        string paired = current["coupled"];
        snapshot[tag]["cells"][paired] = ceCell(address,kind,paired);
    }
    if (active) {
        // Активность определяет доступ к порогам, классам и текстам этой сигнализации.
        for (int i = 1; i <= mappinglen(cells); i++) {
            string name = mappingGetKey(cells,i), native = ceNativeKey(name);
            if (cells[name]["present"] && (ceAlarmField(native) ||
                (ceConfig(native) == "_alert_hdl" && ceAttribute(native) == "_l_limit")))
                snapshot[tag]["cells"][name] = ceCell(address,kind,native);
        }
    }
    return "";
}
