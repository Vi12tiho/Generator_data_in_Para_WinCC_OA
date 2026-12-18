#uses "generator/systems.ctl"
#uses "generator/consts.ctl"
#uses "generator/functionExpression.ctl"
#uses "generator/statFunction.ctl"

// _signal — только ключ плана. В JSON оба флага живут в _original.
// Итоговая недостоверность, время и состояние драйвера не переносятся.
const string sgFlags = "_signal";
const dyn_string sgSwitches = makeDynString("_active","_exp_inv");
const dyn_string sgStatus = makeDynString("_active","_exp_inv","_invalid","_aut_inv","_stime_inv","_bad");
const dyn_string sgFunctionFields = makeDynString("_type","_fct","_param","_global","_old_new_compare");

string sgError(int rc, dyn_errClass errors) {
    if (dynlen(errors)) return getErrorText(errors);
    return rc == 0 ? "" : genText("WinCC OA returned ", "WinCC OA вернула ") + (string)rc;
}

string sgText(anytype v) {
    if (getType(v) == DYN_INT_VAR || getType(v) == DYN_STRING_VAR || getType(v) == DYN_ANYTYPE_VAR) return jsonEncode(v);
    return (string)v;
}

// При чтении из Para порядок полей и тип массива могут отличаться от подготовленного плана.
bool sgSame(mapping a, mapping b) {
    if (mappinglen(a)!=mappinglen(b)) return false;
    for (int i=1;i<=mappinglen(a);i++) {
        string key=mappingGetKey(a,i);
        if (!mappingHasKey(b,key) || sgText(a[key])!=sgText(b[key])) return false;
    }
    return true;
}

bool sgFlag(anytype value) {
    return getType(value) == BOOL_VAR || ((getType(value) == INT_VAR || getType(value) == UINT_VAR || getType(value) == STRING_VAR)
        && ((string)value == "0" || (string)value == "1"));
}

bool sgFunctionKind(int kind) {
    return kind==DPEL_INT || kind==DPEL_UINT || kind==DPEL_FLOAT || kind==DPEL_LONG || kind==DPEL_ULONG ||
           kind==DPEL_BOOL || kind==DPEL_BIT32 || kind==DPEL_BIT64 || kind==DPEL_CHAR || kind==DPEL_STRING ||
           kind==DPEL_TIME || kind==DPEL_LANGSTRING || sgArrayKind(kind);
}

string sgInactive() {
    return genText("Signal is inactive. Select signal flags and set _active to 1",
                   "Сигнал отключён. Выберите признаки сигнала и укажите _active = 1");
}

string sgReadFlags(string tag, mapping &out) {
    bool active, forced;
    int rc = dpGet(tag+":_original.._active",active,tag+":_original.._exp_inv",forced);
    string why = sgError(rc,getLastError());
    if (why == "") out = makeMapping("_active",(int)active,"_exp_inv",(int)forced);
    return why;
}

string sgReadFunction(string tag, mapping &out) {
    string path = tag + ":_dp_fct..", owner = genOwner(tag);
    int kind;
    int rc = dpGet(path+"_type",kind);
    string why = sgError(rc,getLastError());
    if (why != "" || kind == DPCONFIG_NONE) return why;
    if (kind != DPCONFIG_DP_FUNCTION && kind != DPCONFIG_STAT_FUNCTION) return genText("Unsupported DP function type ", "Не поддерживается тип функции DP ") + (string)kind;
    dyn_string args, globals;
    bool compare;
    string expr;
    rc = dpGet(path+"_param",args,path+"_fct",expr,path+"_global",globals,path+"_old_new_compare",compare);
    why = sgError(rc,getLastError());
    if (why != "") return why;
    // В файле ссылка на свою систему относительная. Имя чужой системы терять нельзя.
    for (int i = 1; i <= dynlen(args); i++)
        if (strpos(args[i],owner) == 0) args[i] = substr(args[i],strlen(owner));
    for (int i=1;i<=dynlen(globals);i++)
        if (strpos(globals[i],owner)==0) globals[i]=substr(globals[i],strlen(owner));
    out = makeMapping("_type",kind,"_fct",expr,"_param",args,"_global",globals,"_old_new_compare",(int)compare);
    if (kind == DPCONFIG_STAT_FUNCTION) {
        dyn_string keys=statKeys(), paths;
        dyn_anytype data;
        for (int i=1;i<=dynlen(keys);i++) paths.append(path+keys[i]);
        rc=dpGet(paths,data);
        why=sgError(rc,getLastError());
        if (why!="") {out.clear();return why;}
        for (int i=1;i<=dynlen(keys);i++) {
            if (i>dynlen(data) || getType(data[i])==ANYTYPE_VAR) {
                out.clear();
                return genText("Could not read statistic field ","Не удалось прочитать поле статистики ")+keys[i];
            }
            if (keys[i]=="_stat_type") out[keys[i]]=(dyn_int)data[i];
            else out[keys[i]]=(int)data[i];
        }
    }
    return "";
}

