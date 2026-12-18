#uses "generator/preview.ctl"
#uses "generator/dptStatus.ctl"

// Удалённая DP всегда задаётся точным именем. Пустой выбор не расширяется
// до всех точек, служебные и мастер-точки исключены.
bool genUserObject(string name) {
    return genRelativeName(name) && strpos(name,"_") != 0 && strpos(name,".") < 0 &&
           strpos(name,"]") < 0 && strpos(name,"/") < 0 && strrtrim(strltrim(name)) == name;
}

string remoteDpIdentity(string prefix, string name, string &typeName, string &identity) {
    string tag = prefix + name;
    if (!genUserObject(name) || !dpExists(tag)) return distInvalid(tag);
    unsigned number;
    int element;
    typeName = dpTypeName(tag);
    if (!genUserObject(typeName) || !dpGetId(tag,number,element) || element != 0 || !number) return distInvalid(tag);
    identity = typeName + "  #" + (string)number;
    return "";
}

string reviewRemoteDelete(string prefix, int sysId, dyn_string names, dyn_dyn_string &rows, mapping &points) {
    if (prefix == getSystemName() || sysId <= 0 || !genSystemReady(prefix,sysId)) return genOffline(prefix);
    if (!dynlen(names)) return genText("Select individual DPs","Отметьте отдельные DP");
    for (int i=1; i<=dynlen(names); i++) {
        string name = names[i], typeName, identity;
        string err = remoteDpIdentity(prefix,name,typeName,identity);
        if (err != "") return err;
        if (mappingHasKey(points,name)) return distInvalid(name);
        points[name] = makeMapping(DP_DPTYPE,typeName);
        reviewRow(rows,"Удалить DP",name,"DP",identity,genText("Missing","Отсутствует"),"DP "+name);
    }
    return "";
}

string deleteReviewedDps(string prefix, int sysId, dyn_string names, dyn_dyn_string rows, int &deleted) {
    deleted = 0;
    dyn_dyn_string fresh;
    mapping points;
    string err = reviewRemoteDelete(prefix,sysId,names,fresh,points);
    if (err != "") return err;
    if (fresh != rows) return genText("DP selection has changed. Review again","Состав DP изменился. Повторите сравнение");
    for (int i=1; i<=dynlen(names); i++) {
        if (!genSystemReady(prefix,sysId)) return genOffline(prefix);
        string tag = prefix+names[i], typeName, identity;
        err = remoteDpIdentity(prefix,names[i],typeName,identity);
        if (err != "" || identity != rows[i][4]) return distInvalid(tag);
        int rc = dpDelete(tag);
        err = distIo(rc,getLastError());
        if (err != "") return tag+" — "+err;
        if (!genSystemReady(prefix,sysId)) return genOffline(prefix);
        bool present = dpExists(tag);
        err = distIo(0,getLastError());
        if (err != "" || present) return tag+" — "+genText("Removal not confirmed","Удаление не подтверждено")+" "+err;
        deleted++;
    }
    return "";
}

// В 3.18 функции dpType* меняют только свою систему. Через Dist передаём
// только определения. Получатель проверяет их в CTRL или вручную в Vision.
string genInboxCheck(string prefix) {
    string box = prefix+GEN_INBOX;
    if (!dpExists(box) || dpTypeName(box) != GEN_INBOX || !dpExists(prefix+GEN_REQUEST) || !dpExists(prefix+GEN_REPLY) ||
        dpElementType(prefix+GEN_REQUEST) != DPEL_STRING || dpElementType(prefix+GEN_REPLY) != DPEL_STRING)
        return genText("Start paraDptReceiver.ctl or set up reception in Maintenance on ","Запустите paraDptReceiver.ctl или подготовьте приём в «Обслуживании» системы ")+prefix;
    return "";
}

