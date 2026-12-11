#uses "generator/remoteImport.ctl"

// CTRL 3.18 может считать два mapping разными при совпадающих скалярных
// полях. Для адреса сравниваем ключи и значения независимо от порядка.
bool distAddressEqual(mapping a, mapping b) {
    if (mappinglen(a) != mappinglen(b)) return false;
    for (int i=1; i<=mappinglen(a); i++) {
        string key = mappingGetKey(a,i);
        if (!mappingHasKey(b,key) || a[key] != b[key]) return false;
    }
    return true;
}

bool distPairEqual(mapping a, mapping b) {
    return distAddressEqual(a["_address"],b["_address"]) && distAddressEqual(a["_distrib"],b["_distrib"]);
}

// PMON относится к местному проекту. У владельца адреса сверяем номер
// подключённого драйвера с протоколом, который опубликовал сам драйвер.
string distDriver(string owner, int number, string &protocol) {
    dyn_int connected;
    int rc = dpGet(owner+"_Connections.Driver.ManNums",connected);
    string err = distIo(rc,getLastError());
    if (err != "") return err;
    string tag = owner+"_Driver"+(string)number+".DT";
    if (number < 1 || !connected.contains(number) || !dpExists(tag))
        return genText("Driver offline or missing", "Драйвер не запущен или отсутствует") + " — " + tag;
    rc = dpGet(tag,protocol);
    err = distIo(rc,getLastError());
    if (err != "") return err;
    dyn_string known = makeDynString("SIM","MODBUS","OPC","OPCUA","SNMP");
    if (!known.contains(protocol)) return distInvalid(tag+" "+protocol);
    return "";
}

string distAddressReference(string owner, int driver, mapping &a) {
    string ident = a["_drv_ident"], reference = a["_reference"], poll = a["_poll_group"];
    int mode = a["_direction"];
    if (strrtrim(strltrim(reference)) == "" || mode < 1 || mode > 8) return distInvalid("_reference / _direction");
    if (poll != "") {
        if (!genRelativeName(poll) || !importReferenceExists(owner+"_"+poll,"_PollGroup")) return distInvalid("_poll_group "+poll);
    } else if (mode == DPATTR_ADDR_MODE_INPUT_POLL || mode == DPATTR_ADDR_MODE_IO_POLL) return distInvalid("_poll_group");
    if (ident == "MODBUS") {
        dyn_string parts = strsplit(reference,".");
        if (dynlen(parts) < 4 || regexpIndex("^[0-9]+$",parts[2]) < 0 || (float)parts[2] > 65535 ||
            regexpIndex("^[0-9]+$",parts[3]) < 0 || regexpIndex("^[0-9]+(:[0-9]+)?$",parts[4]) < 0)
            return distInvalid("_reference "+reference);
        dyn_int codes = getModbusFcNumbers(parts[1],mode);
        if (!codes.contains((int)parts[3])) return distInvalid("MODBUS FC "+parts[3]);
        mapping plc;
        if (!readModbusPlcs(owner,dpNames(owner+"*","_Mod_Plc"),plc) || !mappingHasKey(plc,(int)parts[2]))
            return distInvalid("MODBUS PLC "+parts[2]);
        dyn_int numbers = plc[(int)parts[2]];
        if (!numbers.contains(driver) && !numbers.contains(0)) return distInvalid("MODBUS PLC / _driver");
    } else if (ident == "OPC" || ident == "OPCUA") {
        dyn_string parts = strsplit(reference,"$");
        if (dynlen(parts) < 3 || !genRelativeName(parts[1])) return distInvalid("_reference");
        string server = owner+"_"+parts[1];
        if (ident == "OPC") {
            if (!importReferenceExists(server,"_OPCServer") || !genRelativeName(parts[2]) ||
                !importReferenceExists(owner+"_"+parts[2],"_OPCGroup") || parts[3]=="") return distInvalid("_reference "+reference);
        } else {
            if (regexpIndex("^[^$]+[$][^$]*[$][0-9]+[$][0-9]+[$].+",reference) < 0 &&
                regexpIndex("^[^$]+[$][$][0-9]+[$][^$].*",reference) < 0) return distInvalid("_reference");
            string client = owner+"_OPCUA"+(string)driver;
            if (!importReferenceExists(client,"_OPCUA") || !importReferenceExists(server,"_OPCUAServer"))
                return distInvalid(client+" / "+server);
            dyn_string assigned;
            int rc = dpGet(client+".Config.Servers",assigned);
            string err = distIo(rc,getLastError());
            if (err != "") return err;
            if (!assigned.contains(parts[1])) return distInvalid(server);
            if (parts[2] != "") {
                string sub = owner+"_"+parts[2];
                if (!genRelativeName(parts[2]) || !importReferenceExists(sub,"_OPCUASubscription") ||
                    (mode != DPATTR_ADDR_MODE_INPUT_SPONT && mode != DPATTR_ADDR_MODE_IO_SPONT)) return distInvalid(sub);
                rc = dpGet(server+".Config.Subscriptions",assigned);
                err = distIo(rc,getLastError());
                if (err != "") return err;
                if (!assigned.contains(sub) && !assigned.contains("_"+parts[2])) return distInvalid(sub);
            }
        }
    }
    return "";
}

