#uses "generator/systems.ctl"
#uses "cns.ctl"

// ":" представляет само представление. Остальные ключи — относительные ID узлов.
// Подпись и привязка никогда не участвуют в построении технического пути.
const string CNS_EDITOR_VIEW = ":";

string gcTrim(string value) {
    return strrtrim(strltrim(value));
}

string gcSystem(string prefix) {
    return substr(prefix,0,strlen(prefix)-1);
}

string gcFull(string view, string path) {
    return path == CNS_EDITOR_VIEW ? view : view + path;
}

string gcParent(string path) {
    dyn_string parts = strsplit(path,".");
    if (dynlen(parts) <= 1) return CNS_EDITOR_VIEW;
    dynRemove(parts,dynlen(parts));
    return strjoin(parts,".");
}

string gcLeaf(string path) {
    dyn_string parts = strsplit(path,".");
    return parts[dynlen(parts)];
}

string gcRelative(string prefix, string tag) {
    if (strpos(tag,prefix) == 0) tag = substr(tag,strlen(prefix));
    if (tag.endsWith(".") && strpos(tag,".") == strlen(tag)-1) return substr(tag,0,strlen(tag)-1);
    return tag;
}

string gcReadError(string name) {
    return genText("Cannot read CNS — ","Не удалось прочитать CNS — ") + name;
}

string gcConflict(string path) {
    return genText("CNS changed. Reload the view — ","Дерево изменилось. Перечитайте представление — ") + path;
}

bool gcUnder(string path, string branch) {
    return path == branch || path.startsWith(branch+".");
}

// Систему и её номер проверяем также после чтения. В случае отказа не отдаём
// вызывающему коду частично собранное дерево и не переходим на местную систему.
string gcViews(string prefix, int number, dyn_string &views) {
    if (!genSystemReady(prefix,number)) return genOffline(prefix);
    string system = gcSystem(prefix);
    dyn_string paths, result;
    if (!cnsGetViews(system,paths)) return gcReadError(prefix);
    for (int i=1; i<=dynlen(paths); i++) {
        string full = paths[i];
        if (!full.endsWith(":")) full += ":";
        if (!full.startsWith(system+".")) return gcReadError(full);
        string id = substr(full,strlen(system)+1,strlen(full)-strlen(system)-2);
        if (getBit(cns_getViewPermission(full),0)) result.append(id);
    }
    if (!genSystemReady(prefix,number)) return genOffline(prefix);
    dynSort(result);
    views = result;
    return "";
}

string gcReadItem(string prefix, string view, string path, mapping &item) {
    string full = gcFull(view,path), tag;
    langString names;
    int kind = 0;
    if (path == CNS_EDITOR_VIEW) {
        if (!cnsGetViewDisplayNames(view,names)) return gcReadError(view);
    } else {
        if (!cnsGetDisplayNames(full,names) || !cnsGetId(full,tag,kind)) return gcReadError(full);
    }
    item = makeMapping("label",(string)names,"labels",(dyn_string)names,
                       "tag",gcRelative(prefix,tag),"type",kind);
    return "";
}

string gcRead(string prefix, int number, string id, mapping &snapshot) {
    dyn_string views;
    string err = gcViews(prefix,number,views);
    if (err != "") return err;
    string view = gcSystem(prefix)+"."+id+":";
    if (!views.contains(id)) return gcReadError(view);
    mapping result, entry;
    err = gcReadItem(prefix,view,CNS_EDITOR_VIEW,entry);
    if (err != "") return err;
    result[CNS_EDITOR_VIEW] = entry;
    dyn_string queue;
    if (!cnsGetTrees(view,queue)) return gcReadError(view);
    for (int i=1; i<=dynlen(queue); i++) {
        string full = queue[i];
        if (!full.startsWith(view)) return gcReadError(full);
        string path = substr(full,strlen(view));
        if (path == "" || mappingHasKey(result,path) || !mappingHasKey(result,gcParent(path)))
            return gcReadError(full);
        err = gcReadItem(prefix,view,path,entry);
        if (err != "") return err;
        result[path] = entry;
        dyn_string children;
        if (!cnsGetChildren(full,children)) return gcReadError(full);
        for (int j=1; j<=dynlen(children); j++) queue.append(children[j]);
    }
    if (!genSystemReady(prefix,number)) return genOffline(prefix);
    snapshot = result;
    return "";
}

