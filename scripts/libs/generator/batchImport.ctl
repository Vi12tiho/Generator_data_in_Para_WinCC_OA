#uses "generator/preview.ctl"

// Держим только счётчики, несколько примеров и контрольную сумму плана.
// Полный список операций каждой части живёт только до перехода к следующей.
mapping batchCounts() {
    return makeMapping("dp",0,"writes",0,"removed",0,"errors",0,"same",0,"skipped",0);
}

void batchAdd(mapping &total, mapping &part) {
    for (int i = 1; i <= mappinglen(total); i++) {
        string key = mappingGetKey(total,i);
        total[key] = (int)total[key] + (int)part[key];
    }
}

mapping batchDescribe(dyn_dyn_string &rows, int count, bool result) {
    mapping info = batchCounts();
    info["dp"] = count;
    dyn_dyn_string examples;
    int changed = 0, deleted = 0, problems = 0;
    for (int i = 1; i <= dynlen(rows); i++) {
        dyn_string row = rows[i];
        string action = row[1], planned = action, mark = "";
        if (result && dynlen(row) >= 7) {
            mapping meta = jsonDecode(row[7]);
            if (mappingHasKey(meta,"plannedAction")) planned = meta["plannedAction"];
        }
        if (action == "Ошибка") {
            info["errors"] = (int)info["errors"] + 1;
            if (++problems <= 8) mark = "!";
        } else if (planned == "Совпадает") info["same"] = (int)info["same"] + 1;
        else if (action == "Пропущено" || action == "Пропустить") info["skipped"] = (int)info["skipped"] + 1;
        else {
            info["writes"] = (int)info["writes"] + 1;
            if (planned == "Удалить" || planned == "Удалить конфиг" || planned == "Удалить элемент DPT") {
                info["removed"] = (int)info["removed"] + 1;
                if (++deleted <= 8) mark = "-";
            } else if (++changed <= 5) mark = planned == "Создать" ? "+" : "~";
        }
        if (mark != "") {
            // Ограничиваем и длину значений для BLOB, массивов и описаний.
            string before = row[4], after = row[5];
            if (strlen(before) > 640) before = before.mid(0,160) + "…";
            if (strlen(after) > 640) after = after.mid(0,160) + "…";
            examples.append(makeDynString(mark,row[2],row[3],before,after));
        }
    }
    info["examples"] = examples;
    return info;
}

// Выделенные DPT действуют на все части. Ручное выделение отдельных DP
// и маска остаются в режиме одной части, где их область видна оператору.
string batchRead(string raw, mapping &types, mapping &points, dyn_string &names) {
    mapping doc = jsonDecode(raw);
    dyn_errClass errors = getLastError();
    if (dynlen(errors) || !mappingHasKey(doc,KEY_DP) || getType(doc[KEY_DP]) != MAPPING_VAR)
        return genText("Cannot read the saved part", "Не удалось прочитать часть файла");
    points = doc[KEY_DP];
    dyn_string keys = mappingKeys(points);
    for (int i = 1; i <= dynlen(keys); i++) {
        string name = keys[i];
        if (mappinglen(types) && (getType(points[name]) != MAPPING_VAR ||
            !mappingHasKey(points[name],DP_DPTYPE) || !mappingHasKey(types,(string)points[name][DP_DPTYPE]))) continue;
        names.append(name);
    }
    dynSort(names);
    return "";
}

// Первая часть отвечает за общую структуру типа. Для остальных DPT
// остаются в проверке схемы, но повторно в итоги и в запись не попадают.
string batchPart(string raw, int part, mapping &options, mapping &defs, mapping &selected,
                 string expected, mapping &info, dyn_string &issues, mapping &typeResults, bool &cancel) {
    bool write = expected != "";
    string prefix = options["prefix"];
    int sysId = options["id"];
    bool loadTypes = options["types"], loadPoints = options["points"], named = options["named"], strict = options["strict"];
    bit32 mask = options["mask"];
    mapping points, unread;
    dyn_string names;
    mapping types = options["filter"];
    if (loadPoints || mask != 0) {
        string reason = batchRead(raw,types,points,names);
        if (reason != "") return reason;
    }
    bool tracked = isFunctionDefined("genJobPhase");
    string stopped = genText("Stopped before writing this part","Остановлено до записи части");
    if (cancel) return stopped;
    bool withPoints = dynlen(names) > 0;
    dyn_dyn_string rows;
    if (withPoints || (part == 1 && loadTypes)) {
        rows = buildImportReview(defs,selected,points,names,loadTypes,withPoints && loadPoints,
                                 withPoints ? mask : (bit32)0,named,unread,prefix,sysId);
    }
    if (cancel) return stopped;
    string changed = genText("Para data changed. Review the file again.", "Данные в Para изменились. Повторите предпросмотр.");
    if (loadTypes && part > 1) {
        dyn_dyn_string filtered;
        for (int i = 1; i <= dynlen(rows); i++) {
            if (strpos(rows[i][6],"DPT ") != 0) filtered.append(rows[i]);
            // Даже если в первой части нечего было записывать, не пускаем DP
            // ошибочного типа в обработчик на основании старого DPT в Para.
            else if (write && rows[i][1] == "Ошибка") typeResults[rows[i][2]] = rows[i][5];
            else if (write && rows[i][1] != "Совпадает") return changed;
        }
        rows = filtered;
    }
    if (!genSystemReady(prefix,sysId)) return genOffline(prefix);
    string signature = cryptoHash(jsonEncode(rows,true),"SHA256");
    info = batchDescribe(rows,dynlen(names),false);
    if (!write) {
        info["signature"] = signature;
        return "";
    }
    // Изменившийся план, включая новые удаления, требует нового решения пользователя.
    if (signature != expected || (strict && reviewHasErrors(rows))) return changed;
    if (cancel) return stopped;
    if ((int)info["writes"] == 0) return "";
    mapping handled;
    mapping changes = changedImportPoints(points,rows);
    if (cancel) return stopped;
    if (tracked) genJobPhase(genText("Writing","Запись"));
    if (part > 1 && loadTypes) unread["_batchTypes"] = typeResults;
    issues = importParaSelectionRecorded(defs,selected,changes,names,part == 1 && loadTypes,
                                         withPoints && loadPoints,withPoints ? mask : (bit32)0,strict,named,
                                         handled,unread,true,prefix,sysId);
    // Не теряем результат прерванной части. Проверяем уже отправленные операции.
    if (tracked) genJobPhase(genText("Verifying writes","Контроль записи"),false);
    if (part == 1 && mappingHasKey(handled,"DPT")) typeResults = handled["DPT"];
    dyn_dyn_string observed;
    if (cancel)
        observed = verifyStoppedImport(rows,handled,defs,selected,points,part == 1 && loadTypes,
                                       withPoints && loadPoints,withPoints ? mask : (bit32)0,named,unread,prefix,sysId);
    else
        observed = buildImportReviewAfterWrite(rows,defs,selected,points,names,part == 1 && loadTypes,
                                               withPoints && loadPoints,withPoints ? mask : (bit32)0,named,unread,prefix,sysId);
    dyn_dyn_string result = importReviewResults(rows,handled,issues,observed,cancel);
    info = batchDescribe(result,dynlen(names),true);
    if (cancel) info["partial"] = true;
    return "";
}
