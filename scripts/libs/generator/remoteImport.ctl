#uses "generator/paraconfigelement.ctl"
#uses "generator/parapoints.ctl"

// Через Dist не вызываем локальные обработчики замены конфигов. Сначала строим
// и проверяем весь набор атрибутов одного DPE, затем пишем только отличия.
string distIo(int rc, dyn_errClass errors) {
    if (dynlen(errors)) return getErrorText(errors);
    return rc == 0 ? "" : "rc=" + (string)rc;
}

string distInvalid(string field) {
    return genText("Invalid or unsupported field", "Некорректное или неподдерживаемое поле") + " " + field;
}

string distPath(string base, string key) {
    return base + (strpos(key,".") == 0 ? "" : "..") + key;
}

// Номер и имя проверяются раздельно. Непроверенный ключ JSON никогда не становится адресом dpSet.
int distDetail(string key) {
    if (strpos(key,".") != 0) return 0;
    dyn_string parts = strsplit(key,".");
    if (dynlen(parts) < 2) return -1;
    string digits = parts[dynlen(parts)-1];
    int n = (int)digits;
    return n > 0 && key == "." + (string)n + "." + parts[dynlen(parts)] ? n : -1;
}

string distAttr(string key) {
    dyn_string parts = strsplit(key,".");
    return dynlen(parts) ? parts[dynlen(parts)] : "";
}

bool distNumber(anytype v) {
    int k = getType(v);
    return k == INT_VAR || k == UINT_VAR || k == LONG_VAR || k == ULONG_VAR || k == FLOAT_VAR;
}

// Пустая ссылка разрешена только для нормального диапазона сигнализации.
string distClass(string owner, string key, bool archive, anytype raw, anytype &value) {
    if (getType(raw) != STRING_VAR) return distInvalid(key);
    string name = raw;
    if (!archive && name == "" && key != "_class") { value = ""; return ""; }
    if (strpos(name,owner) == 0) name = substr(name,strlen(owner));
    if (name.endsWith(".")) name.remove(name.length()-1,1);
    string target = owner + name;
    if (!genRelativeName(name) || strpos(name,".") >= 0 ||
        !importReferenceExists(target, archive ? "_NGA_Group" : "_AlertClass"))
        return key + genText(" — missing or foreign reference ", " — отсутствует или принадлежит другой системе ") + (string)raw + " (" + owner + ")";
    if (archive) {
        bool alarmGroup;
        int rc = dpGet(target+".isAlert",alarmGroup);
        string err = distIo(rc,getLastError());
        if (err != "") return err;
        if (alarmGroup) return genText("Expected an NGA value group", "Нужна группа значений NGA") + " " + target;
    }
    value = archive ? target : target + ".";
    return "";
}

// Сохраняем числовой тип DPE. Приведение INT/UINT не должно обрезать дробь или старшие разряды.
string distLimit(int kind, anytype raw, anytype &value) {
    if (kind == DPEL_FLOAT && distNumber(raw)) { value = (float)raw; return ""; }
    anytype wide;
    string error = prepareOriginalInt64(raw,kind == DPEL_LONG || kind == DPEL_INT ? DPEL_LONG : DPEL_ULONG,wide);
    if (error != "") return error;
    if (kind == DPEL_INT) value = (int)wide;
    else if (kind == DPEL_UINT) value = (uint)wide;
    else value = wide;
    return (string)value == (string)wide ? "" : genText("Limit outside DPE range", "Граница вне диапазона типа DPE");
}

