with GWindows.Base;
with LEA_Common.User_options;

package LEA_GWin.I18N is

  use GWindows;
  use LEA_Common.User_options;

  --  Retorna el texto y atajo formateado para un comando IDM según el idioma
  function Command_Text
    (ID   : Integer;
     Lang : UI_Language_Type) return GString;

  --  Retorna el título traducido para los menús principales del menú superior (1 a 8)
  function Main_Menu_Title
    (Position : Positive;
     Lang     : UI_Language_Type) return GString;

  --  Retorna el texto del submenú de archivos recientes
  function Recent_Files_Title
    (Lang : UI_Language_Type) return GString;

  --  Retorna el texto mostrado en el panel de proyecto cuando no hay
  --  ninguna carpeta abierta (dos líneas separadas por CR+LF)
  function Project_Tree_Empty_Text
    (Lang : UI_Language_Type) return GString;

  --  Traducción de una cadena de los diálogos de recursos (títulos,
  --  etiquetas, botones...). Si no hay traducción, devuelve el original.
  function Dialog_Text
    (English_Text : String;
     Lang         : UI_Language_Type) return GString;

  --  "version: <V>" / "versión: <V>"
  function Version_Text
    (V    : String;
     Lang : UI_Language_Type) return GString;

  --  ", built as 64 bit app." / ", compilado como aplicación de 64 bits."
  function Built_As_Text
    (Bits : Natural;
     Lang : UI_Language_Type) return GString;

  --  Traduce los textos estáticos de un diálogo de recursos ya creado
  --  (etiquetas, group boxes y botones), recorriendo sus controles.
  procedure Translate_Dialog
    (Dialog : in out GWindows.Base.Base_Window_Type'Class;
     Lang   : in UI_Language_Type);

end LEA_GWin.I18N;