string sgSource(string param, string &name) {
    int pos = strpos(param,":");
    name = pos < 0 ? param : substr(param,0,pos);
    string tail = pos < 0 ? "" : substr(param,pos);
    if (!genRelativeName(name) || (tail != ":_original.._value" && tail != ":_online.._value"))
        return genText("Expected a local value path, e.g. DP.Speed:_original.._value", "Укажите путь в выбранной системе, например DP.Speed:_original.._value");
    return "";
}

// В _global хранятся пути DPE, как и в _param. Содержимое JSON никогда не исполняем.
string sgPaths(mapping &fn, string key, dyn_string &out) {
    out.clear();
    if (!mappingHasKey(fn,key)) return "";
    if (getType(fn[key])!=DYN_STRING_VAR && getType(fn[key])!=DYN_ANYTYPE_VAR)
        return key+genText(" requires a JSON array of paths"," — укажите JSON-массив путей");
    dyn_anytype values=fn[key];
    for (int i=1;i<=dynlen(values);i++) {
        if (getType(values[i])!=STRING_VAR)
            return key+"["+i+"]"+genText(" requires a path"," — нужен путь DPE");
        out.append((string)values[i]);
    }
    return "";
}

dyn_string sgSources(mapping &fn) {
    dyn_string args, globals;
    if (sgPaths(fn,"_param",args)!="" || sgPaths(fn,"_global",globals)!="") return makeDynString();
    dynAppend(args,globals);
    return args;
}

// Индексируем только выбранные DP. Префикс берём у целевой системы, а не из файла.
mapping sgSelected(mapping &points, dyn_string names, string prefix) {
    mapping selected;
    for (int i=1;i<=dynlen(names);i++) {
        string dp=names[i];
        if (!mappingHasKey(points,dp) || getType(points[dp])!=MAPPING_VAR) continue;
        mapping row=points[dp];
        for (int j=1;j<=mappinglen(row);j++) {
            string name=mappingGetKey(row,j);
            if ((name!=dp && strpos(name,dp+".")!=0) || !genRelativeName(name) || getType(row[name])!=MAPPING_VAR) continue;
            mapping attrs=row[name];
            if (!mappingHasKey(attrs,CONFIG_DP_FCT_NAME)) continue;
            selected[prefix+name]=attrs;
        }
    }
    return selected;
}

// Для предпросмотра берём будущие связи выбранных функций и реальные связи остальных.
// Перед записью ещё раз обходим уже существующие DPE на стороне получателя.
string sgDependency(string target, string param, mapping &seen, int depth, mapping &selected, mapping &future, int &kind, int stat=-1) {
    string name;
    string why=sgSource(param,name);
    if (why!="") return why;
    string tag=genOwner(target)+name;
    if (tag==target || depth>64 || (mappingHasKey(seen,tag) && !seen[tag]))
        return genText("Cyclic or too deep DP function dependency via ","Циклическая или слишком длинная зависимость функции через ")+name;
    bool pending=mappingHasKey(future,tag);
    kind=pending ? (int)future[tag] : (dpExists(tag) ? dpElementType(tag) : 0);
    if (!kind || (stat<0 && !sgFunctionKind(kind)))
        return genText("Missing or unsupported input ","Вход отсутствует или его тип не поддерживается ")+name;
    if (stat>=0 && !statCompatible(stat,kind))
        return genText("Statistic is incompatible with input ","Статистика несовместима с типом входа ")+name;
    if (mappingHasKey(seen,tag)) return "";
    seen[tag]=false;
    mapping fn;
    if (mappingHasKey(selected,tag)) {
        if (getType(selected[tag][CONFIG_DP_FCT_NAME])!=MAPPING_VAR)
            return genText("Invalid input function ","Некорректная функция на входе ")+name;
        fn=selected[tag][CONFIG_DP_FCT_NAME];
    }
    // Частичная правка может менять только один из двух списков.
    if (!pending && (!mappingHasKey(fn,"_param") || !mappingHasKey(fn,"_global"))) {
        mapping saved;
        why=sgReadFunction(tag,saved);
        if (why!="") return why;
        for(int j=1;j<=mappinglen(saved);j++) {
            string key=mappingGetKey(saved,j);
            if (!mappingHasKey(fn,key)) fn[key]=saved[key];
        }
    }
    dyn_string args, globals;
    why=sgPaths(fn,"_param",args);
    if (why=="") why=sgPaths(fn,"_global",globals);
    if (why!="") return name+" · "+why;
    dyn_anytype codes;
    if (mappingHasKey(fn,"_stat_type") && (!mappingHasKey(fn,"_type") || (int)fn["_type"]==DPCONFIG_STAT_FUNCTION)) {
        if (getType(fn["_stat_type"])!=DYN_INT_VAR && getType(fn["_stat_type"])!=DYN_ANYTYPE_VAR)
            return genText("Invalid statistics for ","Некорректная статистика у ")+name;
        codes=fn["_stat_type"];
    }
    int count=dynlen(args);
    dynAppend(args,globals);
    for (int i=1;i<=dynlen(args);i++) {
        int code=-1, sourceKind;
        if (i<=count && i<=dynlen(codes) && !statInteger(codes[i],code))
            return genText("Invalid statistic for ","Некорректная статистика у ")+name;
        why=sgDependency(target,args[i],seen,depth+1,selected,future,sourceKind,code);
        if (why!="") return why;
    }
    seen[tag]=true;
    return "";
}