string distParse(string owner, int kind, bool archive, string key, anytype raw, anytype &value) {
    int n = distDetail(key);
    string attr = distAttr(key);
    bool binary = kind == DPEL_BOOL;
    dyn_string allowed;
    if (n < 0 || key == "" || (n == 0 && key != attr)) return distInvalid(key);
    if (archive) {
        if (n > 4) return distInvalid(key);
        if (n) allowed = makeDynString("_type","_class","_std_type","_std_tol","_std_time");
        else allowed = makeDynString("_type","_archive");
    } else if (n) {
        if (binary) return distInvalid(key);
        allowed = makeDynString("_type","_class","_text","_went_text","_l_limit","_u_limit",
                                "_l_incl","_u_incl","_hyst_type","_l_hyst_limit","_u_hyst_limit");
    } else {
        allowed = makeDynString("_type","_active","_min_prio","_help","_panel","_panel_param","_multi_instance","_orig_hdl","_impulse");
        if (binary) dynAppend(allowed,makeDynString("_text0","_text1","_class","_ok_range"));
        else dynAppend(allowed,makeDynString("_num_ranges","_discrete_states"));
    }
    if (!allowed.contains(attr)) return distInvalid(key);
    if (attr == "_class") return distClass(owner,key,archive,raw,value);
    if (attr == "_panel") {
        if (getType(raw) != STRING_VAR) return distInvalid(key);
        value = raw;
    } else if (attr == "_text" || attr == "_went_text" || attr == "_text0" || attr == "_text1" ||
               attr == "_help" || attr == "_panel_param") {
        if (!importTypeArray(getType(raw))) return distInvalid(key);
        dyn_anytype items = raw;
        for (int j=1; j<=dynlen(items); j++) if (getType(items[j]) != STRING_VAR) return distInvalid(key);
        dyn_string translations = raw;
        if (attr == "_panel_param") value = translations;
        else {
            langString lang = (langString)translations;
            dyn_string restored = lang;
            for (int j=1; j<=dynlen(translations); j++)
                if (j > dynlen(restored) || restored[j] != translations[j]) return distInvalid(key);
            value = lang;
        }
    } else if (attr == "_std_tol" || attr == "_std_time") {
        if (!distNumber(raw) || (float)raw < 0) return distInvalid(key);
        value = (float)raw;
        if (attr == "_std_time") {
            time interval = (time)((float)raw);
            if (fabs((float)interval-(float)raw) > 0.0000001) return distInvalid(key);
            value = interval;
        }
    } else if (attr.endsWith("_limit")) {
        string err = distLimit(kind,raw,value);
        if (err != "") return key + " — " + err;
    } else if (attr == "_type" || attr == "_std_type" || attr == "_num_ranges" || attr == "_min_prio" || attr == "_hyst_type") {
        if (!distNumber(raw) || (float)raw != (int)raw || (int)raw < 0) return distInvalid(key);
        int v = raw;
        if ((attr == "_std_type" && v > 9) || (attr == "_min_prio" && v > 255) || (attr == "_hyst_type" && v > 1)) return distInvalid(key);
        if (attr == "_type" && n && (archive ? (v != DPATTR_ARCH_PROC_VALARCH && v != DPATTR_ARCH_PROC_SIMPLESM) :
                                                  v != DPDETAIL_RANGETYPE_MINMAX)) return distInvalid(key);
        value = v;
    } else {
        if (getType(raw) != BOOL_VAR && (!distNumber(raw) || ((float)raw != 0 && (float)raw != 1))) return distInvalid(key);
        if ((attr == "_multi_instance" || attr == "_discrete_states") && (bool)raw)
            return genLocalOnly(key);
        value = (bool)raw;
    }
    return "";
}

// Соседние диапазоны должны иметь одну общую границу. Сверяем итоговое
// состояние, включая те соседние поля, которых нет в частичном JSON.
string distRanges(mapping &data, int count) {
    bool hasClass;
    for (int i=1; i<=count; i++) {
        string p = "." + (string)i + ".";
        if (!mappingHasKey(data,p+"_type") || data[p+"_type"] != DPDETAIL_RANGETYPE_MINMAX ||
            !mappingHasKey(data,p+"_class")) return distInvalid(p+"_type / _class");
        if (data[p+"_class"] != "") hasClass = true;
        if (mappingHasKey(data,p+"_hyst_type") && data[p+"_hyst_type"] == 1) {
            if (i > 1 && (!mappingHasKey(data,p+"_l_hyst_limit") || !mappingHasKey(data,p+"_l_limit") ||
                          data[p+"_l_hyst_limit"] < data[p+"_l_limit"])) return distInvalid(p+"_l_hyst_limit");
            if (i < count && (!mappingHasKey(data,p+"_u_hyst_limit") || !mappingHasKey(data,p+"_u_limit") ||
                              data[p+"_u_hyst_limit"] > data[p+"_u_limit"])) return distInvalid(p+"_u_hyst_limit");
            if (i > 1 && i < count && data[p+"_l_hyst_limit"] > data[p+"_u_hyst_limit"])
                return distInvalid(p+"_hyst_type");
        }
        if (i == 1) continue;
        string prev = "." + (string)(i-1) + ".";
        if (!mappingHasKey(data,prev+"_u_limit") || !mappingHasKey(data,p+"_l_limit") ||
            data[prev+"_u_limit"] != data[p+"_l_limit"] ||
            !mappingHasKey(data,prev+"_u_incl") || !mappingHasKey(data,p+"_l_incl") ||
            data[prev+"_u_incl"] == data[p+"_l_incl"])
            return distInvalid(prev+"_u_limit / "+p+"_l_limit");
        if (mappingHasKey(data,prev+"_l_limit") && data[prev+"_l_limit"] >= data[prev+"_u_limit"])
            return distInvalid(prev+"_u_limit");
        if (mappingHasKey(data,p+"_u_limit") && data[p+"_l_limit"] >= data[p+"_u_limit"])
            return distInvalid(p+"_l_limit");
    }
    return hasClass ? "" : distInvalid("_class");
}

