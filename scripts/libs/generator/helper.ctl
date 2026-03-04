#uses "generator/consts.ctl"
#uses "classes/Log.ctl"

/*
 * \file            helper.ctl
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
 * \brief           Создания маппинга со всеми протокольными драйверами
 * \note            @
 * \return          mapping of drivers on project
 */
mapping createMappingOfDriversManager() {

    dyn_int       di;
    dyn_string    driversManeger;
    mapping       m;
    int           countOfManagers, managerNumber;
    string        managerOptions, managerName;

    countOfManagers = pmonGetCount();
    driversManeger  = NAMES_DRIVER_MANAGER;

    for(int i = 1 ; i <= countOfManagers ; i++){

        managerName = pmonGetName(i);

        if (driversManeger.contains(managerName)) {

            managerOptions = pmonGetOptions(i);
            managerNumber  = pmonGetNum(i);

            if (!mappingHasKey(m,managerName)) {
                m[managerName] = makeMapping();
            }

            if (!mappingHasKey(m[managerName],"options")) {
                m[managerName]["options"] = makeDynString();
            }

            if (!mappingHasKey(m[managerName],"idx")) {
                m[managerName]["idx"] = makeDynInt();
            }

            if (!mappingHasKey(m[managerName],"num")) {
                m[managerName]["num"] = makeDynInt();
            }

            m[managerName]["options"].append(managerOptions);
            m[managerName]["idx"].append(i);
            m[managerName]["num"].append(managerNumber);
        }
    }

    return m;
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
bool checkErrors(mapping configs, mapping &attributes, int &elementType, string dpe, string functionname, string configname) {

    if (!dpExists(dpe)) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + functionname + "|" + dpe + "|" + "Не существует точки", MessageType::info));
        return true;
    }

    if (dpe == DP_DPTYPE || dpe == configname || dpe == DP_NUMBER)
        return true;

    if (!mappingHasKey(configs, DPE_ELEMENTTYPE)) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + functionname + "|" + dpe + "|" + "Не указан тип данных для точки, заполнять ее не будем", MessageType::info));
        return true;
    }

    elementType = configs[DPE_ELEMENTTYPE];

    if (!mappingHasKey(configs, configname)) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + functionname + "|" + dpe + "|" + "Нет конфигурационного элемента " + configname, MessageType::info));
        return true;
    }

    attributes = configs[configname];

    if (mappinglen(attributes) == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + functionname + "|" + dpe + "|" + "У конфигурационного элемента " + configname + " нет атрибутов", MessageType::info));
        return true;
    }

    return false;
}
/*
 * \brief           Вспомогательная функция получения строки из файла .cat
 * \note            @
 * \param[in]       catalogue: имя файла
 * \param[in]       msgKey: имя ключа
 * \return          возращается значение по ключу
 */
string getCatStrOrKey(string catalogue, string msgKey) {

    dyn_errClass err;
    string       sValue;

    sValue  = getCatStr(catalogue, msgKey);
    err     = getLastError();

    if (dynlen(err) > 0)
        return msgKey;
    else
        return sValue;
}
/*
 * \brief           Функция удаления пустых элементов с конца справа до момента пока найдется непустой или ненулевой элемент
 * \note            @
 * \param[in]       elements: матрица данных
 * \param[in]       dataToErase: данные которые надо удалить
 */
void eraseDataFromEndInDynDyn(dyn_dyn_anytype &elements, anytype dataToErase) {

  uint i, j;

  for(i = 1; i <= elements.count(); i++) {

    j = elements[i].count();

    while (j >= 1) {

      if (elements[i][j] == dataToErase)
          dynRemove(elements[i], j);
      else
          break;

      j--;
    }
  }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \param[in]       @
 * \param[in]       @
 */
void errorHandlingDpSet(int error, bool &all_right, dyn_errClass err = getLastError()) {

    if(dynlen(err) > 0) {

        throwError(err);
        errorDialog(err);
        all_right = false;
    } else {
        all_right = true;
    }
}
/*
 * \brief           @
 * \note            @
 * \param[in]       @
 * \return          @
 */
void createCns(mapping m) {

  string systemName = getSystemName();//idSystem
  string view;//ID of the view CAUTION
  string viewDisplay;// Display name of the view
  string viewWithoutColon;
  string viewSeparator = ".";
  string nodePath, idNode, nodeDisplayName, dpeNode;
  string kks;
  string parameterName;
  anytype parameterValue;
  mapping parametrs;
  int typeNode;
  systemName.replace(":", "");

  uint level;
  bit32 state;
  bit32 myPerm = "00000000000000000000001111111111";
  setBit(state, CNS_OPC_ACCESS_LEVEL_BIT_NO_INHERITED, false);
  setBit(state, CNS_OPC_ACCESS_LEVEL_BIT_READ, true);
  setBit(state, CNS_OPC_ACCESS_LEVEL_BIT_WRITE, true);
  setBit(state, CNS_OPC_ACCESS_LEVEL_BIT_ALARM, false);
  setBit(state, CNS_OPC_ACCESS_LEVEL_BIT_HISTORY, false);
  setBit(state, CNS_OPC_ACCESS_LEVEL_BIT_EVENT, false);
  level = state;

  if (mappingHasKey(m, systemName)) {
    dyn_anytype dviewDisplay = mappingKeys(config[systemName]);

    if (dynlen(dviewDisplay) == 1) viewDisplay = dviewDisplay[1];

    view = systemName + "." + viewDisplay + ":";
    viewWithoutColon = systemName + "." + viewDisplay;

    cns_setViewPermission(viewWithoutColon, 0, myPerm);

    if (!cns_viewExists(view)) cns_createView(viewWithoutColon, viewDisplay, viewSeparator);

    if (mappingHasKey(m[systemName], viewDisplay)) {

      mapping keyKks = m[systemName][viewDisplay];

      for (int i = 1; i <= mappinglen(keyKks); i++) {
        parametrs = mappingGetValue(keyKks, i);
        kks = mappingGetKey(keyKks, i);

        for (int j = 1; j <= mappinglen(parametrs); j++) {
          parameterName = mappingGetKey(parametrs, j);
          parameterValue = mappingGetValue(parametrs, j);

          switch (parameterName)
          {
            case "nodePath":
              nodePath = parameterValue;
              break;
            case "idNode":
              idNode = parameterValue;
              break;
            case "nodeDisplayName":
              nodeDisplayName = parameterValue;
              break;
            case "dpeNode":
              dpeNode = parameterValue;
              break;
            case "typeNode":
              typeNode = (int)parameterValue;
              break;
          }
        }

        if (!cns_nodeExists(nodePath)) {
          cns_createTreeOrNode(view, idNode, nodeDisplayName, dpeNode, typeNode);
          cns_setNodeOpcAccesslevel(nodePath,level);
        }

        nodePath = "";
        idNode = "";
        nodeDisplayName = "";
        dpeNode = "";
        typeNode = 0;
      }
    }
  }
}
/***********************************************************/
/*              End of the  function block                 */
/***********************************************************/
