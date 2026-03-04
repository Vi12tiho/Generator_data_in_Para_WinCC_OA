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

/*
 * \brief           Change DpType in Para
 * \note            If both DpTypes not equal(that you get from file and in Para)
 * \param[in]       _types:  array of data type Dpe
 * \param[in]       _elements: array of Dpe
 * \param[in]       dptTreeName: name DpType
 * \return          -1 if error, 0 if not chaged, 1 if changed
 */
int changeDpType(dyn_dyn_int _types, dyn_dyn_string _elements, string dptTreeName) {

    dyn_dyn_string elements;
    dyn_dyn_int    types;
    bool           includeSubTypes;

    includeSubTypes = false;/*default value*/

    dpTypeGet(dptTreeName, elements, types, includeSubTypes);

    if (_types.count() != _elements.count()) {
        return -1;
    } else if (elements.count() != _elements.count()) {

        dpTypeChange(_elements, _types);
        return 1;
    } else {
        /*Удаляем лишние элементы слева до момента появления непустого значения ибо они нам не нужны и могут плохо повлиять на функкцию dpTypeChange()*/
        eraseDataFromEndInDynDyn(_elements, "");
        eraseDataFromEndInDynDyn(_types, 0);

        for (uint i = 1; i <= elements.count(); i++) {

            if (elements[i].count() == _elements[i].count() && types[i].count() == _types[i].count()) {

              if (elements[i].count() == types[i].count() && _elements[i].count() == _types[i].count()) {

                  for (uint j = elements[i].count(); j >= 1; j--) {

                      if (types[i][j] != _types[i][j] || elements[i][j] != _elements[i][j]) {

                          dpTypeChange(_elements, _types);
                          return 1;
                      }
                  }
              } else {
                  /*Количество элементов может совпадать, но вот тип элемента нет*/
                  for (uint j = elements[i].count(); j >= 1; j--) {

                      if (j > types[i].count()) {

                          if (elements[i][j] != _elements[i][j]) {

                              dpTypeChange(_elements, _types);
                              return 1;
                          }
                      } else {

                            if (types[i][j] != _types[i][j] && elements[i][j] != _elements[i][j]){

                                dpTypeChange(_elements, _types);
                                return 1;
                            }
                        }
                    }
                }
            } else {

                dpTypeChange(_elements, _types);
                return 1;
            }
        }
    }

    return 0;
}
/*
 * \brief           Check refDpType
 * \note            If DpTypes if ref in another DpType firstly we must create ref DpType
 * \param[in]       _types: array of data type Dpe
 * \param[in]       _elements: array of Dpe
 * \return          true if has refDpType and this dpType exist otherwise false
 */
bool hasRefDpType(dyn_dyn_int _types, dyn_dyn_string _elements, dyn_string &refDpTypeName, string dptName) {

    mapping mDpType;
    bool    bhasRefDpType, hasRefDpTypeInArray;

    bhasRefDpType = false;/*default value*/

    eraseDataFromEndInDynDyn(_elements, "");
    eraseDataFromEndInDynDyn(_types, 0);

    for (uint j = 1; j <= _types.count(); j++) {

        if (_types[j][_types[j].count()] == DPEL_TYPEREF) {

            bhasRefDpType = true;

            if (refDpTypeName.count() == 0) {

                refDpTypeName.append(_elements[j][_elements[j].count()]);
                messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Обнаружена ссыльная DpType: " + _elements[j][_elements[j].count()] + ". Для DpType: " + dptName, MessageType::warning));
            } else {

                /*Проверяем есть ли другие dpt которые не добавлены в массив, кроме той что уже добавили*/
                hasRefDpTypeInArray = false; /*Is refDpType in array yet*/

                for (int i = 1; i <= refDpTypeName.count(); i++) {

                    if (refDpTypeName[i] == _elements[j][_elements[j].count()])
                        hasRefDpTypeInArray = true;
                }

                if (!hasRefDpTypeInArray) {

                    refDpTypeName.append(_elements[j][_elements[j].count()]);
                    messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Обнаружена еще одна ссыльная DpType: " + _elements[j][_elements[j].count()] + ". Для DpType: " + dptName, MessageType::warning));
                }
            }
        }
    }

    return bhasRefDpType;
}
/*
 * \brief           @@@
 * \note            @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \return          @@@
 */
