#uses "generator/valueRanges.ctl"

// Сглаживание входного сигнала принадлежит драйверу. У архива свои параметры
// с такими же именами, их здесь не читаем и не меняем.
const string smConfig = CONFIG_SMOOTH_NAME;

// Эти четыре конфига хранит драйвер. Event может вернуть для них пустое значение
// SQL даже тогда, когда драйвер уже принял настройки из Para.
string readDriverConfigTypes(string tag, dyn_string paths, mapping &connections, dyn_anytype &types, bool &offline) {
    offline = false;
    if (!mappingHasKey(connections,"numbers")) {
        dyn_int numbers;
        int rc = dpGet(genOwner(tag) + "_Connections.Driver.ManNums",numbers);
        connections["error"] = sgError(rc,getLastError());
        connections["numbers"] = numbers;
    }
    if ((string)connections["error"] != "") return genText("Could not read the list of drivers: ", "Не удалось прочитать список драйверов: ") + (string)connections["error"];
    int driver = 1, distrib = DPCONFIG_NONE;
    int rc = dpGet(tag + ":_distrib.._type",distrib);
    string why = sgError(rc,getLastError());
    if (why == "" && distrib != DPCONFIG_NONE) {
        rc = dpGet(tag + ":_distrib.._driver",driver);
        why = sgError(rc,getLastError());
    }
    if (why != "") return genText("Could not identify the driver: ", "Не удалось определить драйвер: ") + why;
    connections["driver"] = driver;
    dyn_int numbers = connections["numbers"];
    if (!numbers.contains(driver)) {
        offline = true;
        return genText("Driver #", "Драйвер №") + (string)driver + genText(" is offline", " не подключён");
    }
    rc = dpGet(paths,types);
    why = sgError(rc,getLastError());
    if (why != "" || dynlen(types) != dynlen(paths)) {
        // Если драйвер пропал во время чтения, следующий DPE проверит список заново.
        connections.remove("numbers");
        return genText("Could not read config types from driver #", "Не удалось прочитать типы конфигов у драйвера №") + (string)driver + ". " + why;
    }
    return "";
}

// Перечень типов и режимов соответствует штатной панели сглаживания Para 3.18.
string smAccess(int kind, string field, int mode) {
    const dyn_int withTolerance = makeDynInt(DPEL_CHAR,DPEL_UINT,DPEL_INT,DPEL_FLOAT,DPEL_LONG,DPEL_ULONG,
        DPEL_CHAR_STRUCT,DPEL_UINT_STRUCT,DPEL_INT_STRUCT,DPEL_FLOAT_STRUCT,DPEL_LONG_STRUCT,DPEL_ULONG_STRUCT);
    bool usesTolerance = mode == 0 || mode == 2 || mode == 3 || mode >= 7;
    if (mode < 0 || mode > 9)
        return genText("Enter a smoothing code from 0 to 9", "Введите код сглаживания от 0 до 9");
    if (usesTolerance && !withTolerance.contains(kind))
        return genText("This smoothing mode is unavailable for this DPE type", "Этот режим сглаживания недоступен для данного типа DPE");
    if (field == "_smooth.._std_tol" && !usesTolerance)
        return genText("The selected mode does not use a tolerance", "В выбранном режиме допуск не используется");
    if (field == "_smooth.._std_time" && (mode == 0 || mode == 4 || mode == 7))
        return genText("The selected mode does not use an interval", "В выбранном режиме интервал не используется");
    return "";
}

dyn_string smKeys(int typeCode) {
    if (typeCode==DPCONFIG_SMOOTH_SIMPLE_MAIN) return makeDynString("_std_type","_std_tol","_std_time");
    if (typeCode==DPCONFIG_SMOOTH_DERIV_MAIN) return makeDynString("_deriv_limit","_deriv_time","_deriv_tol1","_deriv_tol2");
    if (typeCode==DPCONFIG_SMOOTH_FLUTTER_MAIN) return makeDynString("_flut_time","_old_new");
    return makeDynString();
}

bool smInterval(string key) { return key=="_std_time" || key=="_deriv_time" || key=="_flut_time"; }

// Список подключений можно переиспользовать в рамках одной выгрузки из одной системы.
// Перед записью и при контрольном чтении запрашиваем его заново.
string smRead(string tag, mapping &out, mapping &connections) {
    string base=tag+":_smooth..";
    dyn_anytype types, data;
    bool offline;
    string why=readDriverConfigTypes(tag,makeDynString(base+"_type"),connections,types,offline);
    if (why!="") return why;
    if (getType(types[1])==ANYTYPE_VAR) return genText("The driver returned no smoothing type","Драйвер не вернул тип сглаживания");
    int typeCode=types[1];
    if (typeCode==DPCONFIG_NONE) return "";
    dyn_string keys=smKeys(typeCode), paths;
    if (!dynlen(keys)) return genText("Unsupported smoothing type ","Неизвестный тип сглаживания ")+(string)typeCode;
    for (int i=1;i<=dynlen(keys);i++) paths.append(base+keys[i]);
    int rc=dpGet(paths,data);
    why=sgError(rc,getLastError());
    if (why!="") return why;
    mapping settings=makeMapping("_type",typeCode);
    for (int i=1;i<=dynlen(keys);i++) {
        string key=keys[i];
        if (i>dynlen(data) || getType(data[i])==ANYTYPE_VAR)
            return genText("The driver returned no value for ","Драйвер не вернул значение ")+key;
        if (smInterval(key)) settings[key]=(float)(time)data[i];
        else if (key=="_old_new" || key=="_std_type") settings[key]=(int)data[i];
        else settings[key]=(float)data[i];
    }
    out=settings;
    return "";
}

