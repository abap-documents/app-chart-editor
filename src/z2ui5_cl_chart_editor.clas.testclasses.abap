CLASS ltcl_app DEFINITION DEFERRED.
CLASS z2ui5_cl_chart_editor DEFINITION LOCAL FRIENDS ltcl_app.

CLASS ltcl_app DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS example FOR TESTING.
    METHODS upload_with_bom FOR TESTING.
    METHODS blank_rows FOR TESTING.
    METHODS too_many_points FOR TESTING.
    METHODS missing_second_value FOR TESTING.
    METHODS chart_as_pdf FOR TESTING.
    METHODS upload_from_windows FOR TESTING.
    METHODS upload_no_text FOR TESTING.
    METHODS wrong_number FOR TESTING.
    METHODS small_values FOR TESTING.
    METHODS long_label_as_abap FOR TESTING.
    METHODS assert_number_refused
      IMPORTING kind TYPE string
                rows TYPE string.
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
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_code exp = `*title = ``O'Brien``*` ).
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

  METHOD blank_rows.
    DATA app TYPE REF TO z2ui5_cl_chart_editor.
    CREATE OBJECT app TYPE z2ui5_cl_chart_editor.
    app->example( ).
    app->mv_rows = |Q1;1;2\r\n\r\nQ2;3;4\r\n\r\n|.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_status exp = `2 categories / 2 series` ).
    app->mv_kind = `TREND`.
    app->mv_rows = |20270101;10;1.5\r\n\r\n20270102;12;\r\n\r\n|.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_status exp = `2 dates / dual axis` ).
  ENDMETHOD.

  METHOD too_many_points.
    DATA app TYPE REF TO z2ui5_cl_chart_editor.
    CREATE OBJECT app TYPE z2ui5_cl_chart_editor.
    app->example( ).
    app->mv_kind = `TREND`.
    DATA temp1 TYPE d.
    temp1 = `20270101`.
    DATA day LIKE temp1.
    day = temp1.
    CLEAR app->mv_rows.
    DO 501 TIMES.
      app->mv_rows = |{ app->mv_rows }{ day DATE = RAW };1;1\n|.
      day = day + 1.
    ENDDO.
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_equals( act = error->get_text( ) exp = `Enter up to 500 points.` ).
    ENDTRY.
  ENDMETHOD.

  METHOD missing_second_value.
    DATA app TYPE REF TO z2ui5_cl_chart_editor.
    CREATE OBJECT app TYPE z2ui5_cl_chart_editor.
    app->example( ).
    app->mv_rows = `Q1;1200`.
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*Q1;1200` ).
    ENDTRY.
    app->mv_kind = `PIE`.
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_status exp = `1 categories / 1 series` ).
  ENDMETHOD.

  METHOD chart_as_pdf.
    DATA app TYPE REF TO z2ui5_cl_chart_editor.
    CREATE OBJECT app TYPE z2ui5_cl_chart_editor.
    app->example( ).
    app->refresh( ).
    DATA temp2 TYPE string.
    temp2 = app->pdf( ).
    DATA start LIKE temp2.
    start = temp2.
    " %PDF
    cl_abap_unit_assert=>assert_equals( act = substring( val = start len = 8 ) exp = `25504446` ).
  ENDMETHOD.

  METHOD upload_from_windows.
    " Excel saves "CSV" in the code page of Windows: no UTF-8 as soon as it holds an umlaut or a euro sign.
    DATA app TYPE REF TO z2ui5_cl_chart_editor.
    CREATE OBJECT app TYPE z2ui5_cl_chart_editor.
    app->example( ).
    app->mv_upload = `data:text/csv;base64,TfxuY2hlbjsxMDsyMA0KS/ZsbiCWIIA7NTs2DQo=`.
    app->mv_rows = app->uploaded_text( ).
    DATA temp3 TYPE xstring.
    temp3 = `4DC3BC6E6368656E3B31303B32300D0A4BC3B66C6E20E2809320E282AC3B353B360D0A`.
    cl_abap_unit_assert=>assert_equals( act = app->mv_rows
                                        exp = z2ui5_cl_utk_util_context=>conv_get_string_by_xstring(
                                            temp3 ) ).
    app->refresh( ).
    cl_abap_unit_assert=>assert_equals( act = app->mv_status exp = `2 categories / 2 series` ).
  ENDMETHOD.

  METHOD upload_no_text.
    " UTF-16 ("Unicode text") or no text at all: the message says what to do.
    DATA app TYPE REF TO z2ui5_cl_chart_editor.
    CREATE OBJECT app TYPE z2ui5_cl_chart_editor.
    app->mv_upload = `data:text/csv;base64,//5RADEAOwAxADsAMgA=`.
    TRY.
        cl_abap_unit_assert=>fail( app->uploaded_text( ) ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*Save*as CSV UTF-8*` ).
    ENDTRY.
  ENDMETHOD.

  METHOD assert_number_refused.
    DATA app TYPE REF TO z2ui5_cl_chart_editor.
    CREATE OBJECT app TYPE z2ui5_cl_chart_editor.
    app->example( ).
    app->mv_kind = kind.
    app->mv_rows = rows.
    TRY.
        app->refresh( ).
        cl_abap_unit_assert=>fail( rows ).
        DATA error TYPE REF TO z2ui5_cx_utk_util_error.
      CATCH z2ui5_cx_utk_util_error INTO error.
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = `*numbers like 1200.50*` ).
        cl_abap_unit_assert=>assert_char_cp( act = error->get_text( ) exp = |*{ rows }*| ).
    ENDTRY.
  ENDMETHOD.

  METHOD wrong_number.
    " The message names the row and how a number is written.
    assert_number_refused( kind = `BAR` rows = `Q1;1.200,50;1100` ).
    assert_number_refused( kind = `BAR` rows = `Region;Revenue;Plan` ).
    assert_number_refused( kind = `BAR` rows = `Q1;1;99999999999999999999999999999999` ).
    assert_number_refused( kind = `TREND` rows = `20270101;1,5;2` ).
  ENDMETHOD.

  METHOD small_values.
    " Values below a hundredth are drawn as they are, not rounded to 0.
    DATA app TYPE REF TO z2ui5_cl_chart_editor.
    CREATE OBJECT app TYPE z2ui5_cl_chart_editor.
    app->example( ).
    CLEAR app->mv_second.
    app->mv_rows = |A;0.001\nB;0.004|.
    app->refresh( ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_svg exp = `*0.004*` ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_code exp = `*'0.004'*` ).
  ENDMETHOD.

  METHOD long_label_as_abap.
    " Labels of any length and with any character draw a chart and stand in the generated ABAP.
    DATA app TYPE REF TO z2ui5_cl_chart_editor.
    CREATE OBJECT app TYPE z2ui5_cl_chart_editor.
    app->example( ).
    app->mv_title = |A `quoted` \{ title \} \| \\ { repeat( val = `x` occ = 300 ) }'|.
    app->mv_rows = |{ repeat( val = `c` occ = 120 ) };1;2|.
    app->refresh( ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_code exp = |*title = `A ``quoted`` \{ title \} \| \\ xxx*| ).
    cl_abap_unit_assert=>assert_char_cp( act = app->mv_code exp = |*xxx'`*| ).
    TYPES temp1 TYPE STANDARD TABLE OF string WITH DEFAULT KEY.
DATA lines TYPE temp1.
    SPLIT app->mv_code AT |\n| INTO TABLE lines.
    FIELD-SYMBOLS <line> LIKE LINE OF lines.
    LOOP AT lines ASSIGNING <line>.
      DATA temp2 TYPE xsdboolean.
      temp2 = boolc( strlen( <line> ) <= 255 ).
      cl_abap_unit_assert=>assert_true( act = temp2 msg = <line> ).
    ENDLOOP.
    app->mv_kind = `TREND`.
    app->mv_first = repeat( val = `f` occ = 200 ).
    app->mv_rows = |20270101;1;2\n20270102;3;4|.
    app->refresh( ).
    SPLIT app->mv_code AT |\n| INTO TABLE lines.
    LOOP AT lines ASSIGNING <line>.
      DATA temp3 TYPE xsdboolean.
      temp3 = boolc( strlen( <line> ) <= 255 ).
      cl_abap_unit_assert=>assert_true( act = temp3 msg = <line> ).
    ENDLOOP.
  ENDMETHOD.
ENDCLASS.
