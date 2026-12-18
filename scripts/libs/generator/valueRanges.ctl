#uses "generator/signal.ctl"
#uses "generator/scalarValues.ctl"

// В JSON имена полей уровня повторяют PARA, например .5._min. Список уровней
// читается у владельца DPE. Его нельзя записывать или заменять данными из файла.
bool vrSection(string name) { return name == CONFIG_PV_RANGE_NAME || name == CONFIG_U_RANGE_NAME; }
bool vrNumber(int kind) { return kind == DPEL_FLOAT || kind == DPEL_INT || kind == DPEL_UINT || kind == DPEL_LONG || kind == DPEL_ULONG; }
bool vrMode(bool user, int mode) {
    if (user) return mode == 2 || mode == 3 || mode == 4 || mode == 5;
    return mode == 7 || mode == 8 || mode == 64;
}
string vrLevel(int n) { return n ? "."+(string)n+"." : ""; }

dyn_string vrKeys(bool user, int mode) {
    dyn_string keys = makeDynString("_type");
    if (user && mode == 2) return keys;
    if (mode == 7 || mode == 4) {
        keys.append("_min"); keys.append("_max"); keys.append("_incl_min"); keys.append("_incl_max");
    } else if (mode == 8 || mode == 3) keys.append("_set");
    else keys.append("_match");
    keys.append("_neg");
    if (!user) keys.append("_ignor_inv");
    return keys;
}

string vrName(string cfg, string key) {
    return cfg + (strpos(key,".") == 0 ? "" : ".") + key;
}

string vrPath(string base, string key) {
    return base + (strpos(key,".") == 0 ? "" : "..") + key;
}

string vrText(anytype value) {
    if (getType(value) == FLOAT_VAR) {
        string s = jsonEncode(makeDynAnytype(value));
        return substr(s,1,strlen(s)-2);
    }
    if (getType(value) == BOOL_VAR) return (bool)value ? "1" : "0";
    return sgText(value);
}

bool vrSame(mapping a, mapping b) {
    if (mappinglen(a) != mappinglen(b)) return false;
    for (int i=1; i<=mappinglen(a); i++) {
        string key = mappingGetKey(a,i);
        if (!mappingHasKey(b,key) || vrText(a[key]) != vrText(b[key])) return false;
    }
    return true;
}

// Преобразуем массивы OA в обычные массивы JSON. Нули и выключенные флаги значимы.
string vrRead(string tag, string cfg, mapping &out) {
    out.clear();
    string base = tag+":"+cfg;
    int mode;
    int rc = dpGet(base+".._type",mode);
    string why = sgError(rc,getLastError());
    if (why != "" || mode == DPCONFIG_NONE) return why;
    bool user = cfg == CONFIG_U_RANGE_NAME;
    if (user && mode != DPCONFIG_USER_RANGECHECK)
        return genText("Unknown user range type","Неизвестный тип пользовательского диапазона");
    dyn_int levels = makeDynInt(0);
    dyn_anytype modes = makeDynAnytype(mode);
    dyn_string paths, names;
    if (user) {
        rc = dpGet(base+".._list_auth",levels);
        why = sgError(rc,getLastError());
        if (why != "") return why;
        for (int i=1; i<=dynlen(levels); i++) paths.append(base+vrLevel(levels[i])+"_type");
        if (dynlen(paths)) {
            rc = dpGet(paths,modes);
            why = sgError(rc,getLastError());
            if (why != "") return why;
            paths.clear();
        }
    }
    mapping data = makeMapping("_type",mode);
    for (int i=1; i<=dynlen(levels); i++) {
        string level = vrLevel(levels[i]);
        int code = modes[i];
        if (user && code == 0) continue;
        if (!vrMode(user,code)) return genText("Unknown range type ","Неизвестный тип диапазона ")+(string)code;
        data[level+"_type"] = code;
        dyn_string keys = vrKeys(user,code);
        for (int j=2; j<=dynlen(keys); j++) {
            string key = level+keys[j];
            names.append(key);
            paths.append(vrPath(base,key));
        }
    }
    if (dynlen(paths)) {
        dyn_anytype values;
        rc = dpGet(paths,values);
        why = sgError(rc,getLastError());
        if (why != "") return why;
        if (dynlen(values)!=dynlen(paths)) return genText("Incomplete range data","Прочитаны не все параметры диапазона");
        for (int j=1;j<=dynlen(names);j++) {
            string key = names[j];
            if (getType(values[j]) == ANYTYPE_VAR) return genText("Missing value for ","Нет значения ")+key;
            if (key.endsWith("_set")) data[key] = (dyn_anytype)values[j];
            else if (getType(values[j]) == BOOL_VAR) data[key] = (int)values[j];
            else data[key] = values[j];
        }
    }
    out = data;
    return "";
}