// Вызывает только местный получатель при запуске CTRL или настройке в панели.
string genEnableInbox() {
    string prefix = getSystemName();
    if (dpExists(GEN_INBOX)) return genInboxCheck(prefix);
    dyn_dyn_string names;
    dyn_dyn_int types;
    names[1] = makeDynString(GEN_INBOX);
    names[2] = makeDynString("","Request");
    names[3] = makeDynString("","Reply");
    types[1] = makeDynInt(DPEL_STRUCT);
    types[2] = makeDynInt(0,DPEL_STRING);
    types[3] = makeDynInt(0,DPEL_STRING);
    if (!importTypeExists(GEN_INBOX)) {
        int rc = dpTypeCreate(names,types);
        string err = distIo(rc,getLastError());
        if (err != "") return err;
    }
    dyn_dyn_string actual;
    dyn_dyn_int codes;
    int rc = dpTypeGet(GEN_INBOX,actual,codes,false);
    string err = distIo(rc,getLastError());
    if (err != "") return err;
    eraseDataFromEndInDynDyn(actual,"");
    eraseDataFromEndInDynDyn(codes,0);
    if (actual != names || codes != types) return distInvalid(GEN_INBOX);
    rc = dpCreate(GEN_INBOX,GEN_INBOX);
    err = distIo(rc,getLastError());
    if (err != "") return err;
    return genInboxCheck(prefix);
}

// Не доверяем имени отправителя внутри JSON. Проверяем номер реального
// менеджера записи и обе пары «имя системы — номер».
string genReadInbox(string prefix, string &raw, int &source, string &answer) {
    string err = genInboxCheck(prefix);
    if (err != "") return err;
    int manager, responder;
    int rc = dpGet(prefix+GEN_REQUEST+":_original.._value",raw,prefix+GEN_REQUEST+":_original.._manager",manager,
                   prefix+GEN_REPLY+":_original.._value",answer,prefix+GEN_REPLY+":_original.._manager",responder);
    err = distIo(rc,getLastError());
    if (err != "") return err;
    char kind, num;
    int sys;
    if (answer != "" && (getManIdFromInt(responder,kind,num,sys)!=0 || sys!=getSystemId(prefix))) answer = "";
    if (raw == "") return "";
    if (getManIdFromInt(manager,kind,num,source) != 0 || source <= 0) return distInvalid("_manager");
    return "";
}

string genDptCheckFields(string name, mapping definition, dyn_dyn_string &el, dyn_dyn_int &ty, dyn_string &refs) {
    if (!genUserObject(name)) return distInvalid(name);
    string err = readImportType(name,definition,el,ty,refs);
    if (err != "") return err;
    int lastDepth;
    dyn_int levels;
    for (int i=1; i<=dynlen(ty); i++) {
        int depth = dynlen(ty[i]);
        if ((i>1 && depth==1) || depth>lastDepth+1 || (depth>1 && levels[depth-1]!=DPEL_STRUCT))
            return distInvalid(name+" / "+(string)i);
        if (depth>1 && (!genRelativeName(el[i][depth]) || strpos(el[i][depth],".")>=0)) return distInvalid(el[i][depth]);
        // В каждой строке указаны только имя нового узла и его тип.
        for (int j=1; j<depth; j++)
            if (ty[i][j]!=0 || el[i][j]!="") return distInvalid(name+" / "+(string)i);
        levels[depth] = ty[i][depth];
        lastDepth = depth;
    }
    mapping paths = reviewTypePaths(el,ty);
    if (mappinglen(paths) != dynlen(ty)) return distInvalid(name);
    for (int i=1; i<=dynlen(refs); i++) if (!genUserObject(refs[i])) return distInvalid(refs[i]);
    return "";
}

string genEmptyDpt(string name) {
    if (!genUserObject(name)) return distInvalid(name);
    if (!importTypeExists(name))
        return name+genText(" is missing without a matching removal record"," отсутствует без подтверждения удаления");
    dyn_string points = dpNames(getSystemName()+"*",name,false);
    string err = distIo(0,getLastError());
    if (err != "") return err;
    if (dynlen(points)) return name+genText(" still has DPs — "," содержит DP — ")+points[1];
    dyn_dyn_string refs = dpGetRefsToDpType(name);
    err = distIo(0,getLastError());
    if (err != "") return err;
    if (dynlen(refs)) return name+genText(" is referenced by another DPT"," используется другим DPT");
    return "";
}