bool gcValidId(string id) {
    return id != "" && id == gcTrim(id) && strpos(id,".") < 0 && strpos(id,":") < 0 &&
           !id.contains("*") && !id.contains("?") && cns_checkId(id) == 0;
}

bool gcValidPath(string path) {
    if (path == "" || path.startsWith(".") || path.endsWith(".") || path.contains("..")) return false;
    dyn_string parts = strsplit(path,".");
    for (int i=1; i<=dynlen(parts); i++)
        if (!gcValidId(parts[i])) return false;
    return true;
}

mapping gcNode(string label, string tag) {
    int kind = tag == "" ? CNS_DATATYPE_EMPTY : CNS_DATATYPE_DATAPOINT;
    return makeMapping("label",label,"tag",tag,"type",kind);
}

// Оставляем типы, назначенные в Plantmodel Editor. Стандартный тип меняется
// только при добавлении/снятии привязки. Остальные языки берём из исходного снимка.
mapping gcEdit(mapping before, string label, string tag) {
    mapping result = gcNode(label,tag);
    if (mappingHasKey(before,"type")) {
        int kind = before["type"];
        if (before["tag"] == tag || (kind != CNS_DATATYPE_EMPTY && kind != CNS_DATATYPE_DATAPOINT))
            result["type"] = kind;
    }
    return result;
}

bool gcSame(mapping left, mapping right) {
    return left["label"] == right["label"] && left["tag"] == right["tag"] && left["type"] == right["type"];
}

bool gcUnchanged(mapping left, mapping right) {
    return gcSame(left,right) && jsonEncode(left["labels"],true) == jsonEncode(right["labels"],true);
}

dyn_string gcPaths(mapping &items) {
    dyn_string paths;
    for (int i=1; i<=mappinglen(items); i++) {
        string path = mappingGetKey(items,i);
        if (path != CNS_EDITOR_VIEW) paths.append(path);
    }
    dynSort(paths);
    if (mappingHasKey(items,CNS_EDITOR_VIEW)) dynInsertAtConst(paths,CNS_EDITOR_VIEW,1);
    return paths;
}

// Разбор всего пакета предшествует включению строк в черновик. Пустой путь
// не означает корень. Недостающие родители получают собственные ID как подписи.
string gcMerge(mapping &draft, mapping &incoming, bool update, mapping &result) {
    mapping next = draft;
    dyn_string paths = gcPaths(incoming);
    for (int i=1; i<=dynlen(paths); i++) {
        string path = paths[i];
        mapping row = incoming[path];
        if (path != CNS_EDITOR_VIEW) {
            if (!gcValidPath(path)) return genText("Invalid CNS path — ","Недопустимый путь CNS — ")+path;
            string parent = gcParent(path);
            while (parent != CNS_EDITOR_VIEW && !mappingHasKey(next,parent)) {
                next[parent] = gcNode(gcLeaf(parent),"");
                parent = gcParent(parent);
            }
        }
        if (mappingHasKey(draft,path)) {
            if (!update) continue;
            mapping old = draft[path];
            string tag = mappingHasKey(row,"tag") ? (string)row["tag"] : (string)old["tag"];
            next[path] = gcEdit(old,row["label"],tag);
        } else {
            if (!mappingHasKey(row,"tag")) row["tag"] = "";
            if (!mappingHasKey(row,"type")) row = gcNode(row["label"],row["tag"]);
            next[path] = row;
        }
    }
    result = next;
    return "";
}

mapping gcChanges(mapping &base, mapping &draft) {
    mapping changes;
    for (int i=1; i<=mappinglen(draft); i++) {
        string path = mappingGetKey(draft,i);
        if (!mappingHasKey(base,path) || !gcSame(base[path],draft[path])) changes[path] = draft[path];
    }
    return changes;
}

// Перенос ключей только в черновике. В проекте будет один cnsChangeNodeName
// для родителя. Копирование и удаление узлов с потерей свойств не требуются.
string gcRenameDraft(mapping &base, string source, string dest, mapping &draft) {
    if (source == CNS_EDITOR_VIEW || !mappingHasKey(base,source) || !gcValidPath(dest) ||
        gcParent(source) != gcParent(dest) || mappingHasKey(base,dest))
        return genText("Use an unused ID under the same parent — ","Укажите свободный ID у того же родителя — ")+dest;
    mapping next;
    for (int i=1; i<=mappinglen(base); i++) {
        string path = mappingGetKey(base,i);
        string key = gcUnder(path,source) ? dest+substr(path,strlen(source)) : path;
        next[key] = base[path];
    }
    draft = next;
    return "";
}

