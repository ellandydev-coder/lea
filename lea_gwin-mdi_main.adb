with LEA_Common.Syntax,
     LEA_Common.Color_Themes;

with LEA_GWin.Check_Changed_Files,
     LEA_GWin.Embedded_Texts,
     LEA_GWin.Language,
     LEA_GWin.MDI_Child,
     LEA_GWin.Messages.IO_Pipe,
     LEA_GWin.Modal_Dialogs,
     LEA_GWin.Options,
     LEA_GWin.Persistence,
     LEA_GWin.Project_Tree,
     LEA_GWin.Toolbars;

with HAT;

with GWindows.Application,
     GWindows.Base,
     GWindows.Common_Dialogs,
     GWindows.Constants,
     GWindows.Cursors,
     GWindows.GStrings,
     GWindows.Menus,
     GWindows.Message_Boxes,
     GWindows.Registry,
     GWindows.Timers;

with Ada.Command_Line,
     Ada.Directories,
     Ada.Strings.Fixed,
     Ada.Text_IO,
     Ada.Unchecked_Deallocation,
     Ada.Wide_Characters.Handling;
with HAC_Sys.Librarian;
with Win32_Types;
with GNAT.OS_Lib;
with System;

package body LEA_GWin.MDI_Main is

  use type Scintilla.Position;
  use LEA_Common, LEA_GWin.MDI_Child;
  use GWindows.Base, GWindows.Menus;
  use type LEA_Common.User_options.UI_Language_Type;
  use type System.Address;

  options : LEA_Common.User_options.Option_Pack_Type renames LEA_Common.User_options.options;

  function Tr (En, Es : Wide_String) return Wide_String
    renames LEA_Common.User_options.Tr;

  procedure Focus_an_already_opened_window
    (Window       : in out MDI_Main_Type;
     ID           :        ID_Type;
     Line         :        Integer            := GWindows.Scintilla.INVALID_POSITION;
     Col_a, Col_z :        Scintilla.Position := GWindows.Scintilla.INVALID_POSITION;
     is_open      :    out Boolean)
  is
    procedure Identify (Any_Window : GWindows.Base.Pointer_To_Base_Window_Class)
    is
    begin
      if Any_Window /= null and then Any_Window.all in MDI_Child_Type'Class then
        declare
          pw : MDI_Child_Type renames MDI_Child_Type (Any_Window.all);
          new_pos_a, new_pos_z : GWindows.Scintilla.Position;
        begin
          if Equivalent (pw.ID, ID) then
            is_open := True;
            pw.Set_Foreground_Window;
            Window.MDI_Active_Window (pw);
            pw.Focus;
            if Line > -1 then
              pw.editor.Set_Current_Line (Line);
            end if;
            if Col_a > -1 then
              new_pos_a := pw.editor.Get_Current_Pos + Col_a;
              new_pos_z := pw.editor.Get_Current_Pos + Col_z;
              pw.editor.Set_Sel (new_pos_a, new_pos_z);
            end if;
          end if;
        end;
      end if;
    end Identify;

  begin
    is_open := False;
    MDI_Client_Window (Window).Enumerate_Children (Identify'Unrestricted_Access);
  end Focus_an_already_opened_window;

  procedure Go_to_memorized_Declaration (Window : in out MDI_Main_Type; number : Pair) is
    decl : Declaration_Point_Pair renames Window.memo_declaration;
  begin
    if not decl (1).is_built_in then
      Window.Open_Child_Window_And_Load
        (S2G (HAT.To_String (decl (number).file_name)),
         decl (number).line - 1,
         decl (number).column - 1,
         decl (number).column - 1);
    end if;
  end Go_to_memorized_Declaration;

  procedure Redraw_Child (Any_Window : GWindows.Base.Pointer_To_Base_Window_Class)
  is
  begin
    if Any_Window /= null and then Any_Window.all in MDI_Child_Type'Class then
      Any_Window.Redraw;
    end if;
  end Redraw_Child;

  procedure Redraw_all (Window : in out MDI_Main_Type) is
  begin
    Window.Redraw;
    MDI_Client_Window (Window).Enumerate_Children (Redraw_Child'Access);
  end Redraw_all;

  procedure Open_Child_Window_And_Load
    (Window       : in out MDI_Main_Type;
     File_Name,
     File_Title   :        GString;
     Line         :        Integer            := -1;
     Col_a, Col_z :        Scintilla.Position := -1)
  is
    native_name : constant String := Win32_Types.To_Native_Path (G2S (File_Name));
    is_open, file_loaded : Boolean;
    mru_line : Integer := -1;
    new_pos_a, new_pos_z : GWindows.Scintilla.Position;
    New_ID : ID_Type;
    New_Window : MDI_Child_Access;
    full_name : constant GString := S2G (Ada.Directories.Full_Name (native_name));
    use GWindows.Message_Boxes;
    use type GString_Unbounded;
  begin
    New_ID := (G2GU (full_name), G2GU (File_Title));
    Focus_an_already_opened_window (Window, New_ID, Line, Col_a, Col_z, is_open);
    if is_open then
      return;
    end if;
    New_Window := new MDI_Child_Type;
    Window.Close_Initial_Document;
    Window.User_maximize_restore := False;
    New_Window.Create_LEA_MDI_Child (Window, New_ID);
    declare
      upper_name : GString := File_Name;
    begin
      New_Window.editor.Load_Text;
      New_Window.editor.Empty_Undo_Buffer;
      New_Window.last_save_time := Ada.Directories.Modification_Time (native_name);
      file_loaded := True;
      To_Upper (upper_name);
      for m of Window.MRU.Item loop
        if Ada.Wide_Characters.Handling.To_Upper (GU2G (m.Name)) = upper_name then
          mru_line := m.Line;
          exit;
        end if;
      end loop;
      Update_Common_Menus (Window, File_Name, mru_line);
    exception
      when Ada.Text_IO.Name_Error =>
        file_loaded := False;
    end;
    New_Window.Finish_subwindow_opening;
    New_Window.editor.syntax_kind :=
      LEA_Common.Syntax.Guess_syntax (
        GU2G (New_Window.ID.file_name),
        GU2G (options.ada_files_filter)
      );
    New_Window.editor.Set_Scintilla_Syntax;
    New_Window.editor.Focus;
    if Line > -1 then
      New_Window.editor.Set_Current_Line (Line);
    elsif mru_line > -1 then
      New_Window.editor.Set_Current_Line (mru_line);
    end if;
    if Col_a > -1 then
      new_pos_a := New_Window.editor.Get_Current_Pos + Col_a;
      new_pos_z := New_Window.editor.Get_Current_Pos + Col_z;
      New_Window.editor.Set_Sel (new_pos_a, new_pos_z);
    end if;
    if file_loaded then
      New_Window.Set_Foreground_Window;

      declare
        File_Dir : constant String :=
          Ada.Directories.Containing_Directory (native_name);
      begin
        LEA_GWin.Project_Tree.Populate_Explorer
          (Window.Project_Panel.Project_Tree,
           S2G (File_Dir));
      end;
    else
      Message_Box
        (Window, Tr ("Error", "Error"),
         Tr ("File ", "Archivo ") & File_Name & Tr (" not found", " no encontrado"),
         Icon => Exclamation_Icon);
      Window.tab_bar.Delete_Tab (Window.tab_bar.Tab_Index (New_Window.ID));
      New_Window.ID.file_name := Null_GString_Unbounded;
      New_Window.Close;
    end if;
  end Open_Child_Window_And_Load;

  procedure Open_Child_Window_And_Load
    (Window       : in out MDI_Main_Type;
     File_Name    :        GString;
     Line         :        Integer := -1;
     Col_a, Col_z :        Integer := -1)
  is
    Native_Name : constant GString :=
      Win32_Types.To_Native_Path (File_Name);
  begin
    Open_Child_Window_And_Load
      (Window,
       Native_Name,
       Office_Applications.Shorten_File_Name (Native_Name, 50),
       Line,
       Scintilla.Position (Col_a),
       Scintilla.Position (Col_z));
  end Open_Child_Window_And_Load;

  procedure Process_Argument
    (Window   : in out MDI_Main_Type;
     Position : in     Positive;
     Total    : in     Positive;
     Arg      : in     String)
  is
  begin
    if Position = 1 then
      Window.next_arg_start_line := arg_no_start_line;
    end if;
    if Arg (Arg'First) = '+' then
      Window.next_arg_start_line := 0;
      for j in Arg'First + 1 .. Arg'Last loop
        if Arg (j) in '0' .. '9' then
          Window.next_arg_start_line :=
            Window.next_arg_start_line * 10 +
              (Character'Pos (Arg (j)) - Character'Pos ('0'));
        else
          Window.next_arg_start_line := arg_no_start_line;
          exit;
        end if;
      end loop;
    else
      Window.Open_Child_Window_And_Load
        (LEA_Common.To_UTF_16 (Arg),
         Window.next_arg_start_line - 1);
      Window.next_arg_start_line := arg_no_start_line;
    end if;
  end Process_Argument;

  procedure Change_View (
        MDI_Main  : in out MDI_Main_Type;
        new_view  :        View_Mode_Type;
        force     :        Boolean
  )
  is
    old_view : constant View_Mode_Type := options.view_mode;
  begin
    if old_view = new_view and not force then
      return;
    end if;
    options.view_mode := new_view;
    case new_view is
      when Notepad =>
        if old_view /= Notepad then
          MDI_Main.Memorize_Splitters;
        end if;
        MDI_Main.Project_Panel.Width (0);
        MDI_Main.Project_Panel.Hide;
      when Studio =>
        MDI_Main.Project_Panel.Show;
    end case;
    MDI_Main.On_Size (MDI_Main.Width, MDI_Main.Height);
    case new_view is
      when Notepad =>
        null;
      when Studio =>
        null;
    end case;
  end Change_View;

  procedure Change_Mode (
    MDI_Main  : in out MDI_Main_Type;
    new_mode  :        Toolset_mode_type
  )
  is
  begin
    options.toolset := new_mode;
    MDI_Main.Update_Common_Menus;
  end Change_Mode;

  search_box_timer_id           : constant := 1;
  file_synch_timer_id           : constant := 2;
  console_pipe_refresh_timer_id : constant := 3;

  procedure On_Create (Window : in out MDI_Main_Type) is
    use GWindows.Common_Controls, Ada.Command_Line;
    use LEA_Common.Color_Themes;

    procedure Replace_default (x : in out Integer) is
    begin
      if x = LEA_Common.User_options.use_default then
        x := GWindows.Constants.Use_Default;
      end if;
    end Replace_default;

    start_line : Integer := -1;
    use GWindows.Application, GWindows.Taskbar, GWindows.Image_Lists, LEA_Resource_GUI;
  begin
    Window.Background_Color (Color_Convert (Theme_Color (tab_background_selected)));

    for m in Window.MRU.Item'Range loop
      Window.MRU.Item (m) :=
        (Name => options.mru (m).name,
         Line => options.mru (m).line);
    end loop;

    Replace_default (options.win_left);
    Replace_default (options.win_width);
    Replace_default (options.win_top);
    Replace_default (options.win_height);

    Small_Icon (Window, "LEA_Icon_Small");
    Large_Icon (Window, "AAA_Main_Icon");

    LEA_Resource_GUI.Create_Full_Menu (Window.Menu);
    MDI_Menu (Window, Window.Menu.Main, Window_Menu => 5);
    Accelerator_Table (Window, "Main_Menu");
    Window.MRU.ID_Menu :=
      (IDM_MRU_1,       IDM_MRU_2,       IDM_MRU_3,       IDM_MRU_4,
       IDM_MRU_5,       IDM_MRU_6,       IDM_MRU_7,       IDM_MRU_8,
       IDM_MRU_9
      );
    LEA_GWin.Language.Apply_Language (Window.Menu, Window);

    Window.Folders_Images.Create
      (Num_resource (Folders_BMP), 16, Color_Option => Copy_From_Resource);

    LEA_GWin.Toolbars.Init_Main_Tool_Bar (Window.Tool_Bar, Window);

    Window.tab_bar.MDI_Parent := Window'Unrestricted_Access;
    Window.tab_bar.Create (Window, 0, 30, 10, 25);
    Window.tab_bar.Dock (GWindows.Base.At_Top);
    GWin_Util.Use_GUI_Font (Window.tab_bar);

    Window.tab_bar.tips.Create (Window);
    Window.tab_bar.Set_Tool_Tips (Window.tab_bar.tips);
    GWin_Util.Use_GUI_Font (Window.tab_bar.tips);
    Window.tab_bar.tips.Set_Durations
      (Initial  => 0.2,
       Reshow   => 0.1,
       Til_Hide => 5.0);

    Window.Project_Panel.Splitter.MDI_Main := Window'Unrestricted_Access;
    Window.Project_Panel.Create (Window, 1, 1, 20, 20);
    Window.Project_Panel.Project_Tree.Set_Image_List (Window.Folders_Images);

    Window.Message_Panel.Splitter.MDI_Main := Window'Unrestricted_Access;
    Window.Message_Panel.Message_List.mdi_main_parent := Window'Unrestricted_Access;
    Window.Message_Panel.Create (Window, 1, 1, 20, 80);
    Window.Message_Panel.Message_List.Set_Image_List (Small, Window.Folders_Images);

    if Screen_Visibility ((options.win_left, options.win_top)) = Good then
      Window.Left (options.win_left);
      Window.Top  (options.win_top);
    end if;
    Window.Size (
      Integer'Max (640, options.win_width),
      Integer'Max (400, options.win_height)
    );
    Window.Zoom (options.MDI_main_maximized);

    Change_View (Window, options.view_mode, force => True);

    Window.Dock_Children;
    LEA_GWin.Options.Apply_Main_Options (Window);
    Window.Show;

    LEA_GWin.Project_Tree.Show_Empty_State (Window.Project_Panel.Project_Tree);

    if Argument_Count = 0 then
      On_File_New (Window, extra_first_doc => True);
    end if;
    for i in 1 .. Argument_Count loop
      Window.Process_Argument (i, Argument_Count, Argument (i));
    end loop;

    Window.Accept_File_Drag_And_Drop;
    Window.record_dimensions := True;

    Window.Task_bar_gadget_ok := False;
    Window.search_box.Create_as_Search_Box (Window);
    GWindows.Timers.Set_Timer (Window, search_box_timer_id,           100);
    GWindows.Timers.Set_Timer (Window, file_synch_timer_id,           1000);
    GWindows.Timers.Set_Timer (Window, console_pipe_refresh_timer_id, 50);

    Window.lea_file_cat.mdi_parent := Window'Unchecked_Access;
    Window.lea_file_cat.extra_path := HAT.Null_VString;
    Window.BD.Set_File_Catalogue     (Window.lea_file_cat'Unchecked_Access);
    Window.BD_sem.Set_File_Catalogue (Window.lea_file_cat'Unchecked_Access);
  end On_Create;

  overriding procedure On_Focus (Window : in out MDI_Main_Type) is
  begin
    Check_Changed_Files (Window);
  end On_Focus;

  function Is_Minimized (MDI_Main : GWindows.Base.Base_Window_Type'Class)
    return Boolean
  is
  begin
    return GWindows.Base.Left (MDI_Main) <= -32000;
  end Is_Minimized;

  procedure On_Move (Window : in out MDI_Main_Type;
                     Left   : in     Integer;
                     Top    : in     Integer) is
  begin
    if Window.record_dimensions and
       not (Zoom (Window) or Is_Minimized (Window))
    then
      options.win_left := Left;
      options.win_top  := Top;
    end if;
  end On_Move;

  procedure On_Size (Window : in out MDI_Main_Type;
                     Width  : in     Integer;
                     Height : in     Integer)
  is
    w   : constant Natural := Window.Client_Area_Width;
    tbh : constant Natural := Window.Tool_Bar.Height;
    h   : constant Natural := Integer'Max (2, Window.Client_Area_Height - tbh);
    tree_w : constant Integer := Integer (options.project_tree_portion * Float (w));
    list_h : constant Integer := Integer (options.message_list_portion * Float (h));
    use GWindows.Types;
  begin
    case options.view_mode is
      when Notepad =>
        null;
      when Studio =>
        Window.Project_Panel.Location (Rectangle_Type'(0, 0, tree_w, h));
    end case;
    Window.Message_Panel.Location (Rectangle_Type'(0, h + tbh - list_h, w, h + tbh));
    Window.Dock_Children;
    if Window.record_dimensions and not (Window.Zoom or Is_Minimized (Window)) then
      options.win_width := Width;
      options.win_height := Height;
    end if;
  end On_Size;

  New_MDI_window_counter : Natural := 0;

  procedure On_File_New (Window : in out MDI_Main_Type; extra_first_doc : Boolean) is

    function Suffix return GWindows.GString is
    begin
      if New_MDI_window_counter = 0 then
        return "";
      else
        return Integer'Wide_Image (New_MDI_window_counter + 1);
      end if;
    end Suffix;

    New_Window : constant MDI_Child_Access := new MDI_Child_Type;
    Untitled_Base : constant GString :=
      (if LEA_Common.User_options.options.ui_language = LEA_Common.User_options.Spanish
       then ("Sin t" & GWindows.GCharacter'Val (16#ED#) & "tulo")
       else "Untitled");
    Untitled_N : constant GString := Untitled_Base & Suffix;

  begin
    New_Window.Extra_First_Doc := extra_first_doc;
    Window.User_maximize_restore := False;
    New_Window.Create_LEA_MDI_Child
      (Window,
       (file_name  => Null_GString_Unbounded,
        short_name => G2GU (Untitled_N)));

    New_MDI_window_counter := New_MDI_window_counter + 1;
    Window.Update_Common_Menus;
    New_Window.Finish_subwindow_opening;
    New_Window.editor.Focus;
  end On_File_New;

  procedure On_File_Open (MDI_Main : in out MDI_Main_Type) is
    File_Title : GString_Unbounded;
    Success    : Boolean;
    use GWindows.Windows;
    File_Names : Array_Of_File_Names_Access;
    procedure Dispose is new Ada.Unchecked_Deallocation
      (Array_Of_File_Names,
       Array_Of_File_Names_Access);
  begin
    GWindows.Common_Dialogs.Open_Files
      (MDI_Main,
       Tr ("Open file(s)", "Abrir archivo(s)"),
       File_Names,
       MDI_Main.text_files_filters,
       ".ad*",
       File_Title,
       Success);

    if Success then
      for File_Name of File_Names.all loop
        Open_Child_Window_And_Load (MDI_Main, GU2G (File_Name));
      end loop;
      Dispose (File_Names);
    end if;
  end On_File_Open;

  --------------------
  -- On_Folder_Open --
  --------------------

  procedure On_Folder_Open (MDI_Main : in out MDI_Main_Type) is
    use GNAT.OS_Lib;
    Cmd_Args : Argument_List_Access;
    Success  : Boolean;
    Out_File : constant String := "selected_folder.tmp";
  begin
    --  Borrar residuo previo si existiese
    if Ada.Directories.Exists (Out_File) then
      Ada.Directories.Delete_File (Out_File);
    end if;

    --  Lanza el selector nativo y PowerShell escribe directo el resultado al archivo
    Cmd_Args := Argument_String_To_List
      ("-NoProfile -NonInteractive -Command " &
       """Add-Type -AssemblyName System.Windows.Forms; " &
       "$f = New-Object System.Windows.Forms.FolderBrowserDialog; " &
       "$f.Description = 'Selecciona carpeta de proyecto'; " &
       "if ($f.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { " &
       "$f.SelectedPath | Set-Content -Path 'selected_folder.tmp' -NoNewline -Encoding UTF8 }""");

    Spawn
      (Program_Name => "powershell.exe",
       Args         => Cmd_Args.all,
       Success      => Success);

    Free (Cmd_Args);

    if Ada.Directories.Exists (Out_File) then
      declare
        use Ada.Text_IO;
        F        : Ada.Text_IO.File_Type;
        Raw_Path : String (1 .. 1024);
        Last     : Natural := 0;
      begin
        Open (F, In_File, Out_File);
        if not End_Of_File (F) then
          Get_Line (F, Raw_Path, Last);
        end if;
        Close (F);
        Ada.Directories.Delete_File (Out_File);

        if Last > 0 then
          declare
            Clean_Path : constant String :=
              Ada.Strings.Fixed.Trim (Raw_Path (1 .. Last), Ada.Strings.Both);
            Folder_G   : constant GWindows.GString := S2G (Clean_Path);
          begin
            if Clean_Path'Length > 0 and then Ada.Directories.Exists (Clean_Path) then
              if options.view_mode /= Studio then
                Change_View (MDI_Main, Studio, force => True);
              end if;

              LEA_GWin.Project_Tree.Populate_Explorer
                (MDI_Main.Project_Panel.Project_Tree,
                 Folder_G);

              MDI_Main.Project_File_Name := G2GU (Folder_G);
              MDI_Main.Project_Short_Name :=
                G2GU (S2G (Ada.Directories.Simple_Name (Clean_Path)));
              Update_Title (MDI_Main);
            end if;
          end;
        end if;
      end;
    end if;
  exception
    when others =>
      if Ada.Directories.Exists (Out_File) then
        Ada.Directories.Delete_File (Out_File);
      end if;
  end On_Folder_Open;

  procedure On_File_Drop (Window     : in out MDI_Main_Type;
                          File_Names : in     GWindows.Windows.Array_Of_File_Names) is
  begin
    Window.Focus;
    for File_Name of File_Names loop
      Open_Child_Window_And_Load (Window, GU2G (File_Name));
    end loop;
  end On_File_Drop;

  procedure My_MDI_Close_All (MDI_Main : in out MDI_Main_Type) is

    procedure My_Close_Win (Any_Window : GWindows.Base.Pointer_To_Base_Window_Class)
    is
    begin
      if Any_Window /= null
        and then Any_Window.all in MDI_Child_Type'Class
        and then MDI_Main.Success_in_enumerated_close
      then
        GWindows.Base.Close (Any_Window.all);
      end if;
    end My_Close_Win;

  begin
    MDI_Main.Success_in_enumerated_close := True;
    MDI_Client_Window (MDI_Main).Enumerate_Children (My_Close_Win'Unrestricted_Access);
  end My_MDI_Close_All;

  overriding procedure On_Menu_Select
    (Window : in out MDI_Main_Type;
     Item   : in     Integer)
  is
    procedure Call_Parent_Method is
    begin
      GWindows.Windows.Window_Type (Window).On_Menu_Select (Item);
    end Call_Parent_Method;
    use LEA_Resource_GUI;
  begin
    case Item is
      when IDM_New_File =>
        On_File_New (Window, extra_first_doc => False);
      when IDM_Open_File =>
        if GU2G (Window.Project_File_Name)'Length = 0 then
          On_Folder_Open (Window);
        else
          On_File_Open (Window);
        end if;
      when IDM_Open_Project =>
        On_Folder_Open (Window);
      when IDM_Web =>
        GWin_Util.Start (LEA_web_page);
      when IDM_QUIT  =>
        Close (Window);
      when IDM_Close =>
        if Window.Count_MDI_Children = 0 then
          Close (Window);
        else
          Call_Parent_Method;
        end if;
      when IDM_Copy_Messages =>
        Window.Message_Panel.Message_List.Copy_Messages;
      when IDM_WINDOW_CASCADE   =>
        MDI_Cascade (Window);
      when IDM_WINDOW_TILE_HORIZONTAL =>
        MDI_Tile_Horizontal (Window);
      when IDM_WINDOW_TILE_VERTICAL =>
        MDI_Tile_Vertical (Window);
      when IDM_WINDOW_CLOSE_ALL =>
        My_MDI_Close_All (Window);
      when IDM_General_options =>
        LEA_GWin.Options.On_General_Options (Window);
      when IDM_HAC_options =>
        LEA_GWin.Options.On_HAC_Options (Window);
      when IDM_Language_options =>
        LEA_GWin.Options.On_General_Options (Window);
      when IDM_ABOUT =>
        Modal_Dialogs.Show_About_Box (Window);
      when IDM_Quick_Help =>
        Embedded_Texts.Show_Help (Window);
      when IDM_Ada_Sample =>
        Modal_Dialogs.Browse_and_Get_Code_Sample (Window);
      when IDM_Notepad_view =>
        Change_View (Window, Notepad, force => False);
      when IDM_Studio_view =>
        Change_View (Window, Studio, force => False);
      when IDM_Reset_layout =>
        Reset_Layout (Window);
      when IDM_HAC_Mode =>
        Change_Mode (Window, HAC_mode);
      when IDM_GNAT_Mode =>
        Change_Mode (Window, GNAT_mode);
      when IDM_Alire_Mode =>
        Change_Mode (Window, Alire_mode);
      when IDM_Go_to_memorized_Declaration =>
        Window.Go_to_memorized_Declaration (1);
      when IDM_Go_to_memorized_Body =>
        Window.Go_to_memorized_Declaration (2);
      when IDM_Go_to_other_File =>
        Window.Open_Child_Window_And_Load (GU2G (Window.memo_other_file));
      when others =>
        for i_mru in Window.MRU.ID_Menu'Range loop
          if Item = Window.MRU.ID_Menu (i_mru) then
            Open_Child_Window_And_Load
              (Window,
               GU2G (Window.MRU.Item (i_mru).Name));
            exit;
          end if;
        end loop;
        Call_Parent_Method;
    end case;
  end On_Menu_Select;

  procedure On_Message (Window       : in out MDI_Main_Type;
                        message      : in     Interfaces.C.unsigned;
                        wParam       : in     GWindows.Types.Wparam;
                        lParam       : in     GWindows.Types.Lparam;
                        Return_Value : in out GWindows.Types.Lresult)
  is
    use Interfaces.C;
  begin
    case message is

      when GWindows.Timers.WM_TIMER =>

        case wParam is

          when search_box_timer_id =>
            if Window.close_this_search_box then
              Window.close_this_search_box := False;
              if Window.search_box.Visible then
                Window.Set_Foreground_Window;
                Window.Focus;
                Window.search_box.Hide;
              end if;
            end if;

          when file_synch_timer_id =>
            null;

          when console_pipe_refresh_timer_id =>
            if Messages.IO_Pipe.shell_pipe.Is_Alive then
              Messages.IO_Pipe.shell_pipe.Check_Progress;
            end if;

          when others =>
            null;

        end case;

      when others =>
        null;
    end case;

    GWindows.Windows.MDI.MDI_Main_Window_Type (Window).On_Message
      (message,
       wParam,
       lParam,
       Return_Value);
  end On_Message;

  overriding procedure On_Close
    (Window    : in out MDI_Main_Type;
     Can_Close :    out Boolean)
  is
  begin
    options.MDI_main_maximized := Zoom (Window);
    if not (options.MDI_main_maximized or Is_Minimized (Window)) then
      options.win_left   := Left (Window);
      options.win_top    := Top (Window);
      options.win_width  := Width (Window);
      options.win_height := Height (Window);
    end if;

    My_MDI_Close_All (Window);
    Can_Close := Window.Success_in_enumerated_close;

    if Can_Close then
      for m in Window.MRU.Item'Range loop
        options.mru (m) :=
          (name => Window.MRU.Item (m).Name,
           line => Window.MRU.Item (m).Line);
      end loop;

      GWindows.Base.On_Exception_Handler (Handler => null);

      GWindows.Timers.Kill_Timer (Window, search_box_timer_id);
      GWindows.Timers.Kill_Timer (Window, file_synch_timer_id);
      GWindows.Timers.Kill_Timer (Window, console_pipe_refresh_timer_id);
    end if;
  end On_Close;

  procedure Update_View_Menu (m : Menu_Type; o : LEA_Common.User_options.Option_Pack_Type) is
    use LEA_Resource_GUI;
  begin
    case o.view_mode is
      when Notepad =>
        Check (m, Command, IDM_Notepad_view, True);
        Check (m, Command, IDM_Studio_view, False);
      when Studio =>
        Check (m, Command, IDM_Notepad_view, False);
        Check (m, Command, IDM_Studio_view, True);
    end case;

    case o.toolset is
      when HAC_mode =>
        Check (m, Command, IDM_HAC_Mode,   True);
        Check (m, Command, IDM_GNAT_Mode,  False);
        Check (m, Command, IDM_Alire_Mode, False);
      when GNAT_mode =>
        Check (m, Command, IDM_HAC_Mode,   False);
        Check (m, Command, IDM_GNAT_Mode,  True);
        Check (m, Command, IDM_Alire_Mode, False);
      when Alire_mode =>
        Check (m, Command, IDM_HAC_Mode,   False);
        Check (m, Command, IDM_GNAT_Mode,  False);
        Check (m, Command, IDM_Alire_Mode, True);
    end case;

    Check (m, Command, IDM_Show_special_symbols, not (o.show_special = none));
    Check (m, Command, IDM_Show_indentation_lines, o.show_indent);
  end Update_View_Menu;

  procedure Update_Common_Menus_Child (Any_Window : GWindows.Base.Pointer_To_Base_Window_Class)
  is
    use Office_Applications;
  begin
    if Any_Window /= null and then Any_Window.all in MDI_Child_Type'Class then
      declare
        cw : MDI_Child_Type renames MDI_Child_Type (Any_Window.all);
      begin
        Update_MRU_Menu (cw.mdi_root.MRU, cw.menu.Popup_0001);
        Update_View_Menu (cw.menu.Main, options);
        LEA_GWin.Language.Apply_Language_Child (cw.menu);
      end;
    end if;
  end Update_Common_Menus_Child;

  procedure Update_Common_Menus
    (Window         : in out MDI_Main_Type;
     top_entry_name :        GString := "";
     top_entry_line :        Integer := -1)
  is
    use Office_Applications;
  begin
    if top_entry_name /= "" then
      Add_MRU (Window.MRU, top_entry_name, top_entry_line);
    end if;
    Update_MRU_Menu (Window.MRU, Window.Menu.Popup_0001);
    Update_View_Menu (Window.Menu.Main, options);
    LEA_GWin.Language.Apply_Language (Window.Menu, Window);

    MDI_Client_Window (Window).Enumerate_Children (Update_Common_Menus_Child'Access);
  end Update_Common_Menus;

  procedure Update_Title (Window : in out MDI_Main_Type) is
  begin
    if GU2G (Window.Project_File_Name)'Length = 0 then
      if LEA_Common.User_options.options.ui_language = LEA_Common.User_options.Spanish then
        Window.Text ("LEA - [Sin proyecto]");
      else
        Window.Text ("LEA - [Projectless]");
      end if;
    else
      Window.Text ("LEA - [" & GU2G (Window.Project_Short_Name) & ']');
    end if;
  end Update_Title;

  procedure Perform_Search (Window : MDI_Main_Type; action : LEA_Common.Search_action) is
    procedure Search_on_focused_editor (Any_Window : GWindows.Base.Pointer_To_Base_Window_Class) is
    begin
      if Any_Window /= null
        and then Any_Window.all in MDI_Child_Type'Class
        and then Window.Focus = Any_Window
      then
        MDI_Child_Type (Any_Window.all).editor.Search (action);
      end if;
    end Search_on_focused_editor;
  begin
    MDI_Client_Window (Window).Enumerate_Children (Search_on_focused_editor'Unrestricted_Access);
  end Perform_Search;

  procedure Memorize_Splitters (Window : in out MDI_Main_Type) is
    p : Float;
  begin
    case options.view_mode is
      when Notepad =>
        null;
      when Studio =>
        options.project_tree_portion :=
          Float (Window.Project_Panel.Width) /
          Float (Window.Client_Area_Width);
    end case;
    p :=
      Float (Window.Message_Panel.Height) /
      Float (Window.Client_Area_Height - Window.Tool_Bar.Height);
    p := Float'Max (0.1, p);
    p := Float'Min (0.9, p);
    options.message_list_portion := p;
  end Memorize_Splitters;

  procedure Reset_Layout (Window : in out MDI_Main_Type) is
    use LEA_Common.User_options;
  begin
    --  Proporciones por defecto de los separadores:
    options.tree_portion            := 0.25;
    options.project_tree_portion    := 0.25;
    options.message_list_portion    := 0.20;
    options.subprogram_tree_portion := 0.25;
    --  Posición y tamaño de la ventana: que se vuelvan a centrar.
    options.win_left   := use_default;
    options.win_top    := use_default;
    options.win_width  := use_default;
    options.win_height := use_default;
    options.MDI_main_maximized    := True;
    options.MDI_childen_maximized := True;
    --  Reaplicar las proporciones en la ventana actual:
    Window.On_Size (Window.Width, Window.Height);
    --  Guardar para el próximo arranque:
    LEA_GWin.Persistence.Blockwise_IO.Save (options);
  end Reset_Layout;

  procedure Update_Theme (Window : in out MDI_Main_Type) is
    use LEA_Common.Color_Themes;
  begin
    Window.Background_Color (Color_Convert (Theme_Color (tab_background_selected)));
    Window.Redraw (Erase      => True,
                   Redraw_Now => True);
  end Update_Theme;

end LEA_GWin.MDI_Main;