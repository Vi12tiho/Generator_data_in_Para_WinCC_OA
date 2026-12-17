#uses "generator/locale.ctl"
#uses "generator/consts.ctl"
#uses "generator/paraconfigelement.ctl"
#uses "classes/Log.ctl"
/*
 * \file            uploaddata.ctl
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
/*             Start of the function block                 */
/***********************************************************/

/*
 * \brief           Расчитывает размер json-файла занимаемый переданными в функцию dptype
 * \note            Тестовая функция для расчет формируемого json-файла. Работает хорошо но может быть дополнена
 * \param[in]       @@@@
 * \param[in]       @@@@
 * \return          @@@@
 */
public int getSizeOfEachDataPointTypesAndTheirTotalSizeFromParaList(mapping mdatapointtypes, mapping &dptsize) {

    dyn_dyn_int     types;
    dyn_dyn_string  elements;
    dyn_int         diarray;
    dyn_string      dsarray;
    mapping         parametrs;
    string          sstr, sallstr, sdpt, sdp, sdpe, parametrname;

    sallstr = "{\n";
    sallstr += "\t\"DPT\": {\n";

    for (int i = 1; i <= mappinglen(mdatapointtypes); i++) {

        sdpt      = mappingGetKey(mdatapointtypes, i);
        parametrs = mappingGetValue(mdatapointtypes, i);

        sstr += "\t\t\"" + sdpt + "\": {\n";

        for (int j = 1; j <= mappinglen(parametrs); j++) {

            parametrname = mappingGetKey(parametrs, j);

            sstr += "\t\t\t\"" + parametrname + "\": ";

            if (parametrname == "types") {

                types = (dyn_dyn_int)mappingGetValue(parametrs, j);
                sstr += "[";

                for (int k = 1; k <= types.count(); k++) {

                    diarray = types[k];
                    sstr += "[";

                    if (diarray.count() > 1) {

                        for (int m = 1; m <= diarray.count(); m++) {

                            if (m != diarray.count()) {
                                sstr += diarray[m] + ", ";
                            } else {
                                sstr += diarray[m];
                            }
                        }
                    } else {
                        sstr += diarray[1];
                    }

                    sstr += "]";
                }

                sstr += "],\n";
            } else if (parametrname == "elements") {

                elements = (dyn_dyn_string)mappingGetValue(parametrs, j);
                sstr += "[";

                for (int k = 1; k <= dynlen(types); k++) {

                    dsarray = types[k];
                    sstr += "[";

                    if (diarray.count() > 1) {

                        for (int m = 1; m <= dsarray.count(); m++) {

                            if (m != dsarray.count()) {
                                sstr += "\"" + dsarray[m] + "\", ";
                            } else {
                                sstr += "\"" + dsarray[m] + "\"";
                            }
                        }
                    } else {
                        sstr += "\"" + dsarray[1] + "\"";
                    }

                    sstr += "]";
                }

                sstr += "]\n";
            }
        }

        if (i != mappinglen(mdatapointtypes)) {
            sstr += "\t\t},\n";
        } else {
            sstr += "\t\t}\n";
        }

        dptsize[sdpt] = strlen(sstr);
        sallstr += sstr;
        sstr.clear();
    }

    sallstr += "\t},\n";
    sallstr += "}";

    return strlen(sallstr);
}
/*
 * \brief           Расчитывает размер json-файла занимаемый переданными в функцию dp
 * \note            Тестовая функция для расчет формируемого json-файла. Работает хорошо но может быть дополнена
 * \param[in]       @@@@
 * \param[in]       @@@@
 * \return          @@@@
 */