string gcCheckTarget(string prefix, int number, string id, bool exists) {
    if (!gcValidId(id)) return genText("Invalid view ID — ","Недопустимый ID представления — ")+id;
    dyn_string views;
    string err = gcViews(prefix,number,views);
    if (err != "") return err;
    string view = gcSystem(prefix)+"."+id+":";
    if (views.contains(id) != exists || cns_viewExists(view) != exists) return gcConflict(view);
    if (exists && !getBit(cns_getViewPermission(view),1))
        return genText("No write permission — ","Нет права записи — ")+view;
    return "";
}

// Внешнее добавление дочернего узла тоже меняет перечень затронутых ID.
// Перед записью проверяем состав ветви, затем сверяем все новые пути.
string gcRename(string prefix, int number, int language, string id, mapping &base,
                string source, string dest, bool apply) {
    if (language != getActiveLang() || language < 0) return gcConflict(id);
    string err = gcCheckTarget(prefix,number,id,true);
    if (err != "") return err;
    mapping expected, current;
    err = gcRenameDraft(base,source,dest,expected);
    if (err != "") return err;
    err = gcRead(prefix,number,id,current);
    if (err != "") return err;
    if (mappingHasKey(current,dest)) return gcConflict(dest);
    for (int i=1; i<=mappinglen(current); i++) {
        string path = mappingGetKey(current,i);
        if (gcUnder(path,source) && !mappingHasKey(base,path)) return gcConflict(path);
    }
    for (int i=1; i<=mappinglen(base); i++) {
        string path = mappingGetKey(base,i);
        if (gcUnder(path,source) && (!mappingHasKey(current,path) || !gcUnchanged(base[path],current[path])))
            return gcConflict(path);
    }
    if (!apply) return "";
    string view = gcSystem(prefix)+"."+id+":";
    if (!genSystemReady(prefix,number)) return genOffline(prefix);
    if (!cnsChangeNodeName(view+source,gcLeaf(dest)))
        return genText("ID change failed. Check CNS permissions — ","Не удалось изменить ID. Проверьте права CNS — ")+view+source;
    err = gcRead(prefix,number,id,current);
    if (err != "") return err;
    if (mappingHasKey(current,source)) return gcConflict(source);
    for (int i=1; i<=mappinglen(expected); i++) {
        string path = mappingGetKey(expected,i);
        if (gcUnder(path,dest) && (!mappingHasKey(current,path) || !gcUnchanged(expected[path],current[path])))
            return genText("Check the renamed branch — ","Проверьте переименованную ветку — ")+path;
    }
    return "";
}

string gcCheckItem(string prefix, string view, string path, mapping &base, mapping wanted) {
    string full = gcFull(view,path);
    bool exists = mappingHasKey(base,path);
    if (path != CNS_EDITOR_VIEW && !gcValidPath(path)) return genText("Invalid CNS path — ","Недопустимый путь CNS — ")+path;
    if (exists) {
        mapping current;
        string err = gcReadItem(prefix,view,path,current);
        if (err != "") return err;
        if (!gcUnchanged(current,base[path])) return gcConflict(full);
    } else if (path != CNS_EDITOR_VIEW && cns_nodeExists(full)) return gcConflict(full);
    string label = wanted["label"], tag = wanted["tag"];
    if (!exists || label != base[path]["label"]) {
        string separator = ".";
        if (path != CNS_EDITOR_VIEW && mappingHasKey(base,CNS_EDITOR_VIEW)) {
            langString separators;
            if (!cnsGetViewSeparators(view,separators)) return gcReadError(view);
            separator = (string)separators;
        }
        if (gcTrim(label) == "" || cns_checkName(label) != 0 ||
            (path != CNS_EDITOR_VIEW && separator != "" && label.contains(separator)))
            return genText("Invalid display name — ","Недопустимая подпись — ")+full;
    }
    if (path == CNS_EDITOR_VIEW && tag != "") return genText("A view cannot be linked to a DP","У представления нет привязки к DP");
    if (tag != "" && (!exists || tag != base[path]["tag"])) {
        if (!genRelativeName(tag) || !dpExists(prefix+tag))
            return genText("Unknown DP/DPE — ","Не найдена DP/DPE — ")+tag+"  ·  "+full;
    }
    return "";
}

