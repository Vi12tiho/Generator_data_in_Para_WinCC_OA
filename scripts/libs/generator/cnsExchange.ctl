#uses "generator/cnsEditor.ctl"
#uses "generator/consts.ctl"

// В одном окне открыто ровно одно представление. В JSON допускаются другие
// представления и разделы DP/DPT. Отсутствующая привязка при обновлении
// сохраняется, явно заданная пустая строка снимает её.
string gcJson(string id, mapping &draft) {
    dyn_anytype nodes;
    dyn_string paths = gcPaths(draft);
    for (int i=1; i<=dynlen(paths); i++) {
        string path = paths[i];
        if (path == CNS_EDITOR_VIEW) continue;
        mapping item = draft[path];
        nodes.append(makeMapping("path",path,"displayName",item["label"],"dpe",item["tag"],
                                 "nodeType",item["type"]));
    }
    mapping view = makeMapping("displayName",draft[CNS_EDITOR_VIEW]["label"],"nodes",nodes);
    return jsonEncode(makeMapping(KEY_FORMAT_VERSION,PARA_JSON_VERSION,KEY_CNS,makeMapping(id,view)));
}

string gcAddRow(mapping &rows, string path, mapping row) {
    if (!gcValidPath(path)) return genText("Invalid CNS path — ","Недопустимый путь CNS — ")+path;
    if (mappingHasKey(rows,path)) return genText("Duplicate CNS path — ","Повтор пути CNS — ")+path;
    rows[path] = row;
    return "";
}

string gcParseJson(string raw, string id, mapping &incoming) {
    string bad = genText("Invalid CNS JSON","Неверный формат JSON для CNS");
    anytype obj = jsonDecode(raw);
    if (dynlen(getLastError()) || getType(obj) != MAPPING_VAR) return bad;
    mapping doc = obj, rows;
    if (!mappingHasKey(doc,KEY_CNS) || getType(doc[KEY_CNS]) != MAPPING_VAR) return bad;
    mapping views = doc[KEY_CNS];
    if (!mappingHasKey(views,id)) return genText("View missing in JSON — ","В JSON нет представления — ")+id;
    if (getType(views[id]) != MAPPING_VAR) return bad;
    mapping view = views[id];
    if (!mappingHasKey(view,"nodes") ||
        (getType(view["nodes"]) != DYN_ANYTYPE_VAR && getType(view["nodes"]) != DYN_MAPPING_VAR)) return bad;
    if (mappingHasKey(view,"displayName")) {
        if (getType(view["displayName"]) != STRING_VAR) return bad;
        rows[CNS_EDITOR_VIEW] = makeMapping("label",view["displayName"],"tag","","type",0);
    }
    dyn_anytype nodes = view["nodes"];
    for (int i=1; i<=dynlen(nodes); i++) {
        string reason = bad+" · nodes["+(string)(i-1)+"]";
        if (getType(nodes[i]) != MAPPING_VAR) return reason;
        mapping node = nodes[i];
        if (!mappingHasKey(node,"path") || getType(node["path"]) != STRING_VAR ||
            !mappingHasKey(node,"displayName") || getType(node["displayName"]) != STRING_VAR ||
            mappingHasKey(node,"$remove")) return reason;
        string path = node["path"];
        mapping row = makeMapping("label",node["displayName"]);
        if (mappingHasKey(node,"dpe")) {
            if (getType(node["dpe"]) != STRING_VAR) return reason;
            row["tag"] = node["dpe"];
        }
        if (mappingHasKey(node,"nodeType")) {
            if (getType(node["nodeType"]) != INT_VAR || (int)node["nodeType"] <= 0) return reason;
            row["type"] = node["nodeType"];
        }
        string err = gcAddRow(rows,path,row);
        if (err != "") return err;
    }
    incoming = rows;
    return "";
}

string gcCaption(string address, string fallback, bool alias) {
    string text;
    if (alias) text = dpGetAlias(address);
    if (text == "") text = (string)dpGetDescription(address,-2);
    if (text == "") return fallback;
    text.replace("."," ");
    return text;
}

// Старый CNS_shape.csv содержит четыре некавыченных поля. Сохраняем и пустые
// столбцы, включая последний. В файле разрешён только префикс выбранной системы.
string gcParseCsv(string raw, string prefix, mapping &incoming) {
    mapping rows;
    raw.replace("\r","");
    dyn_string lines = strsplit(raw,"\n");
    for (int i=1; i<=dynlen(lines); i++) {
        if (gcTrim(lines[i]) == "") continue;
        string line = lines[i];
        dyn_string cols;
        for (int j=1; j<=3; j++) {
            int pos = strpos(line,";");
            if (pos < 0) return genText("Expected 4 CSV columns, line ","Нужно 4 столбца CSV, строка ")+(string)i;
            cols.append(gcTrim(substr(line,0,pos)));
            line = substr(line,pos+1);
        }
        if (line.contains(";")) return genText("Extra CSV column, line ","Лишний столбец CSV, строка ")+(string)i;
        if (i == 1 && strtolower(cols[1]) == "dpe" && strtolower(cols[3]) == "nodeid") continue;
        string tag = gcRelative(prefix,cols[1]);
        if (!genRelativeName(tag)) return genText("Invalid DPE, line ","Неверный DPE, строка ")+(string)i;
        string path = cols[3] == "" ? tag : cols[3];
        string label = gcTrim(line) == "" ? cols[2] : gcTrim(line);
        if (label == "") label = dpExists(prefix+tag) ? gcCaption(prefix+tag,tag,false) : tag;
        string err = gcAddRow(rows,path,gcNode(label,tag));
        if (err != "") return err+" · "+(string)i;
    }
    incoming = rows;
    return "";
}