string sgFunctionPlan(string tag, int kind, mapping attrs, mapping before, mapping &after, mapping &selected, mapping &future) {
    mapping merged=before;
    for (int i=1;i<=mappinglen(attrs);i++) merged[mappingGetKey(attrs,i)]=mappingGetValue(attrs,i);
    if (!mappingHasKey(merged,"_type") || ((string)merged["_type"]!="60" && (string)merged["_type"]!="63") ||
        !mappingHasKey(merged,"_fct") || getType(merged["_fct"])!=STRING_VAR || !mappingHasKey(merged,"_param"))
        return genText("Expected type 60 or 63, expression and inputs","Нужны тип 60 или 63, формула и входы");
    bool stats=(int)merged["_type"]==DPCONFIG_STAT_FUNCTION;
    dyn_string supported=sgFunctionFields;
    if (stats) dynAppend(supported,statKeys());
    for (int i=1;i<=mappinglen(attrs);i++)
        if (!supported.contains(mappingGetKey(attrs,i)))
            return genText("Unknown DP function field ","Неизвестное поле функции DP ")+(string)mappingGetKey(attrs,i);
    if (!mappingHasKey(merged,"_old_new_compare")) merged["_old_new_compare"]=0;
    if (!sgFlag(merged["_old_new_compare"])) return genText("Use 0 or 1", "Укажите 0 или 1");
    dyn_string args, globals;
    string why=sgPaths(merged,"_param",args);
    if (why=="") why=sgPaths(merged,"_global",globals);
    if (why!="") return why;
    after=makeMapping("_type",(int)merged["_type"],"_fct",merged["_fct"],"_param",args,"_global",globals,
                      "_old_new_compare",(int)merged["_old_new_compare"]);
    if (stats) {
        why=statPlan(merged,dynlen(args),after);
        if (why!="") return why;
    }
    mapping seen, kinds;
    int count=dynlen(args);
    // Код статистики относится к pN. Начальные значения gN читаются без преобразования.
    dynAppend(args,globals);
    for (int i=1;i<=dynlen(args);i++) {
        string variable=i<=count ? "p"+(string)i : "g"+(string)(i-count);
        int sourceKind, code=stats && i<=count ? (int)after["_stat_type"][i] : -1;
        why=sgDependency(tag,args[i],seen,1,selected,future,sourceKind,code);
        if (why!="") return variable+" · "+why;
        kinds[variable]=code<0 ? sourceKind : DPEL_FLOAT;
    }
    return sgExpression(merged["_fct"],count,genOwner(tag),dynlen(args)-count,kinds,kind);
}

// Выделяем флаги только в рабочей копии DPE. Из JSON нельзя подставить внутренний раздел.
void sgSplit(mapping &values, bit32 mask) {
    if (mappingHasKey(values,sgFlags)) values.remove(sgFlags);
    if (!mappingHasKey(values,CONFIG_ORIGINAL_NAME)) return;
    if (getType(values[CONFIG_ORIGINAL_NAME]) != MAPPING_VAR) {
        if (getBit(mask,5)) values[sgFlags] = values[CONFIG_ORIGINAL_NAME];
        return;
    }
    mapping orig = values[CONFIG_ORIGINAL_NAME], flags;
    for (int i=1; i<=dynlen(sgSwitches); i++) {
        string key = sgSwitches[i];
        if (mappingHasKey(orig,key) && getType(orig[key]) != ANYTYPE_VAR) flags[key] = orig[key];
    }
    if (getBit(mask,5) && mappinglen(flags)) values[sgFlags] = flags;
    if (!mappingHasKey(orig,ORIG_VALUE) && !mappingHasKey(orig,"_value")) values.remove(CONFIG_ORIGINAL_NAME);
}

