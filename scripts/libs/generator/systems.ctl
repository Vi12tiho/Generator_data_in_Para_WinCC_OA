#uses "generator/locale.ctl"
#uses "dist.ctl"

// Внутри панели система всегда имеет вид «Имя:». Пустое или потерянное имя
// нельзя подставлять в адрес DPE — WinCC OA тогда обратится к местной системе.
dyn_string genSystems() {
    dyn_string systems = makeDynString(getSystemName()), names;
    dyn_uint ids;
    if (isDistributed() && getSystemNamesConnected(names,ids) == 0) {
        for (int i = 1; i <= dynlen(names); i++) {
            string prefix = names[i];
            if (prefix != "" && !systems.contains(prefix) && getSystemId(prefix) == ids[i])
                systems.append(prefix);
        }
    }
    return systems;
}

bool genSystemReady(string prefix, int expectedId = 0) {
    if (prefix == "" || !prefix.endsWith(":")) return false;
    int id = getSystemId(prefix);
    if (id < 1 || (expectedId != 0 && expectedId != id) || getSystemName(id) != prefix) return false;
    if (id == getSystemId()) return true;
    dyn_string systems = genSystems();
    return systems.contains(prefix);
}

string genOffline(string prefix) {
    return genText("System unavailable or changed. Select it again — ",
                   "Система недоступна или изменилась. Выберите её заново — ") + prefix;
}

// Используется также скриптами без панели, которые передают короткие имена.
string genOwner(string tag) {
    int pos = strpos(tag,":");
    return pos < 0 ? getSystemName() : substr(tag,0,pos+1);
}

bool genRelativeName(string name) {
    return name != "" && strpos(name,":") < 0 && strpos(name,"@") < 0 &&
           strpos(name,"*") < 0 && strpos(name,"?") < 0 && strpos(name,"[") < 0;
}

string genLocalOnly(string action) {
    return action + genText(" — run the generator on the target system",
                            " — запустите генератор в системе назначения");
}

// dpTypeGet в 3.18 читает только местные типы. Для чужого типа строим дерево
// по одной его DP. Внутри ссылочного узла оставляем ссылку, а не копию его детей.
int genReadType(string prefix, string name, dyn_dyn_string &elements, dyn_dyn_int &types) {
    if (!genRelativeName(name)) return -1;
    if (prefix == getSystemName()) return dpTypeGet(name,elements,types,false);
    if (prefix == "" || getSystemId(prefix) < 1) return -1;
    dyn_string points = dpNames(prefix + "*",name,false);
    if (!dynlen(points) || genOwner(points[1]) != prefix) return -1;
    string root = points[1] + ".";
    dyn_string tags = dpNames(root + "**");
    if (!dynlen(tags) || !tags.contains(root)) return -1;
    // dpNames сортирует по алфавиту. Собираем ветви по ID элементов, чтобы
    // повторная выгрузка не предлагала переставить поля обычного DPT.
    mapping pathsById, sortKeys;
    dyn_string order;
    dynSort(tags);
    for (int i = 1; i <= dynlen(tags); i++) {
        string tag = tags[i];
        if (strpos(tag,root) != 0) return -1;
        unsigned dpId;
        int elId;
        if (!dpGetId(tag,dpId,elId)) return -1;
        string key;
        if (tag != root) {
            dyn_string pieces = strsplit(substr(tag,strlen(root)),".");
            string parent = root;
            for (int j = 1; j < dynlen(pieces); j++)
                parent += (j == 1 ? "" : ".") + pieces[j];
            if (!mappingHasKey(sortKeys,parent)) return -1;
            key = sortKeys[parent];
        }
        string part;
        sprintf(part,"%010d",elId);
        key += part;
        sortKeys[tag] = key;
        order.append(key);
        pathsById[key] = tag;
    }
    dynSort(order);
    elements.clear();
    types.clear();
    string children;
    for (int i = 1; i <= dynlen(order); i++) {
        string tag = pathsById[order[i]];
        if (children != "" && strpos(tag,children) == 0) continue;
        string path = substr(tag,strlen(root));
        dyn_string parts = strsplit(path,".");
        int depth = tag == root ? 1 : dynlen(parts)+1;
        string ref = dpTypeRefName(tag);
        int kind = ref == "" ? dpElementType(tag) : DPEL_TYPEREF;
        if (kind <= 0) return -1;
        dyn_string row;
        dyn_int codes;
        for (int j = 1; j < depth; j++) { row.append(""); codes.append(0); }
        row.append(depth == 1 ? name : parts[depth-1]);
        codes.append(kind);
        if (ref != "") {
            row.append(ref);
            children = tag == root ? root : tag + ".";
        }
        elements.append(row);
        types.append(codes);
    }
    return 0;
}

// Сравнение по пути не зависит от порядка, в котором Dist вернул элементы.
mapping reviewTypePaths(dyn_dyn_string elements, dyn_dyn_int types) {
    mapping paths;
    dyn_string levels;
    for (int i = 1; i <= dynlen(types); i++) {
        int depth = dynlen(types[i]);
        while (dynlen(levels) > depth) dynRemove(levels, dynlen(levels));
        for (int j = 1; j <= depth; j++)
            if (elements[i][j] != "") levels[j] = elements[i][j];
        string path = ".";
        for (int j = 2; j <= depth; j++) path += (j == 2 ? "" : ".") + levels[j];
        string kind = (string)types[i][depth];
        if (types[i][depth] == DPEL_TYPEREF) kind += " → " + elements[i][depth+1];
        paths[path] = kind;
    }
    return paths;
}

string genRemoteTypeCheck(string prefix, string name, dyn_dyn_string &elements, dyn_dyn_int &types) {
    dyn_dyn_string actualNames;
    dyn_dyn_int actualTypes;
    if (genReadType(prefix,name,actualNames,actualTypes) != 0) {
        dyn_string names = dpTypes(name,getSystemId(prefix),true);
        if (!names.contains(name))
            return name + genText(" is missing. Select it and use Write to → Send selected DPTs",
                                  " отсутствует. Отметьте тип и выберите «Запись в» → «Передать выбранные DPT»");
        return name + genText(" — verification requires an existing DP. Create the first DP separately with Verify DPTs unchecked",
                              " — для сверки нужна DP. Первую точку создайте отдельно без флажка «Проверить DPT»");
    }
    mapping expected = reviewTypePaths(elements,types), actual = reviewTypePaths(actualNames,actualTypes);
    bool same = mappinglen(expected) == mappinglen(actual);
    for (int i = 1; same && i <= mappinglen(expected); i++) {
        string path = mappingGetKey(expected,i);
        same = mappingHasKey(actual,path) && expected[path] == actual[path];
    }
    if (!same) return name + genText(" — different structure. To add DPEs, use Write to → Send selected DPTs",
                                     " — структура отличается. Для добавления DPE выберите «Запись в» → «Передать выбранные DPT»");
    return "";
}