string smParse(string key, anytype raw, anytype &value) {
    if (key=="_old_new") {
        if (!sgFlag(raw)) return genText("Expected 0 or 1","Ожидается 0 или 1");
        value=(int)raw;
        return "";
    }
    string why=vrScalar(raw,key=="_std_type" || key=="_type" ? DPEL_INT : DPEL_FLOAT,value);
    if (why!="") return why;
    if ((float)value<0) return genText("Enter a non-negative number","Укажите неотрицательное число");
    if (smInterval(key) && (float)(time)(float)value!=(float)value)
        return genText("Cannot represent this interval in seconds","Не удалось точно представить интервал в секундах");
    return "";
}

// При частичном обновлении сохраняем остальные параметры. При смене типа старые
// поля не подходят, поэтому запрашиваем полный набор для выбранного режима.
string smPlan(string tag, int kind, mapping attrs, bool exists, mapping &before, mapping &after, int &driver) {
    if (kind==DPEL_STRUCT || kind==DPEL_TYPEREF)
        return genText("Select a DPE with a value","Выберите элемент со значением");
    mapping connections;
    string why;
    if (exists) {
        why=smRead(tag,before,connections);
        if (why!="") return why;
        driver=connections["driver"];
    }
    int typeCode=mappinglen(before) ? (int)before["_type"] : 0;
    if (mappingHasKey(attrs,"_type") && getType(attrs["_type"])!=ANYTYPE_VAR) {
        anytype code;
        why=smParse("_type",attrs["_type"],code);
        if (why!="") return "_type · "+why;
        typeCode=code;
    }
    dyn_string keys=smKeys(typeCode);
    if (!dynlen(keys)) return genText("Select smoothing type 48, 49 or 50","Укажите тип сглаживания 48, 49 или 50");
    if (mappinglen(before) && before["_type"]==typeCode) after=before;
    after["_type"]=typeCode;
    for (int i=1;i<=mappinglen(attrs);i++) {
        string key=mappingGetKey(attrs,i);
        if (key=="_type") continue;
        if (!keys.contains(key)) return genText("Unexpected field for this smoothing type: ","Лишнее поле для этого типа сглаживания: ")+key;
        if (getType(attrs[key])==ANYTYPE_VAR) continue;
        anytype value;
        why=smParse(key,attrs[key],value);
        if (why!="") return key+" · "+why;
        after[key]=value;
    }
    if (typeCode==DPCONFIG_SMOOTH_DERIV_MAIN && smAccess(kind,"",0)!="")
        return genText("Rate smoothing requires a numeric DPE","Для сглаживания по скорости изменения нужен числовой DPE");
    if (typeCode==DPCONFIG_SMOOTH_SIMPLE_MAIN && mappingHasKey(after,"_std_type")) {
        int mode=after["_std_type"];
        why=smAccess(kind,"_smooth.._std_type",mode);
        if (why!="") return why;
        // У нового конфига необязательные поля не должны превратиться в ошибки.
        for (int i=2;i<=dynlen(keys);i++) {
            string key=keys[i];
            if (!mappingHasKey(after,key) && smAccess(kind,"_smooth.."+key,mode)!="") after[key]=0.0;
        }
    }
    for (int i=1;i<=dynlen(keys);i++)
        if (!mappingHasKey(after,keys[i])) return genText("Provide the smoothing parameter ","Задайте параметр сглаживания ")+keys[i];
    return "";
}

string smApply(string tag, int kind, mapping attrs, int sysId, mapping snapshot) {
    mapping before,after;
    int driver;
    string why=smPlan(tag,kind,attrs,true,before,after,driver);
    if (why!="") return why;
    if (mappingHasKey(snapshot,"before")) {
        mapping old=snapshot["before"];
        if (!mappingHasKey(old,"driver") || old["driver"]!=driver)
            return genText("Driver assignment changed. Reload the preview","Изменилось назначение драйвера. Повторите предпросмотр");
        old.remove("driver");
        if (!vrSame(before,old)) return genText("Smoothing changed since preview","После предпросмотра сглаживание изменилось");
    }
    bool replaceType=!mappinglen(before) || before["_type"]!=after["_type"];
    dyn_string paths, keys=smKeys(after["_type"]);
    dyn_anytype values;
    if (replaceType) {
        paths.append(tag+":_smooth.._type");
        values.append((int)after["_type"]);
    }
    for (int i=1;i<=dynlen(keys);i++) {
        string key=keys[i];
        if (!replaceType && vrText(before[key])==vrText(after[key])) continue;
        paths.append(tag+":_smooth.."+key);
        if (smInterval(key)) values.append((time)(float)after[key]);
        else if (key=="_old_new") values.append((bool)after[key]);
        else values.append(after[key]);
    }
    if (!dynlen(paths)) return "";
    string owner=genOwner(tag);
    if (!genSystemReady(owner,sysId)) return genOffline(owner);
    int rc=dpSetWait(paths,values);
    why=sgError(rc,getLastError());
    if (why!="") return why;
    mapping observed, connections;
    why=smRead(tag,observed,connections);
    if (why!="") return why;
    if (connections["driver"]!=driver || !vrSame(after,observed))
        return genText("Driver or smoothing differs after writing","После записи отличаются драйвер или параметры сглаживания");
    return "";
}
