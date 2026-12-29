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
    return branch == CNS_EDITOR_VIEW || path == branch || path.startsWith(branch+".");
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
    blob data;
    int kind = 0;
    if (path == CNS_EDITOR_VIEW) {
        if (!cnsGetViewDisplayNames(view,names)) return gcReadError(view);
    } else {
        if (!cnsGetDisplayNames(full,names) || !cnsGetId(full,tag,kind) ||
            !cnsGetUserData(full,data)) return gcReadError(full);
    }
    item = makeMapping("label",(string)names,"labels",(dyn_string)names,
                       "tag",gcRelative(prefix,tag),"type",kind,"link",tag,"data",(string)data);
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
    return gcSame(left,right) && left["data"] == right["data"] && left["link"] == right["link"] &&
           jsonEncode(left["labels"],true) == jsonEncode(right["labels"],true);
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

// В разных представлениях одинаковые относительные пути независимы.
// Пустое назначение допустимо только у явной команды удаления.
string gcBranchDraft(mapping &base, mapping &target, string prefix, mapping job, mapping &draft) {
    string op = job["op"], source = job["source"], dest = job["dest"];
    string toPrefix = job["toPrefix"];
    bool sameView = prefix == toPrefix && job["id"] == job["toId"];
    bool whole = source == CNS_EDITOR_VIEW;
    if (!mappingHasKey(base,CNS_EDITOR_VIEW) || !mappingHasKey(base,source) || (!whole && !gcValidPath(source)))
        return genText("Select an existing node","Выберите существующий узел");
    if ((!whole && !mappingHasKey(target,CNS_EDITOR_VIEW)) || (!sameView && op != "copy" && op != "move"))
        return genText("Invalid target view","Недопустимое представление назначения");
    if (whole) {
        if (prefix == toPrefix || dest != CNS_EDITOR_VIEW || mappinglen(target) ||
            !gcValidId(job["toId"]) || !mappingHasKey(job,"settings"))
            return genText("Choose a new view in another system","Выберите новое представление в другой системе");
    } else if (op == "delete") {
        if (dest != "") return gcConflict(source);
    } else {
        if ((op != "rename" && op != "move" && op != "copy") || !gcValidPath(dest))
            return genText("Invalid destination path","Недопустимый путь назначения");
        string parent = gcParent(dest);
        if (sameView && gcUnder(parent,source))
            return genText("Cannot move into this branch","Нельзя выбрать саму ветку или её потомка");
        if (!mappingHasKey(target,parent))
            return genText("Parent not found — ","Не найден родитель — ")+parent;
        if (mappingHasKey(target,dest))
            return genText("Path already exists — ","Путь уже занят — ")+dest;
        if (sameView && op == "move" && gcParent(source) == parent)
            return genText("Choose a different parent","Выберите другого родителя");
        if (op == "rename" && gcParent(source) != parent) return gcConflict(dest);
    }
    mapping next = target;
    for (int i=1; i<=mappinglen(base); i++) {
        string path = mappingGetKey(base,i);
        if (!gcUnder(path,source)) continue;
        if (sameView && op != "copy") next.remove(path);
        if (op == "delete") continue;
        mapping item = base[path];
        if (prefix != toPrefix && item["link"] != "") {
            string link = item["link"];
            if (!genRelativeName(item["tag"]) || (link.contains(":") && !link.startsWith(prefix)))
                return genText("Check the source link — ","Проверьте исходную привязку — ")+path+" · "+link;
            if (link.startsWith(prefix)) link = substr(link,strlen(prefix));
            item["link"] = toPrefix+link;
        }
        if (whole) next[path] = item;
        else next[dest+substr(path,strlen(source))] = item;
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

// Сверяем в обе стороны, чтобы заметить и нового потомка, и исчезнувший узел.
// Изменения соседних веток не затрагивают операцию.
string gcMatchBranch(mapping &current, mapping &expected, string root) {
    for (int i=1; i<=mappinglen(current); i++) {
        string path = mappingGetKey(current,i);
        if (gcUnder(path,root) && !mappingHasKey(expected,path)) return gcConflict(path);
    }
    for (int i=1; i<=mappinglen(expected); i++) {
        string path = mappingGetKey(expected,i);
        if (gcUnder(path,root) && (!mappingHasKey(current,path) || !gcUnchanged(expected[path],current[path])))
            return gcConflict(path);
    }
    return "";
}

string gcMatchParents(mapping &current, mapping &base, string path) {
    while (path != CNS_EDITOR_VIEW) {
        path = gcParent(path);
        if (!mappingHasKey(current,path) || !gcUnchanged(base[path],current[path])) return gcConflict(path);
    }
    return "";
}

// В другом представлении разделители отображаемых путей могут отличаться.
// Проверяем переводы до создания первого узла.
string gcTransferNames(string view, mapping &expected, string dest) {
    langString separators;
    if (!cnsGetViewSeparators(view,separators)) return gcReadError(view);
    dyn_string parts = (dyn_string)separators;
    for (int i=1; i<=mappinglen(expected); i++) {
        string path = mappingGetKey(expected,i);
        if (!gcUnder(path,dest)) continue;
        dyn_string names = expected[path]["labels"];
        for (int j=1; j<=dynlen(names) && j<=dynlen(parts); j++) {
            if (parts[j] != "" && names[j].contains(parts[j]))
                return genText("Name contains the target separator — ",
                               "В подписи есть разделитель назначения — ")+view+path+" · "+names[j];
        }
    }
    return "";
}

// Для Dist запоминаем обе пары «имя системы, номер» до выбора представления.
// Нулевой номер в genSystemReady отключает сверку, поэтому здесь он запрещён.
string gcBranchReady(string prefix, int number, string toPrefix, int toNumber) {
    if (number < 1 || !genSystemReady(prefix,number)) return genOffline(prefix);
    if (toNumber < 1 || (prefix == toPrefix) != (number == toNumber) ||
        !genSystemReady(toPrefix,toNumber)) return genOffline(toPrefix);
    return "";
}

// Меняется только владелец ссылки. Никаких операций создания или удаления DP.
// Обе системы должны содержать одноимённую точку того же DPT и элемент того же типа.
string gcTransferLinks(string prefix, string toPrefix, mapping &expected, string dest) {
    for (int i=1; i<=mappinglen(expected); i++) {
        string path = mappingGetKey(expected,i);
        if (!gcUnder(path,dest)) continue;
        string tag = expected[path]["tag"];
        if (tag == "") continue;
        string fromTag = prefix+tag, toTag = toPrefix+tag;
        if (!genRelativeName(tag) || !dpExists(fromTag)) return gcReadError(fromTag);
        if (!dpExists(toTag)) return genText("Missing target DP/DPE — ","В назначении нет DP/DPE — ")+toTag+" · "+path;
        dyn_string parts = strsplit(tag,".");
        string dpt = dpTypeName(prefix+parts[1]);
        if (dpt == "" || dpTypeName(toPrefix+parts[1]) != dpt)
            return genText("Different DP type — ","Не совпадает тип DP — ")+toTag+" · "+path;
        if (dynlen(parts)>1) {
            int kind = dpElementType(fromTag);
            if (kind <= 0 || dpElementType(toTag) != kind)
                return genText("Different DPE type — ","Не совпадает тип DPE — ")+toTag+" · "+path;
        }
    }
    return "";
}

// Права принадлежат служебной DP представления. Не создаём её при чтении.
// Числовые ID разрешено перенести только для тех же групп на обеих сторонах.
string gcViewGroups(string prefix, dyn_int groups, dyn_string &names) {
    if (!dynlen(groups)) return "";
    dyn_uint ids;
    dyn_string labels;
    if (dpGet(prefix+"_Groups.UserId",ids,prefix+"_Groups.UserName",labels) != 0 ||
        dynlen(ids) != dynlen(labels)) return gcReadError(prefix+"_Groups");
    for (int i=1; i<=dynlen(groups); i++) {
        int index = dynContains(ids,groups[i]);
        if (index < 1 || labels[index] == "") return gcReadError(prefix+"_Groups #"+(string)groups[i]);
        names.append(labels[index]);
    }
    return "";
}

string gcViewSettings(string prefix, string view, mapping &settings) {
    langString separators;
    if (!cnsGetViewSeparators(view,separators)) return gcReadError(view);
    string dp = cns_viewNameToDpName(view,false);
    dyn_int groups;
    dyn_bit32 rights;
    dyn_string names;
    if (dp != "") {
        if (!dp.startsWith(prefix) || !dpExists(dp) || dpTypeName(dp) != "_CNS_Views" ||
            cns_viewDpToName(dp) != view) return gcReadError(view);
        if (dpGet(dp+".GroupIds",groups,dp+".GroupPermissions",rights) != 0 ||
            dynlen(groups) != dynlen(rights)) return gcReadError(dp);
        string err = gcViewGroups(prefix,groups,names);
        if (err != "") return err;
    }
    settings = makeMapping("dp",dp,"separators",(dyn_string)separators,
                           "groups",groups,"rights",rights,"names",names);
    return "";
}

string gcViewMatch(string prefix, string view, mapping &saved, string dp) {
    mapping current;
    string err = gcViewSettings(prefix,view,current);
    if (err != "") return err;
    if (current["dp"] != dp || jsonEncode(current["separators"],true) != jsonEncode(saved["separators"],true) ||
        jsonEncode(current["groups"],true) != jsonEncode(saved["groups"],true) ||
        jsonEncode(current["names"],true) != jsonEncode(saved["names"],true) ||
        jsonEncode(current["rights"],true) != jsonEncode(saved["rights"],true)) return gcConflict(view);
    return "";
}

// До создания проверяем свободный ID, включая служебные DP от старых представлений.
string gcFreeView(string prefix, int number, string id) {
    if (!gcValidId(id)) return genText("Invalid view ID — ","Недопустимый ID представления — ")+id;
    if (!genSystemReady(prefix,number)) return genOffline(prefix);
    string view = gcSystem(prefix)+"."+id+":";
    if (cns_viewExists(view) || cns_viewNameToDpName(view,false) != "")
        return genText("View ID already in use. Choose another ID — ",
                       "ID представления занят. Укажите другой ID — ")+view;
    return gcCheckTarget(prefix,number,id,false);
}

string gcCreateWhole(string prefix, int number, mapping &job, mapping &expected) {
    string target = job["toPrefix"], id = job["toId"];
    int peer = job["toNumber"];
    string view = gcSystem(target)+"."+id+":";
    mapping saved = job["settings"];
    string err = gcFreeView(target,peer,id);
    if (err != "") return err;
    err = gcBranchReady(prefix,number,target,peer);
    if (err != "") return err;
    langString labels = (langString)((dyn_string)expected[CNS_EDITOR_VIEW]["labels"]);
    langString separators = (langString)((dyn_string)saved["separators"]);
    if (!cnsCreateView(view,labels,separators))
        return genText("Cannot create view — ","Не удалось создать представление — ")+view;
    err = gcBranchReady(prefix,number,target,peer);
    if (err != "") return err;
    string dp = cns_createViewDp(view);
    if (dp == "" || !dp.startsWith(target) || !dpExists(dp) || dpTypeName(dp) != "_CNS_Views" ||
        cns_viewNameToDpName(view,false) != dp) return gcReadError(view);
    job["createdDp"] = dp;
    dyn_int groups = saved["groups"];
    dyn_bit32 rights = saved["rights"];
    if (dynlen(groups)) {
        err = gcBranchReady(prefix,number,target,peer);
        if (err != "") return err;
        if (dpSetWait(dp+".GroupIds",groups,dp+".GroupPermissions",rights) != 0)
            return genText("Cannot set view permissions — ","Не записаны права представления — ")+view;
    }
    err = gcViewMatch(target,view,saved,dp);
    if (err != "") return err;
    return gcCheckTarget(target,peer,id,true);
}

// Все корни входят в один план. Любой лишний или пропавший узел блокирует удаление.
string gcWholeState(string prefix, int number, mapping job, mapping &base, mapping &expected,
                    bool copied, bool removed) {
    string id = job["id"], toId = job["toId"], target = job["toPrefix"];
    int peer = job["toNumber"];
    string view = gcSystem(prefix)+"."+id+":", toView = gcSystem(target)+"."+toId+":";
    mapping saved = job["settings"], current;
    string err;
    if (copied) {
        err = gcCheckTarget(target,peer,toId,true);
        if (err != "") return err;
        err = gcRead(target,peer,toId,current);
        if (err != "") return err;
        err = gcMatchBranch(current,expected,CNS_EDITOR_VIEW);
        if (err != "") return toView+" · "+err;
        err = gcViewMatch(target,toView,saved,job["createdDp"]);
        if (err != "") return err;
    } else {
        err = gcFreeView(target,peer,toId);
        if (err != "") return err;
        // При тех же правах на новой копии её нельзя будет заполнить.
        dyn_int groups = saved["groups"];
        if (dynlen(groups) && !getBit(cns_getViewPermission(view),1))
            return genText("Copied permissions would block writing the new view — ",
                           "Права копии не позволят записать новое представление — ")+toView;
        dyn_string names;
        err = gcViewGroups(target,groups,names);
        if (err != "") return err;
        if (jsonEncode(names,true) != jsonEncode(saved["names"],true))
            return genText("View groups differ — ","Не совпадают группы представления — ")+toView;
    }
    err = gcTransferLinks(prefix,target,expected,CNS_EDITOR_VIEW);
    if (err != "") return err;
    if (removed) {
        err = gcCheckTarget(prefix,number,id,false);
        if (err != "") return err;
        if ((saved["dp"] != "" && dpExists(saved["dp"])) || cns_viewNameToDpName(view,false) != "")
            return gcConflict(view);
    } else {
        if (job["op"] == "move") {
            err = gcCheckTarget(prefix,number,id,true);
            if (err != "") return err;
        }
        err = gcViewMatch(prefix,view,saved,saved["dp"]);
        if (err != "") return err;
        err = gcRead(prefix,number,id,current);
        if (err != "") return err;
        err = gcMatchBranch(current,base,CNS_EDITOR_VIEW);
        if (err != "") return view+" · "+err;
    }
    return "";
}

// Сначала сверяем назначение. Источник читаем последним перед удалением.
// При копировании из другого представления достаточно права чтения источника.
string gcBranchState(string prefix, int number, int language, mapping job, mapping &base,
                     mapping &target, mapping &expected, bool copied, bool removed) {
    string id = job["id"], toId = job["toId"], source = job["source"], dest = job["dest"];
    if (language < 0 || language != getActiveLang()) return gcConflict(id);
    string toPrefix = job["toPrefix"];
    int toNumber = job["toNumber"];
    string view = gcSystem(prefix)+"."+id+":", toView = gcSystem(toPrefix)+"."+toId+":";
    mapping current;
    string err = gcBranchReady(prefix,number,toPrefix,toNumber);
    if (err != "") return err;
    if (source == CNS_EDITOR_VIEW) {
        err = gcWholeState(prefix,number,job,base,expected,copied,removed);
        if (err != "") return err;
        if (language != getActiveLang()) return gcConflict(id);
        return gcBranchReady(prefix,number,toPrefix,toNumber);
    }
    if (dest != "") {
        err = gcCheckTarget(toPrefix,toNumber,toId,true);
        if (err != "") return err;
        err = gcRead(toPrefix,toNumber,toId,current);
        if (err != "") return err;
        err = gcMatchParents(current,target,dest);
        if (err != "") return toView+" · "+err;
        if (copied) {
            err = gcMatchBranch(current,expected,dest);
            if (err != "") return toView+" · "+err;
        } else {
            if (mappingHasKey(current,dest)) return gcConflict(toView+dest);
            if (view != toView) {
                err = gcTransferNames(toView,expected,dest);
                if (err != "") return err;
            }
        }
    }
    if (view != toView || dest == "") {
        if (job["op"] != "copy") {
            err = gcCheckTarget(prefix,number,id,true);
            if (err != "") return err;
        }
        err = gcRead(prefix,number,id,current);
        if (err != "") return err;
    }
    err = gcMatchParents(current,base,source);
    if (err != "") return view+" · "+err;
    if (removed) {
        if (mappingHasKey(current,source)) return gcConflict(view+source);
    } else {
        err = gcMatchBranch(current,base,source);
        if (err != "") return view+" · "+err;
    }
    if (prefix != toPrefix) {
        err = gcTransferLinks(prefix,toPrefix,expected,dest);
        if (err != "") return err;
    }
    if (language != getActiveLang()) return gcConflict(id);
    return gcBranchReady(prefix,number,toPrefix,toNumber);
}

// При смене родителя WinCC OA 3.18 создаёт новые узлы. Берём все переводы,
// подготовленную привязку назначения и исходные бинарные свойства.
string gcCopyBranch(string prefix, int number, int language, mapping job, mapping &expected) {
    string toPrefix = job["toPrefix"], dest = job["dest"];
    int toNumber = job["toNumber"];
    string view = gcSystem(toPrefix)+"."+(string)job["toId"]+":";
    dyn_string paths = gcPaths(expected);
    for (int i=1; i<=dynlen(paths); i++) {
        string path = paths[i];
        if (path == CNS_EDITOR_VIEW || !gcUnder(path,dest)) continue;
        string full = view+path;
        string check = gcBranchReady(prefix,number,toPrefix,toNumber);
        if (check != "") return check;
        if (language != getActiveLang() || cns_nodeExists(full)) return gcConflict(full);
        mapping row = expected[path];
        langString names = (langString)((dyn_string)row["labels"]);
        if (!cns_createTreeOrNode(gcFull(view,gcParent(path)),gcLeaf(path),names,row["link"],(int)row["type"]))
            return genText("Cannot create — ","Не удалось создать — ")+full;
        if (row["data"] != "") {
            mapping actual;
            string err = gcReadItem(toPrefix,view,path,actual);
            if (err != "") return err;
            mapping empty = row;
            empty["data"] = "";
            if (!gcUnchanged(actual,empty)) return gcConflict(full);
            err = gcBranchReady(prefix,number,toPrefix,toNumber);
            if (err != "") return err;
            blob data = (blob)row["data"];
            if (!cnsSetUserData(full,data)) return genText("Cannot copy properties — ","Не перенесены свойства — ")+full;
        }
    }
    return "";
}

string gcBranch(string prefix, int number, int language, mapping &base, mapping &target, mapping job, bool apply) {
    string id = job["id"], toId = job["toId"], toPrefix = job["toPrefix"];
    string op = job["op"], source = job["source"], dest = job["dest"];
    if (!gcValidId(id) || !gcValidId(toId)) return gcReadError(id+" → "+toId);
    mapping expected;
    string err = gcBranchDraft(base,target,prefix,job,expected);
    if (err != "") return err;
    err = gcBranchState(prefix,number,language,job,base,target,expected,false,false);
    if (err != "" || !apply) return err;
    string view = gcSystem(prefix)+"."+id+":", toView = gcSystem(toPrefix)+"."+toId+":";
    bool whole = source == CNS_EDITOR_VIEW;
    string destination = gcFull(toView,dest);
    if (op == "move" || op == "copy") {
        if (whole) err = gcCreateWhole(prefix,number,job,expected);
        if (err == "") err = gcCopyBranch(prefix,number,language,job,expected);
        if (err == "") err = gcBranchState(prefix,number,language,job,base,target,expected,true,false);
        if (err != "") {
            string hint = op == "copy" ? genText("Check the copy at ","Проверьте копию по пути ") :
                          genText("Source deletion skipped. Check the copy at ","Источник не удалялся. Проверьте копию по пути ");
            return hint+destination+" · "+err;
        }
        if (op == "copy") return "";
    }
    err = gcBranchReady(prefix,number,toPrefix,job["toNumber"]);
    if (err != "") return err;
    if (language != getActiveLang()) return gcConflict(id);
    if (whole) {
        if (op != "move" || prefix == toPrefix || dest != CNS_EDITOR_VIEW) return gcConflict(view);
        mapping saved = job["settings"];
        // Штатная обёртка удаляет также служебную DP. Для представления без
        // неё используем только CNS API. Привязанные DP/DPE не удаляются.
        bool ok;
        if (saved["dp"] == "") ok = cnsDeleteView(view);
        else ok = cns_deleteView(view);
        if (!ok) return genText("View deletion not confirmed — ","Удаление представления не подтверждено — ")+view+
            genText(". Check the copy — ",". Проверьте копию — ")+toView;
    } else if (op == "rename") {
        if (!cnsChangeNodeName(view+source,gcLeaf(dest)))
            return genText("ID change failed — ","Не удалось изменить ID — ")+view+source;
    } else if (op == "delete" || op == "move") {
        if (!cnsDeleteTree(view+source)) {
            string warning = genText("Deletion not confirmed — ","Удаление не подтверждено — ")+view+source;
            if (op == "move") warning += genText(". Copy created at ",". Копия создана по пути ")+toView+dest;
            return warning;
        }
    }
    return gcBranchState(prefix,number,language,job,base,target,expected,dest!="",true);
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
