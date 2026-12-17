#uses "generator/locale.ctl"
// Фрагменты сравнения сохраняют пробелы и переводы строк. Соединение старой и новой сторон
// по отдельности даёт исходные тексты, в том числе для кириллицы и повторяющихся слов.
void reviewAppendPart(dyn_dyn_string &parts, string op, string value) {
    if (value == "") return;
    int last = dynlen(parts);
    if (last && parts[last][1] == op) parts[last][2] += value;
    else parts.append(makeDynString(op, value));
}

dyn_string reviewTokens(string value, bool lines) {
    dyn_string tokens;
    if (value == "") return tokens;
    if (lines) {
        tokens = strsplit(value, "\n");
        if (strjoin(tokens, "\n") != value) return makeDynString(value);
        for (int i = 1; i < dynlen(tokens); i++) tokens[i] += "\n";
        return tokens;
    }
    int start = 0, length = uniStrLen(value);
    while (start < length) {
        dyn_string match;
        int pos = regexpSplit("\\w+|\\s+|[^\\w\\s]+", value, match, makeMapping("startPosition",start));
        if (pos != start || !dynlen(match) || match[1] == "") return makeDynString(value);
        tokens.append(match[1]);
        start += uniStrLen(match[1]);
    }
    return tokens;
}

string reviewTokenRange(dyn_string &tokens, int first, int last) {
    dyn_string slice;
    for (int i = first; i <= last; i++) slice.append(tokens[i]);
    return strjoin(slice,"");
}

dyn_dyn_string reviewDiffParts(string before, string after, bool &coarse) {
    dyn_dyn_string parts;
    coarse = false;
    if (before == after) { reviewAppendPart(parts,"=",before); return parts; }
    // Длинный текст сравниваем по строкам. Для сильно отличающихся середин ограничиваем матрицу LCS.
    bool lines = strlen(before) + strlen(after) > 16384;
    dyn_string old = reviewTokens(before,lines), next = reviewTokens(after,lines);
    int a = 1, b = 1, endA = dynlen(old), endB = dynlen(next);
    while (a <= endA && b <= endB && old[a] == next[b]) { a++; b++; }
    reviewAppendPart(parts,"=",reviewTokenRange(old,1,a-1));
    while (endA >= a && endB >= b && old[endA] == next[endB]) { endA--; endB--; }
    int m = endA-a+1, n = endB-b+1;
    bool bounded = n > 0 && m > 12000 / n;
    coarse = lines || bounded;
    if (m > 0 && n > 0 && !bounded) {
        dyn_dyn_int lcs;
        dyn_int zero;
        zero[n+1] = 0; lcs[m+1] = zero;
        for (int i = m; i >= 1; i--) {
            dyn_int row = zero, below = lcs[i+1];
            for (int j = n; j >= 1; j--)
                row[j] = old[a+i-1] == next[b+j-1] ? below[j+1]+1 :
                         (below[j] >= row[j+1] ? below[j] : row[j+1]);
            lcs[i] = row;
        }
        int i = 1, j = 1;
        while (i <= m && j <= n) {
            if (old[a] == next[b]) { reviewAppendPart(parts,"=",old[a]); a++; b++; i++; j++; }
            else if (lcs[i+1][j] >= lcs[i][j+1]) { reviewAppendPart(parts,"-",old[a]); a++; i++; }
            else { reviewAppendPart(parts,"+",next[b]); b++; j++; }
        }
    }
    reviewAppendPart(parts,"-",reviewTokenRange(old,a,endA));
    reviewAppendPart(parts,"+",reviewTokenRange(next,b,endB));
    reviewAppendPart(parts,"=",reviewTokenRange(old,endA+1,dynlen(old)));
    return parts;
}

// В сравнении CTRL строки с кавычками представлены в формате JSON.
// В окне показываем сам текст, сохраняя различие между пустой строкой и двумя кавычками.
string reviewDisplayString(string value) {
    int length = strlen(value);
    if (length <= 2 || substr(value,0,1) != "\"" || substr(value,length-1) != "\"") return value;
    mapping decoded = jsonDecode("{\"v\":" + value + "}");
    if (mappingHasKey(decoded,"v") && getType(decoded["v"]) == STRING_VAR && decoded["v"] != "\"\"")
        return decoded["v"];
    return value;
}

// Значения и имена из JSON попадают в HTML только как текст.
string reviewEscape(string value) {
    strreplace(value,"&","&amp;");
    strreplace(value,"<","&lt;");
    strreplace(value,">","&gt;");
    return value;
}

string reviewMark(string op, string value) {
    string safe = reviewEscape(value);
    if (op == "-") return "<span style='background-color:#ffe1de;color:#77231e;text-decoration:line-through'>" + safe + "</span>";
    if (op == "+") return "<span style='background-color:#d7f3df;color:#164b2c;text-decoration:underline'>" + safe + "</span>";
    return safe;
}

string reviewDetailHtml(string tag, string field, string before, string after, string status, bool result, string note, bool comparing = false) {
    string left, right;
    bool coarse = false;
    if (status == "~" && before != after) {
        dyn_dyn_string parts = reviewDiffParts(before,after,coarse);
        for (int i = 1; i <= dynlen(parts); i++) {
            string op = parts[i][1], fragment = reviewMark(op,parts[i][2]);
            if (op != "+") left += fragment;
            if (op != "-") right += fragment;
        }
    } else {
        left = reviewMark(status == "-" ? "-" : "=",before);
        right = reviewMark(status == "+" ? "+" : "=",after);
    }
    string html = "<b>" + reviewEscape(tag) + "</b> &nbsp; " + reviewEscape(field);
    html += "<table cellspacing='3'><tr><td valign='top'><b>" + (comparing ? genText("In Para", "В Para") : genText("Before", "Было")) + "</b></td><td style='white-space:pre-wrap'>" + left + "</td></tr>";
    string caption = status == "!" ? genText("Reason", "Причина") :
                     (comparing ? genText("In JSON", "В JSON") : (result ? genText("Result", "Результат") : genText("After", "Станет")));
    html += "<tr><td valign='top'><b>" + caption + "</b></td><td style='white-space:pre-wrap'>" + right + "</td></tr></table>";
    if (note != "") html += "<div>" + reviewEscape(note) + "</div>";
    if (coarse) html += genText("<div>Long sections are shown in full.</div>", "<div>Длинные фрагменты показаны целиком.</div>");
    return html;
}