// Связанные конфиги читаются вместе. Нельзя обращаться к _address
// отключённого драйвера, даже если в JSON указан другой, доступный номер.
string distReadAddress(string tag, mapping &a, mapping &d) {
    string owner = genOwner(tag), base = tag+":_address..";
    int type = readImportConfigType(tag+":_distrib.._type");
    if (type < 0) return distInvalid("_distrib");
    int driver = 1;
    string err, protocol;
    if (type != DPCONFIG_NONE) {
        if (type != DPCONFIG_DISTRIBUTION_INFO) return distInvalid("_distrib._type");
        int rc = dpGet(tag+":_distrib.._driver",driver);
        err = distIo(rc,getLastError());
        if (err != "") return err;
        d["_driver"] = driver;
    }
    // Если назначение ещё не создано, OA маршрутизирует _address к драйверу № 1.
    err = distDriver(owner,driver,protocol);
    if (err != "") return err;
    type = readImportConfigType(base+"_type");
    if (type == DPCONFIG_NONE) return "";
    if (type != DPCONFIG_PERIPH_ADDR_MAIN) return distInvalid("_address._type");
    string ident, ref, poll;
    int dir, datatype;
    uint offset, sub;
    bool low, internal, active;
    int rc = dpGet(base+"_drv_ident",ident,base+"_reference",ref,base+"_direction",dir,
                   base+"_datatype",datatype,base+"_offset",offset,base+"_subindex",sub,
                   base+"_lowlevel",low,base+"_internal",internal,base+"_active",active,base+"_poll_group",poll);
    err = distIo(rc,getLastError());
    if (err != "") return err;
    if (ident != protocol) return distInvalid("_drv_ident "+ident+" / "+protocol);
    if (poll == owner || poll == "") poll = "";
    else {
        if (strpos(poll,owner+"_") != 0) return distInvalid("_poll_group "+poll);
        poll = substr(poll,strlen(owner)+1);
    }
    a = makeMapping("_type",type,"_drv_ident",ident,"_reference",ref,"_direction",dir,"_datatype",datatype,
                    "_offset",offset,"_subindex",sub,"_lowlevel",low,"_internal",internal,"_active",active,"_poll_group",poll);
    return "";
}

