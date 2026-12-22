" Body of a method with IMPORTING workbook TYPE xstring
" RETURNING VALUE(svg) TYPE string RAISING zcx_excel.
" Requires abap2xlsx and abap-chart v0.6.0. Trusted workbooks only.
IF xstrlen( workbook ) > 2000000.
  RETURN.
ENDIF.
DATA reader TYPE REF TO zif_excel_reader.
reader = NEW zcl_excel_reader_2007( ).
DATA(sheet) = reader->load( workbook )->get_active_worksheet( ).
DATA steps TYPE zabapdoc_cl_adoc_chart=>ty_steps.
DO 101 TIMES.
  DATA(idx) = sy-index.
  sheet->get_cell( EXPORTING ip_column = 'A' ip_row = idx
    IMPORTING ep_value = DATA(label) ep_rc = DATA(rc) ep_formula = DATA(formula) ).
  IF rc <> 0 OR label IS INITIAL.
    EXIT.
  ENDIF.
  IF idx > 100 OR formula IS NOT INITIAL.
    RETURN.
  ENDIF.
  sheet->get_cell( EXPORTING ip_column = 'B' ip_row = idx
    IMPORTING ep_value = DATA(amount) ep_rc = rc ep_formula = formula ).
  IF rc <> 0 OR formula IS NOT INITIAL OR amount IS INITIAL.
    RETURN.
  ENDIF.
  TRY.
      INSERT VALUE #( label = label amount = CONV #( amount ) ) INTO TABLE steps.
    CATCH cx_sy_conversion_error.
      RETURN.
  ENDTRY.
ENDDO.
svg = zabapdoc_cl_adoc_chart=>compact( steps = steps kind = `WATERFALL` ).