// Читаем состояние всех диапазонов, даже если JSON меняет одно поле.
string distAlertGuard(string base, int count) {
    dyn_string paths = makeDynString(base+".._active",base+".._act_state");
    for (int i=1; i<=count; i++) paths.append(base+"."+(string)i+"._act_state");
    dyn_anytype values;
    int rc = dpGet(paths,values);
    string err = distIo(rc,getLastError());
    if (err != "") return err;
    if (dynlen(values) != dynlen(paths)) return distInvalid("_act_state");
    if (values[1]) return genText("Disable alert handling in Para or the editor first",
                                  "Сначала отключите сигнализацию в Para или в редакторе");
    for (int i=2; i<=dynlen(values); i++)
        if ((int)values[i] != DPATTR_ALERTSTATE_NONE)
            return genText("An alert is pending", "Есть незавершённая тревога") + " — " + paths[i];
    return "";
}

// Время сглаживания в файле задаётся в секундах. Ссылки в предпросмотре
// показываем с системой назначения, переводы сравниваем на всех языках.
anytype distDisplay(anytype v) {
    if (getType(v) == TIME_VAR) return (float)((time)v);
    if (getType(v) == LANGSTRING_VAR) return (dyn_string)((langString)v);
    return v;
}

bool distEqual(anytype a, anytype b) {
    if (importTypeArray(getType(a)) || importTypeArray(getType(b)))
        return jsonEncode((dyn_string)a,true) == jsonEncode((dyn_string)b,true);
    return a == b;
}

string distReadFields(string base, mapping &needed, mapping &state) {
    dyn_string keys = mappingKeys(needed), paths;
    if (!dynlen(keys)) return "";
    for (int i=1; i<=dynlen(keys); i++) paths.append(distPath(base,keys[i]));
    dyn_anytype vals;
    int rc = dpGet(paths,vals);
    string err = distIo(rc,getLastError());
    if (err != "") return err;
    if (dynlen(vals) != dynlen(keys)) return distInvalid(base);
    for (int i=1; i<=dynlen(keys); i++)
        state[keys[i]] = distAttr(keys[i]) == "_class" ? (string)vals[i] : distDisplay(vals[i]);
    return "";
}

