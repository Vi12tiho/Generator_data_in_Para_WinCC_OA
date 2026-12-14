#uses "generator/locale.ctl"
#uses "generator/consts.ctl"
#uses "generator/helper.ctl"
#uses "classes/Log.ctl"

/*
 * \file            parapoints.ctl
 */
/*
  Generatordb its mass configurator of data points in Para based on json-file

  This file is part of generatordb

  Copyright (C) 2026  Vlad P.

  This program is free software: you can redistribute it and/or modify
  it under the terms of the GNU General Public License as published by
  the Free Software Foundation, either version 3 of the License, or
  (at your option) any later version.

  This program is distributed in the hope that it will be useful,
  but WITHOUT ANY WARRANTY; without even the implied warranty of
  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
  GNU General Public License for more details.

  You should have received a copy of the GNU General Public License
  along with this program.  If not, see <http://www.gnu.org/licenses/>.

  Contacts:             ba3ing471@gmail.com
 */

/***********************************************************/
/*       Start of the Dp and DpType function block         */
/***********************************************************/

// В CTRL 3.18 список типов доступен и без библиотек графической панели.
bool importTypeExists(string name, int sysId = getSystemId()) {
    if (sysId < 1 || !genRelativeName(name)) return false;
    dyn_string matches = dpTypes(name,sysId);
    return matches.contains(name);
}

// В файлах Excel пустые позиции дерева могут быть записаны строкой "", в выгрузке Para — нулём.
bool importTypeArray(int t) {
    return t == DYN_ANYTYPE_VAR || t == DYN_STRING_VAR || t == DYN_INT_VAR ||
           t == DYN_DYN_ANYTYPE_VAR || t == DYN_DYN_STRING_VAR || t == DYN_DYN_INT_VAR;
}

string readImportType(string name, mapping definition, dyn_dyn_string &elements, dyn_dyn_int &types, dyn_string &refs) {
    if (!genRelativeName(name)) return genText("Expected an unqualified DPT name", "Укажите имя DPT без системы");
    if (!mappingHasKey(definition, DPT_ELEMENTS) || !mappingHasKey(definition, DPT_TYPES))
        return genText("Missing elements or types array", "Отсутствует массив elements или types");
    anytype names = definition[DPT_ELEMENTS], codes = definition[DPT_TYPES];
    if (!importTypeArray(getType(names)) || !importTypeArray(getType(codes)))
        return genText("Both elements and types must be arrays", "Поля elements и types должны быть массивами");
    if (names.count() == 0 || names.count() != codes.count())
        return genText("The elements and types arrays must have the same nonzero row count", "Количество строк elements и types различается либо равно нулю");

    for (int i = 1; i <= names.count(); i++) {
        dyn_anytype erow, trow;
        if (importTypeArray(getType(names[i]))) erow = names[i];
        else erow = makeDynAnytype(names[i]);
        if (importTypeArray(getType(codes[i]))) trow = codes[i];
        else trow = makeDynAnytype(codes[i]);
        if (!dynlen(erow) || !dynlen(trow)) return genText("Empty tree row ", "Пустая строка дерева ") + (string)i;
        for (int j = 1; j <= dynlen(erow); j++) {
            if (getType(erow[j]) != STRING_VAR) return genText("Invalid name in row ", "Некорректное имя в строке ") + (string)i;
            if (strpos((string)erow[j],":") >= 0) return genText("A DPT path cannot specify a system", "Путь DPT не должен содержать имя системы");
            elements[i][j] = erow[j];
        }
        for (int j = 1; j <= dynlen(trow); j++) {
            string code = (string)trow[j];
            int n = (int)trow[j];
            if (code != "" && (code != (string)n || n < 0))
                return genText("Invalid type code in row ", "Некорректный код типа в строке ") + (string)i;
            types[i][j] = n;
        }
        // dpTypeGet допускает пустые столбцы справа. В строке ссылки после имени элемента идёт имя DPT.
        while (dynlen(elements[i]) > 0 && elements[i][dynlen(elements[i])] == "") dynRemove(elements[i], dynlen(elements[i]));
        while (dynlen(types[i]) > 0 && types[i][dynlen(types[i])] == 0) dynRemove(types[i], dynlen(types[i]));
        int depth = dynlen(types[i]);
        int width = dynlen(elements[i]);
        if (depth == 0 || width == 0) return genText("Empty tree row ", "Пустая строка дерева ") + (string)i;
        bool ref = types[i][depth] == DPEL_TYPEREF;
        if (width != depth + (int)ref || elements[i][depth] == "")
            return genText("Incompatible elements and types paths in row ", "Несовместимые пути elements и types в строке ") + (string)i;
        if (i == 1 && (depth != 1 || elements[i][1] != name))
            return genText("Root name in elements does not match DPT key ", "Корневое имя в elements не совпадает с ключом DPT ") + name;
        if (ref && !refs.contains(elements[i][width])) refs.append(elements[i][width]);
    }
    return "";
}

