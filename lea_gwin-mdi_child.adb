with LEA_Common.Syntax,
     LEA_Common.User_options,
     LEA_Common.Color_Themes;

with LEA_GWin.Alire,
     LEA_GWin.Language,
     LEA_GWin.Messages,
     LEA_GWin.Modal_Dialogs,
     LEA_GWin.Options,
     LEA_GWin.Run_Windowed,
     LEA_GWin.Search_Box,
     LEA_GWin.Status_Bar,
     LEA_GWin.Tabs;

with HAC_Sys.Co_Defs,
     HAC_Sys.Defs,
     HAC_Sys.Errors,
     HAC_Sys.Librarian,
     HAC_Sys.Targets.Semantics;

with GWindows.Base,
     GWindows.Common_Dialogs,
     GWindows.Cursors,
     GWindows.Menus,
     GWindows.Message_Boxes,
     GWindows.Scintilla;

with GWin_Util;
with Win32_Types;

with Ada.Characters.Handling,
     Ada.Directories,
     Ada.Exceptions,
     Ada.Strings.Unbounded,
     Ada.Strings.Wide_Fixed,
     Ada.Strings.Wide_Unbounded,
     Ada.Text_IO.Text_Streams;

package body LEA_GWin.MDI_Child is

  use LEA_Common, MDI_Main;
  use GWindows.Message_Boxes, GWindows.Scintilla;
  use Ada.Strings.Wide_Unbounded;
  use type LEA_Common.User_options.UI_Language_Type;

  Options : LEA_Common.User_options.Option_Pack_Type renames LEA_Common.User_options.options;

  function Tr (En, Es : Wide_String) return Wide_String
    renames LEA_Common.User_options.Tr;

  overriding procedure On_Click (Bar : in out MDI_Child_Status_Bar_Type) is
    x : Integer;
    parent : MDI_Child_Type renames MDI_Child_Type (Bar.Parent.all);
    use LEA_GWin.Status_Bar.Status_Bar_Parts;
    frame_width : constant := 8;  --  A hack, guessing the window frame's width
    bar_margin  : constant := 2;
  begin
    x := GWindows.Cursors.Get_Cursor_Position.X;
    x := x - parent.Left - Bar.Left - frame_width;
    if x in length_and_lines + bar_margin .. line_and_col - bar_margin then
      Modal_Dialogs.Do_Go_to_Line (parent);
    elsif x in ansi_unicode + bar_margin .. ins_ovr - bar_margin then
      parent.editor.Edit_Toggle_Overtype;
      parent.Update_Information (status_bar);
    end if;
  end On_Click;

  function Folder_Focus (MDI_Child : in MDI_Child_Type) return Boolean is
  begin
    return Options.view_mode = Studio;
  end Folder_Focus;

  procedure Apply_Options (Window : in out MDI_Child_Type) is
  begin
    Window.Update_Information (first_display);
    Window.editor.Apply_Options;
  end Apply_Options;

  procedure Update_Information
    (Window : in out MDI_Child_Type;
     need   :        Update_need)
  is
    use GWindows.Common_Controls;
    any_modified : Boolean := False;

    procedure Update_Menus is
      use LEA_Resource_GUI, GWindows.Menus;
      is_any_selection : constant Boolean :=
        Window.editor.Get_Selection_Start < Window.editor.Get_Selection_End;
    begin
      State (Window.menu.Main, Command, IDM_Cut,                    bool_to_state (is_any_selection));
      State (Window.menu.Main, Command, IDM_Copy,                   bool_to_state (True));
      State (Window.menu.Main, Command, IDM_Paste,                  bool_to_state (Window.editor.Can_Paste));
      State (Window.menu.Main, Command, IDM_Undo,                   bool_to_state (Window.editor.Can_Undo));
      State (Window.menu.Main, Command, IDM_Redo,                   bool_to_state (Window.editor.Can_Redo));
      State (Window.menu.Main, Command, IDM_Open_Containing_Folder, bool_to_state (Length (Window.ID.file_name) > 0));
      State (Window.menu.Main, Command, IDM_Save_File,              bool_to_state (Window.editor.modified));
      State (Window.menu.Main, Command, IDM_Save_All,               bool_to_state (any_modified));
    end Update_Menus;

    procedure Update_Tool_Bar is
      bar : Office_Applications.Classic_Main_Tool_Bar_Type
        renames Window.mdi_root.Tool_Bar;
      is_any_selection : constant Boolean :=
        Window.editor.Get_Selection_Start < Window.editor.Get_Selection_End;
      use LEA_Resource_GUI;
    begin
      bar.Enabled (IDM_Undo, Window.editor.Can_Undo);
      bar.Enabled (IDM_Redo, Window.editor.Can_Redo);
      bar.Enabled (IDM_Save_File, Window.editor.modified);
      bar.Enabled (IDM_Save_All, any_modified);
      bar.Enabled (IDM_Cut, is_any_selection);
      bar.Enabled (IDM_Copy, True);
      bar.Enabled (IDM_Paste, Window.editor.Can_Paste);
      bar.Enabled (IDM_Indent, True);
      bar.Enabled (IDM_Unindent, True);
      bar.Enabled (IDM_Comment, True);
      bar.Enabled (IDM_Uncomment, True);
      bar.Enabled (IDM_Find, True);
      bar.Enabled (IDM_Build_and_run, True);
      bar.Enabled (IDM_Show_special_symbols, True);
      bar.Enabled (IDM_Show_indentation_lines, True);
    end Update_Tool_Bar;

    procedure Process_Siblings (Any_Window : GWindows.Base.Pointer_To_Base_Window_Class) is
    begin
      if Any_Window.all in MDI_Child_Type'Class then
        declare
          sibling : MDI_Child_Type renames MDI_Child_Type (Any_Window.all);
          tab_bar : Tabs.LEA_Tab_Bar_Type renames sibling.mdi_root.tab_bar;
        begin
          any_modified := any_modified or sibling.editor.modified;
          for index in 0 .. tab_bar.Tab_Count - 1 loop
            if tab_bar.info (index).ID = sibling.ID then
              tab_bar.Text
                (index,
                 (if sibling.editor.modified then "* " else "") &
                 Simple_Name (GU2G (sibling.ID.short_name)));
            end if;
          end loop;
        end;
      end if;
    end Process_Siblings;

  begin
    MDI_Client_Window (Window.mdi_root.all).Enumerate_Children (Process_Siblings'Unrestricted_Access);

    if Window.editor.modified then
      Window.Text ("* " & GU2G (Window.ID.short_name));
    else
      Window.Text (GU2G (Window.ID.short_name));
    end if;

    LEA_GWin.Status_Bar.Refresh_Status_Bar (Window, Is_First_Run => (need = first_display));
    Update_Tool_Bar;
    Update_Menus;
  end Update_Information;

  ---------------
  -- On_Create --
  ---------------

  procedure On_Create (Window : in out MDI_Child_Type) is
    use GWindows.Base;
  begin
    Window.Small_Icon ("LEA_Doc_Icon_Name");
    Window.mdi_root := MDI_Main_Access (Controlling_Parent (Window));

    Window.Status_Bar.Create (Window, Tr ("No file", "Sin archivo"));
    LEA_GWin.Status_Bar.Initialize_Parts (Window);

    Window.editor.mdi_parent := Window'Unrestricted_Access;
    Window.editor.Create (Window, 50, 1, 20, 20);
    Window.editor.Dock (Fill);
    Window.editor.Set_EOL_Mode (SC_EOL_LF);

    Window.Status_Bar.Dock (At_Bottom);
    Window.Dock_Children;

    LEA_Resource_GUI.Create_Full_Menu (Window.menu);
    LEA_GWin.Language.Apply_Language_Child (Window.menu);
    Window.MDI_Menu (Window.menu.Main, Window_Menu => 7);

    declare
      memo_unmaximized_children : constant Boolean :=
        not Options.MDI_childen_maximized;
    begin
      if memo_unmaximized_children then
        Window.mdi_root.Freeze;
        Window.Zoom;
      end if;
      On_Size (Window, Width (Window), Height (Window));
      if memo_unmaximized_children then
        Window.mdi_root.Thaw;
        Window.Zoom (False);
        Window.mdi_root.Tool_Bar.Redraw;
      end if;
    end;
    Window.Update_Information (first_display);
    Window.Accept_File_Drag_And_Drop;
    Ada.Numerics.Float_Random.Reset (Window.temp_name_gen);
  end On_Create;

  procedure Create_LEA_MDI_Child
    (Window : in out MDI_Child_Type;
     Parent : in out MDI_Main.MDI_Main_Type;
     ID     : in     ID_Type)
  is
    procedure Append_Tab is
      title : constant GString := GU2G (Window.ID.short_name);
    begin
      Parent.tab_bar.Insert_Tab (Parent.tab_bar.Tab_Count, Simple_Name (title));
      Parent.tab_bar.Selected_Tab (Parent.tab_bar.Tab_Count - 1);
      Parent.tab_bar.info.Append ((Window.ID, Window'Unrestricted_Access));
    end Append_Tab;
  begin
    Window.ID := ID;
    Create_MDI_Child (Window, Parent, GU2G (ID.short_name), Is_Dynamic => True);
    MDI_Active_Window (Parent, Window);
    Append_Tab;
  end Create_LEA_MDI_Child;

  procedure Finish_subwindow_opening (Window : in out MDI_Child_Type) is
    MDI_Main : MDI_Main_Type renames Window.mdi_root.all;
  begin
    MDI_Main.User_maximize_restore := True;
    if Options.MDI_childen_maximized then
      Window.Zoom;
      MDI_Main.Redraw_all;
    end if;
  end Finish_subwindow_opening;

  procedure Save (MDI_Child    : in out MDI_Child_Type;
                  File_Name : in     GWindows.GString)
  is
    written_name : GString_Unbounded := To_GString_Unbounded (File_Name);
    temp_ext : constant GString := ".$$$";
    backup_name : constant GString := File_Name & ".bak";

    use LEA_Common.User_options;
    with_backup : constant Boolean := Options.backup = bak;

    backup_error_1, backup_error_2, backup_error_3 : exception;
    use Ada.Directories;
  begin
    if with_backup then
      written_name := written_name & temp_ext;
    end if;

    MDI_Child.editor.Save_Text (GU2G (written_name));
    MDI_Child.last_save_time := Ada.Calendar.Clock;

    if with_backup then
      if File_Exists (To_UTF_8 (backup_name)) then
        begin
          Delete_File (To_UTF_8 (backup_name));
        exception
          when others => raise backup_error_1;
        end;
      end if;
      if File_Exists (To_UTF_8 (File_Name)) then
        begin
          Rename (To_UTF_8 (File_Name), To_UTF_8 (backup_name));
        exception
          when others => raise backup_error_2;
        end;
      end if;
      begin
        Rename (To_UTF_8 (GU2G (written_name)), To_UTF_8 (File_Name));
      exception
        when others => raise backup_error_3;
      end;
    end if;

    MDI_Child.Extra_First_Doc := False;
    MDI_Child.Update_Common_Menus (File_Name, MDI_Child.editor.Get_Current_Line_Number);
    MDI_Child.editor.Set_Save_Point;
    MDI_Child.editor.modified := False;
    MDI_Child.editor.Set_Read_Only (False);
  exception
    when backup_error_1 =>
      Message_Box (MDI_Child, Tr ("Save", "Guardar"), Tr ("Cannot delete old backup", "No se puede borrar la copia de seguridad antigua") & NL & "-> " & backup_name, OK_Box, Exclamation_Icon);
    when backup_error_2 =>
      Message_Box (MDI_Child, Tr ("Save", "Guardar"), Tr ("Cannot rename old version to backup", "No se puede renombrar la versión antigua como copia de seguridad") & NL & "-> " & backup_name, OK_Box, Exclamation_Icon);
    when backup_error_3 =>
      Message_Box (MDI_Child, Tr ("Save", "Guardar"), Tr ("Cannot rename new version to actual file", "No se puede renombrar la nueva versión como archivo actual") & NL & "-> " & File_Name, OK_Box, Exclamation_Icon);
    when others =>
      Message_Box (MDI_Child, Tr ("Save", "Guardar"), Tr ("Cannot save", "No se puede guardar") & NL & "-> " & File_Name, OK_Box, Exclamation_Icon);
  end Save;

  procedure On_Save (Window : in out MDI_Child_Type) is
    File_Name : constant GWindows.GString := GU2G (Window.ID.file_name);
  begin
    if File_Name = "" or else Window.editor.Get_Read_Only then
      Window.Focus;
      if Window.editor.Get_Read_Only then
        Message_Box (Window, Tr ("Save", "Guardar"), Tr ("This document is read-only", "Este documento es de solo lectura") & NL & Tr ("You need to save it under another name", "Debe guardarlo con otro nombre"));
      end if;
      Window.On_Save_As;
    else
      Save (Window, File_Name);
    end if;
  end On_Save;

  overriding function Is_Document_Modified (Window : in MDI_Child_Type) return Boolean is
  begin
    return Window.editor.modified;
  end Is_Document_Modified;

  procedure On_Save_As (Window : in out MDI_Child_Type) is
    New_File_Name : GWindows.GString_Unbounded;
    File_Title    : GWindows.GString_Unbounded;
    Success       : Boolean;
    New_ID : ID_Type;
    tab_bar : Tabs.LEA_Tab_Bar_Type renames Window.mdi_root.tab_bar;
    use HAC_Sys.Defs;
    use type Alfa;
    main_unit : Alfa renames Window.mdi_root.BD.CD.main_unit_ident_with_case;
  begin
    if main_unit /= Empty_Alfa then
      New_File_Name :=
        G2GU (S2G (HAC_Sys.Librarian.GNAT_File_Naming (A2S (main_unit)))) & ".adb";
    elsif Window.ID.file_name = "" then
      New_File_Name := Window.ID.short_name;
    else
      New_File_Name := Window.ID.file_name;
    end if;

    GWindows.Common_Dialogs.Save_File
      (Window,
       Tr ("Save file as...", "Guardar archivo como..."),
       New_File_Name,
       Window.mdi_root.text_files_filters,
       ".ada",
       File_Title,
       Success);

    if not Success then
      return;
    end if;

    New_File_Name :=
      To_GString_Unbounded (Win32_Types.To_Native_Path (GU2G (New_File_Name)));

    if File_Exists (To_UTF_8 (GU2G (New_File_Name))) then
      if Message_Box
        (Window,
         Tr ("Save as", "Guardar como"),
         Tr ("The file ", "El archivo ") & GU2G (New_File_Name) &
         Tr (" already exists. Replace ?", " ya existe. ¿Reemplazar?"),
         Yes_No_Box,
         Question_Icon) = No
      then
        return;
      end if;
    end if;

    Save (Window, GU2G (New_File_Name));
    Window.Text (GU2G (File_Title));
    New_ID := (file_name => New_File_Name, short_name => File_Title);

    for index in 0 .. tab_bar.Tab_Count - 1 loop
      if tab_bar.info (index).ID = Window.ID then
        tab_bar.info (index).ID := New_ID;
        tab_bar.Text (index, Simple_Name (GU2G (New_File_Name)));
        exit;
      end if;
    end loop;

    Window.ID := New_ID;
    Window.Update_Common_Menus (GU2G (New_File_Name), Window.editor.Get_Current_Line_Number);
    Window.editor.syntax_kind :=
      LEA_Common.Syntax.Guess_syntax
        (GU2G (Window.ID.file_name),
         GU2G (Options.ada_files_filter));
    Window.editor.Set_Scintilla_Syntax;
  end On_Save_As;

  procedure On_Save_All (Window : in out MDI_Child_Type) is
    procedure Save_any_modified (Any_Window : GWindows.Base.Pointer_To_Base_Window_Class) is
    begin
      if Any_Window.all in MDI_Child_Type'Class then
        declare
          one_child : MDI_Child_Type renames MDI_Child_Type (Any_Window.all);
        begin
          if one_child.Is_Document_Modified then
            one_child.On_Save;
          end if;
        end;
      end if;
    end Save_any_modified;
  begin
    MDI_Client_Window (Window.mdi_root.all).Enumerate_Children (Save_any_modified'Unrestricted_Access);
  end On_Save_All;

  procedure On_File_Drop (Window     : in out MDI_Child_Type;
                          File_Names : in     GWindows.Windows.Array_Of_File_Names)
  is
    parent : MDI_Main_Access;
  begin
    Window.Focus;
    parent := Window.mdi_root;
    for File_Name of File_Names loop
      Open_Child_Window_And_Load (parent.all, GU2G (File_Name));
    end loop;
  end On_File_Drop;

  procedure Update_Common_Menus
    (Window : MDI_Child_Type;
     top_entry_name : GString := "";
     top_entry_line : Natural := 0)
  is
  begin
    Update_Common_Menus (Window.mdi_root.all, top_entry_name, top_entry_line);
  end Update_Common_Menus;

  procedure On_Size (Window : in out MDI_Child_Type;
                     Width  : in     Integer;
                     Height : in     Integer)
  is
  begin
    if Window.mdi_root.User_maximize_restore then
      Options.MDI_childen_maximized := Window.Zoom;
    end if;
    Window.Dock_Children;
  end On_Size;

  function Best_Name (Window : MDI_Child_Type) return GString is
  begin
    if Length (Window.ID.file_name) = 0 then
      return GU2G (Window.ID.short_name);
    else
      return GU2G (Window.ID.file_name);
    end if;
  end Best_Name;

  procedure Switch_Current_Directory (Window : MDI_Child_Type) is
    use Ada.Directories;
  begin
    Set_Directory (Containing_Directory (G2S (GU2G (Window.ID.file_name))));
  exception
    when Ada.Directories.Name_Error => null;
  end Switch_Current_Directory;

  procedure Build_as_Main (Window : in out MDI_Child_Type) is
    use HAC_Sys.Defs, Messages;
    MDI_Main : MDI_Main_Type renames Window.mdi_root.all;
    ml : Message_List_Type renames MDI_Main.Message_Panel.Message_List;
    message_count, err_count, remark_count : Natural := 0;

    procedure LEA_HAC_Build_Error_Feedback (kit : Diagnostic_Kit) is
      use Ada.Characters.Handling, Ada.Strings, Ada.Strings.Wide_Fixed,
        LEA_Common.Color_Themes;
      msg_up : String :=
        HAC_Sys.Errors.Diagnostic_Prefix (kit.diagnostic_kind) & To_String (kit.message);
      has_dark_background : constant Boolean := Theme_Dark_Backgrounded;
    begin
      msg_up (msg_up'First) := To_Upper (msg_up (msg_up'First));
      ml.Insert_Item
        (Trim (kit.location.line'Wide_Image, Left),
         message_count,
         Icon => Wrench_Icon (kit.repair_kind /= none, has_dark_background));
      ml.Item_Data
        (message_count,
         new Diagnostic_Kit'(kit));
      ml.Set_Sub_Item (S2G (msg_up), message_count, 1);
      message_count := message_count + 1;
      case kit.diagnostic_kind is
        when error       => err_count    := err_count    + 1;
        when Remark_Type => remark_count := remark_count + 1;
        when style       => null;
      end case;
    end LEA_HAC_Build_Error_Feedback;

    procedure LEA_HAC_Build_Feedback (message : String) is
    begin
      ml.Insert_Item ("    ", message_count);
      ml.Set_Sub_Item (S2G (message), message_count, 1);
      message_count := message_count + 1;
    end LEA_HAC_Build_Feedback;

    use HAC_Sys.Builder,
        Ada.Calendar, Ada.Directories, Ada.Strings, Ada.Strings.Wide_Fixed, Ada.Text_IO;
    f : Ada.Text_IO.File_Type;
    file_name  : constant String := G2S (GU2G (Window.ID.file_name));
    short_name : constant String := G2S (GU2G (Window.ID.short_name));
    shebang_offset : Natural;
    t1, t2 : Time;
    compiler_bug : Boolean := False;
  begin
    case Options.toolset is
      when HAC_mode =>
        Window.current_editor_stream.Reset (Window.editor, shebang_offset);
        Window.mdi_root.BD.Set_Remark_Set
          (preset_remarks (LEA_Common.User_options.options.level_for_remarks));
        Window.mdi_root.BD.Set_Main_Source_Stream
          (Window.current_editor_stream'Unchecked_Access,
           G2S (Window.Best_Name),
           shebang_offset);
        Window.Switch_Current_Directory;

        ml.Clear;
        ml.Set_Column ("", 2, 0);
        ml.Set_Column (Tr ("Line", "Línea"), 0, 60);
        ml.Set_Column_Scroll_Left (Tr ("Message", "Mensaje"), 1, 800);
        Set_Message_Feedbacks
          (Window.mdi_root.BD,
           (pipe         => LEA_HAC_Build_Error_Feedback'Unrestricted_Access,
            progress     => LEA_HAC_Build_Feedback'Unrestricted_Access,
            detail_level => 1));
        t1 := Clock;
        begin
          Build_Main (Window.mdi_root.BD);
        exception
          when e : others =>
            ml.Insert_Item ("", message_count);
            ml.Set_Sub_Item
              (Tr ("*** Crash in HAC - streaming or compiler bug: ",
                   "*** Fallo en HAC - error de streaming o del compilador: ") &
               S2G (Ada.Exceptions.Exception_Message (e)),
               message_count, 1);
            message_count := message_count + 1;
            compiler_bug := True;
        end;
        t2 := Clock;
        Set_Message_Feedbacks (Window.mdi_root.BD, HAC_Sys.Co_Defs.default_trace);
        if compiler_bug then
          MDI_Main.build_successful := False;
        else
          MDI_Main.build_successful := Build_Successful (Window.mdi_root.BD);
          if err_count = 0 then
            ml.Insert_Item ("", message_count);
            ml.Set_Sub_Item
              (Tr ("Build finished in", "Construcción finalizada en") &
               Duration'Wide_Image (t2 - t1) &
               Tr (" seconds.", " segundos.") &
               Window.mdi_root.BD.Total_Compiled_Lines'Wide_Image &
               Tr (" lines compiled in total. No error,",
                   " líneas compiladas en total. Sin errores,") &
               (case remark_count is
                  when 0 => Tr (" no note or warning", " sin nota ni advertencia"),
                  when 1 => Tr (" 1 note or warning", " 1 nota o advertencia"),
                  when others => remark_count'Wide_Image &
                                 Tr (" notes or warnings", " notas o advertencias")),
               message_count, 1);
          else
            for Index in 0 .. ml.Item_Count - 1 loop
              if Trim (ml.Text (Index, 0), Both) /= "" then
                ml.Selected (Index, True);
                ml.Message_Line_Action (real_click => False);
                exit;
              end if;
            end loop;
          end if;
        end if;

      when GNAT_mode => null;
      when Alire_mode => null;
    end case;
  end Build_as_Main;

  procedure Build (Window : in out MDI_Child_Type) is
  begin
    case Options.toolset is
      when HAC_mode =>
        case Options.view_mode is
          when Notepad => Window.Build_as_Main;
          when Studio  => null;
        end case;
      when GNAT_mode  => null;
      when Alire_mode => Alire.Alr_Build (Window);
    end case;
  end Build;

  procedure Build_and_run (Window : in out MDI_Child_Type) is
  begin
    case Options.toolset is
      when HAC_mode | GNAT_mode =>
        Window.Build;
        if Window.mdi_root.build_successful then
          Run_Windowed (Window);
        end if;
      when Alire_mode =>
        Run_Windowed (Window);
    end case;
  end Build_and_run;

  procedure On_Menu_Select (Window : in out MDI_Child_Type; Item : in Integer) is
    use LEA_Resource_GUI;
  begin
    if Window.editor.document_kind /= editable_text then
      GWindows.Windows.Window_Type (Window).On_Menu_Select (Item);
      return;
    end if;

    case Item is
      when IDM_Open_Containing_Folder =>
        if Window.ID.file_name /= "" then
          GWin_Util.Start (Ada.Directories.Containing_Directory (G2S (GU2G (Window.ID.file_name))));
        end if;
      when IDM_Save_File => Window.On_Save;
      when IDM_Save_As   => Window.On_Save_As;
      when IDM_Save_All  => Window.On_Save_All;
      when IDM_Close     => Window.Close;
      when IDM_Undo      =>
        Window.editor.Undo;
        Window.Update_Information (toolbar_and_menu);
      when IDM_Redo      =>
        Window.editor.Redo;
        Window.Update_Information (toolbar_and_menu);
      when IDM_Cut       => Window.editor.Cut;
      when IDM_Copy      => Window.editor.Rich_Copy;
      when IDM_Paste     => Window.editor.Paste;
      when IDM_Select_all => Window.editor.Select_All;
      when IDM_Indent    =>
        Window.editor.Set_Tab_Width (Options.indentation);
        Window.editor.Tab;
        Window.editor.Set_Tab_Width (Options.tab_width);
      when IDM_Unindent  =>
        Window.editor.Set_Tab_Width (Options.indentation);
        Window.editor.Back_Tab;
        Window.editor.Set_Tab_Width (Options.tab_width);
      when IDM_Comment   => Window.editor.Selection_Comment;
      when IDM_Uncomment => Window.editor.Selection_Uncomment;
      when IDM_Find      => Window.Show_Search_Box;
      when IDM_Find_Next =>
        Window.mdi_root.search_box.Update_Drop_Downs;
        Window.editor.Search (find_next);
      when IDM_Find_Previous =>
        Window.mdi_root.search_box.Update_Drop_Downs;
        Window.editor.Search (find_previous);
      when IDM_Go_to_line => Modal_Dialogs.Do_Go_to_Line (Window);
      when IDM_Toggle_bookmark => Window.editor.Bookmark_Toggle (Window.editor.Get_Current_Line_Number);
      when IDM_Next_bookmark     => Window.editor.Bookmark_Next;
      when IDM_Previous_bookmark => Window.editor.Bookmark_Previous;
      when IDM_Compile_single    => Window.Build_as_Main;
      when IDM_Build             => Window.Build;
      when IDM_Build_and_run     => Window.Build_and_run;
      when IDM_Show_special_symbols =>
        LEA_Common.User_options.Toggle_show_special (Options);
        LEA_GWin.Options.Apply_Main_Options (Window.mdi_root.all);
      when IDM_Show_indentation_lines =>
        Options.show_indent := not Options.show_indent;
        LEA_GWin.Options.Apply_Main_Options (Window.mdi_root.all);
      when IDM_Duplicate => Window.editor.Duplicate;
      when others =>
        GWindows.Windows.Window_Type (Window).On_Menu_Select (Item);
    end case;
  end On_Menu_Select;

  overriding procedure On_Focus (Window : in out MDI_Child_Type) is
    tab_bar : Tabs.LEA_Tab_Bar_Type renames Window.mdi_root.tab_bar;
    tab_index : Integer;
  begin
    Update_Information (Window, toolbar_and_menu);
    Window.editor.Focus;
    tab_index := tab_bar.Tab_Index (Window.ID);
    if tab_index >= 0 then
      tab_bar.Selected_Tab (tab_index);
    end if;
    Window.editor.Semantics;
  end On_Focus;

  overriding procedure On_Context_Menu
    (Window : in out MDI_Child_Type;
     X      : in     Integer;
     Y      : in     Integer)
  is
    main : constant MDI_Main_Access := Window.mdi_root;
    is_any_selection : constant Boolean :=
      Window.editor.Get_Selection_Start < Window.editor.Get_Selection_End;
    can_paste : constant Boolean := Window.editor.Can_Paste;
    need_separator : Boolean;
    ed_point : GWindows.Types.Point_Type;
    pos : Position;
    use GWindows.Menus, HAC_Sys.Co_Defs, LEA_Resource_GUI;

    procedure Add_Entries_for_Go_to_Declaration is
      decl : Declaration_Point_Pair;
      declarations : Natural;
    begin
      Window.editor.Find_HAC_Declarations (pos, decl (1), decl (2), declarations);
      if declarations > 0 and then not decl (1).is_built_in then
        if need_separator then
          Append_Separator (Window.context_menu);
          need_separator := False;
        end if;
        if not decl (1).self_reference then
          Append_Item
            (Window.context_menu,
             Tr ("Go to item declaration", "Ir a la declaración del elemento"),
             IDM_Go_to_memorized_Declaration);
        end if;
        if declarations = 2 and then not decl (2).self_reference then
          Append_Item
            (Window.context_menu,
             Tr ("Go to item ", "Ir al elemento ") &
             (if main.BD_sem.CD.id_table (decl (1).id_index).entity in
                 declared_number_or_enum_item | constant_object | type_mark
              then
                Tr ("full declaration", "declaración completa")
              else
                Tr ("body", "cuerpo")),
             IDM_Go_to_memorized_Body);
        end if;
        main.memo_declaration := decl;
      end if;
    end Add_Entries_for_Go_to_Declaration;

    procedure Add_Entries_for_Spec_Body_Swap is
      fn_curr : constant String := G2S (GU2G (Window.ID.file_name));
      seems_spec : constant Boolean :=
        fn_curr'Length > 0 and then fn_curr (fn_curr'Last) = 's';
      fn_other : constant String :=
        (if seems_spec then
           main.BD_sem.LD.cat.Full_Body_Source_Name (fn_curr)
         else
           main.BD_sem.LD.cat.Full_Spec_Source_Name (fn_curr));
    begin
      if fn_curr'Length > 0 then
        if main.BD_sem.LD.cat.Exists (fn_other) then
          if need_separator then
            Append_Separator (Window.context_menu);
            need_separator := False;
          end if;
          Append_Item
            (Window.context_menu,
             (if seems_spec then
                Tr ("Jump to body file", "Saltar al archivo del cuerpo")
              else
                Tr ("Jump to specification file", "Saltar al archivo de especificación")),
             IDM_Go_to_other_File);
          main.memo_other_file := G2GU (S2G (fn_other));
        end if;
      end if;
    end Add_Entries_for_Spec_Body_Swap;
  begin
    Window.context_menu := Create_Popup;
    if is_any_selection then
      Append_Item (Window.context_menu, Tr ("Cut", "Cortar"), IDM_Cut);
    end if;
    Append_Item (Window.context_menu, Tr ("Copy", "Copiar"), IDM_Copy);
    if can_paste then
      Append_Item (Window.context_menu, Tr ("Paste", "Pegar"), IDM_Paste);
    end if;

    need_separator := is_any_selection or can_paste;
    if Options.smart_editor then
      case Options.toolset is
        when HAC_mode =>
          Add_Entries_for_Spec_Body_Swap;
          if X >= 0 and then Y >= 0 then
            ed_point := Window.editor.Point_To_Client ((X, Y));
            pos := Window.editor.Position_From_Point_Close (ed_point.X, ed_point.Y);
          else
            pos := Window.editor.Get_Current_Pos;
          end if;
          Add_Entries_for_Go_to_Declaration;
        when GNAT_mode  => null;
        when Alire_mode => null;
      end case;
    end if;

    if Count (Window.context_menu) = 0 then
      Append_Item (Window.context_menu, Tr ("(empty)", "(vacío)"), 1);
      State (Window.context_menu, GWindows.Menus.Position, 1, Disabled);
    end if;
    Window.editor.ongoing_context_menu := True;
    Window.editor.Call_Tip_Cancel;
    Immediate_Popup_Menu (Window.context_menu, main.all);
    Destroy_Menu (Window.context_menu);
    Window.editor.ongoing_context_menu := False;
  end On_Context_Menu;

  overriding procedure On_Close (Window    : in out MDI_Child_Type;
                                 Can_Close :    out Boolean)
  is
    use LEA_Resource_GUI;
    bar : Office_Applications.Classic_Main_Tool_Bar_Type renames Window.mdi_root.Tool_Bar;
    tab_bar : Tabs.LEA_Tab_Bar_Type renames Window.mdi_root.tab_bar;
  begin
    Can_Close := True;
    if Window.Is_Document_Modified then
      loop
        case Message_Box
               (Window,
                Tr ("Close file", "Cerrar archivo"),
                Tr ("Do you want to save the changes you made to """,
                    "¿Desea guardar los cambios realizados en """) &
                GU2G (Window.ID.short_name) & """ ?",
                Yes_No_Cancel_Box,
                Question_Icon)
        is
          when Yes =>
            Window.On_Save;
            exit when not Window.Is_Document_Modified;
          when No => exit;
          when Cancel =>
            Window.mdi_root.Success_in_enumerated_close := False;
            Can_Close := False;
            exit;
          when others => null;
        end case;
      end loop;
    else
      Window.Update_Common_Menus (GU2G (Window.ID.file_name), Window.editor.Get_Current_Line_Number);
    end if;

    if Can_Close then
      bar.Enabled (IDM_Save_File, False);
      bar.Enabled (IDM_Save_All, False);
      bar.Enabled (IDM_Undo, False);
      bar.Enabled (IDM_Redo, False);
      bar.Enabled (IDM_Cut, False);
      bar.Enabled (IDM_Copy, False);
      bar.Enabled (IDM_Paste, False);
      bar.Enabled (IDM_Comment, False);
      bar.Enabled (IDM_Uncomment, False);
      bar.Enabled (IDM_Indent, False);
      bar.Enabled (IDM_Unindent, False);
      bar.Enabled (IDM_Find, False);
      bar.Enabled (IDM_Build_and_run, False);
      bar.Enabled (IDM_Show_special_symbols, False);
      bar.Enabled (IDM_Show_indentation_lines, False);
      tab_bar.Delete_Tab (tab_bar.Tab_Index (Window.ID));
      Window.is_closing := True;
    end if;
  end On_Close;

  procedure Show_Search_Box (Window : in out MDI_Child_Type) is
    sel_a, sel_z : Scintilla.Position;
    procedure Feed_Text_Boxes (new_text : GString) is
    begin
      Window.mdi_root.search_box.Update_Drop_Downs;
      Window.mdi_root.search_box.Find_box.Text    (new_text);
      Window.mdi_root.search_box.Replace_box.Text (new_text);
      Window.mdi_root.search_box.Update_Drop_Downs;
    end Feed_Text_Boxes;
  begin
    sel_a := Window.editor.Get_Selection_Start;
    sel_z := Window.editor.Get_Selection_End;
    if sel_z > sel_a then
      Feed_Text_Boxes (Window.editor.Get_Text_Range (sel_a, sel_z));
    end if;
    Window.mdi_root.search_box.Show;
    Window.mdi_root.search_box.Find_box.Focus;
  end Show_Search_Box;

end LEA_GWin.MDI_Child;