string distPlan(string tag, int kind, string section, mapping attrs, bool exists,
                mapping &before, mapping &after, mapping &changes) {
    string base = tag + ":" + section, owner = genOwner(tag);
    bool archive = section == CONFIG_ARCHIVE_NAME, binary = kind == DPEL_BOOL;
    if (owner == getSystemName() || (!archive && section != CONFIG_ALERT_HDL_NAME)) return distInvalid(section);
    int cfg = archive ? DPCONFIG_DB_ARCHIVEINFO : (binary ? DPCONFIG_ALERT_BINARYSIGNAL : DPCONFIG_ALERT_NONBINARYSIGNAL);
    int current = exists ? readImportConfigType(base+".._type") : DPCONFIG_NONE;
    if (current < 0) return genText("Cannot read config type", "Не удалось прочитать тип конфига");
    if (!archive && !binary && kind != DPEL_INT && kind != DPEL_UINT && kind != DPEL_LONG && kind != DPEL_ULONG && kind != DPEL_FLOAT)
        return genLocalOnly(section);
    if (current != DPCONFIG_NONE && current != cfg) return genLocalOnly(section+" "+(string)current);
    bool present = current != DPCONFIG_NONE, removing = isConfigRemoval(attrs);
    int count, requested, rc;
    string err;
    if (present) {
        before["_type"] = current;
        if (archive) {
            rc = dpGet(base+".._num_proc",count);
            err = distIo(rc,getLastError());
            if (err != "") return err;
            if (count < 1 || count > 4) return genLocalOnly("_num_proc");
        } else {
            bool multi, discrete;
            if (binary) rc = dpGet(base+".._multi_instance",multi);
            else rc = dpGet(base+".._num_ranges",count,base+".._discrete_states",discrete,base+".._multi_instance",multi);
            err = distIo(rc,getLastError());
            if (err != "") return err;
            if (multi || discrete || (!binary && count < 2)) return genLocalOnly(section);
        }
    }
    if (removing) {
        if (!present) return "";
        if (!archive) {
            err = distAlertGuard(base,count);
            if (err != "") return err;
        }
        // Показываем, какие диапазоны или группы пользователь собирается удалить.
        mapping fields;
        fields[archive ? "_archive" : "_active"] = true;
        if (!archive && binary) fields["_class"] = true;
        for (int i=1; i<=count; i++) {
            string p = "."+(string)i+".";
            fields[p+"_class"] = true;
            if (!archive) {
                fields[p+"_l_limit"] = true;
                fields[p+"_u_limit"] = true;
            } else {
                fields[p+"_std_type"] = true;
                fields[p+"_std_tol"] = true;
                fields[p+"_std_time"] = true;
            }
        }
        err = distReadFields(base,fields,before);
        if (err != "") return err;
        changes["_type"] = DPCONFIG_NONE;
        return "";
    }

    mapping parsed;
    for (int i=1; i<=mappinglen(attrs); i++) {
        string key = mappingGetKey(attrs,i);
        anytype v;
        err = distParse(owner,kind,archive,key,attrs[key],v);
        if (err != "") return err;
        parsed[key] = v;
        if (distDetail(key) > requested) requested = distDetail(key);
    }
    if (!mappingHasKey(parsed,"_type") && present) parsed["_type"] = cfg;
    if (!mappingHasKey(parsed,"_type") || parsed["_type"] != cfg) return distInvalid("_type");
    if (archive) {
        if (!present && !requested) return distInvalid(".1._class");
        for (int i=count+1; i<=requested; i++) {
            string p = "."+(string)i+".";
            if (!mappingHasKey(parsed,p+"_class") || !mappingHasKey(parsed,p+"_type")) return distInvalid(p+"_type / _class");
        }
    } else if (binary) {
        if (!present && !mappingHasKey(parsed,"_class")) return distInvalid("_class");
    } else {
        if (!present && (!mappingHasKey(parsed,"_num_ranges") || requested < 2 || requested > mappinglen(parsed)))
            return distInvalid("_num_ranges");
        if (present && requested > count) return genLocalOnly("_num_ranges");
        if (mappingHasKey(parsed,"_num_ranges") && parsed["_num_ranges"] != (present ? count : requested))
            return distInvalid("_num_ranges");
    }

    // Поля для проверки целостности читаем вместе с запрошенными. Не отправляем
    // их обратно автоматически, даже если в JSON описана только часть конфига.
    mapping needed, state;
    for (int i=1; i<=mappinglen(parsed); i++) {
        string key = mappingGetKey(parsed,i);
        if (present && distDetail(key) <= count && key != "_type") needed[key] = true;
    }
    for (int i=1; i<=count; i++) {
        string p = "."+(string)i+".";
        needed[p+"_type"] = true;
        needed[p+"_class"] = true;
        if (!archive) {
            needed[p+"_l_limit"] = true;
            needed[p+"_u_limit"] = true;
            if (i > 1) needed[p+"_l_incl"] = true;
            if (i < count) needed[p+"_u_incl"] = true;
            needed[p+"_hyst_type"] = true;
            if (i > 1) needed[p+"_l_hyst_limit"] = true;
            if (i < count) needed[p+"_u_hyst_limit"] = true;
        }
    }
    err = distReadFields(base,needed,state);
    if (err != "") return err;
    for (int i=1; i<=mappinglen(parsed); i++) {
        string key = mappingGetKey(parsed,i);
        if (mappingHasKey(state,key)) before[key] = state[key];
        after[key] = distDisplay(parsed[key]);
        if (!mappingHasKey(before,key) || !distEqual(before[key],after[key])) {
            if (distAttr(key) == "_type" && mappingHasKey(before,key)) return genLocalOnly(key);
            // Число диапазонов вычисляется OA по созданным детальным записям.
            if (key != "_num_ranges") changes[key] = parsed[key];
        }
        state[key] = after[key];
    }
    if (archive) {
        dyn_string groups;
        for (int i=1; i<=count || i<=requested; i++) {
            string p = "."+(string)i+".";
            string group = state[p+"_class"];
            if (groups.contains(group)) return distInvalid(p+"_class");
            groups.append(group);
            int proc = state[p+"_type"];
            if (proc != DPATTR_ARCH_PROC_VALARCH && proc != DPATTR_ARCH_PROC_SIMPLESM) return genLocalOnly(p+"_type");
            if (!mappingHasKey(parsed,p+"_class")) {
                anytype resolved;
                err = distClass(owner,p+"_class",true,group,resolved);
                if (err != "") return err;
            }
        }
    } else {
        if (!binary) {
            for (int i=1; i<=mappinglen(parsed); i++) {
                string key = mappingGetKey(parsed,i);
                if (key.endsWith("_hyst_limit")) {
                    string mode = "." + (string)distDetail(key) + "._hyst_type";
                    if (!mappingHasKey(state,mode) || state[mode] != 1) return distInvalid(key);
                }
            }
            err = distRanges(state,present ? count : requested);
            if (err != "") return err;
        }
        if (present && mappinglen(changes)) return distAlertGuard(base,count);
    }
    return "";
}