int createRefDpType(mapping dpts, mapping recursionData, mapping mRefDpType, string namesOfRefDpTypes) {

    mapping   m;

    messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Запускаем рекурсию для создания ссылочных dpt которой(ых) нет в Para: " + namesOfRefDpTypes, MessageType::warning));

    m  = mappinglen(recursionData) == 0 ? dpts : recursionData;

    return createDpType(mRefDpType, m);
}
/*
 * \brief           @@@
 * \note            @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \return          @@@
 */
mapping selectRefDpTypesFromMapping(mapping dpts, mapping recursionData, dyn_string refDpTypeName) {

    mapping  mRefDpType, m;
    int      res = 0;

    m = mappinglen(recursionData) == 0 ? dpts : recursionData;

    for (uint j = 1; j <= refDpTypeName.count(); j++) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Запускаем проверку. Есть ли Dpt в переданных начальных данных, которая используется как ссылка", MessageType::info));

        if (mappingHasKey(m, refDpTypeName[j]))
            mRefDpType.insert(refDpTypeName[j], m[refDpTypeName[j]]);
        else
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "В начальных данных нет DpType: " + refDpTypeName[j] + ", которая используется как ссылка", MessageType::warning));
    }

    return mRefDpType;
}
/*
 * \brief           @@@
 * \note            @@@
 * \param[in]       @@@
 * \return          @@@
 */
bool isAllRefsDpTypesExists(dyn_string refDpTypeName) {

    int     j                   = 1;
    int     k                   = refDpTypeName.count();
    bool    bIsRefDpTypeExists  = true;

    while (j <= k) {

        bIsRefDpTypeExists &= dpTypeExists(refDpTypeName[j]);
        j++;
    }

    return bIsRefDpTypeExists;
}
/*
 * \brief           @@@
 * \note            @@@
 * \param[in]       @@@
 * \return          @@@
 */
void deleteExistsRefDpTypesFromArray(dyn_string &refDpTypeName) {

    int     j                   = 1;
    int     k                   = refDpTypeName.count();
    bool    bIsRefDpTypeExists  = true;

    while (j <= k) {

        bIsRefDpTypeExists = dpTypeExists(refDpTypeName[j]);

        if (!bIsRefDpTypeExists) {

            j++;
        } else {
            refDpTypeName.removeAt(j - 1);
            k--;
        }
    }
}
/*
 * \brief           @@@
 * \note            @@@
 * \param[in]       @@@
 * \return          @@@
 */
bool hasRefsDpTypesCreate(dyn_string refDpTypeName) {

    bool hasRefDpTypeCreated = true;

    for (uint j = 1; j <= refDpTypeName.count(); j++) {

        hasRefDpTypeCreated &= dpTypeExists(refDpTypeName[j]);

        if (!hasRefDpTypeCreated)
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Dpt: " + refDpTypeName[j] + ", не создался", MessageType::error));
    }

    refDpTypeName.clear();

    return hasRefDpTypeCreated;
}
/*
 * \brief           Create DpType in Para
 * \param[in]       dpts: mapping of DpTypes name
 * \param[in]       recursionData: mapping of recurs data its dptypes
 * \return          @@@
 */
