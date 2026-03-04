/*
 * \file            Sql.ctl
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

/*
 * Класс требует корректировки. Был написан очень давно и нет некоторого функционала. В след версиях будет доработана.
 */

class SelectQuery
{
	// список полей выборки
	private dyn_string _fields;
	// точки для получения данных
	private string _source;
	// удаленная система
	private string _remote;
	// порядок сортировки
	private dyn_string _sortOrder;
	// тип точки данных
	private string _dpt;
	// условие фильтрации
	private string _where;

	/// добавляет несколько полей в выборку
	public void add(dyn_string names = "", string attibute = "_original.._value") {

		  for(int i = 1; i <= dynlen(names); i++)
			    addField(names[i], attibute);
	}

	/// добавляет поле в выборку
	private void addField(string name, string attribute = "_original.._value") {

  		if ((name == "") && (attribute == "")) {

    			exception("Cannot add empty Field and Attribute to SELECT query");
    			return;
  		}

  		string separator;
  		if (name != "" && attribute != "")
  			separator = ":";

  		string item = "  '" + name + separator + attribute + "'";

  		dynAppend(_fields, item);
	}

	/// задает точку, из которой получать данные
	public void from(string source) {
		  _source = source;
	}

	/// задает список точек, из которых получать данные
	public void fromList(dyn_string dpList) {
		  _source = "{" + strjoin(dpList, ", ") + "}";
	}

	/// задает имя удаленной системы
	public void remote(string remoteSys) {
		_remote = remoteSys;
	}

	/// задает тип точки данных
	public string dpt(string dpType) {
		  _dpt = "_DPT = \"" + dpType + "\"";
	}

	/// задает условие фильтрации
	public void where(string condition) {
		  _where = condition;
	}

	// задает порядок сортировки
	public void orderBy(int columnIndex, bool ascending = true) {

  		if (columnIndex >= 0)
  			  dynAppend(_sortOrder, columnIndex + (ascending ? "" : " DESC"));
  		else
  			  exception(column + ": Invalid sort column");
	}

	// формирует текст запроса
	public string toString() {

  		if (dynlen(_fields) == 0) {

    			exception("Empty SELECT fields");
    			return "";
  		}

  		const string NL = "\n";

  		string sql = "SELECT " + NL + strjoin(_fields, ", "+ NL) + NL;

  		if (_source != "")
  		    sql = sql + "FROM '" + _source + "'" + NL;

  		if (_remote != "")
  		    sql = sql + "REMOTE '" + _remote + "'" + NL;

  		if (_dpt != "" || _where != "") {

  			string op;

  			if (_dpt != "" && _where != "")
  				  op = " AND ";

  			sql = sql + "WHERE " + _dpt + op + _where + NL;
  		}

  		if (dynlen(_sortOrder) > 0)
  			  sql = sql + "ORDER BY " + strjoin(_sortOrder, ", ") + NL;

  		return sql;
	}

	/// выдает сообщение об ошибке
	private void exception(string text) {
		  throwError(makeError("", PRIO_SEVERE, ERR_PARAM, 0, text));
	}
};

/// базовый класс условий запроса
class QueryCondition
{
	// текст условия
	protected string _sql;

	/// возвращает текст условия
	public string toString() { return _sql; }
};

/// класс условия запроса для одного поля
class FieldCondition : QueryCondition
{
	/// конструктор класса
	public FieldCondition(string field, string operator, anytype value, string attribute = "_original.._value") {

  		if (attribute != "")
  			   attribute = ":" + attribute;

  		_sql = "'" + field + attribute + "' " + operator + " " + value;
	}
};

/// класс условия запроса для текстового поля
class StringFieldCondition : QueryCondition
{
	/// конструктор класса
	public StringFieldCondition(string field, string operator, string value, string attribute = "_original.._value") {

  		if (attribute != "")
  			   attribute = ":" + attribute;

  		_sql = "'" + field + attribute + "' " + operator + " \"" + value + "\"";
	}
};

/// класс составного условия из нескольких подусловий
class CompositeCondition : QueryCondition
{
	/// конструктор класса
	public CompositeCondition(string left, string operation, string right) {

		  _sql = "("+left + " " + operation + " " + right+")";
	}
};

/// создает составное условие "И"
public CompositeCondition makeAndCondition(QueryCondition left, QueryCondition right) {

  	CompositeCondition c = new CompositeCondition(left.toString(), "AND", right.toString());
  	return c;
}

/// создает составное условие "ИЛИ"
public CompositeCondition makeOrCondition(QueryCondition left, QueryCondition right) {

  	CompositeCondition c = new CompositeCondition(left.toString(), "OR", right.toString());
  	return c;
}
