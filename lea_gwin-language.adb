with LEA_Common.User_options;
with LEA_GWin.I18N;

with GWindows.Base,
     GWindows.GStrings,
     GWindows.Menus,
     GWindows.Types;

with Interfaces.C;

package body LEA_GWin.Language is

   --  Tipos y enlaces nativos Win32
   use Interfaces.C;
   use GWindows.Menus;

   function GetMenuItemCount (hMenu : Menu_Type) return int;
   pragma Import (StdCall, GetMenuItemCount, "GetMenuItemCount");

   function GetSubMenu (hMenu : Menu_Type; Pos : int) return Menu_Type;
   pragma Import (StdCall, GetSubMenu, "GetSubMenu");

   function GetMenuItemID (hMenu : Menu_Type; nPos : int) return int;
   pragma Import (StdCall, GetMenuItemID, "GetMenuItemID");

   procedure ModifyMenu
     (hMenu   : in Menu_Type;
      idItem  : in Natural;
      fuFlags : in unsigned;
      UIDNew  : in Menu_Type;
      lpszNew : access GWindows.GChar_C);
   pragma Import (StdCall, ModifyMenu,
                  "ModifyMenu" & GWindows.Character_Mode_Identifier);

   procedure Set_Menu_Popup_Title
     (Parent_Menu : in Menu_Type;
      Position    : in Positive;
      New_Title   : in GString)
   is
      Total_Items   : constant int := GetMenuItemCount (Parent_Menu);
      Sub_Menu      : Menu_Type;
      MF_BYPOSITION : constant := 16#0400#;
      MF_POPUP      : constant := 16#0010#;
      MF_STRING     : constant := 16#0000#;
   begin
      if int (Position - 1) < Total_Items then
         Sub_Menu := GetSubMenu (Parent_Menu, int (Position - 1));
         if Sub_Menu /= Null_Menu then
            declare
               C_Title : GWindows.GString_C := GWindows.GStrings.To_GString_C (New_Title);
            begin
               ModifyMenu
                 (hMenu   => Parent_Menu,
                  idItem  => Position - 1,
                  fuFlags => MF_BYPOSITION or MF_POPUP or MF_STRING,
                  UIDNew  => Sub_Menu,
                  lpszNew => C_Title (C_Title'First)'Unchecked_Access);
            end;
         end if;
      end if;
   end Set_Menu_Popup_Title;

   --  Busca si un comando específico existe dentro de un submenú
   function Submenu_Contains (Menu : Menu_Type; Target_ID : int) return Boolean is
      Count : constant int := GetMenuItemCount (Menu);
   begin
      for i in 0 .. Count - 1 loop
         if GetMenuItemID (Menu, i) = Target_ID then
            return True;
         end if;
      end loop;
      return False;
   end Submenu_Contains;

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
      Lang       : in LEA_Common.User_options.UI_Language_Type;
      Is_Child   : in Boolean := False)
   is
      pragma Unreferenced (Is_Child);
      use LEA_Resource_GUI;

      procedure Set_Cmd (Menu : Menu_Type; ID : Integer) is
      begin
         Text (Menu, Command, ID, LEA_GWin.I18N.Command_Text (ID, Lang));
      end Set_Cmd;

      Total_Popups : constant int := GetMenuItemCount (Main_Menu);
      Sub          : Menu_Type;
   begin
      --  1. Detección robusta de submenús superiores: busca comandos insignia
      for Pos in 0 .. Total_Popups - 1 loop
         Sub := GetSubMenu (Main_Menu, Pos);
         if Sub /= Null_Menu then
            if Submenu_Contains (Sub, IDM_New_File) then
               Set_Menu_Popup_Title (Main_Menu, Positive (Pos + 1), LEA_GWin.I18N.Main_Menu_Title (1, Lang));
            elsif Submenu_Contains (Sub, IDM_Undo) then
               Set_Menu_Popup_Title (Main_Menu, Positive (Pos + 1), LEA_GWin.I18N.Main_Menu_Title (2, Lang));
            elsif Submenu_Contains (Sub, IDM_Find) then
               Set_Menu_Popup_Title (Main_Menu, Positive (Pos + 1), LEA_GWin.I18N.Main_Menu_Title (3, Lang));
            elsif Submenu_Contains (Sub, IDM_Compile_single) then
               Set_Menu_Popup_Title (Main_Menu, Positive (Pos + 1), LEA_GWin.I18N.Main_Menu_Title (4, Lang));
            elsif Submenu_Contains (Sub, IDM_Show_special_symbols) then
               Set_Menu_Popup_Title (Main_Menu, Positive (Pos + 1), LEA_GWin.I18N.Main_Menu_Title (5, Lang));
            elsif Submenu_Contains (Sub, IDM_General_options) then
               Set_Menu_Popup_Title (Main_Menu, Positive (Pos + 1), LEA_GWin.I18N.Main_Menu_Title (6, Lang));
            elsif Submenu_Contains (Sub, IDM_WINDOW_CASCADE) then
               Set_Menu_Popup_Title (Main_Menu, Positive (Pos + 1), LEA_GWin.I18N.Main_Menu_Title (7, Lang));
            elsif Submenu_Contains (Sub, IDM_ABOUT) or else Submenu_Contains (Sub, IDM_Quick_Help) then
               Set_Menu_Popup_Title (Main_Menu, Positive (Pos + 1), LEA_GWin.I18N.Main_Menu_Title (8, Lang));
            end if;
         end if;
      end loop;

      --  2. Submenú de Archivos Recientes
      Set_Menu_Popup_Title (Popup_0001, 3, LEA_GWin.I18N.Recent_Files_Title (Lang));

      --  3. Comandos de cada Popup
      Set_Cmd (Popup_0001, IDM_New_File);
      Set_Cmd (Popup_0001, IDM_Open_File);
      Set_Cmd (Popup_0001, IDM_Open_Containing_Folder);
      Set_Cmd (Popup_0001, IDM_Save_File);
      Set_Cmd (Popup_0001, IDM_Save_As);
      Set_Cmd (Popup_0001, IDM_Save_All);
      Set_Cmd (Popup_0001, IDM_Close);
      Set_Cmd (Popup_0001, IDM_Open_Project);
      Set_Cmd (Popup_0001, IDM_QUIT);

      Set_Cmd (Popup_0003, IDM_Undo);
      Set_Cmd (Popup_0003, IDM_Redo);
      Set_Cmd (Popup_0003, IDM_Cut);
      Set_Cmd (Popup_0003, IDM_Copy);
      Set_Cmd (Popup_0003, IDM_Copy_Messages);
      Set_Cmd (Popup_0003, IDM_Paste);
      Set_Cmd (Popup_0003, IDM_Duplicate);
      Set_Cmd (Popup_0003, IDM_Select_all);
      Set_Cmd (Popup_0003, IDM_Indent);
      Set_Cmd (Popup_0003, IDM_Unindent);
      Set_Cmd (Popup_0003, IDM_Comment);
      Set_Cmd (Popup_0003, IDM_Uncomment);

      Set_Cmd (Popup_0004, IDM_Find);
      Set_Cmd (Popup_0004, IDM_Find_Next);
      Set_Cmd (Popup_0004, IDM_Find_Previous);
      Set_Cmd (Popup_0004, IDM_Go_to_line);
      Set_Cmd (Popup_0004, IDM_Next_bookmark);
      Set_Cmd (Popup_0004, IDM_Previous_bookmark);
      Set_Cmd (Popup_0004, IDM_Toggle_bookmark);

      Set_Cmd (Popup_0005, IDM_Compile_single);
      Set_Cmd (Popup_0005, IDM_Build);
      Set_Cmd (Popup_0005, IDM_Build_and_run);
      Set_Cmd (Popup_0005, IDM_Ada_Sample);

      Set_Cmd (Popup_0006, IDM_Show_special_symbols);
      Set_Cmd (Popup_0006, IDM_Show_indentation_lines);
      Set_Cmd (Popup_0006, IDM_Notepad_view);
      Set_Cmd (Popup_0006, IDM_Studio_view);
      Set_Cmd (Popup_0006, IDM_HAC_Mode);
      Set_Cmd (Popup_0006, IDM_GNAT_Mode);
      Set_Cmd (Popup_0006, IDM_Alire_Mode);
      Set_Cmd (Popup_0006, IDM_Reset_layout);

      Set_Cmd (Popup_0007, IDM_General_options);
      Set_Cmd (Popup_0007, IDM_HAC_options);

      Set_Cmd (Popup_0008, IDM_WINDOW_CASCADE);
      Set_Cmd (Popup_0008, IDM_WINDOW_TILE_HORIZONTAL);
      Set_Cmd (Popup_0008, IDM_WINDOW_TILE_VERTICAL);
      Set_Cmd (Popup_0008, IDM_WINDOW_CLOSE_ALL);

      Set_Cmd (Popup_0009, IDM_Quick_Help);
      Set_Cmd (Popup_0009, IDM_Web);
      Set_Cmd (Popup_0009, IDM_ABOUT);
   end Translate_Menu_Tree;

   procedure Apply_Language_Child
     (Menu : in LEA_Resource_GUI.Menu_MDI_Child_Type)
   is
      use LEA_Common.User_options;
   begin
      Translate_Menu_Tree
        (Menu.Main,
         Menu.Popup_0001,
         Menu.Popup_0003,
         Menu.Popup_0004,
         Menu.Popup_0005,
         Menu.Popup_0006,
         Menu.Popup_0007,
         Menu.Popup_0008,
         Menu.Popup_0009,
         options.ui_language,
         Is_Child => True);
   end Apply_Language_Child;

   procedure Apply_Language
     (Menu   : in LEA_Resource_GUI.Menu_MDI_Main_Type;
      Window : in out GWindows.Base.Base_Window_Type'Class)
   is
      use LEA_Common.User_options;
      function DrawMenuBar (hWnd : GWindows.Types.Handle) return int;
      pragma Import (StdCall, DrawMenuBar, "DrawMenuBar");
      dummy : int;
      pragma Unreferenced (dummy);
   begin
      Translate_Menu_Tree
        (Menu.Main,
         Menu.Popup_0001,
         Menu.Popup_0003,
         Menu.Popup_0004,
         Menu.Popup_0005,
         Menu.Popup_0006,
         Menu.Popup_0007,
         Menu.Popup_0008,
         Menu.Popup_0009,
         options.ui_language,
         Is_Child => False);

      dummy := DrawMenuBar (GWindows.Base.Handle (Window));
   end Apply_Language;

end LEA_GWin.Language;