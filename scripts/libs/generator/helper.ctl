#uses "generator/locale.ctl"
#uses "generator/systems.ctl"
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

    // PMON находится под индексом 0, последний менеджер — под countOfManagers - 1.
    for (int i = 1; i < countOfManagers; i++) {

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

bool importElementTypeMatches(string dpe, string declared, int actual, string section) {
    if (declared == (string)actual) return true;
    // У ссылки на структурный DPT схема содержит 41, а экземпляр возвращает тип корня (1).
    // Проверяем саму ссылку, чтобы обычный STRUCT с неверным кодом по-прежнему давал ошибку.
    return section == CONFIG_ORIGINAL_NAME && declared == (string)DPEL_TYPEREF &&
           actual == DPEL_STRUCT && dpTypeRefName(dpe) != "";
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
bool checkErrors(mapping configs, mapping &attributes, int &elementType, string dpe, string functionname, string configname, bool &ok) {

    if (!dpExists(dpe)) {

        ok = false;
        messagelist.addMessage(Message((string)getCurrentTime() + "|" + functionname + "|" + dpe + genText("|DPE not found in the project", "|DPE отсутствует в проекте"), MessageType::error));
        return true;
    }

    if (dpe == DP_DPTYPE || dpe == configname || dpe == DP_NUMBER)
        return true;

    if (!mappingHasKey(configs, DPE_ELEMENTTYPE)) {

        ok = false;
        messagelist.addMessage(Message((string)getCurrentTime() + "|" + functionname + "|" + dpe + genText("|Missing dpElementType", "|Не указан dpElementType"), MessageType::error));
        return true;
    }

    elementType = dpElementType(dpe);
    if (!importElementTypeMatches(dpe,(string)configs[DPE_ELEMENTTYPE],elementType,configname)) {
        ok = false;
        messagelist.addMessage(Message((string)getCurrentTime() + "|" + functionname + "|" + dpe + genText("|DPE type differs from dpElementType in JSON", "|Тип DPE не совпадает с dpElementType в JSON"), MessageType::error));
        return true;
    }

    // Если в JSON раздел пропущен или пуст, оставляем текущие настройки DPE в Para.
    if (!mappingHasKey(configs, configname)) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + functionname + "|" + dpe + "|" + genText("Missing configuration ", "Нет конфигурационного элемента ") + configname, MessageType::info));
        return true;
    }

    if (getType(configs[configname]) != MAPPING_VAR) {
        ok = false;
        messagelist.addMessage(Message((string)getCurrentTime() + "|" + functionname + "|" + dpe + "|" + configname + genText(" must be a JSON object", " должен быть объектом JSON"), MessageType::warning));
        return true;
    }

    attributes = configs[configname];

    if (mappinglen(attributes) == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + functionname + "|" + dpe + "|" + genText("Configuration ", "У конфигурационного элемента ") + configname + genText(" has no attributes", " нет атрибутов"), MessageType::info));
        return true;
    }

    return false;
}

// При выборе в списке панель может дополнять набор DP и DPE. Перед записью собираем его заново,
// иначе в загрузку попадут и точки, с которых пользователь уже снял выделение.
void collectImportPoints(mapping &filePoints, dyn_string names, mapping &points, mapping &elements, bool appendToSelection = false) {
    if (!appendToSelection) {
        points.clear();
        elements.clear();
    }
    for (int i = 1; i <= dynlen(names); i++) {
        string name = names[i];
        if (!mappingHasKey(filePoints, name) || getType(filePoints[name]) != MAPPING_VAR) {
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + name + genText("|Missing DP object in the file", "|Нет объекта DP в файле"), MessageType::warning));
            continue;
        }
        mapping values = filePoints[name];
        if (!mappingHasKey(values, DP_NUMBER))
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + name + genText("|Missing ", "|Нет ") + DP_NUMBER, MessageType::info));
        if (!mappingHasKey(values, CONFIG_COMMON_NAME))
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + name + genText("|Missing ", "|Нет ") + CONFIG_COMMON_NAME, MessageType::info));
        // Создаём набор параметров для каждой DP заново, чтобы она не унаследовала dpNo или _common предыдущей точки.
        mapping params = makeMapping();
        for (int j = 1; j <= mappinglen(values); j++) {
            string key = mappingGetKey(values, j);
            if (key == DP_DPTYPE || key == DP_NUMBER || key == CONFIG_COMMON_NAME)
                params.insert(key, values[key]);
            else
                elements.insert(key, values[key]);
        }
        points.insert(name, params);
    }
}

// Архивная группа и класс аларма задаются именем корневой DP, с системным префиксом или без него.
bool importReferenceExists(string name, string typeName) {
    if (name.endsWith(".")) name.remove(name.length() - 1, 1);
    if (name == "" || !dpExists(name)) return false;
    if (name != dpSubStr(name, DPSUB_DP) && name != dpSubStr(name, DPSUB_SYS_DP)) return false;
    return dpTypeName(name) == typeName;
}

