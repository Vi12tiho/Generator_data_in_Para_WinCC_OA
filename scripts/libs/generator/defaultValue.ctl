#uses "generator/valueRanges.ctl"

// Значение подстановки хранится отдельно от _original. Служебные поля
// менеджера и пользователя, а также ручной вызов _exp_default не переносим.
const string dvConfig = "_default";
const dyn_string dvKeys = makeDynString("_type","_value","_set_ibit","_set_pvrange");
bool isConstraint(string cfg) { return cfg == dvConfig || vrSection(cfg); }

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


// Как у _original, перенос ссылки доступен только по явному выбору.
// Флаги существующей подстановки разрешено менять, сохраняя её местную цель.
void dvSelect(mapping &fields, bool namedDpid) {
    if (!mappingHasKey(fields,dvConfig) || getType(fields[dvConfig])!=MAPPING_VAR) return;
    mapping attrs=fields[dvConfig];
    if (!mappingHasKey(attrs,"_value")) return;
    if (getType(attrs["_value"])==ANYTYPE_VAR || (!namedDpid && mappingHasKey(fields,DPE_ELEMENTTYPE) && fields[DPE_ELEMENTTYPE]==DPEL_DPID)) {
        attrs.remove("_value");
        if (mappinglen(attrs)) fields[dvConfig]=attrs;
        else fields.remove(dvConfig);
    }
}

int dvItemKind(int kind) {
    switch (kind) {
        case DPEL_DYN_BOOL: return DPEL_BOOL;
        case DPEL_DYN_INT: return DPEL_INT;
        case DPEL_DYN_UINT: return DPEL_UINT;
        case DPEL_DYN_LONG: return DPEL_LONG;
        case DPEL_DYN_ULONG: return DPEL_ULONG;
        case DPEL_DYN_FLOAT: return DPEL_FLOAT;
        case DPEL_DYN_STRING: return DPEL_STRING;
    }
    return 0;
}

bool dvSupported(int kind) {
    return ceScalar(kind) || dvItemKind(kind) || kind==DPEL_LANGSTRING || kind==DPEL_BIT32 || kind==DPEL_BIT64 ||
           kind==DPEL_DPID || kind==DPEL_TIME || kind==DPEL_CHAR;
}

// На входе и после контрольного чтения используем одно представление JSON.
// Неявные преобразования CTRL превращают неверную строку в ноль.
string dvParse(int kind, anytype raw, anytype &value) {
    if (ceScalar(kind)) {
        string why=vrScalar(raw,kind,value);
        if (why=="" && kind==DPEL_BOOL) value=(int)(bool)value;
        return why;
    }
    if (kind==DPEL_BIT32 || kind==DPEL_BIT64 || kind==DPEL_CHAR) {
        string why=vrScalar(raw,kind==DPEL_BIT64 ? DPEL_ULONG : DPEL_UINT,value);
        if (why=="") {
            if (kind==DPEL_CHAR && value>255) return genText("CHAR code must be 0 to 255","Код CHAR должен быть от 0 до 255");
            if (kind==DPEL_CHAR) value=(int)value;
            else value=(ulong)value;
        }
        return why;
    }
    if (kind==DPEL_TIME) {
        string stamp=raw;
        if (getType(raw)!=STRING_VAR || regexpIndex("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}([.][0-9]{1,3})?Z$",stamp)!=0)
            return genText("Expected UTC time in ISO format","Укажите время UTC в формате ISO");
        string frac=strlen(stamp)>20 ? substr(stamp,20,strlen(stamp)-21) : "";
        string iso=substr(stamp,0,19)+"."+substr(frac+"000",0,3)+"Z";
        if (formatTimeUTC("ISO",scanTimeUTC(iso))!=iso) return genText("Invalid date","Неверная дата");
        value=iso;
        return "";
    }
    if (kind==DPEL_DPID) {
        if (getType(raw)!=STRING_VAR || (string)raw=="") return genText("Expected a DP or DPE name","Нужно имя DP или DPE для подстановки");
        value=(string)raw;
        return "";
    }
    int item=dvItemKind(kind);
    if (kind==DPEL_LANGSTRING) item=DPEL_STRING;
    if (!item) return genText("Unsupported default value type","Для этого типа DPE подстановка не поддерживается");
    if (getType(raw)!=DYN_ANYTYPE_VAR) return genText("Expected a JSON array","Нужен массив JSON");
    dyn_anytype source=raw, result;
    for (int i=1;i<=dynlen(source);i++) {
        anytype entry;
        string why=vrScalar(source[i],item,entry);
        if (why!="") return "["+(string)i+"] "+why;
        if (item==DPEL_BOOL) entry=(int)(bool)entry;
        result.append(entry);
    }
    if (kind==DPEL_LANGSTRING) {
        dyn_string texts=result;
        langString localText=texts;
        dyn_string actual=localText;
        if (dynlen(texts)!=dynlen(actual))
            return genText("Supply one string per project language","Нужна одна строка на каждый язык проекта");
    }
    value=result;
    return "";
}