// Включаем до записи значения, отключаем после. Самостоятельно активность не меняем.
dyn_int sgOrder(dyn_int enabled, mapping &values) {
    if (!mappingHasKey(values,sgFlags) || getType(values[sgFlags]) != MAPPING_VAR) return enabled;
    mapping flags = values[sgFlags];
    if (!mappingHasKey(flags,"_active") || !sgFlag(flags["_active"]) || !(bool)(int)flags["_active"]) return enabled;
    dyn_int order = makeDynInt(6);
    for (int i=1; i<=dynlen(enabled); i++) if (enabled[i]!=6) order.append(enabled[i]);
    return order;
}

string sgPlan(string tag, int kind, string section, mapping attrs, bool exists, mapping &before, mapping &after,
              mapping selected=makeMapping(), mapping future=makeMapping()) {
    if (kind == DPEL_STRUCT || kind == DPEL_TYPEREF) return genText("Select a leaf DPE","Выберите конечный DPE");
    bool flags = section == sgFlags;
    if (exists) {
        string why = flags ? sgReadFlags(tag,before) : sgReadFunction(tag,before);
        if (why != "") return why;
    }
    if (!flags) {
        if (!sgFunctionKind(kind)) return genText("Unsupported DP function output","Тип выхода функции DP не поддерживается");
        return sgFunctionPlan(tag,kind,attrs,before,after,selected,future);
    }
    for (int i=1; i<=mappinglen(attrs); i++) {
        string key = mappingGetKey(attrs,i);
        if (!sgSwitches.contains(key) || !sgFlag(attrs[key])) return key + genText(" must be 0 or 1"," — укажите 0 или 1");
        after[key] = (int)attrs[key];
    }
    if (exists && !before["_active"] && mappingHasKey(after,"_exp_inv") && before["_exp_inv"] != after["_exp_inv"] &&
        (!mappingHasKey(after,"_active") || !after["_active"]))
        return genText("Enable the signal to change manual invalidity","Для изменения ручной недостоверности включите сигнал");
    return "";
}

string sgApply(string tag, int kind, string section, mapping attrs, int sysId, mapping snapshot) {
    mapping before, after;
    string why = sgPlan(tag,kind,section,attrs,true,before,after);
    if (why != "") return why;
    if (mappingHasKey(snapshot,"before") && !sgSame(snapshot["before"],before))
        return genText("Settings changed since preview","После предпросмотра настройки изменились");
    string owner = genOwner(tag);
    if (!genSystemReady(owner,sysId)) return genOffline(owner);
    int rc;
    if (section == sgFlags) {
        string base = tag+":_original..";
        bool active = mappingHasKey(after,"_active") && after["_active"] != before["_active"];
        bool forced = mappingHasKey(after,"_exp_inv") && after["_exp_inv"] != before["_exp_inv"];
        if (active && forced) rc = dpSetWait(base+"_active",(bool)after["_active"],base+"_exp_inv",(bool)after["_exp_inv"]);
        else if (active) rc = dpSetWait(base+"_active",(bool)after["_active"]);
        else if (forced) rc = dpSetWait(base+"_exp_inv",(bool)after["_exp_inv"]);
        else return "";
    } else {
        if (sgSame(before,after)) return "";
        string base = tag+":_dp_fct..";
        dyn_string args=after["_param"], globals=after["_global"];
        for (int i=1; i<=dynlen(args); i++) args[i] = owner + args[i];
        for (int i=1;i<=dynlen(globals);i++) globals[i]=owner+globals[i];
        // Одним запросом передаём параметры и их коды. При обычной правке тип сохраняем.
        dyn_string paths;
        dyn_anytype data;
        if (!mappinglen(before) || before["_type"]!=after["_type"]) {
            paths.append(base+"_type");data.append((int)after["_type"]);
        }
        paths.append(base+"_param");data.append(args);
        paths.append(base+"_global");data.append(globals);
        paths.append(base+"_fct");data.append((string)after["_fct"]);
        paths.append(base+"_old_new_compare");data.append((bool)after["_old_new_compare"]);
        if (after["_type"]==DPCONFIG_STAT_FUNCTION) {
            dyn_string keys=statKeys();
            for (int i=1;i<=dynlen(keys);i++) {
                string key=keys[i];
                paths.append(base+key);
                if (statFlag(key)) data.append((bool)after[key]);
                else data.append(after[key]);
            }
        }
        rc=dpSetWait(paths,data);
    }
    why = sgError(rc,getLastError());
    if (why != "") return why;
    mapping actual;
    why = section == sgFlags ? sgReadFlags(tag,actual) : sgReadFunction(tag,actual);
    if (why != "") return why;
    for (int i=1; i<=mappinglen(after); i++) {
        string key = mappingGetKey(after,i);
        if (!mappingHasKey(actual,key) || sgText(actual[key]) != sgText(after[key]))
            return key + genText(" differs after the write"," отличается после записи");
    }
    return "";
}
