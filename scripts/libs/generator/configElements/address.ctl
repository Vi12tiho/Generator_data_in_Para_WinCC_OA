#uses "generator/consts.ctl"
#uses "classes/Log.ctl"

/*
 * \file            address.ctl
 */
/*
 * \note            You can add new function with driver name if there is no such function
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
DPATTR_ADDR_MODE_UNDEFINED              0       Undefined.
DPATTR_ADDR_MODE_OUTPUT                 1       Standard output. This mode uses a group connection on address subindices. If the value of a subindex changes, the driver retrieves all values of all subindices in a hotlink and creates a telegram with these values for the periphery. In other words, the driver always receives all values when one of the sub-indices changes.
DPATTR_ADDR_MODE_INPUT_SPONT            2       Input for spontaneous data
DPATTR_ADDR_MODE_INPUT_SQUERY           3       Input for single queries
DPATTR_ADDR_MODE_INPUT_POLL             4       Input for polling (cyclic query).
DPATTR_ADDR_MODE_OUTPUT_SINGLE          5       Output with single connection on address subindices. If a subindex changes, the driver only receives the value of the changed subindex in a hotlink. This means that if the message consists of several subindeces, the data of the missing subindeces is allocated 0. If only one subindex exists for an address, the address modes OUTPUT and OUTPUT_SINGLE have the same behavior.
DPATTR_ADDR_MODE_IO_SPONT               6       Input/output for spontaneous data
DPATTR_ADDR_MODE_IO_POLL                7       Input/output for polling (cyclic query).
DPATTR_ADDR_MODE_IO_SQUERY              8       Input/output for single queries
DPATTR_ADDR_MODE_AM_ALERT               9       Hardware alert handling. External alerts are triggered via this address.
DPATTR_ADDR_MODE_INPUT_ON_DEMAND        10      Currently not in use.
DPATTR_ADDR_MODE_INPUT_CYCLIC_ON_USE    11      Input, Value is polled only if a query (e.g. dpConnect() oder dpQueryConnect() ) exists for the element.
DPATTR_ADDR_MODE_IO_ON_DEMAND           12      Currently not in use.
DPATTR_ADDR_MODE_IO_CYCLIC_ON_USE       13      Input/output, Value is polled only if a query (e.g. dpConnect() oder dpQueryConnect() ) exists for the element.
DPATTR_ADDR_MODE_INPUT_SPONT_ON_USE     14      Input, address is only subscribed for transmission if a query (e.g. dpConnect() oder dpQueryConnect() ) exists for the element.
DPATTR_ADDR_MODE_IO_SPONT_ON_USE        15      Input/output, address is only subscribed for transmission if a query (e.g. dpConnect() oder dpQueryConnect() ) exists for the element.
*/
/*
daAttrArray[1] = addressType
daAttrArray[2] = addressDataType
daAttrArray[3] = addressDirection
daAttrArray[4] = addressOffset
daAttrArray[5] = addressSubIndex
daAttrArray[6] = addressDriverIdent
daAttrArray[7] = addressReference
daAttrArray[8] = addressPollGroup
daAttrArray[9] = addressConnection
daAttrArray[10] = addressInternal
daAttrArray[11] = addressLowLevel
daAttrArray[12] = addressActive
*/
/*
 * \brief           Get modbus function numbers depending on direction
 * \note            @
 * \param[in]       array of function numbers
 * \param[in]       @@@
 * \return          @@@
 */
dyn_int getModbusFcNumbers(string sReference, int iDirection) {

    dyn_int di = makeDynInt();

    if (sReference == "U" && iDirection == 2)// Unicos input spontaneous
        di = makeDynInt(1, 18, 17);

    else if (sReference == "M" && (iDirection == 2 || iDirection == 1))// Modbus input spontaneous / output
        di = makeDynInt(5, 6, 15, 16);

    else if (sReference == "M" && (iDirection == 3 || iDirection == 4))// Modbus input single query / polling
        di = makeDynInt(1, 2, 3, 4, 7, 24);

    else if (sReference == "M" && (iDirection == 7 || iDirection == 8))// Modbus int/out single query / polling
        di = makeDynInt(1, 3);

    return (di);
}
/*
 * \brief           Getting Poll Groups from Para
 * \note            @@@
 * \return          @@@
 */
dyn_string getPollGroups() {

    dyn_string  ds;
    string      dpPattern, dpTypePoolGroup;
    bool        ignoreCase;

    dpPattern         = "*";
    dpTypePoolGroup   = "_PollGroup";
    ignoreCase        = false;
    ds                = dpNames(dpPattern, dpTypePoolGroup, ignoreCase);/* Find poll groups in Para*/

    for (int i = 1; i <= dynlen(ds); i++)
        ds[i] = dpSubStr(ds[i], DPSUB_DP);

    return ds;
}
/*
 * \brief           Getting Modbus Plk numbers from Para
 * \note            @@@
 * \param[in]       @@@
 * \return          @@@
 */