// До первой записи проверяем ВСЕ изменяемые узлы. При изменении посторонней ветви
// она не попадает в план. Смена системы или языка требует нового чтения.
string gcCheck(string prefix, int number, int language, string id, mapping &base, mapping &changes) {
    if (language < 0 || language != getActiveLang()) return genText("Reload after language change","После смены языка перечитайте дерево");
    bool exists = mappingHasKey(base,CNS_EDITOR_VIEW);
    if (!exists && !mappingHasKey(changes,CNS_EDITOR_VIEW)) return gcReadError(id);
    string err = gcCheckTarget(prefix,number,id,exists);
    if (err != "") return err;
    string view = gcSystem(prefix)+"."+id+":";
    dyn_string paths = gcPaths(changes);
    for (int i=1; i<=dynlen(paths); i++) {
        string path = paths[i];
        if (path != CNS_EDITOR_VIEW) {
            string parent = gcParent(path);
            if (!mappingHasKey(changes,parent)) {
                if (!mappingHasKey(base,parent)) return gcReadError(gcFull(view,parent));
                if (parent != CNS_EDITOR_VIEW && !cns_nodeExists(view+parent)) return gcConflict(view+parent);
            }
        }
        err = gcCheckItem(prefix,view,path,base,changes[path]);
        if (err != "") return err;
    }
    return "";
}

string gcWriteItem(string prefix, string view, string path, int language, mapping &base, mapping wanted) {
    string full = gcFull(view,path);
    string failure = genText("Write failed. Check CNS permissions and the Event log — ",
                             "Запись отклонена. Проверьте права CNS и журнал Event — ")+full;
    string label = wanted["label"], tag = wanted["tag"];
    bool exists = mappingHasKey(base,path);
    langString names;
    if (exists) names = (langString)((dyn_string)base[path]["labels"]);
    else names = label;
    if ((!exists || base[path]["label"] != label) && setLangString(names,language,label) != 0) return failure;
    string target = tag == "" ? "" : prefix+tag;
    if (path == CNS_EDITOR_VIEW) {
        if (exists) {
            if (!cnsChangeViewDisplayNames(view,names)) return failure;
        } else {
            if (!cnsCreateView(view,names)) return failure;
            string viewDp = cns_createViewDp(view);
            if (viewDp == "" || !dpExists(viewDp)) return failure;
        }
    } else if (!exists) {
        string parent = gcFull(view,gcParent(path));
        if (!cns_createTreeOrNode(parent,gcLeaf(path),names,target,(int)wanted["type"])) return failure;
    } else {
        mapping old = base[path];
        if (label != old["label"] && !cnsChangeNodeDisplayNames(full,names)) return failure;
        if (tag != old["tag"] && !cnsChangeNodeData(full,target,(int)wanted["type"])) return failure;
    }
    mapping actual;
    string err = gcReadItem(prefix,view,path,actual);
    if (err != "") return err;
    if (!gcSame(actual,wanted) || jsonEncode(actual["labels"],true) != jsonEncode((dyn_string)names,true))
        return genText("Readback mismatch — ","Контрольное чтение не совпало — ")+full;
    return "";
}

// confirmed содержит только подтверждённые контрольным чтением пути. После
// ошибки не удаляем созданные узлы и не затираем их повторной записью.
string gcApply(string prefix, int number, int language, string id, mapping &base,
               mapping &changes, dyn_string &confirmed) {
    confirmed.clear();
    string err = gcCheck(prefix,number,language,id,base,changes);
    if (err != "") return err;
    string view = gcSystem(prefix)+"."+id+":";
    dyn_string paths = gcPaths(changes);
    for (int i=1; i<=dynlen(paths); i++) {
        string path = paths[i];
        if (!genSystemReady(prefix,number)) return genOffline(prefix);
        if (language != getActiveLang()) return gcConflict(view);
        err = gcCheckItem(prefix,view,path,base,changes[path]);
        if (err != "") return err;
        err = gcWriteItem(prefix,view,path,language,base,changes[path]);
        if (err != "") return err;
        confirmed.append(path);
    }
    return "";
}