public int getSizeOfEachDataPointsAndTheirTotalSizeFromParaList(mapping mdatapoints, mapping &dpsize) {

    dyn_string  ds;
    mapping     parametrs, mcommon, attr, config;
    float       f;
    ulong       ul;
    long        l;
    unsigned    dpId;
    uint        dpelementtype, ui, attrtype;
    int         i;
    string      sstr, sallstr, sdp, datapointtypename, attrname, parametrname, configname, s;

    sallstr = "{\n";
    sallstr += "\t\"DP\": {\n";

    for (int i = 1; i <= mappinglen(mdatapoints); i++) {

        sdp       = mappingGetKey(mdatapoints, i);
        parametrs = mappingGetValue(mdatapoints, i);

        sstr += "\t\t\"" + sdp + "\": {\n";

        for (int j = 1; j <= mappinglen(parametrs); j++) {

            parametrname = mappingGetKey(parametrs, j);

            if (parametrname == "_common") {

                sstr += "\t\t\t\"" + parametrname + "\": {\n";
                mcommon = mappingGetValue(parametrs, j);

                for (int k = 1; k <= mappinglen(mcommon); k++) {

                    attrname  = mappingGetKey(mcommon, k);
                    s = mappingGetValue(mcommon, k);

                    if (k == mappinglen(mcommon)) {

                        sstr += "\t\t\t\t\"" + attrname + "\": " + "\"" + s + "\"\n";
                        break;
                    }

                    sstr += "\t\t\t\t\"" + attrname + "\": " + "\"" + s + "\",\n";
                }

                sstr += "\t\t\t},\n";
            } else if (parametrname == "dpNo") {

                sstr += "\t\t\t\"" + parametrname + "\": ";
                dpId = mappingGetValue(parametrs, j);
                sstr += dpId + "\n";
            } else if (parametrname == "dpType") {

                sstr += "\t\t\t\"" + parametrname + "\": ";
                datapointtypename = mappingGetValue(parametrs, j);
                sstr += "\"" + datapointtypename + "\",\n";
            } else {

                sstr += "\t\t\t\"" + parametrname + "\": {\n";
                config = mappingGetValue(parametrs, j);

                for (int k = 1; k <= mappinglen(config); k++) {

                    configname = mappingGetKey(config, k);

                    if (configname == "dpElementType") {

                        sstr += "\t\t\t\t\"" + configname + "\": ";
                        dpelementtype = config[configname];
                        sstr += dpelementtype + "\n";
                    } else {

                        sstr += "\t\t\t\t\"" + configname + "\": {\n";
                        attr = config[configname];

                        for (int n = 1; n <= mappinglen(attr); n++) {

                            attrname  = mappingGetKey(attr, n);
                            attrtype = getType(attr[attrname]);

                            /*Пока что это пилотная(тестовая) вещица. Тут можно поменять на switch*/

                            if (attrtype == INT_VAR || attrtype == LONG_VAR) {

                                l = (long)attr[attrname];
                                sstr += "\t\t\t\t\t\"" + attrname + "\": " + l + ",\n";
                            } else if (attrtype == UINT_VAR || attrtype == ULONG_VAR) {

                                ul = (ulong)attr[attrname];
                                sstr += "\t\t\t\t\t\"" + attrname + "\": " + ul + ",\n";
                            } else if (attrtype == STRING_VAR) {

                                s = (string)attr[attrname];
                                sstr += "\t\t\t\t\t\"" + attrname + "\": \"" + s + "\",\n";
                            } else if (attrtype == FLOAT_VAR) {

                                f = (float)attr[attrname];
                                sstr += "\t\t\t\t\t\"" + attrname + "\": " + f + ",\n";
                            } else if (attrtype == DYN_STRING_VAR) {

                                ds = (dyn_string)attr[attrname];
                                sstr += "[";

                                for (int m = 1; m <= ds.count(); m++) {

                                    if (m == ds.count()) {

                                        sstr += "\"" + ds[m] + "\"";
                                        break;
                                    }

                                    sstr += "\"" + ds[m] + "\", ";
                                }

                                sstr += "],\n";
                            }

                            if (n == mappinglen(attr))
                                sstr -= sstr[sstr.length() - 2];
                        }

                        sstr += "\t\t\t\t},\n";
                    }
                }

                sstr += "\t\t\t},\n";
            }
        }

        if (i != mappinglen(mdatapoints)) {
            sstr += "\t\t},\n";
        } else {
            sstr += "\t\t}\n";
        }

        dpsize[sdp] = strlen(sstr);
        sallstr += sstr;
        sstr.clear();
    }

    sallstr += "\t}\n";

    return strlen(sallstr);
}
/*
 * \brief           @@@@
 * \note            @@@@
 * \param[in]       @@@@
 * \param[in]       @@@@
 * \return          @@@@
 */
public void pasteDataPointElementsIntoDataPoints(mapping &paradp, mapping paradpe) {

    string  dpe, dp;

    bool tracked = isFunctionDefined("genJobStep");
    for(int j = 1; j <= mappinglen(paradpe); j++) {
        if (tracked && j % 128 == 1 && !genJobStep("JSON · DPE",j-1,mappinglen(paradpe))) return;

        dpe  = mappingGetKey(paradpe, j);
        int dot = strpos(dpe,".");
        dp = dot < 0 ? dpe : substr(dpe,0,dot);

        if (mappingHasKey(paradp, dp))
            paradp[dp].insert(dpe, paradpe[dpe]);
    }
}
/*
 * \brief           @@@@
 * \note            @@@@
 * \param[in]       @@@@
 * \param[in]       @@@@
 * \return          @@@@
 */