// Для существующего типа разрешаем расширение. Нельзя убрать, переставить,
// переименовать или сменить тип существующего DPE через входящий запрос.
string genDptExtension(string name, dyn_dyn_string &el, dyn_dyn_int &ty) {
    if (!importTypeExists(name)) return "";
    dyn_dyn_string oldNames;
    dyn_dyn_int oldTypes;
    int rc = dpTypeGet(name,oldNames,oldTypes,false);
    string err = distIo(rc,getLastError());
    if (err != "") return err;
    eraseDataFromEndInDynDyn(oldNames,"");
    eraseDataFromEndInDynDyn(oldTypes,0);
    mapping before = reviewTypePaths(oldNames,oldTypes), after = reviewTypePaths(el,ty);
    for (int i=1; i<=mappinglen(before); i++) {
        string path = mappingGetKey(before,i);
        if (!mappingHasKey(after,path) || after[path] != before[path])
            return genText("Only adding DPEs is allowed — ","Разрешено только добавление DPE — ")+name+path;
    }
    int next = 1;
    for (int i=1; i<=dynlen(el) && next<=dynlen(oldNames); i++)
        if (oldNames[next]==el[i] && oldTypes[next]==ty[i]) next++;
    if (next<=dynlen(oldNames)) return genText("Changing DPE order is not allowed — ","Нельзя менять порядок DPE — ")+name;
    return "";
}

// Передаём только явно выбранные типы, без DP и локальных путей к файлам.
string genDptOutgoing(string prefix, int sysId, dyn_string names, mapping definitions, bool drop,
                      string &raw, dyn_dyn_string &rows) {
    if (prefix == getSystemName() || sysId <= 0 || !genSystemReady(prefix,sysId)) return genOffline(prefix);
    if (!dynlen(names)) return genText("Select DPTs first","Сначала отметьте DPT");
    string err = genInboxCheck(prefix);
    if (err != "") return err;
    mapping payload;
    for (int i=1; i<=dynlen(names); i++) {
        string name = names[i];
        if (!genUserObject(name) || mappingHasKey(payload,name)) return distInvalid(name);
        bool exists = importTypeExists(name,sysId);
        if (drop) {
            if (!exists) return distInvalid(name);
            dyn_string instances = dpNames(prefix+"*",name,false);
            err = distIo(0,getLastError());
            if (err != "") return err;
            if (dynlen(instances)) return name+genText(" still has DPs"," содержит DP");
            payload[name] = makeMapping();
        } else {
            if (!mappingHasKey(definitions,name) || getType(definitions[name]) != MAPPING_VAR) return distInvalid(name);
            dyn_dyn_string el;
            dyn_dyn_int ty;
            dyn_string refs;
            err = genDptCheckFields(name,definitions[name],el,ty,refs);
            if (err != "") return err;
            payload[name] = makeMapping(DPT_ELEMENTS,el,DPT_TYPES,ty);
        }
        reviewRow(rows,drop ? "Удалить DPT" : (exists ? "Изменить" : "Создать"),name,"DPT",
                  exists ? genText("Exists","Существует") : genText("Missing","Отсутствует"),
                  drop ? genText("Request removal","Запросить удаление") : genText("Submit definition","Передать структуру"),"DPT "+name);
    }
    raw = jsonEncode(makeMapping("version",1,"source",getSystemName(),"sourceId",getSystemId(),
          "target",prefix,"targetId",sysId,"operation",drop ? "drop" : "extend","definitions",payload,
          "sent",formatTimeUTC("ISO",getCurrentTime())),true);
    if (strlen(raw)>1048576) return genText("Split the DPT request into smaller selections","Разбейте запрос DPT на несколько частей");
    return "";
}

