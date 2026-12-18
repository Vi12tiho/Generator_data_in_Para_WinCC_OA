#uses "generator/driverSmoothing.ctl"

// На входе X — показание ПЛК, на выходе X — задание из OA.
// Порядок шагов задаёт драйвер. Типы верхнего уровня в JSON не дублируем.
bool cvConfig(string cfg) { return cfg=="_msg_conv" || cfg=="_cmd_conv"; }
int cvMain(string cfg) { return cfg=="_msg_conv" ? 33 : 36; }

dyn_string cvKeys(int mode, int count) {
    switch(mode) {
        case 1: return makeDynString("_log_base");
        case 2: return makeDynString("_poly_grade","_poly_a","_poly_b","_poly_c","_poly_d","_poly_e");
        case 3: {
            dyn_string keys=makeDynString("_linint_num");
            for(int i=1;i<=count && i<=5;i++) {
                keys.append("_linint"+(string)i+"_x");
                keys.append("_linint"+(string)i+"_y");
            }
            return keys;
        }
        case 4: return makeDynString("_null_from","_null_to","_null_res");
        case 5: return makeDynString();
        case 7: return makeDynString("_trig_lim","_trig_up");
        case 8: return makeDynString("_round_val","_round_inv");
        case 9: return makeDynString("_imp_rstval","_imp_edge");
    }
    return makeDynString();
}

bool cvSwitch(string key) { return key=="_round_inv" || key=="_trig_up"; }

string cvParse(string key, anytype raw, anytype &value) {
    if(cvSwitch(key)) {
        if(!sgFlag(raw)) return genText("Expected 0 or 1","Ожидается 0 или 1");
        value=(int)raw;
        return "";
    }
    const dyn_string ints=makeDynString("_type","_linint_num","_poly_grade","_imp_edge","_imp_rstval","_round_val");
    return vrScalar(raw,ints.contains(key)?DPEL_INT:DPEL_FLOAT,value);
}

string cvCheckStep(mapping step) {
    int mode=step["_type"];
    if(mode==1 && (step["_log_base"]<=0 || step["_log_base"]==1))
        return genText("Use a positive base other than 1","Основание должно быть больше нуля и отличаться от 1");
    if(mode==2) {
        int grade=step["_poly_grade"];
        dyn_string keys=cvKeys(2,0);
        if(grade<0 || grade>4) return genText("Degree must be 0 to 4","Укажите степень от 0 до 4");
        for(int i=grade+2;i<=dynlen(keys);i++)
            if(i==grade+2 ? step[keys[i]]==0 : step[keys[i]]!=0)
                return genText("Check degree and coefficient ","Проверьте степень и коэффициент ")+keys[i];
    }
    if(mode==3) {
        for(int i=2;i<=(int)step["_linint_num"];i++)
            if(step["_linint"+(string)i+"_x"]<=step["_linint"+(string)(i-1)+"_x"])
                return genText("X coordinates must increase","Значения X должны строго возрастать");
    }
    if(mode==4 && step["_null_from"]>step["_null_to"])
        return genText("Invalid suppression interval","Перепутаны границы подавления");
    if(mode==8 && step["_round_val"]<=0)
        return genText("Use a positive rounding value","Укажите положительный шаг округления");
    if(mode==9 && (step["_imp_edge"]<0 || step["_imp_edge"]>4))
        return genText("Select impulse mode 0 to 4","Укажите режим счёта импульсов от 0 до 4");
    return "";
}

// После инверсии следующий шаг принимает бит, после счётчика — число.
// Event 3.18 допускает триггер только на последнем шаге в обоих направлениях.
string cvStep(mapping input, bool &bitInput, mapping &step) {
    if(!mappingHasKey(input,"_type")) return genText("Missing _type","Нет поля _type");
    anytype code;
    string why=cvParse("_type",input["_type"],code);
    if(why!="") return "_type · "+why;
    int mode=code, count=0;
    const dyn_int numeric=makeDynInt(1,2,3,4,7,8);
    if(bitInput ? (mode!=5 && mode!=9) : !numeric.contains(mode))
        return genText("Incompatible conversion type ","Несовместимый тип преобразования ")+(string)mode;
    if(mode==3) {
        anytype n;
        if(!mappingHasKey(input,"_linint_num") || cvParse("_linint_num",input["_linint_num"],n)!="" || n<2 || n>5)
            return genText("Specify 2 to 5 support points","Укажите от 2 до 5 опорных точек");
        count=n;
    }
    step["_type"]=mode;
    dyn_string keys=cvKeys(mode,count);
    for(int i=1;i<=dynlen(keys);i++) {
        string key=keys[i];
        if(!mappingHasKey(input,key)) return genText("Missing field ","Нет поля ")+key;
        anytype value;
        why=cvParse(key,input[key],value);
        if(why!="") return key+" · "+why;
        step[key]=value;
    }
    for(int i=1;i<=mappinglen(input);i++) {
        string key=mappingGetKey(input,i);
        if(!mappingHasKey(step,key)) return genText("Unexpected field ","Лишнее поле ")+key;
    }
    bitInput=mode==5 || mode==7;
    return cvCheckStep(step);
}