string vrScalar(anytype raw, int kind, anytype &value) {
    if (kind == DPEL_STRING && getType(raw) == STRING_VAR) { value = raw; return ""; }
    if (kind == DPEL_BOOL && sgFlag(raw)) { value = (bool)(int)raw; return ""; }
    if (!vrNumber(kind)) return genText("Unsupported range value type","Неподдерживаемый тип значения диапазона");
    if (getType(raw) == FLOAT_VAR) {
        if (kind == DPEL_FLOAT) { value = raw; return ""; }
        if (fabs((float)raw)>9007199254740991.0 || (float)(long)raw != (float)raw)
            return genText("Expected an exact integer","Ожидается точное целое число");
        raw = (long)raw;
    }
    if (getType(raw) != STRING_VAR && getType(raw) != INT_VAR && getType(raw) != UINT_VAR &&
        getType(raw) != LONG_VAR && getType(raw) != ULONG_VAR)
        return genText("Enter a number","Введите число");
    return ceParse(kind,(string)raw,value);
}

string vrValue(int kind, string key, anytype raw, anytype &value) {
    if (key == "_min" || key == "_max") {
        if (!vrNumber(kind)) return genText("Numeric limits require a numeric element","Границы требуют числового DPE");
        return vrScalar(raw,kind,value);
    }
    if (key == "_set") {
        if (getType(raw) != DYN_ANYTYPE_VAR) return genText("Expected a JSON array","Нужен массив JSON");
        dyn_anytype source = raw, items;
        if (!dynlen(source)) return genText("The set is empty","Набор значений пуст");
        for (int i=1;i<=dynlen(source);i++) {
            anytype entry;
            string why = vrScalar(source[i],kind,entry);
            if (why != "") return "["+(string)i+"] "+why;
            items.append(entry);
        }
        value = items;
        return "";
    }
    if (key == "_match") {
        if (kind != DPEL_STRING && kind != DPEL_UINT && kind != DPEL_BIT32 && kind != DPEL_BIT64)
            return genText("Use a string or bit pattern element","Нужен строковый или битовый DPE");
        if (getType(raw) != STRING_VAR || (string)raw == "") return genText("Enter a pattern","Введите шаблон");
        value = raw;
        return "";
    }
    if (!sgFlag(raw)) return genText("Use 0 or 1","Укажите 0 или 1");
    value = (int)raw;
    return "";
}

// Несколько полей одного уровня образуют одну настройку. Проверяем итоговую
// пару, даже если в файле задана только одна граница. Остальные уровни сохраняем.
string vrBuild(int kind, string cfg, mapping attrs, mapping before, mapping &after) {
    bool user = cfg == CONFIG_U_RANGE_NAME;
    mapping requested;
    after = before;
    if (user) {
        if (mappingHasKey(attrs,"_type") && (string)attrs["_type"] != "9")
            return genText("Expected _u_range type 9","Ожидается тип 9 у _u_range");
        after["_type"] = DPCONFIG_USER_RANGECHECK;
    }
    for (int i=1;i<=mappinglen(attrs);i++) {
        string key=mappingGetKey(attrs,i), prefix;
        if (user && key=="_type") continue;
        if (user) {
            if (regexpIndex("^[.]([1-9]|[12][0-9]|3[0-2])[.]_[a-z_]+$",key)!=0)
                return key+genText(" requires an authorization level from 1 to 32"," — укажите уровень доступа от 1 до 32");
            string tail=substr(key,1);
            prefix=substr(key,0,strpos(tail,".")+2);
        }
        if (!mappingHasKey(requested,prefix)) requested[prefix]=makeMapping();
        requested[prefix][substr(key,strlen(prefix))] = attrs[key];
    }
    if (!mappinglen(requested)) return genText("No range details","Не заданы параметры диапазона");
    for (int i=1;i<=mappinglen(requested);i++) {
        string prefix = mappingGetKey(requested,i), typeKey = prefix+"_type";
        mapping fields = mappingGetValue(requested,i);
        int old = mappingHasKey(before,typeKey) ? (int)before[typeKey] : 0;
        string code = mappingHasKey(fields,"_type") ? (string)fields["_type"] : (string)old;
        if (regexpIndex("^[1-9][0-9]?$",code)!=0 || !vrMode(user,(int)code))
            return typeKey+genText(" — missing or unsupported range type"," — тип диапазона отсутствует или не поддерживается");
        int mode = (int)code;
        dyn_string keys = vrKeys(user,mode);
        for (int j=1;j<=mappinglen(fields);j++) {
            string attr = mappingGetKey(fields,j);
            if (!keys.contains(attr)) return prefix+attr+genText(" does not belong to this mode"," не относится к этому режиму");
        }
        if (old && old!=mode) {
            dyn_string previous = vrKeys(user,old);
            for (int j=1;j<=dynlen(previous);j++) after.remove(prefix+previous[j]);
        }
        after[typeKey] = mode;
        for (int j=2;j<=dynlen(keys);j++) {
            string attr = keys[j], field = prefix+attr;
            if (mappingHasKey(fields,attr)) {
                anytype value;
                string why = vrValue(kind,attr,fields[attr],value);
                if (why!="") return field+" · "+why;
                after[field] = value;
            } else if (!mappingHasKey(after,field)) {
                if (attr=="_incl_min" || attr=="_incl_max") after[field] = 1;
                else if (attr=="_neg" || attr=="_ignor_inv") after[field] = 0;
                else return genText("Missing ","Не задано ")+field;
            }
        }
        if (mode==7 || mode==4) {
            anytype lo=after[prefix+"_min"], hi=after[prefix+"_max"];
            bool inclLo=after[prefix+"_incl_min"], inclHi=after[prefix+"_incl_max"];
            if (lo>hi || (lo==hi && (!inclLo || !inclHi)))
                return typeKey+genText(" — inverted or empty interval"," — границы перепутаны или интервал пуст");
            if (kind!=DPEL_FLOAT && !inclLo && !inclHi && lo<hi && lo+1==hi)
                return typeKey+genText(" — no integer inside the interval"," — в интервале нет ни одного целого числа");
        }
    }
    return "";
}