// Сохраняем и успешный результат, и причину отказа. Наличие старого DPT не подтверждает успешную замену.
string importPointType(string name, mapping &definitions, mapping &selected, mapping &results, mapping &visiting,
                       string prefix = getSystemName()) {
    if (mappingHasKey(results, name)) return results[name];
    if (mappingHasKey(visiting, name)) return genText("Circular DPT reference to ", "Циклическая ссылка на DPT ") + name;
    visiting.insert(name, true);
    string reason;
    dyn_dyn_string elements, previousElements;
    dyn_dyn_int types, previousTypes;
    dyn_string refs;
    if (!mappingHasKey(definitions, name) || getType(definitions[name]) != MAPPING_VAR)
        reason = genText("Missing DPT definition for ", "Отсутствует определение DPT ") + name;
    else
        reason = readImportType(name, definitions[name], elements, types, refs);
    for (int i = 1; reason == "" && i <= dynlen(refs); i++) {
        string ref = refs[i];
        if (mappingHasKey(results, ref) || mappingHasKey(selected, ref) || !importTypeExists(ref,getSystemId(prefix))) {
            string failure = importPointType(ref, definitions, selected, results, visiting, prefix);
            if (failure != "") reason = genText("Reference to ", "Ссылка на ") + ref + ": " + failure;
        }
    }
    // Удалённый тип только сверяем. dpTypeCreate и dpTypeChange всегда работают в локальной базе.
    if (reason == "" && prefix != getSystemName()) {
        reason = genRemoteTypeCheck(prefix,name,elements,types);
    } else if (reason == "") {
        int rc = 0;
        string operation;
        if (importTypeExists(name)) {
            operation = "dpTypeGet";
            rc = dpTypeGet(name, previousElements, previousTypes, false);
            dyn_errClass readErrors = getLastError();
            if (rc != 0 || dynlen(readErrors) > 0)
                reason = operation + " rc=" + (string)rc + " " + getErrorText(readErrors);
            else {
                eraseDataFromEndInDynDyn(previousElements, "");
                eraseDataFromEndInDynDyn(previousTypes, 0);
                if (previousElements != elements || previousTypes != types) {
                    operation = "dpTypeChange";
                    rc = dpTypeChange(elements, types);
                }
            }
        } else {
            operation = "dpTypeCreate";
            rc = dpTypeCreate(elements, types);
        }
        dyn_errClass errors = getLastError();
        if (reason == "" && (rc != 0 || dynlen(errors) > 0 || !importTypeExists(name)))
            reason = operation + " rc=" + (string)rc + " " + getErrorText(errors);
    }
    visiting.remove(name);
    results.insert(name, reason);
    return reason;
}

// Возвращает причину отказа отдельно для каждой DP. Обновлять можно только точку ожидаемого типа.
string importPoint(string name, mapping values, bool create, mapping &typeResults, int systemNumber, bool preview = false) {
    string prefix = getSystemName(systemNumber);
    if (systemNumber < 1 || prefix == "") return genOffline(prefix);
    string address = prefix + name;
    if (!genRelativeName(name) || strpos(name, ".") >= 0) return genText("Expected a root DP name", "Ожидалось имя корневой DP");
    if (!mappingHasKey(values, DP_DPTYPE) || getType(values[DP_DPTYPE]) != STRING_VAR || values[DP_DPTYPE] == "")
        return genText("Missing dpType", "Не указан dpType");
    string typeName = values[DP_DPTYPE];
    if (mappingHasKey(typeResults, typeName) && typeResults[typeName] != "")
        return "DPT " + typeName + ": " + (string)typeResults[typeName];
    bool exists = dpExists(address);
    string actual;
    if (exists) {
        actual = dpTypeName(address);
        // Существующая DP этого типа уже подтверждает наличие DPT в выбранной системе.
        if (actual == typeName) return "";
    }
    if (!importTypeExists(typeName,systemNumber) && !(preview && mappingHasKey(typeResults, typeName)))
        return "DPT " + typeName + genText(" is missing from the project", " отсутствует в проекте");
    if (exists) return genText("Expected DPT ", "Ожидался DPT ") + typeName + genText(", in the project ", ", в проекте ") + actual;
    if (!create) return genText("DP does not exist and point creation is disabled", "DP отсутствует, создание точек выключено");
    int rc;
    if (mappingHasKey(values, DP_NUMBER)) {
        unsigned number = (unsigned)values[DP_NUMBER];
        if ((string)number != (string)values[DP_NUMBER]) return genText("Invalid dpNo", "Некорректный dpNo");
        if (preview) return "";
        rc = dpCreate(name, typeName, systemNumber, number);
    } else if (preview) return "";
    else
        rc = dpCreate(name, typeName, systemNumber);
    dyn_errClass errors = getLastError();
    if (rc != 0 || dynlen(errors) > 0 || !dpExists(address) || dpTypeName(address) != typeName)
        return "dpCreate " + typeName + " rc=" + (string)rc + " " + getErrorText(errors);
    return "";
}

