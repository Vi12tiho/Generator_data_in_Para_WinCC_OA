#uses "generator/import.ctl"

// Для больших файлов держим снимок исходного текста по частям. При переключении
// в mapping разворачиваем только одну часть. DPT и версия общие для всех DP.
const int PARA_PAGE_BYTES = 12 * 1024 * 1024;
const int PARA_READ_BLOCK_BYTES = 1024 * 1024;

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

// На границе блока возвращаем неполный символ UTF-8 в поток: кириллица и эмодзи
// должны попасть в строку целиком, в том числе в компактном JSON без переводов строк.
int readParaBlock(file inputFile, int wanted, string &chunk) {
    blob block;
    int bytes = fread(inputFile,block,wanted);
    if (ferror(inputFile)) return -1;
    if (bytes <= 0) return feof(inputFile) ? 0 : -1;
    if (bytes == wanted) {
        for (int tail = 1; tail <= 4; tail++) {
            uint octet;
            if (blobGetValue(block,bytes-tail,octet,1) != 0) return -1;
            if (octet < 128) break;
            if (octet < 192) continue;
            int width = octet < 224 ? 2 : (octet < 240 ? 3 : 4);
            if (width > tail) {
                if (fseek(inputFile,-tail,SEEK_CUR) != 0) return -1;
                bytes -= tail;
            }
            break;
        }
    }
    if (blobGetValue(block,0,chunk,bytes) != 0 || strlen(chunk) != bytes) return -1;
    return bytes;
}

string scanParaPages(file inputFile, dyn_string &pages, dyn_int &sizes, mapping &types, string &warning, bool &cancel, shape progress, int total = 0) {
    int readBytes = 0;
    string rest;
    mapping seen, header;
    int partCount;
    while (true) {
        if (cancel) return genText("Reading cancelled","Чтение отменено");
        int length = strlen(rest);
        int target = length < PARA_PAGE_BYTES ? PARA_PAGE_BYTES : length + 524288;
        // Буферы по 1 МиБ ограничивают временные копии во время преобразования blob в строку.
        dyn_string chunks = makeDynString(rest);
        rest = "";
        while (length < target) {
            int wanted = target - length;
            if (wanted > PARA_READ_BLOCK_BYTES) wanted = PARA_READ_BLOCK_BYTES;
            // Даже когда до границы остался один байт, дочитываем символ целиком.
            if (wanted < 4) wanted = 4;
            string chunk;
            int bytes = readParaBlock(inputFile,wanted,chunk);
            if (bytes < 0) return genText("File read error", "Ошибка чтения файла");
            if (!bytes) break;
            chunks.append(chunk);
            length += bytes;
            readBytes += bytes;
            if (total > 0) progress.text(genText("Reading JSON · ","Чтение JSON · ") +
                (string)((readBytes-1) / PARA_READ_BLOCK_BYTES + 1) + "/" +
                (string)((total-1) / PARA_READ_BLOCK_BYTES + 1) + genText(" MiB"," МиБ"));
            delay(0,1);
            if (cancel) return genText("Reading cancelled","Чтение отменено");
        }
        string text = strjoin(chunks,"");
        chunks.clear();
        bool last = feof(inputFile) != 0;
        int cut = last ? -1 : paraPageBoundary(text);
        if (!last && cut < 0) {
            // Если в конце части нет границы, дочитываем следующий блок.
            if (length > 2*PARA_PAGE_BYTES)
                return genText("No DP boundary found in a large JSON block", "Не найдена граница DP в большом блоке JSON");
            rest = text;
            delay(0,1);
            continue;
        }
        string raw = last ? text : substr(text,0,cut) + ",\".#part\":true}}";
        rest = last ? "" : "{\"DP\":{" + substr(text,cut+1);
        string reason = inspectParaPage(raw,header,seen,partCount,last);
        if (reason != "") return reason;
        if (cancel) return genText("Reading cancelled","Чтение отменено");
        if (!last) raw = substr(text,0,cut) + "}}";
        pages.append(raw);
        sizes.append(partCount);
        progress.text(genText("Checking JSON. Parts read — ", "Проверка JSON. Прочитано частей — ") + (string)dynlen(pages));
        if (last) break;
        delay(0,1);
    }
    // Валидируем DPT и версию тем же кодом, что для небольших файлов.
    string result = readParaHeader(header,types,warning);
    if (result == "" && !mappinglen(seen) && !mappinglen(types))
        result = genText("The file contains no types or points", "В файле нет типов и точек");
    return result;
}

string readParaPages(string path, dyn_string &pages, dyn_int &sizes, mapping &types, string &warning, bool &cancel, shape progress) {
    file inputFile = fopen(path,"rb");
    if (!inputFile) return genText("Cannot open file", "Не удалось открыть файл");
    string reason;
    try {
        reason = scanParaPages(inputFile,pages,sizes,types,warning,cancel,progress,getFileSize(path));
    } finally {
        fclose(inputFile);
    }
    return reason;
}