// Для удаления раздел должен содержать ровно одно поле $remove с логическим значением true.
bool isConfigRemoval(mapping attributes) {
    if (mappinglen(attributes) != 1 || !mappingHasKey(attributes, "$remove"))
        return false;

    return getType(attributes["$remove"]) == BOOL_VAR && attributes["$remove"] == true;
}

// Даже при rc == 0 менеджер может сообщить об ошибке через getLastError().
bool importConfigIoOk(string operation, string attribute, int rc, dyn_errClass errors) {
    if (rc == 0 && dynlen(errors) == 0)
        return true;

    string detail = "rc=" + (string)rc;
    if (dynlen(errors) > 0)
        detail += ", " + getErrorText(errors);
    messagelist.addMessage(Message((string)getCurrentTime() + "|" + operation + "|" + attribute + "|" + detail, MessageType::error));
    return false;
}

// Считываем ошибки сразу после записи. Перед возвратом из обработчика в журнал попадают DPE и операция.
bool importWriteOk(string attribute, int rc) {
    dyn_errClass errors = getLastError();
    return importConfigIoOk(genText("Write", "Запись"), attribute, rc, errors);
}

int readImportConfigType(string attribute) {
    // Если dpGet не заполнил результат, -1 отличает такой случай от прочитанного DPCONFIG_NONE.
    int configType = -1;
    int rc = dpGet(attribute, configType);
    dyn_errClass errors = getLastError();
    if (!importConfigIoOk("dpGet", attribute, rc, errors))
        return -1;
    if (configType < 0)
        messagelist.addMessage(Message((string)getCurrentTime() + "|dpGet|" + attribute + genText("|Could not read the config type", "|Не получен тип конфигурации"), MessageType::error));
    return configType;
}

bool writeImportConfigAttribute(string attribute, anytype value) {
    int rc = dpSetWait(attribute, value);
    dyn_errClass errors = getLastError();
    return importConfigIoOk("dpSetWait", attribute, rc, errors);
}

// Event может отклонить снятие конфига с незавершёнными событиями.
// Узнаём это до выключения _active. События автоматически не квитируем.
string importAlarmChangeBlock(string dpe) {
    dyn_atime events;
    int rc = dpGet(dpe + ":_alert_hdl.._alerts",events);
    dyn_errClass errors = getLastError();
    if (rc != 0 || dynlen(errors))
        return genText("Could not check pending alerts for ", "Не удалось проверить события аларма для ") + dpe;
    if (!dynlen(events)) return "";
    return genText("Pending alerts prevent replacing or removing this config. Check the alert screen.",
                   "Есть незавершённые события. Замена и удаление конфига заблокированы. Проверьте журнал тревог.");
}

bool clearImportConfig(string dpe, string configName, string activeAttribute = "") {
    string prefix = dpe + ":" + configName + "..";
    string typeAttribute = prefix + "_type";
    int previousType = readImportConfigType(typeAttribute);
    if (previousType < 0)
        return false;
    if (previousType == DPCONFIG_NONE)
        return true;

    if (configName == CONFIG_ALERT_HDL_NAME) {
        string reason = importAlarmChangeBlock(dpe);
        if (reason != "") {
            messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + reason, MessageType::error));
            return false;
        }
    }
    bool wasActive = false;
    if (activeAttribute != "") {
        string attribute = prefix + activeAttribute;
        int rc = dpGet(attribute, wasActive);
        dyn_errClass errors = getLastError();
        if (!importConfigIoOk("dpGet", attribute, rc, errors))
            return false;
        if (wasActive && !writeImportConfigAttribute(attribute, false))
            return false;
    }

    // Код возврата записи и фактический _type проверяем отдельно. К замене можно перейти только после снятия конфига.
    bool written = writeImportConfigAttribute(typeAttribute, DPCONFIG_NONE);
    int currentType = readImportConfigType(typeAttribute);
    if (currentType == DPCONFIG_NONE)
        return written;

    if (currentType >= 0)
        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + typeAttribute + genText("|Config type after removal: ", "|После снятия прочитан тип ") + (string)currentType, MessageType::error));
    // Возвращаем прежнюю активность только при совпадении типов, чтобы не включить другой конфиг.
    if (wasActive && currentType == previousType)
        writeImportConfigAttribute(prefix + activeAttribute, true);
    return false;
}

// Вызывающий код уже обнаружил $remove. Результат отличает успешное удаление от отказа.
bool removeRequestedConfig(string dpe, string configName, mapping attributes, string activeAttribute) {
    if (isConfigRemoval(attributes)) return clearImportConfig(dpe, configName, activeAttribute);
    messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + configName + genText(" requires only the $remove field set to true", " ожидает единственное поле $remove со значением true"), MessageType::warning));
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