bool gcFileName(string name) {
    return name != "" && !name.startsWith(".") && !name.contains("/") && !name.contains("\\") &&
           !name.contains(":") && !name.contains("*") && !name.contains("?") && name == gcTrim(name) &&
           (name.endsWith(".json") || name.endsWith(".csv"));
}

string gcLoadFile(string name, string prefix, string id, bool ansi, mapping &incoming) {
    if (!gcFileName(name)) return genText("Use a .json or .csv name in data/","Укажите имя .json или .csv в data/");
    string fileName = PROJ_PATH+"data/"+name, raw;
    if (!isfile(fileName) || !fileToString(fileName,raw)) return genText("Cannot open ","Не удалось открыть ")+fileName;
    if (name.endsWith(".json")) return gcParseJson(raw,id,incoming);
    if (ansi) raw = recode(raw,"ANSI1251","UTF8");
    return gcParseCsv(raw,prefix,incoming);
}

// Не заменяем исходный файл. Он может содержать DP/DPT и другие представления.
string gcSaveFile(string name, string id, mapping &draft) {
    if (!gcFileName(name) || !name.endsWith(".json")) return genText("Specify a new .json name","Укажите новое имя .json");
    string path = PROJ_PATH+"data/"+name;
    if (isfile(path)) return genText("File exists. Choose another name — ","Файл существует. Укажите другое имя — ")+name;
    string tmp = path+"."+(string)myManNum()+".tmp", check;
    string raw = gcJson(id,draft);
    string failure = genText("Cannot write ","Не удалось записать ")+path;
    if (raw == "" || isfile(tmp)) return failure;
    file stream = fopen(tmp,"wb");
    if (ferror(stream) != 0) return failure;
    bool ok = fputs(raw,stream) >= 0;
    fclose(stream);
    if (ok && fileToString(tmp,check) && check == raw && !isfile(path) && rename(tmp,path) == 0) return "";
    if (isfile(tmp)) remove(tmp);
    return failure;
}

string gcTemplate(string rule, string dpt, string dp, string dpe) {
    int split = strpos(dp,"_");
    rule.replace("{Station}",split > 0 ? substr(dp,0,split) : dp);
    rule.replace("{Unit}",split > 0 ? substr(dp,split+1) : dp);
    rule.replace("{DPT}",dpt);
    rule.replace("{DP}",dp);
    rule.replace("{DPE}",dpe);
    return rule;
}

string gcGenerate(string prefix, int number, string mask, string dpt, string rule,
                  dyn_string filters, bool noReserve, bool alias, mapping &incoming) {
    if (!genSystemReady(prefix,number)) return genOffline(prefix);
    if (mask == "" || mask.contains(":") || mask.contains("@") || (dpt != "" && !genRelativeName(dpt)))
        return genText("Check DPT and DPE pattern","Проверьте DPT и маску DPE");
    if (rule == "" || rule.contains(":")) return genText("Check the path template","Проверьте шаблон пути");
    dyn_string names = dpNames(prefix+(mask == "*" ? "*.**" : mask),dpt,false);
    dyn_errClass errors = getLastError();
    if (dynlen(errors)) return getErrorText(errors);
    mapping rows;
    for (int i=1; i<=dynlen(names); i++) {
        string address = names[i];
        if (!address.startsWith(prefix)) return genOffline(prefix);
        string tag = gcRelative(prefix,address);
        string dp = dpSubStr(address,DPSUB_DP);
        if (dp == "" || dp.startsWith("_") || tag == dp) continue;
        int kind = dpElementType(address);
        if (kind <= 0 || kind == DPEL_STRUCT || kind == DPEL_TYPEREF) continue;
        string typeName = dpTypeName(prefix+dp);
        if (typeName == "" || typeName.startsWith("_")) continue;
        bool accept = true;
        if (dynlen(filters)) {
            dyn_string available = dpGetAllConfigs(address);
            for (int k=1; k<=dynlen(filters); k++) {
                if (!available.contains(filters[k])) { accept = false; break; }
                int slot;
                int rc = dpGet(address+":"+filters[k]+".._type",slot);
                if (rc != 0 || dynlen(getLastError())) return gcReadError(address+" · "+filters[k]);
                if (slot == DPCONFIG_NONE) { accept = false; break; }
            }
        }
        if (!accept) continue;
        string dpe = substr(tag,strlen(dp)+1);
        string path = gcTemplate(rule,typeName,dp,dpe);
        if (path.contains("{") || path.contains("}")) return genText("Unknown template field — ","Неизвестное поле шаблона — ")+path;
        string label = gcCaption(address,gcLeaf(tag),alias);
        if (noReserve && (strpos(strtolower((string)dpGetDescription(address,-2)),"резерв") >= 0 ||
                          strpos(strtolower((string)dpGetDescription(prefix+dp+".",-2)),"резерв") >= 0)) continue;
        string err = gcAddRow(rows,path,gcNode(label,tag));
        if (err != "") return err;
    }
    if (!genSystemReady(prefix,number)) return genOffline(prefix);
    incoming = rows;
    return "";
}