// Сохраняем точку входа для CTRL-скриптов, вызывающих создание типов без панели.
int createDpType(mapping dpts = makeMapping(), mapping recursionData = makeMapping()) {
    if (!mappinglen(dpts)) return 1;
    mapping definitions = mappinglen(recursionData) ? recursionData : dpts;
    mapping results, visiting;
    int failed = 0;
    for (int i = 1; i <= mappinglen(dpts); i++) {
        string name = mappingGetKey(dpts, i);
        string reason = importPointType(name, definitions, dpts, results, visiting);
        if (reason != "") {
            messagelist.addMessage(Message((string)getCurrentTime() + "|DPT|" + name + "|" + reason, MessageType::error));
            failed = 1;
        }
    }
    return failed;
}
/*
 * \brief           Delete DpType with refDpType in Para
 * \note            If DpType is refDpType firstly we must delete DpTypes that contains refDpType and then delete refDpType
 * \param[in]       dpts: array of DpTypes that contains refDpType
 */
void deleteRefDpType(dyn_dyn_string dpTypeRefs) {

    dyn_string dpt;

    if (dpTypeRefs.count() == 0) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + genText("No input data provided", "В функцию не были переданые данные!");
        messagelist.addMessage(Message(smsg, MessageType::error));
        return;
    }

    for (int j = 1; j <= dpTypeRefs.count(); j++) {

        if (dpTypeExists(dpTypeRefs[j][1])) {

          smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + genText("Deleting DPT: ", "Удаляется dpt: ") + dpTypeRefs[j][1] + genText(" that references another DPT", "в которой содержится ссылочная dpt");
          messagelist.addMessage(Message(smsg, MessageType::info));

          dpt.append(dpTypeRefs[j][1]);
          deleteDpType(dpt);
          dpt.clear();
        }
    }
}
/*
 * \brief           Delete DpType in Para
 * \param[in]       dptPattern: array of DpTypes in Project not internal DpTypes
 * \param[in]       systemID:
 */
void deleteDpType(dyn_string dptPattern = makeDynString("*"), int systemID = getSystemId(getSystemName())) {

    dyn_dyn_string dptAsRef;
    dyn_string     dptKillList, dpKillList, dpt;
    uint           k, j;
    string         dpPattern;
    bool           includeEmpty, ignoreCase;

    includeEmpty = true;/*default value*/
    ignoreCase = false;/*default value*/
    dpPattern = "*";/*default value*/

    if (dptPattern.count() == 1 && dptPattern[1] == "*") {
        dptKillList = dpTypes(dptPattern[1], systemID, includeEmpty);
    } else {

        for (uint i = 1; i <= dptPattern.count(); i++) {

            dpt = dpTypes(dptPattern[i], systemID, includeEmpty);

            for (uint j = 1; j <= dpt.count(); j++)
                dptKillList.append(dpt[j]);
        }
    }

    dynSort(dptKillList);

    j = 1;
    k = dptKillList.count();

    while (j <= k) {

        if (strpos(dptKillList[j], '_', 0) == 0) {

            dptKillList.removeAt(j - 1);
            k--;
        } else {
            j++;
        }
    }

    for (uint i = 1; i <= dptKillList.count(); i++) {

        dpKillList = dpNames(dpPattern, dptKillList[i], ignoreCase);

        if (dpKillList.count() != 0) {

            for (uint j = 1; j <= dpKillList.count(); j++)
                dpDelete(dpKillList[j]);
        }

        dptAsRef = dpGetRefsToDpType(dptKillList[i]);

        if (dptAsRef.count() != 0) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + genText("Other DPTs reference this type. Remove those references first ", "Эта dpt используется в других dpt ее удалять первой нельзя ") + dptKillList[i];
            messagelist.addMessage(Message(smsg, MessageType::info));

            deleteRefDpType(dptAsRef);
            dpTypeDelete(dptKillList[i]);
        } else {
            /*Проверяем сущетсвует ли dpt а то вдруг могли удалить*/
            if (dpTypeExists(dptKillList[i]))
                dpTypeDelete(dptKillList[i]);
        }
    }
}
/*
 * \brief           Create Dp in Para
 * \param[in]       dps: mapping of Dps with attributes for dp
 * \param[in]       _sysnum: When creating a data point on a remote system in a distributed system, this parameter must contain the system number.
 */
