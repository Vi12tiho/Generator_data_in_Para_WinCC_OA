#uses "generator/systems.ctl"

// Статус — только для чтения в панели. Его недоступность не должна менять
// результат обработки. Для совместимости с прежней очередью используем её тип.
const string GEN_INBOX = "_ParaGenDptInbox";
const string GEN_REQUEST = "_ParaGenDptInbox.Request";
const string GEN_REPLY = "_ParaGenDptInbox.Reply";
const string GEN_STATUS = "_ParaGenDptStatus";

string genDptReceipt(string raw, int source) {
    return "["+cryptoHash((string)source+"|"+raw,"SHA256")+"] ";
}

string genDptStatus(string answer) {
    if (strlen(answer)>=67 && substr(answer,0,1)=="[" && substr(answer,65,2)=="] ") return substr(answer,67);
    return answer;
}

// В журнал не передаём определения DPT. Порядок имён тот же, что в genDptApplyChecked.
dyn_string genStatusNames(string raw, string &operation) {
    dyn_string names;
    if (raw=="" || strlen(raw)>1048576) return names;
    anytype data = jsonDecode(raw);
    if (getType(data)!=MAPPING_VAR || !mappingHasKey(data,"definitions") ||
        getType(data["definitions"])!=MAPPING_VAR || !mappingHasKey(data,"operation")) return names;
    operation = data["operation"];
    if (operation!="extend" && operation!="drop") return names;
    names = mappingKeys(data["definitions"]);
    dynSort(names);
    return names;
}

// Доверяем только записи менеджера получателя и только для конкретного
// запроса (отпечаток и время записи) или полного ответа (включая время).
mapping genReadDptTrace(string prefix, bool finished, string key) {
    mapping empty;
    string path = prefix+GEN_STATUS+(finished ? ".Reply" : ".Request");
    if (!dpExists(path) || dpTypeName(prefix+GEN_STATUS)!=GEN_INBOX) return empty;
    string text;
    int writer,sys;
    char kind,num;
    int rc = dpGet(path+":_original.._value",text,path+":_original.._manager",writer);
    if (rc!=0 || dynlen(getLastError()) || text=="" || getManIdFromInt(writer,kind,num,sys)!=0 ||
        sys!=getSystemId(prefix)) return empty;
    anytype data = jsonDecode(text);
    if (getType(data)!=MAPPING_VAR || !mappingHasKey(data,"key") || data["key"]!=key ||
        !mappingHasKey(data,"done") || !mappingHasKey(data,"source")) return empty;
    return data;
}

bool genWriteDptTrace(bool finished, mapping data) {
    if (!dpExists(GEN_STATUS)) {
        int rc = dpCreate(GEN_STATUS,GEN_INBOX);
        if (rc!=0 || dynlen(getLastError())) return false;
    }
    if (dpTypeName(GEN_STATUS)!=GEN_INBOX) return false;
    string path = GEN_STATUS+(finished ? ".Reply" : ".Request");
    int rc = dpSetWait(path+":_original.._value",jsonEncode(data,true));
    return rc==0 && !dynlen(getLastError());
}

string genDptTraceKey(string prefix, string raw, int source) {
    time stamp;
    int rc = dpGet(prefix+GEN_REQUEST+":_original.._stime",stamp);
    if (rc!=0 || dynlen(getLastError())) return "";
    return genDptReceipt(raw,source)+formatTimeUTC("ISO",stamp);
}

// Пока запрос в очереди, передаём только число подтверждённых типов.
// Не сериализуем весь пакет заново после каждого DPT.
bool genDptProgress(string key, int source, int confirmed, bool waiting=false) {
    if (key=="") return false;
    try {
        if (waiting) {
            mapping prior = genReadDptTrace(getSystemName(),false,key);
            if (mappingHasKey(prior,"done")) confirmed = prior["done"];
        }
        if (genWriteDptTrace(false,makeMapping("key",key,"source",source,"done",confirmed,"waiting",waiting)))
            return true;
        DebugTN("ParaDptStatus",GEN_STATUS,getLastError());
    } catch { DebugTN("ParaDptStatus",getLastException()); }
    return false;
}

// После очистки Request сохраняем имена последнего пакета отдельно от
// неизменённого текстового Reply. Повтор пакета сохраняет и прежний итог.
void genDptFinish(string raw, int source, string reply, int confirmed, string problem, string reason) {
    try {
        string operation;
        dyn_string names = genStatusNames(raw,operation);
        if (!dynlen(names)) return;
        mapping data = makeMapping("key",cryptoHash(reply,"SHA256"),"source",source,"done",confirmed,
                                   "operation",operation,"names",names,"problem",problem,"reason",reason);
        if (!genWriteDptTrace(true,data)) DebugTN("ParaDptStatus",GEN_STATUS,getLastError());
    } catch { DebugTN("ParaDptStatus",getLastException()); }
}
