#uses "generator/locale.ctl"

// Выполнять выражение при разборе нельзя. Сигнатуры пользовательских функций
// читаем только из настроек проекта панели, отдельно для каждой системы.
mapping sgProjectCalls(string owner) {
    mapping empty;
    string path=PROJ_PATH+"config/generator-dp-functions.json", raw;
    if (!isfile(path) || getFileSize(path)>1048576 || !fileToString(path,raw)) return empty;
    anytype decoded=jsonDecode(raw);
    dyn_errClass errors=getLastError();
    if (dynlen(errors) || getType(decoded)!=MAPPING_VAR) return empty;
    mapping systems=decoded;
    string key=strrtrim(owner,":");
    if (!mappingHasKey(systems,key) || getType(systems[key])!=MAPPING_VAR) return empty;
    return systems[key];
}

string sgTrim(string value) {return strltrim(strrtrim(value));}

bool sgArrayKind(int kind) {
    return kind==DPEL_DYN_INT || kind==DPEL_DYN_UINT || kind==DPEL_DYN_LONG || kind==DPEL_DYN_ULONG ||
           kind==DPEL_DYN_FLOAT || kind==DPEL_DYN_BOOL || kind==DPEL_DYN_STRING || kind==DPEL_DYN_LANGSTRING;
}