bool getModPlkServers(dyn_string &dpModPlk) {

    string  dpPattern, dpTypeModPlk;
    bool    ignoreCase;

    dpPattern     = "*";
    dpTypeModPlk  = "_Mod_Plc";
    ignoreCase    = false;
    dpModPlk      = dpNames(dpPattern, dpTypeModPlk, ignoreCase);

    for (int i = 1; i <= dynlen(dpModPlk); i++)
        dpModPlk[i]  = dpSubStr(dpModPlk[i], DPSUB_DP);

    return true;
}
/*
 * \brief           Getting Opc servers from Para
 * \note            @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \return          @@@
 */
bool getOpcServers(dyn_string dpOpcServer, dyn_string dpOpcGroup) {

    dyn_string  ref, dspattern;
    string      dpPattern, dpTypeOpcServer, dpTypeOpcGroup;
    bool        ignoreCase;

    dpTypeOpcServer         = "_OPCServer";
    dpTypeOpcGroup          = "_OPCGroup";
    dpPattern               = "*";
    ignoreCase              = false;
    dpOpcServer             = dpNames(dpPattern, dpTypeOpcServer, ignoreCase);
    dpOpcGroup              = dpNames(dpPattern, dpTypeOpcGroup, ignoreCase);

    for (int i = 1; i <= dynlen(dpOpcServer); i++)
        dpOpcServer[i]      = dpSubStr(dpOpcServer[i], DPSUB_DP);

    for (int i = 1; i <= dynlen(dpOpcGroup); i++)
        dpOpcGroup[i]       = dpSubStr(dpOpcGroup[i], DPSUB_DP);

    return true;
}
/*
 * \brief           Getting OpcUa servers from Para
 * \note            @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \return          @@@
 */
bool getOpcUaServers(dyn_string &dpOpcUa, dyn_string &dpOpcUaServer, dyn_string &dpOpcUaSubscription) {

    string      dpPattern, dpTypeOpcUa, dpTypeOpcUaServer, dpTypeOpcUaSubscription;
    bool        ignoreCase;

    dpTypeOpcUa             = "_OPCUA";
    dpTypeOpcUaServer       = "_OPCUAServer";
    dpTypeOpcUaSubscription = "_OPCUASubscription";
    dpPattern               = "*";
    ignoreCase              = false;
    dpOpcUa                 = dpNames(dpPattern, dpTypeOpcUa, ignoreCase);
    dpOpcUaServer           = dpNames(dpPattern, dpTypeOpcUaServer, ignoreCase);
    dpOpcUaSubscription     = dpNames(dpPattern, dpTypeOpcUaSubscription, ignoreCase);

    for (int i = 1; i <= dynlen(dpOpcUa); i++)
        dpOpcUa[i]              = dpSubStr(dpOpcUa[i], DPSUB_DP);

    for (int i = 1; i <= dynlen(dpOpcUaServer); i++)
        dpOpcUaServer[i]        = dpSubStr(dpOpcUaServer[i], DPSUB_DP);

    for (int i = 1; i <= dynlen(dpOpcUaSubscription); i++)
        dpOpcUaSubscription[i]  = dpSubStr(dpOpcUaSubscription[i], DPSUB_DP);

    return true;
}
/*
 * \brief           Shared functions from all address functions
 * \note            @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \return          @@@
 */
