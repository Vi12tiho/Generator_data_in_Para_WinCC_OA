#uses "generator/distOperations.ctl"

// Пример параметров менеджера CTRL — -num 87 paraDptReceiver.ctl ParaLab:77 extend
// Один приёмник на систему. Операции выполняются с правами этого менеджера.
global MessageList messagelist = new MessageList();
global string smsg;
mapping trustedDptSystems;
bool allowDptRemoval;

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
void rejectDptRequest(string raw, int source, string reason) {
    string message = genText("DPT request declined","Запрос DPT отклонён")+" — "+reason;
    string err = genDptReply(raw,message);
    DebugTN("ParaDptReceiver",source,message,err);
}

void receiveDptRequest(string dpe, string value) {
    if (value=="") return;
    int source;
    string raw, last, report, fresh;
    try {
        string err = genReadInbox(getSystemName(),raw,source,last);
        if (err!="") { DebugTN("ParaDptReceiver",err); return; }
        if (raw!=value) return;
        // Проверяем систему реального менеджера записи до разбора JSON.
        if (!mappingHasKey(trustedDptSystems,source) || getSystemName(source)!=trustedDptSystems[source]) {
            rejectDptRequest(raw,source,genText("Source not allowed","Система-отправитель не разрешена"));
            return;
        }
        // Повтор последнего пакета не должен заново применять уже обработанное изменение.
        if (strpos(last,genDptReceipt(raw,source))==0) {
            err = genDptReply(raw,"",true);
            DebugTN("ParaDptReceiver",source,"duplicate",err);
            return;
        }
        mapping job;
        dyn_dyn_string rows;
        err = genDptIncoming(fresh,job,rows);
        if (fresh!=raw) return;
        if (err!="") { rejectDptRequest(raw,source,err); return; }
        if (job["sourceId"]!=source || job["source"]!=trustedDptSystems[source]) {
            rejectDptRequest(raw,source,distInvalid("source"));
            return;
        }
        if (job["operation"]=="drop" && !allowDptRemoval) {
            rejectDptRequest(raw,source,genText("Automatic deletion disabled","Автоматическое удаление отключено"));
            return;
        }
        err = genDptApply(raw,rows,report);
        // Ошибку до начала записи сообщаем сами. После записи genDptApply уже
        // подготовил итог, в том числе при частичном выполнении.
        if (err!="" && report=="") { rejectDptRequest(raw,source,err); return; }
        DebugTN("ParaDptReceiver",source,job["operation"],report,err);
    } catch {
        string failure = genText("DPT processing error. Check the CTRL log","Ошибка обработки DPT. Проверьте журнал CTRL");
        DebugTN("ParaDptReceiver",source,failure,getLastException());
        if (raw==value && report=="") rejectDptRequest(raw,source,failure);
    }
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
}