string genDptSubmit(string prefix, int sysId, string raw) {
    if (prefix == getSystemName() || sysId <= 0 || !genSystemReady(prefix,sysId)) return genOffline(prefix);
    string current, answer;
    int source;
    string err = genReadInbox(prefix,current,source,answer);
    if (err != "") return err;
    if (current != "") return genText("The previous DPT request is pending","Предыдущий запрос DPT ещё не обработан");
    if (!genSystemReady(prefix,sysId)) return genOffline(prefix);
    int rc = dpSetWait(prefix+GEN_REQUEST+":_original.._value",raw);
    err = distIo(rc,getLastError());
    if (err != "") return err;
    err = genReadInbox(prefix,current,source,answer);
    if (err != "") return err;
    if (current=="" && strpos(answer,genDptReceipt(raw,getSystemId()))==0) return "";
    if (current != raw || source != getSystemId()) return genText("Delivery not confirmed","Доставка не подтверждена");
    return "";
}

// Локальная служебная точка того же типа, что и очередь. Отдельная DP
// сохраняет совместимость со старой очередью и не затирает предыдущий Reply.
const string GEN_DROP_LOG = "_ParaGenDptDrop";
const string GEN_DROP_STATE = "_ParaGenDptDrop.Request";

string genDropPresent(string name, bool &present) {
    dyn_string matches = dpTypes(name,getSystemId(),true);
    string err = distIo(0,getLastError());
    present = matches.contains(name);
    return err;
}

string genDropShape(string name, string &fingerprint, string &summary) {
    string err = genEmptyDpt(name);
    if (err!="") return err;
    dyn_dyn_string old;
    dyn_dyn_int codes;
    int rc = dpTypeGet(name,old,codes,false);
    err = distIo(rc,getLastError());
    if (err!="") return err;
    eraseDataFromEndInDynDyn(old,"");
    eraseDataFromEndInDynDyn(codes,0);
    fingerprint = cryptoHash(jsonEncode(old,true)+"|"+jsonEncode(codes,true),"SHA256");
    summary = reviewConfig(reviewTypePaths(old,codes));
    return "";
}

// Один и тот же JSON может прийти ещё раз. Метка времени относится именно
// к текущей записи в Request, номер системы взят из реального _manager.
string genDropToken(string raw, int source, string &token) {
    time stamp;
    int rc = dpGet(GEN_REQUEST+":_original.._stime",stamp);
    string err = distIo(rc,getLastError());
    if (err=="") token = genDptReceipt(raw,source)+formatTimeUTC("ISO",stamp);
    return err;
}

string genReadDropState(string &state) {
    state = "";
    if (!dpExists(GEN_DROP_LOG)) return "";
    if (dpTypeName(GEN_DROP_LOG)!=GEN_INBOX) return distInvalid(GEN_DROP_LOG);
    int writer, sys;
    char kind, num;
    int rc = dpGet(GEN_DROP_STATE+":_original.._value",state,GEN_DROP_STATE+":_original.._manager",writer);
    string err = distIo(rc,getLastError());
    if (err!="") return err;
    if (state!="" && (getManIdFromInt(writer,kind,num,sys)!=0 || sys!=getSystemId()))
        return distInvalid(GEN_DROP_STATE);
    return "";
}

// Запись о начатой операции сохраняется ДО удаления. На следующем запуске
// она признаётся выполненной только после проверки отсутствия самого типа.
string genMarkDrop(string token, string name, string remaining) {
    if (!dpExists(GEN_DROP_LOG)) {
        int rc = dpCreate(GEN_DROP_LOG,GEN_INBOX);
        string err = distIo(rc,getLastError());
        if (err!="") return err;
    }
    if (dpTypeName(GEN_DROP_LOG)!=GEN_INBOX) return distInvalid(GEN_DROP_LOG);
    string state = jsonEncode(makeMapping("request",token,"through",name,"remaining",remaining),true);
    int rc = dpSetWait(GEN_DROP_STATE+":_original.._value",state);
    string err = distIo(rc,getLastError());
    if (err!="") return err;
    string actual;
    err = genReadDropState(actual);
    if (err!="") return err;
    return state==actual ? "" : distInvalid(GEN_DROP_STATE);
}