bool sharedFunctionality(string dpe, dyn_string dpsPollGroup, dyn_anytype daAttrArray) {

    /*Общие части во всех функция*/
    dpSetWait(dpe + ":" + "_address" + ".." + "_reference",      daAttrArray[7],
              dpe + ":" + "_address" + ".." + "_direction",      daAttrArray[3]);

    if ((daAttrArray[3] == DPATTR_ADDR_MODE_INPUT_POLL || daAttrArray[3] == DPATTR_ADDR_MODE_IO_POLL) && (daAttrArray[8] == "" || dynlen(dpsPollGroup) == 0 || !dpsPollGroup.contains("_" + daAttrArray[8]))) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нарушено одно из условий для группы опроса. 1 Для точки не указана группа опроса " + dpe + ". 2 Нет Ни одной группы опроса в проекте" + ". 3 Неверно указана группа опроса для точки " + dpe, MessageType::error));
        dpSetWait(dpe + ":" + "_address" + ".." + "_direction", DPATTR_ADDR_MODE_UNDEFINED);
        return true;
    }

    if (daAttrArray[3] == DPATTR_ADDR_MODE_INPUT_POLL || daAttrArray[3] == DPATTR_ADDR_MODE_IO_POLL)
        dpSetWait(dpe + ":" + "_address" + ".." + "_poll_group", "_" + daAttrArray[8]);

    dpSetWait(dpe + ":" + "_address" + ".." + "_datatype",       daAttrArray[2]);

    dpSetWait(dpe + ":" + "_address" + ".." + "_offset",         daAttrArray[4],
              dpe + ":" + "_address" + ".." + "_subindex",       daAttrArray[5]);

    dpSetWait(dpe + ":" + "_address" + ".." + "_lowlevel",       daAttrArray[11],
              dpe + ":" + "_address" + ".." + "_internal",       daAttrArray[10]);
    dpSetWait(dpe + ":" + "_address" + ".." + "_active",         daAttrArray[12]);

    return false;
}
/*
 * \brief           Set attributes to dpe if you work with modbus driver
 * \note            You can read information about attributes that used in this function in winccoa documentation
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 */
void modbus(string dpe, dyn_string dpsPollGroup, int distribDriver, dyn_anytype daAttrArray, dyn_string dpModPlk) {

    dyn_int     fcnumber;
    dyn_string  dspattern, ref;
    bool        result;

    ref = strsplit(daAttrArray[7], ".");

    if (daAttrArray[1] == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "addressType равен 0 либо неопределен", MessageType::error));
        return;
    }

    dpSetWait(dpe + ":" + "_address" + ".." + "_type",       daAttrArray[1],
              dpe + ":" + "_address" + ".." + "_drv_ident",  daAttrArray[6],
              dpe + ":" + "_address" + ".." + "_active",     false);

    if (daAttrArray[3] == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "Направление не указано", MessageType::error));
        return;
    }

    fcnumber = getModbusFcNumbers(ref[1], daAttrArray[3]);

    if (!fcnumber.contains((int)ref[3])) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "Неправильно указан FC в адресе", MessageType::error));
        return;
    }

    if (daAttrArray[7] == "") {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "Нет ссылки(адреса)", MessageType::error));
        return;
    }

    dspattern = dynPatternMatch("*" + ref[2], dpModPlk);

    if (distribDriver != (int)ref[2]) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "Неверно указан ПЛК. № драйвера и № ПЛК разнятся", MessageType::error));
        return;
    }

    if (dynlen(dspattern) == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет внутренней точки _Mod_Plc_" + ref[2], MessageType::error));
        return;
    }

    result = sharedFunctionality(dpe, dpsPollGroup, daAttrArray);

    if (result)
        return;
}
/*
 * \brief           Set attributes to dpe if you work with opcua driver
 * \note            You can read information about attributes that used in this function in winccoa documentation
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 */
void opcua(string dpe, dyn_string dpsPollGroup, int distribDriver, dyn_anytype daAttrArray, dyn_string dpOpcUa, dyn_string dpOpcUaServer, dyn_string dpOpcUaSubscription) {

    dyn_string  ref, dspattern;
    bool        result;

    ref = strsplit(daAttrArray[7], "$");

    if (daAttrArray[1] == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "addressType равен 0 либо неопределен", MessageType::error));
        return;
    }

    dpSetWait(dpe + ":" + "_address" + ".." + "_type",       daAttrArray[1],
              dpe + ":" + "_address" + ".." + "_drv_ident",  daAttrArray[6],
              dpe + ":" + "_address" + ".." + "_active",     false);

    if (daAttrArray[7] == "") {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "Нет ссылки(адреса)", MessageType::error));
        return;
    }

    dspattern = dynPatternMatch("*" + (string)distribDriver, dpOpcUa);

    if (dynlen(dspattern) == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точки _OPCUA" + (string)distribDriver, MessageType::error));
        return;
    }

    if (dynlen(dpOpcUaServer) == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точек у _OPCUAServer", MessageType::error));
        return;
    }

    if (!dpOpcUaServer.contains("_" + ref[1])) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точки " + ref[1], MessageType::error));
        return;
    }

    if (ref[2] != "") {

        if (dynlen(dpOpcUaServer) == 0) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точек у _OPCUASubscription", MessageType::error));
          return;
        }

        if (!dpOpcUaSubscription.contains("_" + ref[2])) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точки " + ref[2], MessageType::error));
          return;
        }

        if (daAttrArray[3] != 0 && !(daAttrArray[3] == DPATTR_ADDR_MODE_INPUT_SPONT ^ daAttrArray[3] == DPATTR_ADDR_MODE_IO_SPONT)) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Ошибка в направлении и режиме опроса", MessageType::error));
          return;
        }
    }

    result = sharedFunctionality(dpe, dpsPollGroup, daAttrArray);

    if (result)
        return;
}
/*
 * \brief           Set attributes to dpe if you work with opc driver
 * \note            You can read information about attributes that used in this function in winccoa documentation
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 */
/*
 * \Need Test
 */