public mapping unionDataPointsAndDataPointTypes(mapping mdatapointtypes, mapping mdatapoints) {

    mapping mdata;

    mdata.insert(KEY_FORMAT_VERSION, PARA_JSON_VERSION);
    mdata.insert(KEY_DPT, mdatapointtypes);
    mdata.insert(KEY_DP,  mdatapoints);

    return mdata;
}
/*
 * \brief           @@@@
 * \note            @@@@
 * \param[in]       @@@@
 * \param[in]       @@@@
 * \return          @@@@
 */
public mapping createMappingOfSelectedDataPointTypesFromParaList(dyn_string dsdatapointtypes = makeDynString(), string prefix = getSystemName()) {

    dyn_dyn_string  elements;
    dyn_dyn_int     types;
    mapping         mdatapointtypes;
    int             err;

    bool tracked = isFunctionDefined("genJobStep");
    for(int i = 1; i <= dsdatapointtypes.count(); i++) {
        if (tracked && !genJobStep("DPT",i-1,dynlen(dsdatapointtypes),dsdatapointtypes[i])) return makeMapping();

        if(isFunctionDefined("onProgressBars"))
            onProgressBars(pUploadBars, pUploadBarMain, 0);

        err = genReadType(prefix,dsdatapointtypes[i],elements,types);
        if (err != 0) {
            messagelist.addMessage(Message((string)getCurrentTime() + "|DPT|" + prefix + dsdatapointtypes[i] +
                genText("|Could not export the type. A remote type needs an instance.", "|Тип не выгружен. Для удалённого типа нужна хотя бы одна DP."), MessageType::warning));
            continue;
        }
        mdatapointtypes[dsdatapointtypes[i]] = makeMapping(DPT_ELEMENTS,  elements,
                                                           DPT_TYPES,     types);

        elements.clear();
        types.clear();
    }

    return mdatapointtypes;
}
/*
 * \brief           @@@@
 * \note            @@@@
 * \param[in]       @@@@
 * \param[in]       @@@@
 * \return          @@@@
 */
public mapping createMappingOfSelectedDataPointsFromParaList(dyn_string dsdatapointtypes = makeDynString(),
                                                            dyn_string dppattern = makeDynString("*"), bool portable = false, string prefix = getSystemName()) {
    mapping points;
    if (!dynlen(dsdatapointtypes)) return points;

    dyn_string names = dppattern;
    if (dynlen(names) == 1 && names[1] == "*") {
        names.clear();
        for (int i = 1; i <= dynlen(dsdatapointtypes); i++)
            dynAppend(names, dpNames(prefix + "*", dsdatapointtypes[i], false));
    }

    bool tracked = isFunctionDefined("genJobStep");
    for (int i = 1; i <= dynlen(names); i++) {
        if (tracked && !genJobStep("DP",i-1,dynlen(names),names[i])) return makeMapping();
        if (isFunctionDefined("onProgressBars"))
            onProgressBars(pUploadBars, pUploadBarMain, 1);

        // dpSubStr без префикса ищет DP на местной системе и теряет чисто удалённые точки.
        string name = names[i];
        if (strpos(name,prefix) == 0) name = substr(name,strlen(prefix));
        if (!genRelativeName(name) || strpos(name,".") >= 0) continue;
        string address = prefix + name;
        string typeName = dpTypeName(address);
        if (typeName == "") {
            messagelist.addMessage(Message((string)getCurrentTime() + genText("|JSON export|", "|Выгрузка JSON|") + name + genText("|Could not determine the DP type", "|Не удалось определить тип DP"), MessageType::warning));
            continue;
        }
        mapping fields = makeMapping(DP_DPTYPE, typeName);
        // Имя и тип нужны также при загрузке одних конфигов. Локальный номер запрашиваем только для обычного JSON.
        if (!portable) {
            unsigned dpId;
            int elId;
            if (!dpGetId(address, dpId, elId)) {
                messagelist.addMessage(Message((string)getCurrentTime() + genText("|JSON export|", "|Выгрузка JSON|") + name + genText("|Could not read dpNo", "|Не удалось получить dpNo"), MessageType::warning));
                continue;
            }
            fields[DP_NUMBER] = dpId;
        }
        points[name] = fields;
    }
    return points;
}
/*
 * \brief           @@@@
 * \note            @@@@
 * \param[in]       @@@@
 * \param[in]       @@@@
 * \return          @@@@
 */