// Порядок типов в пакете фиксирован. Для каждой позиции считаем отпечаток
// оставшейся части справа налево. Размер записи в DP не зависит от числа типов.
string genDropPlan(string raw, int source, dyn_string names, mapping &job, dyn_dyn_string &rows, bool recover) {
    int through = 0;
    string token, state, expected, err;
    if (recover) {
        err = genDropToken(raw,source,token);
        if (err=="") err = genReadDropState(state);
        if (err!="") return err;
        if (state!="") {
            anytype checkpoint = jsonDecode(state);
            if (getType(checkpoint)!=MAPPING_VAR || !mappingHasKey(checkpoint,"request") ||
                !mappingHasKey(checkpoint,"through") || !mappingHasKey(checkpoint,"remaining"))
                return distInvalid(GEN_DROP_STATE);
            if (checkpoint["request"]==token) {
                through = dynContains(names,checkpoint["through"]);
                if (through<=0) return distInvalid(GEN_DROP_STATE);
                expected = checkpoint["remaining"];
            }
        }
    }
    mapping shapes, remaining, definitions=job["definitions"];
    for (int i=1; i<=dynlen(names); i++) {
        string name = names[i];
        job["problemDpt"] = name;
        if (!genUserObject(name) || getType(definitions[name])!=MAPPING_VAR || mappinglen(definitions[name]))
            return distInvalid(name);
        if (i<=through) {
            bool present;
            err = genDropPresent(name,present);
            if (err!="") return err;
            if (present) return name+genText(" exists again or removal was interrupted. Review before retrying",
                                             " существует снова или удаление прервано. Проверьте тип перед повтором");
            // В журнал попадают только проверенные отсутствующие типы.
            job["dropThrough"] = i;
            continue;
        }
        string fingerprint, summary;
        err = genDropShape(name,fingerprint,summary);
        if (err!="") return err;
        shapes[name] = fingerprint;
        reviewRow(rows,"Удалить DPT",name,"DPT",summary,genText("Missing","Отсутствует"),"DPT "+name);
    }
    job["problemDpt"] = "";
    string suffix = "end";
    for (int i=dynlen(names); i>through; i--) {
        remaining[names[i]] = suffix;
        suffix = cryptoHash(names[i]+"|"+shapes[names[i]]+"|"+suffix,"SHA256");
    }
    if (through>0 && suffix!=expected)
        return genText("Remaining DPTs changed. Review before retrying","Оставшиеся DPT изменились. Проверьте типы перед повтором");
    job["dropThrough"] = through;
    job["dropShapes"] = shapes;
    job["dropRemaining"] = remaining;
    job["dropToken"] = token;
    return "";
}

string genDropOne(string name, string raw, mapping &job, bool recover) {
    string err;
    if (recover) {
        string current, last, token;
        int source;
        err = genMarkDrop(job["dropToken"],name,job["dropRemaining"][name]);
        if (err!="") return err;
        // За время сохранения отметки пакет могли отменить или заменить.
        err = genReadInbox(getSystemName(),current,source,last);
        if (err!="") return err;
        if (current!=raw || source!=job["sourceId"]) return distInvalid(GEN_REQUEST);
        err = genDropToken(current,source,token);
        if (err!="") return err;
        if (token!=job["dropToken"]) return distInvalid(GEN_REQUEST);
    }
    // Между сверкой всего пакета и этой операцией могли появиться DP или ссылки.
    string fingerprint, summary;
    err = genDropShape(name,fingerprint,summary);
    if (err!="") return err;
    if (fingerprint!=job["dropShapes"][name]) return distInvalid(name);
    int rc = dpTypeDelete(name);
    err = distIo(rc,getLastError());
    if (err!="") return err;
    bool present;
    err = genDropPresent(name,present);
    if (err!="") return err;
    return present ? distInvalid(name) : "";
}