string distAddressPlan(string tag, bool exists, mapping attrs, mapping distrib, mapping &before, mapping &after) {
    string owner = genOwner(tag), protocol;
    if (owner == getSystemName()) return distInvalid(tag);
    mapping oldA, oldD;
    if (exists) {
        string why = distReadAddress(tag,oldA,oldD);
        if (why != "") return why;
    }
    before = makeMapping("_address",oldA,"_distrib",oldD);
    if (isConfigRemoval(attrs) && isConfigRemoval(distrib)) {
        if (mappinglen(oldA) && oldA["_active"]) return genText("Disable the address before removing it","Перед удалением отключите адрес");
        after = makeMapping("_address",makeMapping(),"_distrib",makeMapping());
        return "";
    }
    if (!mappingHasKey(distrib,"_driver") || !distNumber(distrib["_driver"]) ||
        (int)distrib["_driver"] != (float)distrib["_driver"] || (int)distrib["_driver"] < 1 || (int)distrib["_driver"] > 255 ||
        (mappingHasKey(distrib,"_type") && distrib["_type"] != DPCONFIG_DISTRIBUTION_INFO) ||
        mappinglen(distrib) != (mappingHasKey(distrib,"_type") ? 2 : 1)) return distInvalid("_distrib");
    int driver = distrib["_driver"];
    if ((mappinglen(oldD) && oldD["_driver"] != driver) || (!mappinglen(oldD) && mappinglen(oldA) && driver != 1))
        return genText("Remove the current address and driver assignment first","Сначала отдельно удалите прежний адрес и назначение драйвера");
    string err = distDriver(owner,driver,protocol);
    if (err != "") return err;
    mapping a = oldA;
    if (!mappinglen(a)) {
        if (!mappingHasKey(attrs,"_type") || !mappingHasKey(attrs,"_direction") || !mappingHasKey(attrs,"_reference") ||
            !mappingHasKey(attrs,"_datatype")) return distInvalid("_type / _direction / _reference / _datatype");
        a = makeMapping("_active",false,"_internal",false,"_lowlevel",false,"_offset",(uint)0,"_subindex",(uint)0,"_poll_group","");
    }
    if (!mappingHasKey(attrs,"_drv_ident") || getType(attrs["_drv_ident"]) != STRING_VAR || attrs["_drv_ident"] != protocol)
        return genText("Expected driver protocol ", "Протокол драйвера в системе назначения — ")+protocol;
    for (int i=1; i<=mappinglen(attrs); i++) {
        string key = mappingGetKey(attrs,i);
        anytype v = attrs[key];
        if (key == "_drv_ident" || key == "_reference" || key == "_poll_group") {
            if (getType(v) != STRING_VAR) return distInvalid(key);
            a[key] = v;
        } else if (key == "_active" || key == "_internal" || key == "_lowlevel") {
            if (getType(v) != BOOL_VAR && (!distNumber(v) || (v != 0 && v != 1))) return distInvalid(key);
            a[key] = (bool)v;
        } else if (key == "_type" || key == "_direction" || key == "_datatype" || key == "_offset" || key == "_subindex") {
            if (!distNumber(v) || (float)v < 0 || (float)v > 4294967295.0 || (float)v != (uint)v) return distInvalid(key);
            if (key == "_offset" || key == "_subindex") a[key] = (uint)v;
            else {
                if ((float)v > 2147483647.0) return distInvalid(key);
                a[key] = (int)v;
            }
        } else return distInvalid(key);
    }
    if (a["_type"] != DPCONFIG_PERIPH_ADDR_MAIN) return distInvalid("_type");
    err = distAddressReference(owner,driver,a);
    if (err != "") return err;
    if (mappinglen(oldA) && oldA["_active"]) {
        mapping unchanged = a;
        unchanged["_active"] = true;
        if (!distAddressEqual(unchanged,oldA)) return genText("Disable the address before editing it","Сначала отключите адрес отдельной операцией");
    }
    after = makeMapping("_address",a,"_distrib",makeMapping("_driver",driver));
    return "";
}