// У драйвера список хранит коды режимов. Читаем все параметры одним запросом,
// затем оставляем у интерполяции только действующие опорные точки.
string cvRead(string tag, string cfg, mapping &out, mapping &connections) {
    if(!cvConfig(cfg)) return genText("Unknown conversion","Неизвестное преобразование");
    string base=tag+":"+cfg+".";
    dyn_anytype types, values;
    bool offline;
    string why=readDriverConfigTypes(tag,makeDynString(base+"._type"),connections,types,offline);
    if(why!="") return why;
    out=makeMapping();
    if(getType(types[1])==ANYTYPE_VAR) return genText("Driver returned no type","Драйвер не вернул тип");
    if(types[1]==DPCONFIG_NONE) return "";
    if(types[1]!=cvMain(cfg)) return genText("Unknown conversion type","Неизвестный тип преобразования");
    int count;
    dyn_int modes;
    int rc=dpGet(base+"._num_conv",count,base+"._list_conv",modes);
    why=sgError(rc,getLastError());
    if(why!="") return why;
    string invalid=genText("Incomplete conversion data from driver","Драйвер вернул неполные данные преобразования");
    if(count<1 || count!=dynlen(modes)) return invalid;
    dyn_string paths;
    for(int i=1;i<=count;i++) {
        dyn_string keys=cvKeys(modes[i],5);
        if(!dynlen(keys) && modes[i]!=5) return invalid+" · "+(string)modes[i];
        for(int j=1;j<=dynlen(keys);j++) paths.append(base+(string)i+"."+keys[j]);
    }
    if(dynlen(paths)) {
        rc=dpGet(paths,values);
        why=sgError(rc,getLastError());
        if(why!="") return why;
        if(dynlen(values)!=dynlen(paths)) return invalid;
    }
    dyn_anytype steps;
    int pos=0;
    for(int i=1;i<=count;i++) {
        mapping step=makeMapping("_type",modes[i]);
        dyn_string keys=cvKeys(modes[i],5);
        for(int j=1;j<=dynlen(keys);j++) {
            pos++;
            string key=keys[j];
            if(modes[i]==3 && j>1 && j>1+2*(int)step["_linint_num"]) continue;
            if(getType(values[pos])==ANYTYPE_VAR) return invalid+" · "+key;
            if(cvSwitch(key)) step[key]=(int)values[pos];
            else step[key]=values[pos];
            if(key=="_linint_num" && (step[key]<2 || step[key]>5)) return invalid+" · "+key;
        }
        steps.append(step);
    }
    out["steps"]=steps;
    return "";
}