// Только создание задаёт тип, только явное удаление обнуляет его.
// Сначала задаём типы всех деталей по порядку, затем их параметры.
string distWriteFields(string tag, string section, mapping changes, int sysId) {
    string owner = genOwner(tag), base = tag + ":" + section;
    dyn_string keys = mappingKeys(changes), ordered, paths;
    dyn_anytype values;
    dynSort(keys);
    if (mappingHasKey(changes,"_type")) ordered.append("_type");
    dyn_int numbers;
    for (int i=1; i<=dynlen(keys); i++)
        if (distDetail(keys[i]) > 0 && distAttr(keys[i]) == "_type") numbers.append(distDetail(keys[i]));
    dynSort(numbers);
    for (int i=1; i<=dynlen(numbers); i++) ordered.append("."+(string)numbers[i]+"._type");
    for (int i=1; i<=dynlen(keys); i++)
        if (distAttr(keys[i]) != "_type" && keys[i] != "_active" && keys[i] != "_archive") ordered.append(keys[i]);
    if (mappingHasKey(changes,"_active")) ordered.append("_active");
    if (mappingHasKey(changes,"_archive")) ordered.append("_archive");
    for (int i=1; i<=dynlen(ordered); i++) {
        paths.append(distPath(base,ordered[i]));
        values[i] = changes[ordered[i]];
    }
    if (!genSystemReady(owner,sysId)) return genOffline(owner);
    int rc = dpSetWait(paths,values);
    return distIo(rc,getLastError());
}

// Перед включением проверяем, что Event принял все параметры. Если запись
// оборвалась, сообщаем об ошибке и не пытаемся включить незавершённый конфиг.
string applyRemoteConfig(string tag, int kind, string section, mapping attrs, int sysId, mapping reviewed) {
    string owner = genOwner(tag);
    if (!genSystemReady(owner,sysId)) return genOffline(owner);
    mapping before, after, changes;
    string err = distPlan(tag,kind,section,attrs,true,before,after,changes);
    if (err != "" || !mappinglen(changes)) return err;
    if (mappingHasKey(reviewed,"before") && reviewed["before"] != before)
        return genText("Config changed after preview. Review again", "После предпросмотра конфиг изменился. Повторите сравнение");
    string flag = section == CONFIG_ARCHIVE_NAME ? "_archive" : "_active";
    if (mappinglen(changes) > 1 && mappingHasKey(changes,flag) && changes[flag]) {
        // Существующий включённый конфиг сюда не попадает — флаг не меняется.
        changes.remove(flag);
        if (!mappinglen(before)) changes[flag] = false;
        err = distWriteFields(tag,section,changes,sysId);
        if (err != "") return err;
        if (!genSystemReady(owner,sysId)) return genOffline(owner);
        mapping actual, expected, remaining;
        err = distPlan(tag,kind,section,attrs,true,actual,expected,remaining);
        if (err != "") return err;
        if (mappinglen(remaining) != 1 || !mappingHasKey(remaining,flag))
            return genText("Cannot confirm settings before activation", "Не удалось подтвердить параметры перед включением");
        changes = remaining;
    }
    err = distWriteFields(tag,section,changes,sysId);
    if (err != "") return err;
    if (!genSystemReady(owner,sysId)) return genOffline(owner);
    mapping actual, expected, remaining;
    err = distPlan(tag,kind,section,attrs,true,actual,expected,remaining);
    if (err != "") return err;
    if (mappinglen(remaining)) return genText("Read-back mismatch", "После записи отличаются поля") + " — " + strjoin(mappingKeys(remaining),", ");
    return "";
}
