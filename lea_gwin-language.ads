with GWindows;
with GWindows.Base;
with GWindows.Menus;
with LEA_Resource_GUI;

package LEA_GWin.Language is

   procedure Set_Menu_Popup_Title
     (Parent_Menu : in GWindows.Menus.Menu_Type;
      Position    : in Positive;
      New_Title   : in GWindows.GString);

   procedure Apply_Language
     (Menu   : in LEA_Resource_GUI.Menu_MDI_Main_Type;
      Window : in out GWindows.Base.Base_Window_Type'Class);

   procedure Apply_Language_Child
     (Menu : in LEA_Resource_GUI.Menu_MDI_Child_Type);

end LEA_GWin.Language;