public mapping createMappingOfDataPointElementsFromSelectedDataPointsFromParaList(dyn_string dpList = makeDynString(), string prefix = getSystemName()) {

    dyn_string  dpes;
    mapping     mdatapointelements;
    int         type;
    string      pattern;

    if (dpList.count() == 0) {
        /*DebugTN(__FUNCTION__, "Пустой маппинг dp, ключей в нем нет");*/
        return makeMapping();
    }

    pattern = ".**";

    bool tracked = isFunctionDefined("genJobStep");
    for(int i = 1; i <= dpList.count(); i++) {
        if (tracked && !genJobStep(genText("Listing DPEs · DP","Поиск DPE · DP"),i-1,dynlen(dpList),dpList[i])) return makeMapping();

        if (!genRelativeName(dpList[i])) continue;
        dpes = dpNames(prefix + dpList[i] + pattern);

        if (dpes.count() == 0)
            continue;

        for(int j = 1; j <= dpes.count(); j++) {
            if (tracked && j % 128 == 0 && !genJobStep(genText("Listing DPEs · DP","Поиск DPE · DP"),i-1,dynlen(dpList),dpes[j])) return makeMapping();

            type = dpElementType(dpes[j]);
            dpes[j] = dpSubStr(dpes[j], DPSUB_DP_EL);

            if (type != 1)
                mdatapointelements.insert(dpes[j], makeMapping(DPE_ELEMENTTYPE, type));
        }
    }

    return mdatapointelements;
}
// Обе кнопки собирают документ заново. При выборе одних конфигов их DPE всё равно нужен родитель с именем и типом DP.
public mapping buildParaExport(dyn_string typeNames, dyn_string pointNames, mapping &elements, bool includeTypes,
                               bool includePoints, bit32 configs, bool portable = false, bool namedDpid = false,
                               string prefix = getSystemName()) {
    mapping types, points;
    if (!genSystemReady(prefix)) return makeMapping();
    if (includeTypes)
        types = createMappingOfSelectedDataPointTypesFromParaList(typeNames,prefix);
    bool tracked = isFunctionDefined("genJobCancelled");
    if (tracked && genJobCancelled()) return makeMapping();
    if (includePoints || configs != 0) {
        points = createMappingOfSelectedDataPointsFromParaList(typeNames, pointNames, portable, prefix);
        if (tracked && genJobCancelled()) return makeMapping();
        if (includePoints) getDpCommonConfig(points,-1,prefix);
        if (tracked && genJobCancelled()) return makeMapping();
        if (configs != 0) getConfig(elements, configs, portable, namedDpid,prefix);
        if (tracked && genJobCancelled()) return makeMapping();
        pasteDataPointElementsIntoDataPoints(points, elements);
    }
    if (tracked && genJobCancelled()) return makeMapping();
    return unionDataPointsAndDataPointTypes(types, points);
}

/*
 * \brief           @@@@
 * \note            @@@@
 * \param[in]       @@@@
 * \param[in]       @@@@
 * \return          @@@@
 */
public uint getSizeOfAllDataInMegaBytes(uint sizeofmappingdatapointtypes, uint sizeofmappingdatapoints) {

    uint sizeinbytes, sizeinkilobytes, sizeinmegabytes;

    sizeinbytes     = sizeofmappingdatapointtypes + sizeofmappingdatapoints;
    sizeinkilobytes = sizeinbytes / 1024;
    sizeinmegabytes = sizeinkilobytes / 1024;

    return sizeinmegabytes;
}
/*
 * \brief           @@@@
 * \note            @@@@
 * \param[in]       @@@@
 * \param[in]       @@@@
 * \return          @@@@
 */
public void calculateSizeOfDataPointTypes(mapping mdatapoints, mapping &dptsize, mapping dpsize) {

    string dpType, sdp;

    for (int i = 1; i <= mappinglen(mdatapoints); i++) {

        sdp               = mappingGetKey(mdatapoints, i);
        dpType            = mdppara[sdp]["dpType"];
        dptsize[dpType]   += dpsize[sdp];
    }
}
/***********************************************************/
/*              End of the  function block                 */
/***********************************************************/
