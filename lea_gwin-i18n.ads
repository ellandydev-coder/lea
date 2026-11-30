with GWindows;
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

end LEA_GWin.I18N;