int createDpType(mapping dpts = makeMapping(), mapping recursionData = makeMapping()) {

    mapping         parametrs, mRefDpTypes;
    dyn_dyn_int     types;
    dyn_dyn_string  elements;
    dyn_string      refDpTypeName;
    int             dataType1, dataType2, err, result, refDpRypeCreated;
    string          dptName, namesOfRefDpTypes;
    bool            hasrefdptype, refDpTypeExists, hasRefDpTypeCreated;

    if (mappinglen(dpts) == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Пустой маппинг dpts", MessageType::fatal));
        return 1;
    }

    /*Серьезная задача на дальнейшее развитие данной функции. При создание dpt, могут появляться ссылочные dpt и в данной функции мы учитываем их повление.
      Но когда мы создаем сначала ссылочные dpt а потом ту что ссылалась на них, то не убираем ссылочные из маппинга хотя стоило бы. Поскольку прогресс бар должен отображать,
      но у него возникают несостыковки. Количество просчитаных dpt меньше чем обходов внутри цикла, так как мы дополнитенльно рекурсивно вызываем эту же функцию для создания
      ссылочных dpt, но не убираем их из маппинга после их создания в рекурсивный момент. Так вот все сводится к то что надо заменить цикл for и поставить цикл while и отслежить
      кто уже создался и кого в расчет не брать.*/
    for (int i = 1; i <= mappinglen(dpts); i++) {

        if(isFunctionDefined("OnPBar"))
            onProgressBars(pLoadBars, pLoadBarMain, 0);

        dptName   = mappingGetKey(dpts, i);
        parametrs = mappingGetValue(dpts, i);

        dataType1 = getType(parametrs[DPT_ELEMENTS]);
        dataType2 = getType(parametrs[DPT_TYPES]);

        if (parametrs[DPT_ELEMENTS].count() == 0 || parametrs[DPT_TYPES].count() == 0) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет одного из массивов: types или elements";
            messagelist.addMessage(Message(smsg, MessageType::error));
            continue;
        }

        if (dataType1 != DYN_DYN_STRING_VAR) {

            switch (dataType1)
            {
              case DYN_STRING_VAR:
                elements = dynStringToDynDynString(parametrs["elements"]);
                break;
              case DYN_ANYTYPE_VAR:
                elements = dynAnytypeToDynDynString(parametrs["elements"]);
                break;
              case DYN_DYN_ANYTYPE_VAR:
                elements = (dyn_dyn_string)parametrs["elements"];
                break;
            }
        } else {
            elements = parametrs[DPT_ELEMENTS];
        }

        if (dataType2 != DYN_DYN_INT_VAR) {

            switch (dataType2)
            {
              case DYN_INT_VAR:
                types = dynIntToDynDynInt(parametrs["types"]);
                break;
              case DYN_ANYTYPE_VAR:
                types = dynAnytypeToDynDynInt(parametrs["types"]);
                break;
              case DYN_DYN_ANYTYPE_VAR:
                types = (dyn_dyn_int)parametrs["types"];
                break;
            }
        } else {
            types = parametrs[DPT_TYPES];
        }

        if (dpTypeExists(dptName)) {

            err = changeDpType(types, elements, dptName);
            continue;
        }

        /*Проверка есть ли ссыльные dpt у текущей dpt*/
        hasrefdptype = hasRefDpType(types, elements, refDpTypeName, dptName);

        if (hasrefdptype) {

            /*Если ссыльные dpt у текущей dpt имеются, то проверим существую ли они в Para. Те которых нет надо будет создать. Если есть dpt которой нет в Para то вернетс false*/
            refDpTypeExists = isAllRefsDpTypesExists(refDpTypeName);
            /*Если в Para есть все ссылочные dpt то можем создать текущую*/
            if (refDpTypeExists) {

                messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Создаем Dpt, так как все ссылочные dpt уже есть в Para: " + dptName, MessageType::warning));
                dpTypeCreate(elements, types);
                continue;
            }
            /*Удаляем те ссылочные которые уже существуют в Para*/
            deleteExistsRefDpTypesFromArray(refDpTypeName);
            /*Отбираем ссыльные dpt которые есть в начальных данных, если не хватает то вышестоящий dpt не должны быть создана*/
            mRefDpTypes = selectRefDpTypesFromMapping(dpts, recursionData, refDpTypeName);

            if (mappinglen(mRefDpTypes) != dynlen(refDpTypeName)) {

                messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Dpt: " + dptName + ", не будет создана так как не хватает начальных данных для создания ссылочных dpt для текущей dpt", MessageType::error));

                /*Объясню  почему так. Если у нас самый первый проход в функции, то ретерн выйдет из функции, но есть и другие dpt которые надо создать. А в случае если у нас запущена рекурсия */
                if (mappinglen(recursionData) == 0)
                    continue;
                else
                    return 2;
            }

            /*Мы проверили есть ли у dpt ссыльные dpt, затем проверили не существуют ли они в Para, затем проверили есть ли все ссыльные dpt в начальных данных!! чтобы можно было в дальнейшем их создать*/

            namesOfRefDpTypes = dynStringToString(refDpTypeName, "|");

            refDpRypeCreated = createRefDpType(dpts, recursionData, mRefDpTypes, namesOfRefDpTypes);

            /*Проверяем создалась ли ссыльная dpt*/
            if (!(bool)refDpRypeCreated)
                hasRefDpTypeCreated = hasRefsDpTypesCreate(refDpTypeName);

            if (!hasRefDpTypeCreated || refDpRypeCreated >= 1) {/*Если получиили 1 или 2 в refDpRypeCreated*/

                messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Dpt: " + dptName + ", не будет создана так как произошла ошибка при создании ссылочных dpt для текущей dpt", MessageType::error));

                if (mappinglen(recursionData) == 0)
                    continue;
                else
                    return 2;
            }
             //Создаем основную dpt для которой создавались все ссыльные dpt
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Создаем Dpt после рекурсивного создания всех ссыльных Dpt которые в ней используются: " + dptName, MessageType::warning));
            dpTypeCreate(elements, types);
        } else {

            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Создаем Dpt: " + dptName, MessageType::warning));
            dpTypeCreate(elements, types);
        }
    }

    return 0;
}
/*
 * \brief           Delete DpType with refDpType in Para
 * \note            If DpType is refDpType firstly we must delete DpTypes that contains refDpType and then delete refDpType
 * \param[in]       dpts: array of DpTypes that contains refDpType
 */
