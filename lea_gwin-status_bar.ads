with GWindows.Base;
with LEA_Common.User_options;

package LEA_GWin.Status_Bar is

  package Status_Bar_Parts is
    --  Valores que definen la coordenada X derecha de cada segmento
    general_info      : constant := 130;
    length_and_lines  : constant := 170 + general_info;
    line_and_col      : constant := 130 + length_and_lines;
    selection         : constant := 115 + line_and_col;
    eol_indicator     : constant := 130 + selection;
    ansi_unicode      : constant := 120 + eol_indicator;
    ins_ovr           : constant :=  40 + ansi_unicode;
  end Status_Bar_Parts;

  --  Inicializa los anchos y texto por defecto de las partes
  procedure Initialize_Parts
    (Window : in out GWindows.Base.Base_Window_Type'Class);

  --  Actualiza y colorea las 7 partes según el estado del editor
  procedure Refresh_Status_Bar
    (Window       : in out GWindows.Base.Base_Window_Type'Class;
     Is_First_Run : in     Boolean := False);

end LEA_GWin.Status_Bar;