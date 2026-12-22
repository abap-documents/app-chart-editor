CLASS ltcl_app DEFINITION DEFERRED.
CLASS z2ui5_cl_chart_editor DEFINITION LOCAL FRIENDS ltcl_app.

CLASS ltcl_app DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS example FOR TESTING.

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

ENDCLASS.
