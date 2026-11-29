with LEA_Common.User_options;

with GWindows;
with GWindows.Application,
     GWindows.Base,
     GWindows.Buttons,
     GWindows.Constants,
     GWindows.GStrings,
     GWindows.Menus,
     GWindows.Message_Boxes,
     GWindows.Static_Controls,
     GWindows.Types,
     GWindows.Windows;

with Interfaces.C;

package body LEA_GWin.Language is

   HTab : constant GCharacter := GCharacter'Val (9);

   type Language_Dialog_Type is new GWindows.Windows.Window_Type with record
      Group_Box      : GWindows.Buttons.Group_Box_Type;
      Radio_Spanish  : GWindows.Buttons.Radio_Button_Type;
      Radio_English  : GWindows.Buttons.Radio_Button_Type;
      OK_Button      : GWindows.Buttons.Default_Dialog_Button_Type;
      Cancel_Button  : GWindows.Buttons.Dialog_Button_Type;
      Info_Label     : GWindows.Static_Controls.Label_Type;
   end record;

   procedure Set_Menu_Popup_Title
     (Parent_Menu : in GWindows.Menus.Menu_Type;
      Position    : in Positive;
      New_Title   : in GString)
   is
      use Interfaces.C;
      use GWindows.Menus;

      function GetSubMenu
        (hmenu : Menu_Type;
         Pos   : int)
        return Menu_Type;
      pragma Import (StdCall, GetSubMenu, "GetSubMenu");

      procedure ModifyMenu
        (hMenu   : in Menu_Type;
         idItem  : in Natural;
         fuFlags : in unsigned;
         UIDNew  : in Menu_Type;
         lpszNew : access GWindows.GChar_C);
      pragma Import (StdCall, ModifyMenu,
                     "ModifyMenu" & GWindows.Character_Mode_Identifier);

      Sub_Menu : constant Menu_Type := GetSubMenu (Parent_Menu, int (Position - 1));
      C_Title  : GWindows.GString_C := GWindows.GStrings.To_GString_C (New_Title);
      MF_BYPOSITION : constant := 16#0400#;
      MF_POPUP      : constant := 16#0010#;
      MF_STRING     : constant := 16#0000#;
   begin
      if Sub_Menu /= Null_Menu then
         ModifyMenu
           (hMenu   => Parent_Menu,
            idItem  => Position - 1,
            fuFlags => MF_BYPOSITION or MF_POPUP or MF_STRING,
            UIDNew  => Sub_Menu,
            lpszNew => C_Title (C_Title'First)'Access);
      end if;
   end Set_Menu_Popup_Title;

   procedure Translate_Menu_Tree
     (Main_Menu  : in GWindows.Menus.Menu_Type;
      Popup_0001 : in GWindows.Menus.Menu_Type;
      Popup_0003 : in GWindows.Menus.Menu_Type;
      Popup_0004 : in GWindows.Menus.Menu_Type;
      Popup_0005 : in GWindows.Menus.Menu_Type;
      Popup_0006 : in GWindows.Menus.Menu_Type;
      Popup_0007 : in GWindows.Menus.Menu_Type;
      Popup_0008 : in GWindows.Menus.Menu_Type;
      Popup_0009 : in GWindows.Menus.Menu_Type;
      Lang       : in LEA_Common.User_options.UI_Language_Type)
   is
      use GWindows.Menus, LEA_Common.User_options, LEA_Resource_GUI;
      pragma Unreferenced (Popup_0004, Popup_0006);
   begin
      case Lang is
         when Spanish =>
            Set_Menu_Popup_Title (Main_Menu, 1, "&Archivo");
            Set_Menu_Popup_Title (Main_Menu, 2, "&Editar");
            Set_Menu_Popup_Title (Main_Menu, 3, "&Navegar");
            Set_Menu_Popup_Title (Main_Menu, 4, "&Acciones");
            Set_Menu_Popup_Title (Main_Menu, 5, "&Ver");
            Set_Menu_Popup_Title (Main_Menu, 6, "&Opciones");
            Set_Menu_Popup_Title (Main_Menu, 7, "&Ventana");
            Set_Menu_Popup_Title (Main_Menu, 8, "&Ayuda");

            Text (Popup_0001, Command, IDM_New_File, "&Nuevo" & HTab & "Ctrl+N");
            Text (Popup_0001, Command, IDM_Open_File, "&Abrir..." & HTab & "Ctrl+O");
            Text (Popup_0001, Command, IDM_Save_File, "&Guardar" & HTab & "Ctrl+S");
            Text (Popup_0001, Command, IDM_Save_As, "Guardar &como...");
            Text (Popup_0001, Command, IDM_Save_All, "Guardar &todo" & HTab & "Ctrl+Shift+S");
            Text (Popup_0001, Command, IDM_Close, "&Cerrar" & HTab & "Ctrl+W");

            Text (Popup_0003, Command, IDM_Undo, "&Deshacer" & HTab & "Ctrl+Z");
            Text (Popup_0003, Command, IDM_Redo, "&Rehacer" & HTab & "Ctrl+Y");
            Text (Popup_0003, Command, IDM_Cut, "Cor&tar" & HTab & "Ctrl+X");
            Text (Popup_0003, Command, IDM_Copy, "&Copiar" & HTab & "Ctrl+C");
            Text (Popup_0003, Command, IDM_Paste, "&Pegar" & HTab & "Ctrl+V");
            Text (Popup_0003, Command, IDM_Select_all, "Seleccionar &todo" & HTab & "Ctrl+A");
            Text (Popup_0003, Command, IDM_Find, "&Buscar..." & HTab & "Ctrl+F");

            Text (Popup_0005, Command, IDM_Compile_single, "&Compilar" & HTab & "Shift+F9");
            Text (Popup_0005, Command, IDM_Build_and_run, "Construir y &Ejecutar" & HTab & "F9");
            Text (Popup_0005, Command, IDM_Ada_Sample, "Ejem&plo de codigo");

            Text (Popup_0007, Command, IDM_General_options, "Opciones &generales");
            Text (Popup_0007, Command, IDM_HAC_options, "Opciones de &HAC");
            Text (Popup_0007, Command, IDM_Language_options, "&Lenguaje / Language...");

            Text (Popup_0008, Command, IDM_WINDOW_CASCADE, "&Cascada");
            Text (Popup_0008, Command, IDM_WINDOW_TILE_HORIZONTAL, "Mosaico &horizontal");
            Text (Popup_0008, Command, IDM_WINDOW_TILE_VERTICAL, "Mosaico &vertical");
            Text (Popup_0008, Command, IDM_WINDOW_CLOSE_ALL, "&Cerrar todo");

            Text (Popup_0009, Command, IDM_Quick_Help, "&Ayuda rapida" & HTab & "F1");
            Text (Popup_0009, Command, IDM_ABOUT, "&Acerca de LEA");

         when English =>
            Set_Menu_Popup_Title (Main_Menu, 1, "&File");
            Set_Menu_Popup_Title (Main_Menu, 2, "&Edit");
            Set_Menu_Popup_Title (Main_Menu, 3, "&Navigate");
            Set_Menu_Popup_Title (Main_Menu, 4, "&Actions");
            Set_Menu_Popup_Title (Main_Menu, 5, "&View");
            Set_Menu_Popup_Title (Main_Menu, 6, "&Options");
            Set_Menu_Popup_Title (Main_Menu, 7, "&Window");
            Set_Menu_Popup_Title (Main_Menu, 8, "&Help");

            Text (Popup_0001, Command, IDM_New_File, "&New" & HTab & "Ctrl+N");
            Text (Popup_0001, Command, IDM_Open_File, "&Open..." & HTab & "Ctrl+O");
            Text (Popup_0001, Command, IDM_Save_File, "&Save" & HTab & "Ctrl+S");
            Text (Popup_0001, Command, IDM_Save_As, "Save &as...");
            Text (Popup_0001, Command, IDM_Save_All, "Save a&ll" & HTab & "Ctrl+Shift+S");
            Text (Popup_0001, Command, IDM_Close, "&Close" & HTab & "Ctrl+W");

            Text (Popup_0003, Command, IDM_Undo, "&Undo" & HTab & "Ctrl+Z");
            Text (Popup_0003, Command, IDM_Redo, "&Redo" & HTab & "Ctrl+Y");
            Text (Popup_0003, Command, IDM_Cut, "Cu&t" & HTab & "Ctrl+X");
            Text (Popup_0003, Command, IDM_Copy, "&Copy" & HTab & "Ctrl+C");
            Text (Popup_0003, Command, IDM_Paste, "&Paste" & HTab & "Ctrl+V");
            Text (Popup_0003, Command, IDM_Select_all, "Select &All" & HTab & "Ctrl+A");
            Text (Popup_0003, Command, IDM_Find, "&Find..." & HTab & "Ctrl+F");

            Text (Popup_0005, Command, IDM_Compile_single, "&Compile" & HTab & "Shift+F9");
            Text (Popup_0005, Command, IDM_Build_and_run, "Build and &Run" & HTab & "F9");
            Text (Popup_0005, Command, IDM_Ada_Sample, "Code sam&ple");

            Text (Popup_0007, Command, IDM_General_options, "&General options");
            Text (Popup_0007, Command, IDM_HAC_options, "&HAC options");
            Text (Popup_0007, Command, IDM_Language_options, "&Language / Lenguaje...");

            Text (Popup_0008, Command, IDM_WINDOW_CASCADE, "&Cascade");
            Text (Popup_0008, Command, IDM_WINDOW_TILE_HORIZONTAL, "Tile &Horizontal");
            Text (Popup_0008, Command, IDM_WINDOW_TILE_VERTICAL, "Tile &Vertical");
            Text (Popup_0008, Command, IDM_WINDOW_CLOSE_ALL, "&Close All");

            Text (Popup_0009, Command, IDM_Quick_Help, "&Quick help" & HTab & "F1");
            Text (Popup_0009, Command, IDM_ABOUT, "&About LEA");
      end case;
   end Translate_Menu_Tree;

   procedure Redraw_Menu_Bar (main : in out LEA_GWin.MDI_Main.MDI_Main_Type) is
      function DrawMenuBar (hWnd : GWindows.Types.Handle) return Interfaces.C.int;
      pragma Import (StdCall, DrawMenuBar, "DrawMenuBar");
      dummy : Interfaces.C.int;
      pragma Unreferenced (dummy);
   begin
      dummy := DrawMenuBar (GWindows.Base.Handle (GWindows.Base.Base_Window_Type'Class (main)));
   end Redraw_Menu_Bar;

   procedure Apply_Language (main : in out LEA_GWin.MDI_Main.MDI_Main_Type) is
      use LEA_Common.User_options;
   begin
      Translate_Menu_Tree
        (main.Menu.Main,
         main.Menu.Popup_0001,
         main.Menu.Popup_0003,
         main.Menu.Popup_0004,
         main.Menu.Popup_0005,
         main.Menu.Popup_0006,
         main.Menu.Popup_0007,
         main.Menu.Popup_0008,
         main.Menu.Popup_0009,
         options.ui_language);
      if main.MRU.ID_Menu (1) /= 0 then
         main.Update_Common_Menus;
      end if;
      Redraw_Menu_Bar (main);
   end Apply_Language;

   procedure Apply_Language_Child (menu : in LEA_Resource_GUI.Menu_MDI_Child_Type) is
      use LEA_Common.User_options;
   begin
      Translate_Menu_Tree
        (menu.Main,
         menu.Popup_0001,
         menu.Popup_0003,
         menu.Popup_0004,
         menu.Popup_0005,
         menu.Popup_0006,
         menu.Popup_0007,
         menu.Popup_0008,
         menu.Popup_0009,
         options.ui_language);
   end Apply_Language_Child;

   procedure On_Language_Options (main : in out LEA_GWin.MDI_Main.MDI_Main_Type) is
      use GWindows.Buttons, GWindows.Windows, GWindows.Static_Controls, GWindows.Constants, LEA_Common.User_options;
      use type GWindows.Types.Handle;
      use type Interfaces.C.int;

      Dlg         : Language_Dialog_Type;
      Dlg_Title   : constant GString :=
        (if options.ui_language = Spanish then "Seleccionar Idioma" else "Language Options");
      Group_Title : constant GString :=
        (if options.ui_language = Spanish then "Idioma de la interfaz" else "Interface language");
      Info_Text   : constant GString :=
        (if options.ui_language = Spanish
         then "Elija el idioma preferido para LEA:"
         else "Choose the preferred language for LEA:");
      OK_Text     : constant GString :=
        (if options.ui_language = Spanish then "Aceptar" else "OK");
      Cancel_Text : constant GString :=
        (if options.ui_language = Spanish then "Cancelar" else "Cancel");

      HFONT_Modern : GWindows.Types.Handle;

      function CreateFontW
        (cHeight         : Interfaces.C.int;
         cWidth          : Interfaces.C.int;
         cEscapement     : Interfaces.C.int;
         cOrientation    : Interfaces.C.int;
         cWeight         : Interfaces.C.int;
         bItalic         : Interfaces.C.unsigned;
         bUnderline      : Interfaces.C.unsigned;
         bStrikeOut      : Interfaces.C.unsigned;
         iCharSet        : Interfaces.C.unsigned;
         iOutPrec        : Interfaces.C.unsigned;
         iClipPrec       : Interfaces.C.unsigned;
         iQuality        : Interfaces.C.unsigned;
         iPitchAndFamily : Interfaces.C.unsigned;
         pszFaceName     : access GWindows.GChar_C)
        return GWindows.Types.Handle;
      pragma Import (StdCall, CreateFontW, "CreateFontW");

      WM_SETFONT : constant := 16#0030#;

      procedure SendMessage
        (hWnd   : in GWindows.Types.Handle;
         Msg    : in Interfaces.C.unsigned;
         wParam : in GWindows.Types.Handle;
         lParam : in Interfaces.C.long);
      pragma Import (StdCall, SendMessage, "SendMessageW");

      procedure Apply_Font_To_Control (Ctrl : in out GWindows.Base.Base_Window_Type'Class) is
      begin
         if HFONT_Modern /= GWindows.Types.Null_Handle then
            SendMessage (GWindows.Base.Handle (Ctrl), WM_SETFONT, HFONT_Modern, 1);
         end if;
      end Apply_Font_To_Control;

      Font_Name_C : GWindows.GString_C := GWindows.GStrings.To_GString_C ("Segoe UI");

   begin
      Create_As_Dialog (Dlg, main, Title => Dlg_Title, Width => 320, Height => 195);
      Dlg.Small_Icon ("LEA_Icon_Small");
      Center (Dlg, main);

      HFONT_Modern := CreateFontW
        (-12, 0, 0, 0, 400, 0, 0, 0, 1, 0, 0, 5, 0, Font_Name_C (Font_Name_C'First)'Access);

      Create (Dlg.Info_Label, Dlg, Info_Text, Left => 16, Top => 14, Width => 275, Height => 16);
      Apply_Font_To_Control (Dlg.Info_Label);

      Create (Dlg.Group_Box, Dlg, Group_Title, Left => 14, Top => 36, Width => 276, Height => 76);
      Apply_Font_To_Control (Dlg.Group_Box);

      Create (Dlg.Radio_Spanish, Dlg, "Español (Spanish)", Left => 30, Top => 56, Width => 240, Height => 18);
      Apply_Font_To_Control (Dlg.Radio_Spanish);

      Create (Dlg.Radio_English, Dlg, "English (Inglés)", Left => 30, Top => 80, Width => 240, Height => 18);
      Apply_Font_To_Control (Dlg.Radio_English);

      if options.ui_language = Spanish then
         Dlg.Radio_Spanish.State (Checked);
         Dlg.Radio_English.State (Unchecked);
      else
         Dlg.Radio_Spanish.State (Unchecked);
         Dlg.Radio_English.State (Checked);
      end if;

      Create (Dlg.OK_Button, Dlg, OK_Text, Left => 124, Top => 122, Width => 78, Height => 25, ID => IDOK);
      Apply_Font_To_Control (Dlg.OK_Button);

      Create (Dlg.Cancel_Button, Dlg, Cancel_Text, Left => 212, Top => 122, Width => 78, Height => 25, ID => IDCANCEL);
      Apply_Font_To_Control (Dlg.Cancel_Button);

      case GWindows.Application.Show_Dialog (Dlg, main) is
         when IDOK =>
            declare
               New_Lang : UI_Language_Type := options.ui_language;
            begin
               if Dlg.Radio_Spanish.State = Checked then
                  New_Lang := Spanish;
               elsif Dlg.Radio_English.State = Checked then
                  New_Lang := English;
               end if;

               if New_Lang /= options.ui_language then
                  options.ui_language := New_Lang;
                  Apply_Language (main);
                  declare
                     Msg : constant GString :=
                       (if options.ui_language = Spanish
                        then "El idioma se ha cambiado a Español con éxito."
                        else "Language has been successfully changed to English.");
                     Title : constant GString :=
                       (if options.ui_language = Spanish then "Idioma actualizado" else "Language updated");
                  begin
                     GWindows.Message_Boxes.Message_Box (main, Title, Msg, GWindows.Message_Boxes.OK_Box);
                  end;
               end if;
            end;
         when others =>
            null;
      end case;
   end On_Language_Options;

end LEA_GWin.Language;