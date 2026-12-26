CLASS ltcl_app DEFINITION DEFERRED.
CLASS z2ui5_cl_chart_editor DEFINITION LOCAL FRIENDS ltcl_app.

CLASS ltcl_app DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS example FOR TESTING.
    METHODS upload_with_bom FOR TESTING.

ENDCLASS.

CLASS ltcl_app IMPLEMENTATION.
  METHOD example.
    DATA app TYPE REF TO z2ui5_cl_chart_editor.
    CREATE OBJECT app TYPE z2ui5_cl_chart_editor.
    app->example( ).
    app->mv_type = `Success`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_not_initial( app->mv_status ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_svg exp = `*<svg*` ).
    app->mv_kind = `DONUT`.
    app->mv_title = `O'Brien`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_code exp = `*O''Brien*` ).
  ENDMETHOD.

  METHOD upload_with_bom.
    " EF BB BF in front of two rows with CRLF: a CSV file as Excel and Notepad save it as UTF-8
    DATA app TYPE REF TO z2ui5_cl_chart_editor.
    CREATE OBJECT app TYPE z2ui5_cl_chart_editor.
    app->mv_upload = `data:text/csv;base64,77u/MjAyNzAxMDE7MTA7MS41DQoyMDI3MDEwMjsxMjsxLjYNCg==`.
    DATA rows TYPE string.
    rows = app->uploaded_text( ).
    cl_abap_unit_assert=>assert_equals( act = substring( val = rows len = 8 ) exp = `20270101` ).
    app->mv_kind = `TREND`.
    app->mv_rows = rows.
    app->mv_type = `Success`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_status exp = `2 dates / dual axis` ).
    " without the mark the text is taken as it is
    app->mv_upload = `data:text/csv;base64,MjAyNzAxMDE7MTA7MS41DQoyMDI3MDEwMjsxMjsxLjYNCg==`.
    cl_abap_unit_assert=>assert_equals( act = app->uploaded_text( ) exp = rows ).
  ENDMETHOD.

ENDCLASS.
