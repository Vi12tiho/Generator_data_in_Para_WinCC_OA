#uses "generator/locale.ctl"

// Для импорта, редактора и границ используем одни правила ввода и проверки разрядности.
// CTRL при переполнении может присвоить предел типа или обернуть отрицательное число в ulong.
// Сверяем все десятичные разряды до записи. Обычные целые из jsonDecode не проходят через float.
string prepareOriginalInt64(anytype raw, int elementType, anytype &value) {
    bool signedType = elementType == DPEL_LONG;
    string reason = signedType ? genText("Expected an integer from -9223372036854775808 to 9223372036854775807", "Ожидается целое от -9223372036854775808 до 9223372036854775807") :
                                 genText("Expected an integer from 0 to 18446744073709551615", "Ожидается целое от 0 до 18446744073709551615");
    string digits;
    switch (getType(raw)) {
        case INT_VAR:
        case UINT_VAR:
        case LONG_VAR:
        case ULONG_VAR: digits = (string)raw; break;
        case STRING_VAR: {
            digits = strrtrim(strltrim((string)raw));
            if (regexpIndex("^[+-]?[0-9]+$",digits) != 0) return reason;
            bool negative = substr(digits,0,1) == "-";
            if (negative || substr(digits,0,1) == "+") digits = substr(digits,1);
            digits = strltrim(digits,"0");
            if (digits == "") digits = "0";
            else if (negative) digits = "-" + digits;
            break;
        }
        case FLOAT_VAR: {
            // Для экспоненциальной записи принимаем целые, пока float различает соседние значения.
            float number = (float)raw;
            if (fabs(number) > 9007199254740991.0) return reason + genText(". Enter all digits without an exponent", ". Укажите все цифры без экспоненты");
            sprintf(digits,"%.0f",number);
            if ((float)digits != number) return reason;
            if (number == 0.0) digits = "0";
            break;
        }
        default: return reason;
    }
    if (signedType) value = (long)digits;
    else value = (ulong)digits;
    if ((string)value != digits) return reason;
    return "";
}

bool ceScalar(int kind) {
    return kind == DPEL_BOOL || kind == DPEL_INT || kind == DPEL_UINT || kind == DPEL_LONG ||
           kind == DPEL_ULONG || kind == DPEL_FLOAT || kind == DPEL_STRING;
}

string ceScalarText(int kind, anytype value) {
    if (kind == DPEL_BOOL) return (bool)value ? "1" : "0";
    if (kind == DPEL_FLOAT) {
        string number;
        sprintf(number,"%.17g",(float)value);
        number.replace(",",".");
        return number;
    }
    return (string)value;
}

string ceParse(int kind, string proposed, anytype &value) {
    if (kind == DPEL_STRING) { value = proposed; return ""; }
    string input = strrtrim(strltrim(proposed));
    if (kind == DPEL_BOOL) {
        input = strtolower(input);
        if (input != "0" && input != "1" && input != "true" && input != "false") return genText("Enter 0, 1, false or true for BOOL", "Для BOOL введите 0, 1, false или true");
        value = input == "1" || input == "true";
        return "";
    }
    if (kind == DPEL_FLOAT) {
        input.replace(",",".");
        string syntax = "^[+-]?([0-9]+([.][0-9]*)?|[.][0-9]+)([eE][+-]?[0-9]+)?$";
        if (regexpIndex(syntax,input) != 0) return genText("Enter a finite number", "Введите конечное число");
        // В русской локали приведение (float)"1.25" молча даёт 1. JSON читает десятичную точку независимо от локали.
        bool negative = substr(input,0,1) == "-";
        if (negative || substr(input,0,1) == "+") input = substr(input,1);
        int expPos = strpos(strtolower(input),"e");
        string mantissa = expPos < 0 ? input : substr(input,0,expPos);
        string exponent = expPos < 0 ? "" : substr(input,expPos);
        int dot = strpos(mantissa,".");
        string whole = dot < 0 ? mantissa : substr(mantissa,0,dot);
        string fraction = dot < 0 ? "" : substr(mantissa,dot+1);
        whole = strltrim(whole,"0");
        string token = (negative ? "-" : "") + (whole == "" ? "0" : whole) + "." +
                       (fraction == "" ? "0" : fraction) + exponent;
        anytype decoded = jsonDecode("{\"v\":" + token + "}");
        dyn_errClass errors = getLastError();
        if (dynlen(errors) || getType(decoded) != MAPPING_VAR) return genText("Number outside the FLOAT range", "Число вне диапазона FLOAT");
        mapping number = decoded;
        if (!mappingHasKey(number,"v")) return genText("Number outside the FLOAT range", "Число вне диапазона FLOAT");
        int valueType = getType(number["v"]);
        if (valueType != FLOAT_VAR && valueType != INT_VAR && valueType != UINT_VAR &&
            valueType != LONG_VAR && valueType != ULONG_VAR) return genText("Number outside the FLOAT range", "Число вне диапазона FLOAT");
        value = (float)number["v"];
        string rendered = ceScalarText(kind,value);
        if (regexpIndex(syntax,rendered) != 0) return genText("Number outside the FLOAT range", "Число вне диапазона FLOAT");
        if ((float)value == 0.0 && regexpIndex("[1-9]",mantissa) >= 0) return genText("Number too small for FLOAT", "Число слишком мало для FLOAT");
        return "";
    }
    if (!ceScalar(kind)) return genText("Unsupported value type", "Тип значения не поддерживается");
    // Проверка 64-битного ввода из JSON сохраняет все десятичные цифры и отвергает переполнение.
    anytype wide;
    string reason = prepareOriginalInt64(input,kind == DPEL_INT || kind == DPEL_LONG ? DPEL_LONG : DPEL_ULONG,wide);
    if (reason != "") return reason;
    if (kind == DPEL_INT) value = (int)wide;
    else if (kind == DPEL_UINT) value = (uint)wide;
    else value = wide;
    if ((string)value != (string)wide) return genText("Number outside the range of ", "Число вне диапазона ") + (kind == DPEL_INT ? "INT" : "UINT");
    return "";
}
