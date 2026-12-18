#uses "generator/locale.ctl"
#uses "generator/consts.ctl"

// Для _stat_type порядок кодов совпадает с порядком входов p1 … pN.
// Промежуточный результат _interm вычисляет Event. В файл попадают только настройки.
const dyn_string statBits=makeDynString("_inv","_def","_user1","_user2","_user3","_user4","_user5","_user6","_user7","_user8");
dyn_string statKeys() {
    dyn_string keys=makeDynString("_stat_type","_interval","_delay","_read_archive","_time","_day_of_week",
                                 "_day","_month","_interm_res","_interm_res_cyc");
    for (int i=1;i<=dynlen(statBits);i++) {
        keys.append(statBits[i]+"_func");
        keys.append(statBits[i]+"_limit");
    }
    return keys;
}

bool statFlag(string key) { return key=="_interm_res" || key=="_read_archive"; }

bool statInteger(anytype raw, int &value) {
    if (getType(raw)==INT_VAR) {value=raw;return true;}
    if (getType(raw)==STRING_VAR || getType(raw)==UINT_VAR || getType(raw)==LONG_VAR || getType(raw)==ULONG_VAR) {
        string s=(string)raw;
        if (strlen(s)>11 || regexpIndex("^-?[0-9]+$",s)!=0) return false;
        value=(int)s;
        return (string)value==s;
    }
    return false;
}

bool statCompatible(int code,int kind) {
    if (code>=64) code-=64;
    if (code==4) return kind>0 && kind!=DPEL_STRUCT && kind!=DPEL_TYPEREF;
    if (kind==DPEL_BOOL) return code>=11 && code<=15;
    if (kind!=DPEL_UINT && kind!=DPEL_INT && kind!=DPEL_FLOAT && kind!=DPEL_LONG && kind!=DPEL_ULONG) return false;
    return (code>=0 && code<=10) || (code>=16 && code<=18);
}

// Как в штатном PARA, у всех входов один режим расчёта. Для скользящего
// интервала в каждом коде установлен дополнительный бит 64.
string statPlan(mapping &merged, int count, mapping &out) {
    string list=genText("Supply one statistic per input in _stat_type","Задайте в _stat_type по одной статистике на каждый вход");
    if (!count || !mappingHasKey(merged,"_stat_type") || !mappingHasKey(merged,"_interval"))
        return genText("Statistics require inputs, _stat_type and _interval","Для статистики нужны входы, _stat_type и _interval");
    anytype raw=merged["_stat_type"];
    if (getType(raw)!=DYN_INT_VAR && getType(raw)!=DYN_ANYTYPE_VAR) return list;
    dyn_anytype items=raw;
    if (dynlen(items)!=count) return list;
    dyn_int codes;
    for (int i=1;i<=count;i++) {
        int code;
        if (getType(items[i])==STRING_VAR || !statInteger(items[i],code) || code<0 || (code>18 && code<64) || code>82)
            return "_stat_type · p"+(string)i+genText(" requires 0–18 or 64–82"," — нужен код 0–18 или 64–82");
        if (i>1 && (codes[1]>=64)!=(code>=64))
            return genText("Use the same window mode for all inputs","Выберите один режим интервала для всех входов");
        codes.append(code);
    }
    out["_stat_type"]=codes;
    // Значения нового конфига в OA 3.18. При частичной правке merged уже содержит
    // остальные параметры действующей функции у владельца точки.
    mapping defaults=makeMapping("_delay",5,"_time",0,"_day_of_week",-1,"_day",-1,"_month",-1,
        "_read_archive",1,"_interm_res",0,"_interm_res_cyc",0);
    dyn_string keys=statKeys();
    for (int i=2;i<=dynlen(keys);i++) {
        string key=keys[i];
        int n;
        if (mappingHasKey(merged,key)) {
            if (statFlag(key) && getType(merged[key])==BOOL_VAR) n=(int)merged[key];
            else if (!statInteger(merged[key],n)) return key+genText(" requires an integer"," — укажите целое число");
        } else if (mappingHasKey(defaults,key)) n=defaults[key];
        else n=key.endsWith("_limit") ? -1 : 0;
        if ((key=="_interval" && n<1) || (key=="_delay" && n<0) ||
            (statFlag(key) && n!=0 && n!=1) || (key=="_interm_res_cyc" && n<0) ||
            (key=="_day" && n!=-1 && (n<1 || n>31)) || (key=="_month" && n!=-1 && (n<1 || n>12)) ||
            (key=="_day_of_week" && (n< -1 || n>7)) || (key=="_time" && n<0 && codes[1]<64) ||
            (key.endsWith("_func") && (n<0 || n>3)) || (key.endsWith("_limit") && (n< -1 || n>100)))
            return key+genText(" is out of range"," — значение вне допустимого диапазона");
        out[key]=n;
    }
    if (out["_interm_res"] && (out["_interm_res_cyc"]<1 || out["_interm_res_cyc"]>=out["_interval"]))
        return genText("Intermediate cycle must be positive and shorter than the interval",
                       "Период промежуточного расчёта должен быть положительным и меньше интервала");
    int selected=0;
    for (int i=1;i<=dynlen(statBits);i++) {
        string bit=statBits[i];
        int mode=out[bit+"_func"];
        if (mode==3 && out[bit+"_limit"]<0) return bit+genText(" requires a threshold of 0–100%"," — укажите порог 0–100%");
        if (mode==0) continue;
        if (selected!=0 && selected!=mode) return genText("Use one status bit policy","Выберите общее правило обработки статусных битов");
        selected=mode;
    }
    return "";
}
