with LEA_GWin.MDI_Main;
with LEA_Resource_GUI;

package LEA_GWin.Language is

   procedure On_Language_Options (main : in out LEA_GWin.MDI_Main.MDI_Main_Type);
   procedure Apply_Language (main : in out LEA_GWin.MDI_Main.MDI_Main_Type);
   procedure Apply_Language_Child (menu : in LEA_Resource_GUI.Menu_MDI_Child_Type);

end LEA_GWin.Language;
