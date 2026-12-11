#uses "classes/Log.ctl"
/*
 * \file            Json.ctl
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

class Json
{
  protected anytype     data;                            /*Data from or to Json*/
  protected string      filePath;                        /*Path of the file*/
  protected string      encoding;                        /*Encode Type*/


  /*
   * \brief           Default constructor.
   * \param[in]       filePath Full native path to the json file.
   * \param[in]       encoding File encoding. See also: fileToString().
   */
  public Json(string _filePath = "", string _encoding = "") {

      setFilePath(_filePath);
      setEncoding(_encoding);
  }
  /*
   * \brief           The function returns filePath.
   * \return          string filePath Full native path to the json file.
   */
  public string getFilePath() {
      return filePath;
  }
  /*
   * \brief           The function returns the current selected file encoding.
   * \return          string Current selected file encoding.
   */
  public string getEncoding() {
      return encoding;
  }
  /*
   * \brief           The function returns the data from json
   * \note            But first of all you need to read json file using function read()
   * \return          anytype data
   */
  public anytype getData() {
      return data;
  }
  /*
   * \brief           The function set filePath.
   * \param[in]       string filePath Full native path to the json file.
   */
  public void setFilePath(string _filePath){
      filePath = _filePath;
  }
  /*
   * \brief           The function returns the current selected file encoding.
   * \param[in]       string Current selected file encoding.
   */
  public void setEncoding(string _encoding) {
      encoding = _encoding;
  }
  /*
   * \brief           *
   * \note            *
   * \return          anytype data
   */
  public void setData(anytype _data) {
      data = _data;
  }
  /*
   * \brief           The function checks if the json file exists.
   * \return          bool Result.
   */
  public bool fileExists() {

      if (filePath != "")
          return isfile(filePath);//access(filePath, F_OK); //You also can use this
      else
          return false;
  }
  /*
   * \brief           The function checks if the json file exists.
   * \return          bool Result.
   */
  public int read() {

      data = makeMapping();

      if (!fileExists())
          return -1;

      dyn_errClass err;
      string       jsondata;

  //     if (encoding != "") // Проверка на кодировки

      if(!fileToString(filePath, jsondata) || (jsondata == ""))
          return -2;

      data  = jsonDecode(jsondata);
      err   = getLastError();

      if (dynlen(err) > 0) {

        // Не включаем в журнал всё содержимое, особенно при ошибке в большом файле.
        messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|Invalid JSON|" + filePath, MessageType::error));
        return -3;
      }

      return 0;
  }
  /*
   * \brief           The function checks if the json file exists.
   * \return          bool Result.
   */
  public int write(bool compactFormat = false) {

      if (fileExists()) {

          if(access(filePath, W_OK) != 0)
              return -1;
      }

      file f;

      f = fopen(filePath, "wb+");

      if (ferror(f) != 0) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Could not create it:" + filePath, MessageType::error));
          return -2;
      }

      string jsondata = jsonEncode(data, compactFormat);

      if (fputs(jsondata, f) == EOF) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Could not put data:" + filePath, MessageType::error));
          fclose(f);
          return -3;
      }

      fclose(f);
      return 0;
  }
  /*
   * \brief           The function checks if the json file exists.
   * \return          bool Result.
   */
  public int create() {

      if (!fileExists())
          return -1;

      file f;

      f = fopen(filePath, "wb+"); /*create file*/

      if (ferror(f) != 0) {

          messagelist.addMessage(Message((string)getCurrentTime() + "|" + __FUNCTION__ + "|" + "Could not create it:" + filePath, MessageType::error));
          return -2;
      }

      fclose(f);

      return 0;
  }

  ~Json() {}
};