anytype dvNative(int kind, anytype value) {
    switch (kind) {
        case DPEL_BOOL: return (bool)value;
        case DPEL_BIT32: return (bit32)value;
        case DPEL_BIT64: return (bit64)value;
        case DPEL_CHAR: return (char)value;
        case DPEL_TIME: return scanTimeUTC((string)value);
        case DPEL_LANGSTRING: return (langString)(dyn_string)value;
        case DPEL_DYN_BOOL: return (dyn_bool)value;
        case DPEL_DYN_INT: return (dyn_int)value;
        case DPEL_DYN_UINT: return (dyn_uint)value;
        case DPEL_DYN_LONG: return (dyn_long)value;
        case DPEL_DYN_ULONG: return (dyn_ulong)value;
        case DPEL_DYN_FLOAT: return (dyn_float)value;
        case DPEL_DYN_STRING: return (dyn_string)value;
    }
    return value;
}

string constraintRead(string tag, string cfg, mapping &out) {
    if (cfg!=dvConfig) return vrRead(tag,cfg,out);
    out.clear();
    string base=tag+":_default..";
    int mode;
    int rc=dpGet(base+"_type",mode);
    string why=sgError(rc,getLastError());
    if (why!="" || mode==DPCONFIG_NONE) return why;
    if (mode!=DPCONFIG_DEFAULTVALUE) return genText("Unsupported default value mode","Неизвестный тип подстановки");
    int kind=dpElementType(tag);
    if (!dvSupported(kind)) return genText("Unsupported default value type","Для этого типа DPE подстановка не поддерживается");
    dyn_anytype values;
    rc=dpGet(makeDynString(base+"_value",base+"_set_ibit",base+"_set_pvrange"),values);
    why=sgError(rc,getLastError());
    if (why!="") return why;
    if (dynlen(values)!=3 || getType(values[1])==ANYTYPE_VAR)
        return genText("Incomplete default value","Не удалось прочитать подстановку");
    anytype value;
    if (kind==DPEL_BOOL) value=(int)(bool)values[1];
    else if (kind==DPEL_CHAR) value=(int)(char)values[1];
    else if (kind==DPEL_BIT32 || kind==DPEL_BIT64) value=(ulong)values[1];
    else if (kind==DPEL_DPID) {
        string name=values[1], owner=genOwner(tag);
        value=strpos(name,owner)==0 ? substr(name,strlen(owner)) : name;
    }
    else if (kind==DPEL_TIME) value=formatTimeUTC("ISO",(time)values[1]);
    else if (kind==DPEL_LANGSTRING) value=(dyn_anytype)(dyn_string)values[1];
    else if (dvItemKind(kind)) {
        dyn_anytype items=values[1];
        if (kind==DPEL_DYN_BOOL)
            for(int i=1;i<=dynlen(items);i++) items[i]=(int)(bool)items[i];
        value=items;
    } else value=values[1];
    out=makeMapping("_type",mode,"_value",value,"_set_ibit",(int)values[2],"_set_pvrange",(int)values[3]);
    return "";
}

// Event принимает подстановку и вне PV. Проверяем её сами, в том числе
// по новым границам, если файл или редактор одновременно меняет диапазон.
string dvCheckPV(mapping pv, anytype value, int kind) {
    if (!mappinglen(pv)) return "";
    bool allowed;
    if (pv["_type"]==7) {
        allowed=(value>pv["_min"] || (value==pv["_min"] && pv["_incl_min"])) &&
                (value<pv["_max"] || (value==pv["_max"] && pv["_incl_max"]));
    } else if (pv["_type"]==8) {
        dyn_anytype items=pv["_set"];
        for (int i=1;i<=dynlen(items);i++)
            if (value==items[i]) { allowed=true; break; }
    } else if (pv["_type"]==64 && (kind==DPEL_STRING || kind==DPEL_BIT32 || kind==DPEL_BIT64)) {
        // Для битовой маски проверяем двоичное представление со всеми ведущими нулями.
        string patternValue=(string)dvNative(kind,value);
        allowed=patternMatch(pv["_match"],patternValue);
    } else return genText("Cannot verify this PV pattern","Невозможно проверить эту маску PV");
    if (pv["_neg"]) allowed=!allowed;
    return allowed ? "" : genText("Default value is outside the PV range","Значение подстановки вне допустимого диапазона PV");
}

