/*
 * \file            Os.ctl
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

class Os
{
  protected string      slash;                      /*slash type*/
  protected string      os;                         /*OS type. OS is operating system*/

  /*
   * \brief           The Default Constructor
   */
  public Os() {

      setOs();
      setSlash();
  }
  /*
   * \brief           get Slash type
   * \return          "\\" or "/"
   */
  public string getSlash() {
      return slash;
  }
  /*
   * \brief           get OS type
   * \return          "Windows" or "Linux"
   */
  public string getOs() {
      return os;
  }
  /*
   * \brief           set Slash type in relation to OS type
   * \return          "\\" if Windows otherwise "/"
   */
  public void setSlash() {

      if ( _WIN32 )
          slash = "\\";
      else if ( _UNIX )
          slash = "/";
      else
          slash = "";
  }
  /*
   * \brief           set OS type
   * \return          "Windows" or "Linux"
   */
  public void setOs() {

      if ( _WIN32 )
          os = "Windows";
      else if ( _UNIX )
          os = "Linux";
      else
          os = "";
  }

  ~Os() {}
};