// Отдельный признак нужен фоновому приёмнику и при разборе, и при повторной
// проверке перед записью. Режим панели по-прежнему возвращает текст ошибки.
string genDptInspect(string &raw, mapping &job, dyn_dyn_string &rows, bool &sourceUnavailable, bool recoverDrop=false) {
    sourceUnavailable = false;
    string answer;
    int source;
    string err = genReadInbox(getSystemName(),raw,source,answer);
    if (err != "") return err;
    if (raw=="") return genText("No pending DPT requests","Входящих запросов DPT нет");
    if (strlen(raw)>1048576) return distInvalid(GEN_REQUEST);
    anytype decoded = jsonDecode(raw);
    if (getType(decoded)!=MAPPING_VAR) return distInvalid(GEN_REQUEST);
    dyn_string required = makeDynString("version","source","sourceId","target","targetId","operation","definitions","sent");
    if (mappinglen(decoded)!=dynlen(required)) return distInvalid(GEN_REQUEST);
    for (int i=1; i<=dynlen(required); i++) if (!mappingHasKey(decoded,required[i])) return distInvalid(required[i]);
    // Поля прогресса формирует только получатель, в пакете их быть не должно.
    job = decoded;
    if (getType(job["sent"])!=STRING_VAR || getType(job["target"])!=STRING_VAR ||
        getType(job["operation"])!=STRING_VAR || !distNumber(job["targetId"]) || !distNumber(job["sourceId"]) ||
        !distNumber(job["version"]) || job["version"]!=1 || job["target"]!=getSystemName() ||
        job["targetId"]!=getSystemId() || source==getSystemId() || job["sourceId"]!=source ||
        getType(job["source"])!=STRING_VAR ||
        getType(job["definitions"])!=MAPPING_VAR || (job["operation"]!="extend" && job["operation"]!="drop"))
        return distInvalid(GEN_REQUEST);
    if (!genSystemReady(job["source"],source)) {
        sourceUnavailable = true;
        return distInvalid(GEN_REQUEST);
    }
    mapping definitions = job["definitions"];
    dyn_string names = mappingKeys(definitions);
    if (!dynlen(names)) return distInvalid("DPT");
    dynSort(names);
    if (job["operation"]=="drop") return genDropPlan(raw,source,names,job,rows,recoverDrop);
    for (int i=1; i<=dynlen(names); i++) {
        string name = names[i];
        job["problemDpt"] = name;
        if (!genUserObject(name) || getType(definitions[name])!=MAPPING_VAR) return distInvalid(name);
        dyn_dyn_string el;
        dyn_dyn_int ty;
        dyn_string refs;
        err = genDptCheckFields(name,definitions[name],el,ty,refs);
        if (err != "") return err;
        err = genDptExtension(name,el,ty);
        if (err != "") return err;
    }
    job["problemDpt"] = "";
    mapping points, unread;
    rows = buildImportReview(definitions,definitions,points,makeDynString(),true,false,(bit32)0,false,unread);
    for (int i=1; i<=dynlen(rows); i++) if (rows[i][1]=="Ошибка") return rows[i][2]+" — "+rows[i][5];
    return "";
}

string genDptIncoming(string &raw, mapping &job, dyn_dyn_string &rows) {
    bool sourceUnavailable;
    return genDptInspect(raw,job,rows,sourceUnavailable);
}

