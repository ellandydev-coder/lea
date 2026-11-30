with GWindows.Common_Controls;
with GWindows.Scintilla;
with LEA_Common.Color_Themes;
with LEA_Common.Syntax;
with LEA_Common.User_options;
with LEA_GWin.MDI_Child;

with Ada.Strings.Wide_Unbounded;

package body LEA_GWin.Status_Bar is

  use GWindows.Scintilla;
  use LEA_Common;
  use LEA_Common.Color_Themes;
  use LEA_Common.User_options;
  use Ada.Strings.Wide_Unbounded;

  I_Acute : constant GWindows.GCharacter := GWindows.GCharacter'Val (16#ED#);

  procedure Initialize_Parts
    (Window : in out GWindows.Base.Base_Window_Type'Class)
  is
    Child : LEA_GWin.MDI_Child.MDI_Child_Type renames
      LEA_GWin.MDI_Child.MDI_Child_Type (Window);
  begin
    Child.Status_Bar.Parts
      ((0 => Status_Bar_Parts.general_info,
        1 => Status_Bar_Parts.length_and_lines,
        2 => Status_Bar_Parts.line_and_col,
        3 => Status_Bar_Parts.selection,
        4 => Status_Bar_Parts.eol_indicator,
        5 => Status_Bar_Parts.ansi_unicode,
        6 => Status_Bar_Parts.ins_ovr));
  end Initialize_Parts;

  procedure Refresh_Status_Bar
    (Window       : in out GWindows.Base.Base_Window_Type'Class;
     Is_First_Run : in     Boolean := False)
  is
    use GWindows.Common_Controls;
    Child : LEA_GWin.MDI_Child.MDI_Child_Type renames
      LEA_GWin.MDI_Child.MDI_Child_Type (Window);
    pos, sel_a, sel_z : Scintilla.Position;
    Is_Spanish : constant Boolean :=
      LEA_Common.User_options.options.ui_language = Spanish;
  begin
    --  Parte 0: Tipo de documento / Estado de archivo
    Child.Status_Bar.Part_Colors
      (Part             => 0,
       Background_Color => Color_Convert (Theme_Color (status_bar_background)),
       Text_Color       => Color_Convert (Theme_Color (status_bar_foreground)));

    if Length (Child.ID.file_name) = 0 then
      Child.Status_Bar.Text
        ((if Is_Spanish then "Sin archivo" else "No file"), 0, How => Owner_Drawn);
    else
      case Child.editor.document_kind is
        when editable_text =>
          Child.Status_Bar.Text
            (LEA_Common.Syntax.File_type_image (Child.editor.syntax_kind),
             0, How => Owner_Drawn);
        when help_main =>
          Child.Status_Bar.Text
            ((if Is_Spanish then "Ayuda" else "Help"), 0, How => Owner_Drawn);
      end case;
    end if;

    --  Parte 1: Longitud y Cantidad de Líneas
    Child.Status_Bar.Part_Colors
      (Part             => 1,
       Background_Color => Color_Convert (Theme_Color (status_bar_background)),
       Text_Color       => Color_Convert (Theme_Color (status_bar_foreground)));
    Child.Status_Bar.Text
      ((if Is_Spanish
        then "Longitud:" & Child.editor.Get_Length'Wide_Image &
             "     L" & I_Acute & "neas:" & Child.editor.Get_Line_Count'Wide_Image
        else "Length:" & Child.editor.Get_Length'Wide_Image &
             "     Lines:" & Child.editor.Get_Line_Count'Wide_Image),
       1, How => Owner_Drawn);

    --  Parte 2: Línea y Columna Actual
    Child.Status_Bar.Part_Colors
      (Part             => 2,
       Background_Color => Color_Convert (Theme_Color (status_bar_background)),
       Text_Color       => Color_Convert (Theme_Color (status_bar_foreground)));
    pos   := Child.editor.Get_Current_Pos;
    sel_a := Child.editor.Get_Selection_Start;
    sel_z := Child.editor.Get_Selection_End;

    Child.Status_Bar.Text
      ((if Is_Spanish
        then "L" & I_Acute & "nea:" &
             Integer'Wide_Image (1 + Child.editor.Line_From_Position (pos)) &
             " Col:" & Integer'Wide_Image (1 + Child.editor.Get_Column (pos))
        else "Line:" &
             Integer'Wide_Image (1 + Child.editor.Line_From_Position (pos)) &
             " Col:" & Integer'Wide_Image (1 + Child.editor.Get_Column (pos))),
       2, How => Owner_Drawn);

    --  Parte 3: Selección y Líneas Seleccionadas
    Child.Status_Bar.Part_Colors
      (Part             => 3,
       Background_Color => Color_Convert (Theme_Color (status_bar_background)),
       Text_Color       => Color_Convert (Theme_Color (status_bar_foreground)));
    Child.Status_Bar.Text
      ((if Is_Spanish
        then "Sel:" & Scintilla.Position'Wide_Image (sel_z - sel_a) &
             " (l" & I_Acute & "n:" &
             Integer'Wide_Image
               (1 + Child.editor.Line_From_Position (sel_z) -
                Child.editor.Line_From_Position (sel_a)) & ')'
        else "Sel:" & Scintilla.Position'Wide_Image (sel_z - sel_a) &
             " (ln:" &
             Integer'Wide_Image
               (1 + Child.editor.Line_From_Position (sel_z) -
                Child.editor.Line_From_Position (sel_a)) & ')'),
       3, How => Owner_Drawn);

    --  Parte 4: Modo EOL
    Child.Status_Bar.Part_Colors
      (Part             => 4,
       Background_Color => Color_Convert (Theme_Color (status_bar_background)),
       Text_Color       => Color_Convert (Theme_Color (status_bar_foreground)));
    case Child.editor.Get_EOL_Mode is
      when SC_EOL_CR   => Child.Status_Bar.Text ("EOL: Mac (CR)", 4, How => Owner_Drawn);
      when SC_EOL_CRLF => Child.Status_Bar.Text ("EOL: Windows (CRLF)", 4, How => Owner_Drawn);
      when SC_EOL_LF   => Child.Status_Bar.Text ("EOL: Unix (LF)", 4, How => Owner_Drawn);
      when others      => null;
    end case;

    --  Parte 5: ANSI / Unicode (UTF-8)
    Child.Status_Bar.Part_Colors
      (Part             => 5,
       Background_Color => Color_Convert (Theme_Color (status_bar_background)),
       Text_Color       => Color_Convert (Theme_Color (status_bar_foreground)));
    if Child.editor.Get_Code_Page = SC_CP_UTF8 then
      Child.Status_Bar.Text ("Unicode (UTF-8)", 5, How => Owner_Drawn);
    else
      Child.Status_Bar.Text ("ANSI", 5, How => Owner_Drawn);
    end if;

    --  Parte 6: INS vs OVR (INS / SOB en español)
    if Child.editor.Get_Overtype then
      Child.Status_Bar.Part_Colors
        (Part             => 6,
         Background_Color => Color_Convert (Theme_Color (status_bar_background)),
         Text_Color       => Color_Convert (Theme_Color (status_bar_foreground_highlighted)));
      Child.Status_Bar.Text ((if Is_Spanish then "SOB" else "OVR"), 6, How => Owner_Drawn);
    else
      Child.Status_Bar.Part_Colors
        (Part             => 6,
         Background_Color => Color_Convert (Theme_Color (status_bar_background)),
         Text_Color       => Color_Convert (Theme_Color (status_bar_foreground)));
      Child.Status_Bar.Text ("INS", 6, How => Owner_Drawn);
    end if;

    --  Fondo global en primera inicialización
    if Is_First_Run then
      Child.Status_Bar.Background_Color
        (Color_Convert (Theme_Color (status_bar_background)), Update_Now => True);
    end if;
  end Refresh_Status_Bar;

end LEA_GWin.Status_Bar;