void createDp(mapping dps = makeMapping(), int _sysnum = getSystemId()) {
    mapping typeResults;
    for (int i = 1; i <= mappinglen(dps); i++) {
        string name = mappingGetKey(dps, i);
        string reason = importPoint(name, dps[name], true, typeResults, _sysnum);
        if (reason != "")
            messagelist.addMessage(Message((string)getCurrentTime() + "|DP|" + name + "|" + reason, MessageType::error));
    }
}
/*
 * \brief           Delete Dp in Para
 * \param[in]       dpKillList: array of Dps that be killed
 */
void deleteDp(dyn_string dpKillList = makeDynString()) {

    if (dpKillList.count() == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + genText("No input data provided", "В функцию не были переданые данные!"), MessageType::error));
        return;
    }

    for (uint k = 1; k <= dpKillList.count(); k++)
        dpDelete(dpKillList[k]);
}
/*
 * \brief           Get DpTypes from Para
 * \note            Not include internal DpTypes
 * \param[in]       dptPattern: arrays of pattern for search DpTypes from Para
 * \param[in]       systemID: ID of system
 * \return
 */
dyn_string getDpType(dyn_string dptPattern = makeDynString("*"), int systemID = getSystemId(), bool needInternalDpTypes = false) {

    dyn_string dptList, dpt;
    bool       includeEmpty;
    uint       j, k;

    includeEmpty = true;/*default value*/

    if (dptPattern.count() == 1 && dptPattern[1] == "*") {
        dptList = dpTypes(dptPattern[1], systemID, includeEmpty);
    } else {

        for (uint i = 1; i <= dptPattern.count(); i++) {

            dpt = dpTypes(dptPattern[i], systemID, includeEmpty);

            for (int j = 1; j <= dpt.count(); j++)
                dptList.append(dpt[j]);
        }
    }

    dynSort(dptList);

    j = 1;
    k = dptList.count();

    if (!needInternalDpTypes) {

        while (j <= k) {

            if (strpos(dptList[j], '_', 0) == 0) {

                dptList.removeAt(j - 1);
                k--;
            } else {
                j++;
            }
        }
    }

    return dptList;
}
/*
 * \brief           Get Dp from Para
 * \param[in]       dptPattern: arrays of patterns for search DpTypes from Para
 * \param[in]       dpPattern: arrays of patterns for search Dp from Searched DpTypes
 * \return
 */
dyn_string getDp(dyn_string dptPattern = makeDynString("*"), dyn_string dpPattern = makeDynString("*")) {

    dyn_string dptList, dpList, dps;
    bool       ignoreCase;

    ignoreCase  = false;/*default value*/
    dptList     = getDpType(dptPattern);

    if (dptList.count() == 0)
        return makeDynString();

    for (uint i = 1; i <= dptList.count(); i++) {

        if (dpPattern.count() == 1 && dpPattern[1] == "*") {

            dps = dpNames(dpPattern[1], dptList[i], ignoreCase);
            dynAppend(dpList, dps);
        } else {

            for (uint j = 1; j <= dpPattern.count(); j++) {

                dps = dpNames(dpPattern[j], dptList[i], ignoreCase);

                for (uint k = 1; k <= dps.count(); k++)
                    dpList.append(dps[j]);
            }
        }
    }

    if (dpList.count() == 0)
        return makeDynString();

    for (int j = 1; j <= dpList.count(); j++)
        dpList[j] = dpSubStr(dpList[j], DPSUB_DP);

    dynSort(dpList);

    return dpList;
}
/*
 * \brief           @@@@
 * \note            @@@@
 * \param[in]       @@@@
 * \param[in]       @@@@
 * \return          @@@@
 */
dyn_string getDataPointElements(dyn_string dpList = makeDynString()) {

    dyn_string  dpes;
    int         type;
    string      pattern = ".**";

    if (dpList.count() == 0)
        return makeDynString();

    for (int i = 1; i <= dpList.count(); i++) {

        dpes = dpNames(dpList[i] + pattern);

        if (dpes.count() == 0)
            continue;

        int j = 1;
        int k = dpes.count();

        while (j <= k) {

            dpes[j] = dpSubStr(dpes[j], DPSUB_DP_EL);
            type    = dpElementType(dpes[j]);

            if (type == 1) {
                dpes.removeAt(j - 1);
                k--;
            } else {
                j++;
            }
        }
    }
    return dpes;
}
/***********************************************************/
/*        End of the Dp and DpType function block          */
/***********************************************************/