// Ответ и освобождение места выполняем только для прочитанного пакета.
// Отклонить можно и некорректный запрос, не интерпретируя его содержимое.
string genDptReply(string raw, string status, bool repeat=false, int confirmed=0,
                   string problem="", string reason="") {
    string current, answer;
    int source;
    string err = genReadInbox(getSystemName(),current,source,answer);
    if (err != "") return err;
    if (current=="" || current!=raw) return genText("The request has changed","Запрос изменился");
    string receipt = genDptReceipt(raw,source);
    string result = receipt+formatTimeUTC("ISO",getCurrentTime())+" #"+(string)source+" — "+status;
    if (repeat) {
        if (strpos(answer,receipt)!=0) return distInvalid(GEN_REPLY);
        result = answer;
    }
    int sender = source;
    int rc = dpSetWait(GEN_REPLY+":_original.._value",result,
                       GEN_REQUEST+":_original.._value","");
    err = distIo(rc,getLastError());
    if (err != "") return err;
    err = genReadInbox(getSystemName(),current,source,answer);
    if (err != "") return err;
    if (answer!=result) return distInvalid(GEN_REPLY);
    if (!repeat) genDptFinish(raw,sender,result,confirmed,problem,reason=="" ? status : reason);
    return "";
}

// Общая запись для фонового приёмника и ручного подтверждения. Повторно
// сверяем запрос и актуальную структуру, не удаляем DP каскадно.
string genDptApplyChecked(string raw, dyn_dyn_string reviewed, string &report, bool &sourceUnavailable, bool recoverDrop=false) {
    string fresh;
    mapping job;
    dyn_dyn_string rows;
    string err = genDptInspect(fresh,job,rows,sourceUnavailable,recoverDrop);
    if (err != "") return err;
    if (raw!=fresh || reviewed!=rows) return genText("The request or DPT changed. Review again","Запрос или DPT изменился. Повторите сравнение");
    mapping definitions = job["definitions"], results, visiting;
    dyn_string names = mappingKeys(definitions), done;
    dynSort(names);
    int source = job["sourceId"];
    int prior = job["operation"]=="drop" ? job["dropThrough"] : 0;
    string progress = genDptTraceKey(getSystemName(),raw,source), problem;
    if (!genDptProgress(progress,source,prior)) progress = "";
    for (int i=1; i<=dynlen(names); i++) {
        string name = names[i];
        if (job["operation"]=="drop") {
            if (i>job["dropThrough"]) err = genDropOne(name,raw,job,recoverDrop);
        } else {
            err = importPointType(name,definitions,definitions,results,visiting);
            if (err=="") {
                dyn_dyn_string actual, el;
                dyn_dyn_int ty, codes;
                dyn_string refs;
                err = genDptCheckFields(name,definitions[name],el,ty,refs);
                int rc = dpTypeGet(name,actual,codes,false);
                if (err=="") err = distIo(rc,getLastError());
                eraseDataFromEndInDynDyn(actual,"");
                eraseDataFromEndInDynDyn(codes,0);
                if (err=="" && (el!=actual || ty!=codes)) err = genText("DPT read-back mismatch","Структура DPT после записи не совпала");
            }
        }
        if (err!="") { problem = name; err = name+" — "+err; break; }
        // Сначала подтверждаем фактический результат, затем двигаем счётчик.
        if (progress!="" && i>prior && !genDptProgress(progress,source,i)) progress = "";
        done.append(name);
    }
    report = genText("Confirmed DPTs","Подтверждено DPT")+" — "+(string)dynlen(done)+" / "+(string)dynlen(names)+"  "+strjoin(done,", ");
    if (err!="") report += "  "+err;
    if (job["operation"]=="drop" && job["dropThrough"]>0)
        report += genText("  Already absent on restart — ","  Уже отсутствовали при перезапуске — ")+(string)job["dropThrough"];
    string replyError = genDptReply(raw,report,false,dynlen(done),problem,err);
    if (replyError!="") return report+"  "+replyError;
    return err;
}

string genDptApply(string raw, dyn_dyn_string reviewed, string &report) {
    bool sourceUnavailable;
    return genDptApplyChecked(raw,reviewed,report,sourceUnavailable);
}
