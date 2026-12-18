#uses "generator/distOperations.ctl"

// Пример параметров менеджера CTRL — -num 87 paraDptReceiver.ctl ParaLab:77 extend
// Один приёмник на систему. Операции выполняются с правами этого менеджера.
global MessageList messagelist = new MessageList();
global string smsg;
mapping trustedDptSystems;
bool allowDptRemoval;
uint dptReceiverLock;
int waitingDptSource;

// Точное совпадение имени и номера. Нельзя разрешить все системы маской.
bool configureDptReceiver(string allowed, string mode) {
    if (mode!="extend" && mode!="extend-drop") return false;
    allowDptRemoval = mode=="extend-drop";
    dyn_string entries = strsplit(allowed,",");
    for (int i=1; i<=dynlen(entries); i++) {
        dyn_string pair = strsplit(entries[i],":");
        if (dynlen(pair)!=2 || !genRelativeName(pair[1]) || regexpIndex("^[1-9][0-9]{0,4}$",pair[2])!=0) return false;
        int id = (int)pair[2];
        string prefix = pair[1]+":";
        if (id>65535 || id==getSystemId() || prefix==getSystemName() || mappingHasKey(trustedDptSystems,id)) return false;
        trustedDptSystems[id] = prefix;
    }
    return mappinglen(trustedDptSystems)>0;
}

// Ошибочный запрос освобождает место для следующего. При смене пакета
// genDptReply не трогает чужой запрос. Содержимое пакета в лог не выводим.
void rejectDptRequest(string raw, int source, string reason, int confirmed=0, string problem="") {
    string message = genText("DPT request declined","Запрос DPT отклонён")+" — "+reason;
    string err = genDptReply(raw,message,false,confirmed,problem,reason);
    DebugTN("ParaDptReceiver",source,message,err);
}

// В отключённой системе getSystemName может вернуть старое имя.
// Сверяем обе части пары по подключённым системам. Чужая пара означает отказ.
const int DPT_DISCONNECTED = 0, DPT_CONNECTED = 1, DPT_CONFLICT = -1;
int dptConnection(int source) {
    dyn_string names;
    dyn_uint ids;
    if (!isDistributed() || getSystemNamesConnected(names,ids)!=0) return DPT_DISCONNECTED;
    string expected = trustedDptSystems[source];
    for (int i=1; i<=dynlen(names); i++) {
        if (ids[i]==source || names[i]==expected)
            return ids[i]==source && names[i]==expected ? DPT_CONNECTED : DPT_CONFLICT;
    }
    return DPT_DISCONNECTED;
}

// При прерванном удалении не теряем уже проверенные результаты, даже если
// оставшийся тип занят и продолжать обработку нельзя.
void rejectInspectedDpts(string raw, int source, string reason, mapping job) {
    int confirmed = mappingHasKey(job,"dropThrough") ? job["dropThrough"] : 0;
    string problem = mappingHasKey(job,"problemDpt") ? job["problemDpt"] : "";
    rejectDptRequest(raw,source,reason,confirmed,problem);
}

// Запрос остаётся в DP. В памяти нужен только номер системы для ожидания Dist.
void waitForDptSource(int source, string raw) {
    genDptProgress(genDptTraceKey(getSystemName(),raw,source),source,0,true);
    if (waitingDptSource!=source)
        DebugTN("ParaDptReceiver",source,"waiting for Dist",trustedDptSystems[source]);
    waitingDptSource = source;
}

// Обработчик подписки и повтор после подключения не должны писать одновременно.
void processDptRequest(string value, bool retry) synchronized (dptReceiverLock)
{
    if (retry && (!waitingDptSource || dptConnection(waitingDptSource)==DPT_DISCONNECTED)) return;
    int source;
    string raw, last, report, fresh;
    try {
        string err = genReadInbox(getSystemName(),raw,source,last);
        if (err!="") { DebugTN("ParaDptReceiver",err); return; }
        if (!retry && raw!=value) return;
        if (raw=="") { waitingDptSource=0; return; }
        // Сначала проверяем реального отправителя из _manager, затем поля пакета.
        if (!mappingHasKey(trustedDptSystems,source) || dptConnection(source)==DPT_CONFLICT) {
            waitingDptSource=0;
            rejectDptRequest(raw,source,genText("Source not allowed","Система-отправитель не разрешена"));
            return;
        }
        // Не применять повторно запрос, ответ на который уже сохранён.
        if (strpos(last,genDptReceipt(raw,source))==0) {
            if (!genSystemReady(trustedDptSystems[source],source)) { waitForDptSource(source,raw); return; }
            waitingDptSource=0;
            err = genDptReply(raw,"",true);
            DebugTN("ParaDptReceiver",source,"duplicate",err);
            return;
        }
        mapping job;
        dyn_dyn_string rows;
        bool sourceUnavailable;
        err = genDptInspect(fresh,job,rows,sourceUnavailable,true);
        if (fresh!=raw) return;
        if (sourceUnavailable && job["source"]==trustedDptSystems[source] && job["sourceId"]==source) {
            waitForDptSource(source,raw);
            return;
        }
        if (waitingDptSource==source) DebugTN("ParaDptReceiver",source,"Dist connected",trustedDptSystems[source]);
        waitingDptSource=0;
        if (err!="") { rejectInspectedDpts(raw,source,err,job); return; }
        if (job["sourceId"]!=source || job["source"]!=trustedDptSystems[source]) {
            rejectDptRequest(raw,source,distInvalid("source"));
            return;
        }
        if (job["operation"]=="drop" && !allowDptRemoval) {
            rejectInspectedDpts(raw,source,genText("Automatic deletion disabled","Автоматическое удаление отключено"),job);
            return;
        }
        err = genDptApplyChecked(raw,rows,report,sourceUnavailable,allowDptRemoval);
        // Dist мог отключиться между двумя проверками. После начала записи
        // genDptApplyChecked уже сформирует отчёт, такую операцию не повторяем.
        if (sourceUnavailable && report=="") { waitForDptSource(source,raw); return; }
        if (err!="" && report=="") { rejectInspectedDpts(raw,source,err,job); return; }
        DebugTN("ParaDptReceiver",source,job["operation"],report,err);
    } catch {
        string failure = genText("DPT processing error. Check the CTRL log","Ошибка обработки DPT. Проверьте журнал CTRL");
        DebugTN("ParaDptReceiver",source,failure,getLastException());
        waitingDptSource=0;
        if (raw!="" && (retry || raw==value) && report=="") rejectDptRequest(raw,source,failure);
    }
}

void receiveDptRequest(string dpe, string value) {
    if (value!="" || waitingDptSource) processDptRequest(value,false);
}

main(string allowed, string mode="extend") {
    if (!configureDptReceiver(allowed,mode)) {
        DebugTN("ParaDptReceiver","paraDptReceiver.ctl SystemName:ID[,SystemName:ID] [extend|extend-drop]");
        return;
    }
    string err = genEnableInbox();
    if (err!="") { DebugTN("ParaDptReceiver",err); return; }
    // Первый вызов подхватывает ожидающий запрос после перезапуска менеджера.
    int rc = dpConnect("receiveDptRequest",true,GEN_REQUEST+":_original.._value");
    err = distIo(rc,getLastError());
    if (err!="") { DebugTN("ParaDptReceiver",err); return; }
    DebugTN("ParaDptReceiver","ready",getSystemName(),allowed,mode);
    // При пустой очереди нет чтений DP. Во время ожидания опрашиваем
    // только список систем, после подключения перечитываем актуальный пакет.
    while (true) {
        delay(1);
        if (waitingDptSource) processDptRequest("",true);
    }
}