string constraintPlan(string tag, int kind, string cfg, mapping attrs, bool exists, mapping &before,
                      mapping &after, mapping pendingPV=makeMapping()) {
    if (cfg!=dvConfig) return vrPlan(tag,kind,cfg,attrs,exists,before,after);
    if (!dvSupported(kind)) return genText("Unsupported default value type","Для этого типа DPE подстановка не поддерживается");
    if (exists) {
        string why=constraintRead(tag,cfg,before);
        if (why!="") return why;
    }
    after=before;
    for (int i=1;i<=mappinglen(attrs);i++) {
        string key=mappingGetKey(attrs,i);
        if (!dvKeys.contains(key)) return genText("Unknown default field ","Неизвестное поле подстановки ")+key;
        anytype raw=attrs[key];
        if (getType(raw)==ANYTYPE_VAR) continue;
        if (key=="_type") {
            if ((string)raw!="3") return genText("Expected _default type 3","Ожидается тип 3 у _default");
        } else if (key=="_value") {
            anytype value;
            string why=dvParse(kind,raw,value);
            if (why!="") return key+" · "+why;
            if (kind==DPEL_DPID) {
                string target,owner=genOwner(tag);
                why=resolveDpidName(value,target,makeMapping(),owner);
                if (why!="") return why;
                value=strpos(target,owner)==0 ? substr(target,strlen(owner)) : target;
            }
            after[key]=value;
        } else {
            if (!sgFlag(raw)) return key+genText(" requires 0 or 1"," — укажите 0 или 1");
            after[key]=(int)raw;
        }
    }
    // При отключённом переносе имён на приёмнике может не быть местной ссылки.
    // Создавать конфиг с нулевым ID в таком случае нельзя.
    if (kind==DPEL_DPID && !mappingHasKey(after,"_value")) { after.clear(); return ""; }
    if (!mappingHasKey(after,"_value")) return genText("A new default requires _value","Для новой подстановки задайте _value");
    after["_type"]=DPCONFIG_DEFAULTVALUE;
    if (!mappingHasKey(after,"_set_ibit")) after["_set_ibit"]=0;
    if (!mappingHasKey(after,"_set_pvrange")) after["_set_pvrange"]=0;
    mapping pv,old;
    string why;
    if (mappinglen(pendingPV)) why=vrPlan(tag,kind,CONFIG_PV_RANGE_NAME,pendingPV,exists,old,pv);
    else if (exists) why=vrRead(tag,CONFIG_PV_RANGE_NAME,pv);
    if (why!="") return why;
    return dvCheckPV(pv,after["_value"],kind);
}

// Записываем только изменённые поля одним запросом к владельцу DPE.
// У существующего конфига тип остаётся прежним.
string constraintApply(string tag, int kind, string cfg, mapping attrs, int sysId, mapping snapshot) {
    if (cfg!=dvConfig) return vrApply(tag,kind,cfg,attrs,sysId,snapshot);
    mapping before,after,observed;
    string why=constraintPlan(tag,kind,cfg,attrs,true,before,after);
    if (why!="") return why;
    if (mappingHasKey(snapshot,"before") && !vrSame(before,snapshot["before"]))
        return genText("Default value changed since preview. Reload it","После предпросмотра подстановка изменилась. Перечитайте данные");
    if (!mappinglen(after)) return "";
    dyn_string paths;
    dyn_anytype values;
    for (int i=1;i<=dynlen(dvKeys);i++) {
        string key=dvKeys[i];
        if (mappingHasKey(before,key) && vrText(before[key])==vrText(after[key])) continue;
        paths.append(tag+":_default.."+key);
        if (key=="_value" && kind==DPEL_DPID) {
            string target;
            why=resolveDpidName(after[key],target,makeMapping(),genOwner(tag));
            if (why!="") return why;
            values.append(target);
        } else if (key=="_value") values.append(dvNative(kind,after[key]));
        else if (key=="_type") values.append(DPCONFIG_DEFAULTVALUE);
        else values.append((bool)after[key]);
    }
    if (!dynlen(paths)) return "";
    string owner=genOwner(tag);
    if (!genSystemReady(owner,sysId)) return genOffline(owner);
    int rc=dpSetWait(paths,values);
    why=sgError(rc,getLastError());
    if (why!="") return why;
    why=constraintRead(tag,cfg,observed);
    if (why!="") return why;
    return vrSame(after,observed) ? "" : genText("Default value differs after writing","После записи подстановка отличается от ожидаемой");
}
