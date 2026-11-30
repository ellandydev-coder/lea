with LEA_Common.User_options;

with LEA_GWin.MDI_Child,
     LEA_GWin.Toolbars,
     LEA_GWin.Tabs,
     LEA_GWin.Language,
     LEA_GWin.I18N,
     LEA_GWin.Project_Tree;

with LEA_Resource_GUI;

with HAC_Sys.Defs;

with GWindows.Application,
     GWindows.Base,
     GWindows.Buttons,
     GWindows.Constants,
     GWindows.Message_Boxes,
     GWindows.Windows.MDI;

with GWin_Util;
with Ada.Strings.Wide_Unbounded;

package body LEA_GWin.Options is

  options : LEA_Common.User_options.Option_Pack_Type renames LEA_Common.User_options.options;

  procedure On_General_Options (main : in out LEA_GWin.MDI_Main.MDI_Main_Type) is
    use LEA_Resource_GUI, LEA_Common, LEA_Common.Color_Themes, LEA_Common.User_options;
    use type Ada.Strings.Wide_Unbounded.Unbounded_Wide_String;

    box           : Option_box_Type;
    candidate     : Option_Pack_Type := options;
    initial_lang  : constant UI_Language_Type := options.ui_language;
    initial_theme : constant Color_Theme_Type := options.color_theme;

    procedure Refresh_Dialog_Labels (Lang : UI_Language_Type) is
    begin
      case Lang is
        when Spanish =>
          box.Text ("Opciones Generales");
          box.Group_Backup.Text ("Copia de seguridad");
          box.Backup_none_button.Text ("Ninguna");
          box.Backup_bak_button.Text ("Simple (.bak)");
          box.Group_color_theme.Text ("Tema de color");
          box.Group_Language.Text ("Idioma");
          box.Auto_Insert_Check_Box.Text ("Auto-insertar () y """"");
          box.Smart_Editor_Check_Box.Text ("Editor Inteligente");
          box.IDOK.Text ("Aceptar");
          box.IDCANCEL.Text ("Cancelar");
        when English =>
          box.Text ("General Options");
          box.Group_Backup.Text ("Backup");
          box.Backup_none_button.Text ("None");
          box.Backup_bak_button.Text ("Simple (.bak)");
          box.Group_color_theme.Text ("Color theme");
          box.Group_Language.Text ("Language");
          box.Auto_Insert_Check_Box.Text ("Auto-insert for () and """"");
          box.Smart_Editor_Check_Box.Text ("Smart Editor");
          box.IDOK.Text ("OK");
          box.IDCANCEL.Text ("Cancel");
      end case;
    end Refresh_Dialog_Labels;

    procedure Update_Child_Documents_Language (New_Lang : UI_Language_Type) is
      procedure Process_Child (Child_Win : GWindows.Base.Pointer_To_Base_Window_Class) is
        use type GWindows.Base.Pointer_To_Base_Window_Class;
        use type GWindows.Windows.MDI.Pointer_To_MDI_Child_Window_Class;
        use LEA_GWin.MDI_Child;
      begin
        if Child_Win /= null and then Child_Win.all in MDI_Child_Type'Class then
          declare
            cw               : MDI_Child_Type renames MDI_Child_Type (Child_Win.all);
            tab_bar          : LEA_GWin.Tabs.LEA_Tab_Bar_Type renames cw.mdi_root.tab_bar;
            Current_Name     : constant GString := GU2G (cw.ID.short_name);
            Spanish_Untitled : constant GString := "Sin t" & GWindows.GCharacter'Val (16#ED#) & "tulo";
            New_Default_Name : constant GString :=
              (if New_Lang = Spanish then Spanish_Untitled else "Untitled");
          begin
            if Ada.Strings.Wide_Unbounded.Length (cw.ID.file_name) = 0 then
              if Current_Name = "Untitled" or else Current_Name = Spanish_Untitled then
                cw.ID.short_name := G2GU (New_Default_Name);
                cw.Text ((if cw.editor.modified then "* " else "") & New_Default_Name);

                for i in 0 .. tab_bar.Tab_Count - 1 loop
                  if tab_bar.info (i).Window = cw'Unrestricted_Access then
                    tab_bar.info (i).ID := cw.ID;
                    tab_bar.Text (i, (if cw.editor.modified then "* " else "") & New_Default_Name);
                    exit;
                  end if;
                end loop;
              end if;
            end if;

            LEA_GWin.Language.Apply_Language_Child (cw.menu);
            cw.Update_Information (toolbar_and_menu);
          end;
        end if;
      end Process_Child;
    begin
      LEA_GWin.MDI_Main.MDI_Client_Window (main).Enumerate_Children (Process_Child'Unrestricted_Access);
    end Update_Child_Documents_Language;

    procedure Apply_Theme_Live (Theme : Color_Theme_Type) is
      procedure Update_Child_Theme (Child_Win : GWindows.Base.Pointer_To_Base_Window_Class) is
        use type GWindows.Base.Pointer_To_Base_Window_Class;
        use LEA_GWin.MDI_Child;
      begin
        if Child_Win /= null and then Child_Win.all in MDI_Child_Type'Class then
          MDI_Child_Type (Child_Win.all).Apply_Options;
        end if;
      end Update_Child_Theme;
    begin
      Select_Theme (Theme);
      options.color_theme   := Theme;
      candidate.color_theme := Theme;

      main.Background_Color (Color_Convert (Theme_Color (tab_background_selected)));
      LEA_GWin.Toolbars.Update_Theme (main.Tool_Bar);
      LEA_GWin.Tabs.Update_Theme (main.tab_bar);
      main.Project_Panel.Apply_Options;
      main.Message_Panel.Apply_Options;
      main.Message_Panel.Message_List.Redraw_Icons;

      LEA_GWin.MDI_Main.MDI_Client_Window (main).Enumerate_Children
        (Update_Child_Theme'Unrestricted_Access);

      main.Redraw;
    end Apply_Theme_Live;

    procedure On_Language_Select (Window : in out GWindows.Base.Base_Window_Type'Class) is
      pragma Unreferenced (Window);
      Idx      : constant Natural := box.Language_list_box.Current;
      New_Lang : UI_Language_Type;
    begin
      if Idx = 0 then
        return;
      end if;

      New_Lang := (if Idx = 1 then English else Spanish);

      if options.ui_language /= New_Lang then
        options.ui_language   := New_Lang;
        candidate.ui_language := New_Lang;

        Refresh_Dialog_Labels (New_Lang);

        LEA_GWin.Language.Apply_Language (main.Menu, main);
        Update_Child_Documents_Language (New_Lang);
        main.Update_Common_Menus;
        main.Update_Title;

        --  The "no folder open" message of the project panel must follow
        --  the selected language
        LEA_GWin.Project_Tree.Refresh_Empty_State
          (main.Project_Panel.Project_Tree);
      end if;
    end On_Language_Select;

    procedure On_Theme_Select (Window : in out GWindows.Base.Base_Window_Type'Class) is
      pragma Unreferenced (Window);
      New_Theme : constant Color_Theme_Type :=
        Nice_Value (box.Color_theme_list_box.Text);
    begin
      if options.color_theme /= New_Theme then
        Apply_Theme_Live (New_Theme);
      end if;
    end On_Theme_Select;

    procedure Set_Data is
      use GWin_Util;
    begin
      box.Indentation_edit_box.Text    (candidate.indentation'Wide_Image);
      box.Tab_width_edit_box.Text      (candidate.tab_width'Wide_Image);
      box.Right_margin_edit_box.Text   (candidate.right_margin'Wide_Image);
      box.Auto_Insert_Check_Box.State  (boolean_to_state (candidate.auto_insert));
      box.Smart_Editor_Check_Box.State (boolean_to_state (candidate.smart_editor));
      box.Ada_file_extension_edit_box.Text (GU2G (candidate.ada_files_filter));

      box.Backup_none_button.State (boolean_to_state (candidate.backup = none));
      box.Backup_bak_button.State  (boolean_to_state (candidate.backup = bak));

      for t in Color_Theme_Type loop
        box.Color_theme_list_box.Add (Nice_Image (t));
      end loop;
      box.Color_theme_list_box.Text (Nice_Image (candidate.color_theme));
      box.Color_theme_list_box.On_Selection_Change_Handler (On_Theme_Select'Unrestricted_Access);

      box.Language_list_box.Clear;
      box.Language_list_box.Add ("English");
      box.Language_list_box.Add ("Espa" & GWindows.GCharacter'Val (16#F1#) & "ol");

      case candidate.ui_language is
        when English => box.Language_list_box.Current (1);
        when Spanish => box.Language_list_box.Current (2);
      end case;

      Refresh_Dialog_Labels (candidate.ui_language);
      box.Language_list_box.On_Selection_Change_Handler (On_Language_Select'Unrestricted_Access);
    end Set_Data;

    procedure Get_Data (Window : in out GWindows.Base.Base_Window_Type'Class) is
      use GWindows.Buttons, GWindows.Message_Boxes;
      Idx : constant Natural := box.Language_list_box.Current;
    begin
      candidate.indentation      := Integer'Wide_Value (box.Indentation_edit_box.Text);
      candidate.tab_width        := Integer'Wide_Value (box.Tab_width_edit_box.Text);
      candidate.right_margin     := Integer'Wide_Value (box.Right_margin_edit_box.Text);
      candidate.auto_insert      := box.Auto_Insert_Check_Box.State  = Checked;
      candidate.smart_editor     := box.Smart_Editor_Check_Box.State = Checked;
      candidate.ada_files_filter := G2GU (box.Ada_file_extension_edit_box.Text);
      if box.Backup_none_button.State = Checked then
        candidate.backup := none;
      elsif box.Backup_bak_button.State = Checked then
        candidate.backup := bak;
      end if;
      candidate.color_theme := Nice_Value (box.Color_theme_list_box.Text);

      if Idx in 1 .. 2 then
        candidate.ui_language := (if Idx = 1 then English else Spanish);
      end if;
    exception
      when others =>
        Message_Box
          (Window, "Invalid data", "Incomplete reading of your changes", OK_Box, Error_Icon);
    end Get_Data;

  begin
    box.Create_Full_Dialog (main);
    Set_Data;
    box.Center (main);
    box.Small_Icon ("Options_Icon");
    On_Destroy_Handler (box, Get_Data'Unrestricted_Access);

    case GWindows.Application.Show_Dialog (box, main) is
      when GWindows.Constants.IDOK =>
        --  Solo aplicamos Apply_Main_Options si cambiaron parámetros del editor/archivos.
        --  Si solo cambiaron tema o idioma, ya se aplicaron en caliente.
        if options.indentation /= candidate.indentation
          or else options.tab_width /= candidate.tab_width
          or else options.right_margin /= candidate.right_margin
          or else options.auto_insert /= candidate.auto_insert
          or else options.smart_editor /= candidate.smart_editor
          or else options.ada_files_filter /= candidate.ada_files_filter
          or else options.backup /= candidate.backup
        then
          options := candidate;
          Apply_Main_Options (main);
        else
          options := candidate;
        end if;

      when others =>
        --  Restaurar estado original si se cancela tras cambios en caliente
        if options.ui_language /= initial_lang then
          options.ui_language := initial_lang;
          LEA_GWin.Language.Apply_Language (main.Menu, main);
          Update_Child_Documents_Language (initial_lang);
          main.Update_Common_Menus;
          main.Update_Title;
          LEA_GWin.Project_Tree.Refresh_Empty_State
            (main.Project_Panel.Project_Tree);
        end if;

        if options.color_theme /= initial_theme then
          Apply_Theme_Live (initial_theme);
        end if;
    end case;
  end On_General_Options;

  procedure On_HAC_Options (main : in out LEA_GWin.MDI_Main.MDI_Main_Type) is
    use LEA_Resource_GUI, LEA_Common, LEA_Common.Color_Themes, LEA_Common.User_options;

    box       : HAC_Option_Box_Type;
    candidate : Option_Pack_Type := options;

    procedure Set_Data is
      use GWin_Util, HAC_Sys.Defs;
    begin
      box.Remarks_Level_1_Button.State (boolean_to_state (candidate.level_for_remarks = 1));
      box.Remarks_Level_2_Button.State (boolean_to_state (candidate.level_for_remarks = 2));
    end Set_Data;

    procedure Get_Data (Window : in out GWindows.Base.Base_Window_Type'Class) is
      use GWindows.Buttons, GWindows.Message_Boxes;
    begin
      if box.Remarks_Level_1_Button.State = Checked then
        candidate.level_for_remarks := 1;
      elsif box.Remarks_Level_2_Button.State = Checked then
        candidate.level_for_remarks := 2;
      end if;
    exception
      when others =>
        Message_Box
          (Window, "Invalid data", "Incomplete reading of your changes", OK_Box, Error_Icon);
    end Get_Data;

    has_changes : Boolean;

  begin
    box.Create_Full_Dialog (main);
    Set_Data;
    box.Center (main);
    box.Small_Icon ("Options_Icon");
    On_Destroy_Handler (box, Get_Data'Unrestricted_Access);

    case GWindows.Application.Show_Dialog (box, main) is
      when GWindows.Constants.IDOK =>
        has_changes := options /= candidate;
        if has_changes then
          options := candidate;
          Apply_Main_Options (main);
        end if;
      when others =>
        null;
    end case;
  end On_HAC_Options;

  procedure Apply_Main_Options (main : in out LEA_GWin.MDI_Main.MDI_Main_Type) is
    procedure Apply_Changes_to_Child (Window : GWindows.Base.Pointer_To_Base_Window_Class) is
      use LEA_GWin.MDI_Child;
    begin
      if Window.all in MDI_Child_Type'Class then
        MDI_Child_Type (Window.all).Apply_Options;
      end if;
    end Apply_Changes_to_Child;

    use LEA_GWin.MDI_Main, LEA_Common.Color_Themes;
  begin
    Select_Theme (options.color_theme);
    main.text_files_filters (main.text_files_filters'First).Filter := options.ada_files_filter;
    main.Project_Panel.Apply_Options;
    main.Message_Panel.Apply_Options;
    LEA_GWin.Toolbars.Update_Theme (main.Tool_Bar);
    LEA_GWin.Tabs.Update_Theme (main.tab_bar);
    MDI_Client_Window (main).Enumerate_Children (Apply_Changes_to_Child'Unrestricted_Access);
  end Apply_Main_Options;

end LEA_GWin.Options;