void opc(string dpe, dyn_string dpsPollGroup, int distribDriver, dyn_anytype daAttrArray, dyn_string dpOpcServer, dyn_string dpOpcGroup) {

    dyn_string  ref, dspattern;
    bool        result;

    ref = strsplit(addressReference, "$");

    if (daAttrArray[1] == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "addressType равен 0 либо неопределен", MessageType::error));
        return;
    }

    dpSetWait(dpe + ":" + "_address" + ".." + "_type",       daAttrArray[1],
              dpe + ":" + "_address" + ".." + "_drv_ident",  daAttrArray[6],
              dpe + ":" + "_address" + ".." + "_active",     false);

    if (daAttrArray[7] == "") {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "Нет ссылки(адреса)", MessageType::error));
        return;
    }

    /*Нужны доработки*/
    /*dspattern = dynPatternMatch("*" + (string)distribDriver, dpOpcServer);

    if (dynlen(dspattern) == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точки _OPCUA" + (string)distribDriver, MessageType::error));
        return;
    }

    if (dynlen(dpOpcUaServer) == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точек у _OPCUAServer", MessageType::error));
        return;
    }

    if (!dpOpcUaServer.contains("_" + ref[1])) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точки " + ref[1], MessageType::error));
        return;
    }

    if (ref[2] != "") {

        if (dynlen(dpOpcUaServer) == 0) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точек у _OPCUASubscription", MessageType::error));
          return;
        }

        if (!dpOpcUaSubscription.contains("_" + ref[2])) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точки " + ref[2], MessageType::error));
          return;
        }

        if (daAttrArray[3] != 0 && !(daAttrArray[3] == DPATTR_ADDR_MODE_INPUT_SPONT ^ daAttrArray[3] == DPATTR_ADDR_MODE_IO_SPONT)) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Ошибка в направлении и режиме опроса", MessageType::error));
          return;
        }
    }*/

    result = sharedFunctionality(dpe, dpsPollGroup, daAttrArray);

    if (result)
        return;
}
/*
 * \brief           Set attributes to dpe if you work with opc driver
 * \note            You can read information about attributes that used in this function in winccoa documentation
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 * \param[in]       @@@
 */
/*
 * \Need Test
 */
void snmp(string dpe, dyn_string dpsPollGroup, int distribDriver, dyn_anytype daAttrArray) {

    dyn_string  ref, dspattern;
    bool        result;

    if (daAttrArray[1] == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "addressType равен 0 либо неопределен", MessageType::error));
        return;
    }

    dpSetWait(dpe + ":" + "_address" + ".." + "_type",           daAttrArray[1],
              dpe + ":" + "_address" + ".." + "_drv_ident",      daAttrArray[6],
              dpe + ":" + "_address" + ".." + "_active",         false);

    if (daAttrArray[7] == "") {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + dpe + "|" + "Нет ссылки(адреса)", MessageType::error));
        return;
    }

    /*Нужны доработки*/
    /*dspattern = dynPatternMatch("*" + (string)distribDriver, dpOpcServer);

    if (dynlen(dspattern) == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точки _OPCUA" + (string)distribDriver, MessageType::error));
        return;
    }

    if (dynlen(dpOpcUaServer) == 0) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точек у _OPCUAServer", MessageType::error));
        return;
    }

    if (!dpOpcUaServer.contains("_" + ref[1])) {

        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точки " + ref[1], MessageType::error));
        return;
    }

    if (ref[2] != "") {

        if (dynlen(dpOpcUaServer) == 0) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точек у _OPCUASubscription", MessageType::error));
          return;
        }

        if (!dpOpcUaSubscription.contains("_" + ref[2])) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Нет точки " + ref[2], MessageType::error));
          return;
        }

        if (daAttrArray[3] != 0 && !(daAttrArray[3] == DPATTR_ADDR_MODE_INPUT_SPONT ^ daAttrArray[3] == DPATTR_ADDR_MODE_IO_SPONT)) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Ошибка в направлении и режиме опроса", MessageType::error));
          return;
        }
    }*/

    result = sharedFunctionality(dpe, dpsPollGroup, daAttrArray);

    if (result)
        return;
}
/***********************************************************/
/*              End of the  function block                 */
/***********************************************************/