string vrPlan(string tag, int kind, string cfg, mapping attrs, bool exists, mapping &before, mapping &after) {
    if (!vrSection(cfg) || (!ceScalar(kind) && kind != DPEL_BIT32 && kind != DPEL_BIT64))
        return genText("Unsupported DPE type for ranges","Для этого типа DPE диапазоны не поддерживаются");
    if (exists) {
        string why=vrRead(tag,cfg,before);
        if (why!="") return why;
    }
    return vrBuild(kind,cfg,attrs,before,after);
}

// Собираем один запрос Event для всего конфига. Тип передаём только при
// создании или переключении режима. Отсутствующий в файле уровень не трогаем.
string vrApply(string tag, int kind, string cfg, mapping attrs, int sysId, mapping snapshot) {
    mapping before,after;
    string why=vrPlan(tag,kind,cfg,attrs,true,before,after);
    if (why!="") return why;
    if (mappingHasKey(snapshot,"before") && !vrSame(before,snapshot["before"]))
        return genText("Range changed since preview. Reload it","После предпросмотра диапазон изменился. Прочитайте его заново");
    if (vrSame(before,after)) return "";
    string base=tag+":"+cfg, owner=genOwner(tag);
    bool user=cfg==CONFIG_U_RANGE_NAME;
    dyn_string paths;
    dyn_anytype values;
    if (user && !mappinglen(before)) {
        paths.append(base+".._type");
        values.append(DPCONFIG_USER_RANGECHECK);
    }
    for (int n=user?1:0; n<=(user?32:0); n++) {
        string prefix=vrLevel(n), typeKey=prefix+"_type";
        if (!mappingHasKey(after,typeKey)) continue;
        int mode=after[typeKey];
        bool changed=!mappingHasKey(before,typeKey) || before[typeKey]!=mode;
        dyn_string keys=vrKeys(user,mode);
        for (int i=1;i<=dynlen(keys);i++) {
            string attr=keys[i], key=prefix+attr;
            if (!changed && mappingHasKey(before,key) && vrText(before[key])==vrText(after[key])) continue;
            paths.append(vrPath(base,key));
            if (attr=="_incl_min" || attr=="_incl_max" || attr=="_neg" || attr=="_ignor_inv")
                values.append((bool)after[key]);
            else values.append(after[key]);
        }
    }
    if (!genSystemReady(owner,sysId)) return genOffline(owner);
    if (!dynlen(paths)) return "";
    int rc=dpSetWait(paths,values);
    why=sgError(rc,getLastError());
    if (why!="") return why;
    mapping observed;
    why=vrRead(tag,cfg,observed);
    if (why!="") return why;
    return vrSame(after,observed) ? "" : genText("Range differs after writing","После записи диапазон отличается от ожидаемого");
}