// Сначала назначаем драйвер, затем готовим отключённый адрес. Активация
// разрешена только после контрольного чтения всех запрошенных параметров.
string applyDistAddress(string tag, mapping attrs, mapping distrib, int sysId, mapping reviewed) {
    string owner = genOwner(tag), base = tag+":_address..";
    if (!genSystemReady(owner,sysId)) return genOffline(owner);
    mapping before, after;
    string err = distAddressPlan(tag,true,attrs,distrib,before,after);
    if (err != "" || distPairEqual(before,after)) return err;
    if (mappingHasKey(reviewed,"before") && !distPairEqual(reviewed["before"],before))
        return genText("Address changed after preview","После предпросмотра адрес изменился");
    mapping oldA = before["_address"], oldD = before["_distrib"], a = after["_address"], d = after["_distrib"];
    if (!genSystemReady(owner,sysId)) return genOffline(owner);
    int rc;
    if (!mappinglen(a)) {
        if (mappinglen(oldA)) {
            rc = dpSetWait(base+"_type",DPCONFIG_NONE);
            err = distIo(rc,getLastError());
            if (err != "") return err;
            if (readImportConfigType(base+"_type") != DPCONFIG_NONE) return distInvalid("_address._type");
        }
        if (mappinglen(oldD)) {
            if (!genSystemReady(owner,sysId)) return genOffline(owner);
            rc = dpSetWait(tag+":_distrib.._type",DPCONFIG_NONE);
            err = distIo(rc,getLastError());
            if (err != "") return err;
        }
    } else {
        if (!mappinglen(oldD)) {
            rc = dpSetWait(tag+":_distrib.._type",DPCONFIG_DISTRIBUTION_INFO,tag+":_distrib.._driver",d["_driver"]);
            err = distIo(rc,getLastError());
            if (err != "") return err;
            int assigned;
            rc = dpGet(tag+":_distrib.._driver",assigned);
            err = distIo(rc,getLastError());
            if (err != "") return err;
            if (assigned != d["_driver"]) return distInvalid("_distrib._driver");
        }
        if (!genSystemReady(owner,sysId)) return genOffline(owner);
        dyn_string paths;
        dyn_anytype values;
        if (!mappinglen(oldA)) {
            paths = makeDynString(base+"_type",base+"_drv_ident",base+"_active");
            values = makeDynAnytype(a["_type"],a["_drv_ident"],false);
        }
        dyn_string fields = makeDynString("_reference","_direction","_datatype","_offset","_subindex","_lowlevel","_internal","_poll_group");
        for (int i=1; i<=dynlen(fields); i++) {
            string key = fields[i];
            if (mappingHasKey(oldA,key) && oldA[key] == a[key]) continue;
            if (key == "_poll_group" && a[key] == "" && !mappinglen(oldA)) continue;
            paths.append(base+key);
            if (key == "_poll_group" && a[key] != "") values.append(owner+"_"+a[key]);
            else values.append(a[key]);
        }
        if (dynlen(paths)) {
            rc = dpSetWait(paths,values);
            err = distIo(rc,getLastError());
            if (err != "") return err;
        }
        mapping ready, assignedD;
        err = distReadAddress(tag,ready,assignedD);
        if (err != "") return err;
        if (!mappinglen(ready) || !distAddressEqual(assignedD,d)) return distInvalid("_distrib / _address");
        bool active = ready["_active"];
        ready["_active"] = a["_active"];
        if (!distAddressEqual(ready,a)) return genText("Address read-back mismatch","Параметры адреса после записи не совпали");
        if (active != a["_active"]) {
            if (!genSystemReady(owner,sysId)) return genOffline(owner);
            rc = dpSetWait(base+"_active",a["_active"]);
            err = distIo(rc,getLastError());
            if (err != "") return err;
        }
    }
    if (!genSystemReady(owner,sysId)) return genOffline(owner);
    mapping actualA, actualD;
    err = distReadAddress(tag,actualA,actualD);
    if (err != "") return err;
    return distAddressEqual(actualA,a) && distAddressEqual(actualD,d) ? "" : genText("Address read-back mismatch","Адрес после записи не совпал");
}