// Набор проверен в Event 3.18. Сам по себе checkScript пропускает неизвестные
// вызовы, неправильное число аргументов и несуществующие переменные.
string sgExpression(string expr, int count, string owner=getSystemName(), int globalCount=0,
                    mapping kinds=makeMapping(), int output=0) {
    const mapping builtin=makeMapping("abs",1,"fabs",1,"sqrt",1,"pow",2,"exp",1,"log",1,"log10",1,
        "sin",1,"cos",1,"tan",1,"asin",1,"acos",1,"atan",1,"atan2",2,"floor",1,"ceil",1,"fmod",2,
        "dynlen",1,"dynContains",2,"dynSum",1,"dynMin",1,"dynMax",1,"dynAvg",1,
        "strlen",1,"strpos",2,"substr",3,"getBit",2);
    const dyn_string casts=makeDynString("int","uint","long","ulong","float","bool","string","bit32","bit64","time","char");
    const dyn_string pairs=makeDynString("==","!=","<=",">=","<<",">>","&&","||","++","--");
    const string digits="0123456789", letters="abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_";
    string bad=genText("Check the expression, operators and input numbers p1 … pN, g1 … gN",
                       "Проверьте формулу, операторы и номера входов p1 … pN, g1 … gN");
    int n=strlen(expr);
    if (n==0 || n>4096) return bad;
    mapping project;
    bool loaded=false;
    // Для каждой открытой скобки храним число аргументов. Минус один означает
    // группировку, минус два — индекс массива. Грамматику CTRL проверит checkScript.
    dyn_int arity, commas, starts;
    dyn_string calls;
    int depth=0;
    for (int i=0;i<n;i++) {
        string c=substr(expr,i,1), pair=i+1<n ? substr(expr,i,2) : "";
        if (c==" " || c=="\t") continue;
        if (c=="\"") {
            for (i++;i<n;i++) {
                string ch=substr(expr,i,1);
                if (ch=="\"") break;
                if (ch=="\\") {
                    if (++i>=n || strpos("\\\"nrt",substr(expr,i,1))<0) return bad;
                } else if (ch=="\n" || ch=="\r") return bad;
            }
            if (i>=n) return bad;
            continue;
        }
        if (c==")" || c=="]") {
            if (!depth || (arity[depth]==-2)!=(c=="]")) return bad;
            int expected=arity[depth];
            if (expected==-2) {
                string subscript=sgTrim(substr(expr,starts[depth],i-starts[depth]));
                if (regexpIndex("^([+]?0+|-[0-9]+)$",subscript)==0)
                    return genText("Array indices start at 1","Индексы массива начинаются с 1");
            }
            if (expected>=0) {
                int used=sgTrim(substr(expr,starts[depth],i-starts[depth]))=="" ? 0 : commas[depth]+1;
                if (expected!=used && !(calls[depth]=="substr" && used==2)) {
                    if (calls[depth]=="substr") return genText("substr requires 2 or 3 arguments","Для substr нужны 2 или 3 аргумента");
                    return calls[depth]+genText(" requires this many arguments: "," — ожидается аргументов: ")+(string)expected;
                }
            }
            depth--;
            continue;
        }
        if (c==",") {
            if (!depth || arity[depth]<0) return bad;
            commas[depth]++;
            continue;
        }
        // Запрещаем присваивания, комментарии, директивы и дополнительные операторы CTRL.
        if (pair=="//" || pair=="/*" || pair=="*/") return bad;
        if (pairs.contains(pair)) { i++;continue; }
        if (strpos("+-*/%&|^~!<>?:",c)>=0) continue;
        int start=i;
        if (strpos(digits,c)>=0) {
            if (pair=="0x" || pair=="0X") {
                i+=2;
                while (i<n && strpos(digits+"abcdefABCDEF",substr(expr,i,1))>=0) i++;
                if (i==start+2) return bad;
            } else {
                while (i<n && strpos(digits,substr(expr,i,1))>=0) i++;
                if (i<n && substr(expr,i,1)==".") {
                    i++; start=i;
                    while (i<n && strpos(digits,substr(expr,i,1))>=0) i++;
                    if (i==start) return bad;
                }
            }
            i--;
            continue;
        }
        int args=c=="[" ? -2 : -1;
        string name;
        if (strpos(letters,c)>=0) {
            while (i<n && strpos(letters+digits,substr(expr,i,1))>=0) i++;
            name=substr(expr,start,i-start);
            if (regexpIndex("^[pg][0-9]+$",name)==0) {
                string index=substr(name,1);
                int limit=c=="p" ? count : globalCount;
                if (strlen(index)>8 || substr(index,0,1)=="0" || (int)index>limit)
                    return name+genText(" is outside the input list"," отсутствует в списке входов");
                while (i<n && (substr(expr,i,1)==" " || substr(expr,i,1)=="\t")) i++;
                if (i<n && substr(expr,i,1)=="(") return bad;
                if (mappingHasKey(kinds,name)) {
                    int kind=kinds[name];
                    bool array=sgArrayKind(kind);
                    if ((i<n && substr(expr,i,1)=="[" && !array) ||
                        (depth && strpos(calls[depth],"dyn")==0 && mappingHasKey(builtin,calls[depth]) &&
                         !commas[depth] && !array && starts[depth]<=start &&
                         sgTrim(substr(expr,starts[depth],start-start))=="" && (i==n || strpos(",)",substr(expr,i,1))>=0)))
                        return name+genText(" must be an array"," должен быть массивом");
                    if (output && sgTrim(expr)==name && kind!=output &&
                        (array || sgArrayKind(output) || kind==DPEL_STRING || output==DPEL_STRING))
                        return name+genText(" has a different type than the output"," имеет другой тип, чем выход");
                }
                i--; continue;
            }
            if (name=="true" || name=="false" || name=="TRUE" || name=="FALSE") {i--;continue;}
            if (casts.contains(name) && start>0 && substr(expr,start-1,1)=="(" && i<n && substr(expr,i,1)==")") {i--;continue;}
            while (i<n && (substr(expr,i,1)==" " || substr(expr,i,1)=="\t")) i++;
            if (i>=n || substr(expr,i,1)!="(") return bad;
            if (mappingHasKey(builtin,name)) args=builtin[name];
            else {
                if (!loaded) {project=sgProjectCalls(owner);loaded=true;}
                if (!mappingHasKey(project,name) || getType(project[name])!=INT_VAR || (int)project[name]<0 ||
                    (int)project[name]>128 || name=="system" || name=="eval" || name=="exit" || name=="dpSet" || name=="dpSetWait")
                    return genText("Function not registered for ","Функция не зарегистрирована для ")+owner+" "+name;
                args=project[name];
            }
        } else if (c!="(" && c!="[") return bad;
        if (++depth>64) return bad;
        if (depth>dynlen(arity)) {arity.append(0);commas.append(0);starts.append(0);calls.append("");}
        arity[depth]=args;commas[depth]=0;starts[depth]=i+1;calls[depth]=name;
    }
    if (depth) return bad;
    // Проверяем синтаксис без вычисления выражения и вызова проектных функций.
    string head="anytype main(){return ";
    int pos;
    bool ok=checkScript(head+expr+";}",pos);
    dyn_errClass errors=getLastError();
    if (!ok || dynlen(errors)) return bad+(pos>strlen(head) ? genText(" at position "," в позиции ")+(string)(pos-strlen(head)) : "");
    return "";
}
