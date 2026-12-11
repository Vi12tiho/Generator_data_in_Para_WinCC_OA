#uses "generator/import.ctl"

// Для больших файлов держим снимок исходного текста по частям. При переключении
// в mapping разворачиваем только одну часть. DPT и версия общие для всех DP.
const int PARA_PAGE_BYTES = 12 * 1024 * 1024;

// Разделитель — запятая между двумя целыми DP. Проверка через jsonDecode
// исключает ложные границы внутри строки, отдельного DPE или конфига.
int paraPageBoundary(string &text) {
    int offset = strlen(text) - 524288;
    if (offset < 0) offset = 0;
    string tail = substr(text,offset);
    string ws = "[ \t\r\n]*";
    string key = "," + ws + "\"[^\".]+\"" + ws + ":" + ws + "[{]" + ws;
    int pos = regexpIndex(key + "\"dpType\"" + ws + ":",tail);
    if (pos < 0) pos = regexpIndex("," + ws + "\"[^\"._][^\".]*\"" + ws + ":" + ws + "[{]",tail);
    // regexpIndex и mid работают в символах, substr и strlen — в байтах UTF-8.
    return pos < 0 ? -1 : strlen(text) - strlen(tail.mid(pos));
}

// Все части проверяются до показа первой. В том числе документ с DPT после DP.
string inspectParaPage(string &raw, mapping &header, mapping &seen, int &count, bool last) {
    anytype value = jsonDecode(raw);
    dyn_errClass errors = getLastError();
    if (dynlen(errors) || getType(value) != MAPPING_VAR)
        return genText("Invalid or incomplete JSON", "Некорректный или неполный JSON");
    mapping doc = value;
    value = makeMapping();
    if (!mappingHasKey(doc,KEY_DP) || getType(doc[KEY_DP]) != MAPPING_VAR)
        return genText("Expected a DP object", "Ожидается объект DP");
    dyn_string keys = makeDynString(KEY_FORMAT_VERSION,KEY_DPT);
    for (int i = 1; i <= dynlen(keys); i++) {
        string key = keys[i];
        if (!mappingHasKey(doc,key)) continue;
        if (mappingHasKey(header,key)) return genText("Repeated section ", "Повторяется раздел ") + key;
        header[key] = doc[key];
    }
    // Перед искусственным закрытием скобок добавили служебный ключ.
    // Он должен попасть именно в DP, иначе разделитель найден в другом объекте.
    if (!last && !mappingHasKey(doc[KEY_DP],".#part"))
        return genText("Cannot separate DP records", "Не удалось разделить записи DP");
    dyn_string names = mappingKeys(doc[KEY_DP]);
    count = dynlen(names);
    for (int i = 1; i <= dynlen(names); i++) {
        string name = names[i];
        if (!last && name == ".#part") { count--; continue; }
        if (mappingHasKey(seen,name)) return genText("Repeated point ", "Повторяется точка ") + name;
        seen[name] = true;
    }
    return "";
}

string readParaPages(string path, dyn_string &pages, dyn_int &sizes, mapping &types, string &warning, bool &cancel, shape progress) {
    file inputFile = fopen(path,"rb");
    if (!inputFile) return genText("Cannot open file", "Не удалось открыть файл");
    string rest, line, reason;
    mapping seen, header;
    int partCount;
    try {
        while (true) {
            if (cancel) return genText("Reading cancelled","Чтение отменено");
            dyn_string chunks = makeDynString(), lines = makeDynString();
            chunks.append(rest);
            int length = strlen(rest);
            int steps = 0;
            // Читаем с ограниченным буфером, включая компактные JSON в одну строку.
            int target = length < PARA_PAGE_BYTES ? PARA_PAGE_BYTES : length + 524288;
            while (length < target) {
                int bytes = fgets(line,65535,inputFile);
                if (bytes <= 0) break;
                lines.append(line);
                length += bytes;
                steps++;
                if (dynlen(lines) >= 2048) {
                    chunks.append(strjoin(lines,""));
                    lines = makeDynString();
                    if (steps % 16384 == 0) {
                        delay(0,1);
                        if (cancel) return genText("Reading cancelled","Чтение отменено");
                    }
                }
            }
            if (dynlen(lines)) chunks.append(strjoin(lines,""));
            string text = strjoin(chunks,"");
            chunks = makeDynString();
            bool last = feof(inputFile) != 0;
            if (ferror(inputFile) || (!last && !steps)) return genText("File read error", "Ошибка чтения файла");
            int cut = last ? -1 : paraPageBoundary(text);
            if (!last && cut < 0) {
                // Если в конце части нет границы, дочитываем следующий блок.
                if (length > 2*PARA_PAGE_BYTES)
                    return genText("No DP boundary found in a large JSON block", "Не найдена граница DP в большом блоке JSON");
                rest = text;
                continue;
            }
            string raw = last ? text : substr(text,0,cut) + ",\".#part\":true}}";
            rest = last ? "" : "{\"DP\":{" + substr(text,cut+1);
            reason = inspectParaPage(raw,header,seen,partCount,last);
            if (reason != "") return reason;
            if (cancel) return genText("Reading cancelled","Чтение отменено");
            if (!last) raw = substr(text,0,cut) + "}}";
            pages.append(raw);
            sizes.append(partCount);
            progress.text(genText("Checking JSON. Parts read — ", "Проверка JSON. Прочитано частей — ") + (string)dynlen(pages));
            if (last) break;
            delay(0,1);
        }
    } finally {
        fclose(inputFile);
    }
    // Валидируем DPT и версию тем же кодом, что для небольших файлов.
    string result = readParaHeader(header,types,warning);
    if (result == "" && !mappinglen(seen) && !mappinglen(types))
        result = genText("The file contains no types or points", "В файле нет типов и точек");
    return result;
}