string cvPlan(string tag, int kind, string cfg, mapping attrs, bool exists, mapping &before, mapping &after, int &driver) {
    const dyn_int bits=makeDynInt(DPEL_BOOL,DPEL_BOOL_STRUCT,DPEL_DYN_BOOL,DPEL_DYN_BOOL_STRUCT);
    const dyn_int numbers=makeDynInt(DPEL_CHAR,DPEL_UINT,DPEL_INT,DPEL_FLOAT,DPEL_LONG,DPEL_ULONG,
        DPEL_CHAR_STRUCT,DPEL_UINT_STRUCT,DPEL_INT_STRUCT,DPEL_FLOAT_STRUCT,DPEL_LONG_STRUCT,DPEL_ULONG_STRUCT,
        DPEL_DYN_CHAR,DPEL_DYN_UINT,DPEL_DYN_INT,DPEL_DYN_FLOAT,DPEL_DYN_LONG,DPEL_DYN_ULONG,
        DPEL_DYN_CHAR_STRUCT,DPEL_DYN_UINT_STRUCT,DPEL_DYN_INT_STRUCT,DPEL_DYN_FLOAT_STRUCT,DPEL_DYN_LONG_STRUCT,DPEL_DYN_ULONG_STRUCT);
    bool bitInput=bits.contains(kind);
    if(!cvConfig(cfg) || (!bitInput && !numbers.contains(kind)))
        return genText("Select a numeric or boolean DPE","Выберите числовой или логический DPE");
    string need=genText("Expected a nonempty steps array","Ожидается непустой массив steps");
    if(mappinglen(attrs)!=1 || !mappingHasKey(attrs,"steps") ||
       (getType(attrs["steps"])!=DYN_ANYTYPE_VAR && getType(attrs["steps"])!=DYN_MAPPING_VAR)) return need;
    dyn_anytype source=attrs["steps"], steps;
    if(!dynlen(source)) return need;
    for(int i=1;i<=dynlen(source);i++) {
        if(getType(source[i])!=MAPPING_VAR) return need+" · "+(string)i;
        mapping step;
        string why=cvStep(source[i],bitInput,step);
        if(why!="") return genText("Step ","Шаг ")+(string)i+" · "+why;
        if(step["_type"]==7 && i<dynlen(source))
            return genText("Trigger must be the last step","Триггер должен быть последним шагом")+" · "+(string)i;
        steps.append(step);
    }
    after["steps"]=steps;
    if(!exists) return "";
    mapping connections;
    string why=cvRead(tag,cfg,before,connections);
    if(why=="") driver=connections["driver"];
    return why;
}

bool cvSame(mapping a, mapping b) {
    if(!mappingHasKey(a,"steps") || !mappingHasKey(b,"steps"))
        return !mappingHasKey(a,"steps") && !mappingHasKey(b,"steps");
    if(dynlen(a["steps"])!=dynlen(b["steps"])) return false;
    for(int i=1;i<=dynlen(a["steps"]);i++)
        if(!vrSame(a["steps"][i],b["steps"][i])) return false;
    return true;
}

// Шаги нумеруются с единицы. Сокращаем хвост с конца, остальные режимы
// и их параметры передаём одним запросом без удаления конфига.
string cvApply(string tag, int kind, string cfg, mapping attrs, int sysId, mapping snapshot) {
    mapping before, after;
    int driver;
    string why=cvPlan(tag,kind,cfg,attrs,true,before,after,driver);
    if(why!="") return why;
    if(mappingHasKey(snapshot,"before")) {
        mapping old=snapshot["before"];
        if(!mappingHasKey(old,"driver") || old["driver"]!=driver || !cvSame(before,old))
            return genText("Driver or conversion changed. Reload the preview","Драйвер или преобразование изменились. Повторите предпросмотр");
    }
    if(cvSame(before,after)) return "";
    string base=tag+":"+cfg+".";
    dyn_string paths;
    dyn_anytype values, steps=after["steps"], previous;
    if(mappingHasKey(before,"steps")) previous=before["steps"];
    else {
        paths.append(base+"._type");
        values.append(cvMain(cfg));
    }
    for(int i=dynlen(previous);i>dynlen(steps);i--) {
        paths.append(base+(string)i+"._type");
        values.append(0);
    }
    for(int i=1;i<=dynlen(steps);i++) {
        mapping step=steps[i], old;
        if(i<=dynlen(previous)) old=previous[i];
        bool replaceType=!mappinglen(old) || old["_type"]!=step["_type"];
        dyn_string keys=makeDynString("_type");
        for(int j=1;j<=mappinglen(step);j++) {
            string key=mappingGetKey(step,j);
            if(key!="_type") keys.append(key);
        }
        for(int j=1;j<=dynlen(keys);j++) {
            string key=keys[j];
            if(!replaceType && mappingHasKey(old,key) && vrText(old[key])==vrText(step[key])) continue;
            paths.append(base+(string)i+"."+key);
            if(cvSwitch(key)) values.append((bool)(int)step[key]);
            else values.append(step[key]);
        }
    }
    string owner=genOwner(tag);
    if(!genSystemReady(owner,sysId)) return genOffline(owner);
    int rc=dpSetWait(paths,values);
    why=sgError(rc,getLastError());
    if(why!="") return why;
    mapping observed, connections;
    why=cvRead(tag,cfg,observed,connections);
    if(why!="") return why;
    if(connections["driver"]!=driver || !cvSame(after,observed))
        return genText("Driver or conversion differs after writing","После записи отличаются драйвер или преобразование");
    return "";
}