void deleteRefDpType(dyn_dyn_string dpTypeRefs) {

    dyn_string dpt;

    if (dpTypeRefs.count() == 0) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "В функцию не были переданые данные!";
        messagelist.addMessage(Message(smsg, MessageType::error));
        return;
    }

    for (int j = 1; j <= dpTypeRefs.count(); j++) {

        if (dpTypeExists(dpTypeRefs[j][1])) {

          smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Удаляется dpt: " + dpTypeRefs[j][1] + "в которой содержится ссылочная dpt";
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

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Эта dpt используется в других dpt ее удалять первой нельзя " + dptKillList[i];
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
void createDp(mapping dps = makeMapping(), int _sysnum = 1) {

    mapping parametrs;
    int sysnum;
    string dpName;

    if (_sysnum == 1)
        sysnum = getSystemId();

    if (mappinglen(dps) == 0) {

        smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "В функцию не были переданые данные!";
        messagelist.addMessage(Message(smsg, MessageType::error));
        return;
    }

    for (int i = 1; i <= mappinglen(dps); i++) {

        if(isFunctionDefined("OnPBar"))
            onProgressBars(pLoadBars, pLoadBarMain, 1);

        dpName    = mappingGetKey(dps, i);
        parametrs = mappingGetValue(dps, i);

        if(dpExists(dpName)) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Dp уже есть в проекте: " + dpName;
            messagelist.addMessage(Message(smsg, MessageType::error));
            continue;
        }

        if(!mappingHasKey(parametrs, DP_DPTYPE)) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет ключа указывающего принадлежность dp к dpt в маппинге который был передан в функцию: " + dpName;
            messagelist.addMessage(Message(smsg, MessageType::error));
            continue;
        }

        if (!dpTypeExists(parametrs[DP_DPTYPE])) {

            smsg = (string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "dpt не создана: " + parametrs[DP_DPTYPE];
            messagelist.addMessage(Message(smsg, MessageType::error));
            continue;
        }

        if (mappingHasKey(parametrs, DP_NUMBER))
            dpCreate(dpName,parametrs[DP_DPTYPE],sysnum,parametrs[DP_NUMBER]);
        else
            dpCreate(dpName,parametrs[DP_DPTYPE],sysnum);
    }
}
/*
 * \brief           Delete Dp in Para
 * \param[in]       dpKillList: array of Dps that be killed
 */
void deleteDp(dyn_string dpKillList = makeDynString()) {

    if (dpKillList.count() == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "В функцию не были переданые данные!", MessageType::error));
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
