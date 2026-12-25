CLASS z2ui5_cl_chart_editor DEFINITION PUBLIC FINAL CREATE PUBLIC.
  PUBLIC SECTION.
    INTERFACES z2ui5_if_app.
    DATA mv_status TYPE string.
    DATA mv_type TYPE string.
    DATA mv_kind TYPE string.
    DATA mv_title TYPE string.
    DATA mv_first TYPE string.
    DATA mv_second TYPE string.
    DATA mv_color TYPE string.
    DATA mv_rows TYPE string.
    DATA mv_image TYPE string.
    DATA mv_code TYPE string.
    DATA mv_preview TYPE string.
    DATA mv_stack TYPE abap_bool.
    DATA mv_upload TYPE string.
    DATA mv_filename TYPE string.

  PROTECTED SECTION.
    DATA client TYPE REF TO z2ui5_if_client.
    DATA mv_svg TYPE string.
    METHODS example.
    METHODS excel RETURNING VALUE(result) TYPE string.
    METHODS refresh.
    METHODS view_display.
    METHODS download IMPORTING content TYPE xstring mime TYPE string filename TYPE string.
    METHODS quote IMPORTING val TYPE string RETURNING VALUE(result) TYPE string.
    METHODS uploaded_text RETURNING VALUE(result) TYPE string.
ENDCLASS.

CLASS z2ui5_cl_chart_editor IMPLEMENTATION.
  METHOD z2ui5_if_app~main.
    me->client = client.
    DATA(event) = client->get_event( ).
    TRY.
        IF client->check_on_init( ) OR event = `EXAMPLE`.
          example( ).
        ENDIF.
        IF event = `TREND`.
          mv_kind = `TREND`.
          mv_title = `Daily performance`.
          mv_first = `Volume`.
          mv_second = `Rate (%)`.
          mv_rows = |20260501;20;72\n20260502;40;\n20260504;;80\n20260505;35;76|.
        ELSEIF event = `PALETTE`.
          mv_color = COND #( WHEN mv_color = `#00796B` THEN `#6741A5` ELSE `#00796B` ).
        ENDIF.
        IF event = `UPLOAD`.
          IF strlen( mv_upload ) > 14000000.
            RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Choose a file smaller than 10 MB.`.
          ENDIF.
          mv_rows = uploaded_text( ).
        ENDIF.
        mv_type = `Success`.
        " Downloads always use the current input, even without a prior preview.
        refresh( ).
        CLEAR mv_preview.
        IF mv_type <> `Error`.
          IF event = `XLSX`.
            download( content = z2ui5_cl_utk_util_context=>conv_get_xstring_by_string( excel( ) ) mime = `text/plain` filename = `workbook.abap` ).
          ENDIF.
          IF event = `PDF` OR event = `SHOWPDF`.
            DATA(pdf) = zabapdoc_cl_adoc_pdf=>create( unit = `mm` ).
            zabapdoc_cl_adoc_pdf_svg=>create( mv_svg )->draw( pdf = pdf page = pdf->add_page( ) x = 20 y = 20 w = 170 ).
            DATA(bytes) = pdf->render( ).
            IF event = `PDF`.
              download( content = bytes mime = `application/pdf` filename = `chart.pdf` ).
            ELSE.
              mv_preview = `<iframe title="Chart PDF" style="width:100%;height:34rem;border:0" src="data:application/pdf;base64,`
                        && z2ui5_cl_utk_util_context=>conv_encode_x_base64( bytes ) && `"></iframe>`.
            ENDIF.
          ENDIF.
          IF event = `SVG`.
            download( content = z2ui5_cl_utk_util_context=>conv_get_xstring_by_string( mv_svg )
                      mime = `text/plain` filename = `chart.svg.txt` ).
          ENDIF.
          IF event = `CODE`.
            download( content = z2ui5_cl_utk_util_context=>conv_get_xstring_by_string( mv_code )
                      mime = `text/plain` filename = `chart.abap` ).
          ENDIF.
        ENDIF.
      CATCH cx_root INTO DATA(error).
        mv_type = `Error`.
        mv_status = error->get_text( ).
        CLEAR: mv_image, mv_svg, mv_code, mv_preview.
    ENDTRY.
    CLEAR: mv_upload, mv_filename.
    view_display( ).
  ENDMETHOD.

  METHOD example.
    mv_kind = `BAR`.
    mv_title = `Quarterly revenue (EUR)`.
    mv_first = `Actual`.
    mv_second = `Plan`.
    mv_color = `#00796B`.
    CLEAR mv_stack.
    mv_rows = |Q1;1200;1100\nQ2;1450;1300\nQ3;1320;1460\nQ4;1880;1670|.
  ENDMETHOD.

  METHOD refresh.
    TYPES: BEGIN OF ty_point,
             category TYPE string,
             actual TYPE p LENGTH 12 DECIMALS 2,
             plan TYPE p LENGTH 12 DECIMALS 2,
           END OF ty_point.
    DATA points TYPE STANDARD TABLE OF ty_point WITH EMPTY KEY.
    DATA rows TYPE string_table.
    DATA cols TYPE string_table.
    DATA config TYPE zabapdoc_cl_adoc_chart=>ty_s_config.
    DATA source TYPE string_table.
    SPLIT mv_rows AT |\n| INTO TABLE rows.
    IF lines( rows ) > 501.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Enter up to 500 points.`.
    ENDIF.
    IF mv_kind = `TREND`.
      DATA(trend) = VALUE zabapdoc_cl_adoc_chart_trend=>ty_t_points( ).
      INSERT `DATA points TYPE zabapdoc_cl_adoc_chart_trend=>ty_t_points.` INTO TABLE source.
      LOOP AT rows INTO DATA(line) WHERE table_line IS NOT INITIAL.
        line = replace( val = line sub = |\r| with = `` occ = 0 ).
        SPLIT line AT `;` INTO TABLE cols.
        IF lines( cols ) = 2 AND line CP `*;`.
          APPEND INITIAL LINE TO cols.
        ENDIF.
        IF lines( cols ) <> 3 OR strlen( cols[ 1 ] ) <> 8 OR cols[ 1 ] CN `0123456789`.
          RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Use YYYYMMDD;volume;rate and leave missing measurements blank.`.
        ENDIF.
        DATA(entry) = VALUE zabapdoc_cl_adoc_chart_trend=>ty_s_point( day = cols[ 1 ]
          volume_gap = xsdbool( cols[ 2 ] IS INITIAL ) rate_gap = xsdbool( cols[ 3 ] IS INITIAL ) ).
        IF entry-volume_gap = abap_false.
          entry-volume = cols[ 2 ].
        ENDIF.
        IF entry-rate_gap = abap_false.
          entry-rate = cols[ 3 ].
        ENDIF.
        INSERT entry INTO TABLE trend.
        INSERT |INSERT VALUE #( day = '{ entry-day DATE = RAW }' volume = '{ quote( cols[ 2 ] ) }' rate = '{ quote( cols[ 3 ] ) }'| INTO TABLE source.
        INSERT |  volume_gap = '{ entry-volume_gap }' rate_gap = '{ entry-rate_gap }' ) INTO TABLE points.| INTO TABLE source.
      ENDLOOP.
      mv_svg = zabapdoc_cl_adoc_chart_trend=>svg( points = trend title = mv_title left_title = mv_first right_title = mv_second ).
      mv_status = |{ lines( trend ) } dates / dual axis|.
      INSERT |DATA(svg) = zabapdoc_cl_adoc_chart_trend=>svg( points = points title = '{ quote( mv_title ) }'| INTO TABLE source.
      INSERT |  left_title = '{ quote( mv_first ) }' right_title = '{ quote( mv_second ) }' ).| INTO TABLE source.
      mv_code = concat_lines_of( table = source sep = |\n| ).
      mv_image = `data:image/svg+xml;base64,` && z2ui5_cl_utk_util_context=>conv_encode_x_base64( z2ui5_cl_utk_util_context=>conv_get_xstring_by_string( mv_svg ) ).
      RETURN.
    ENDIF.
    config-type = mv_kind.
    config-title = mv_title.
    config-category = `CATEGORY`.
    config-stacked = xsdbool( mv_stack = abap_true AND ( mv_kind = `BAR` OR mv_kind = `AREA` ) ).
    INSERT VALUE #( field = `ACTUAL` label = mv_first color = mv_color ) INTO TABLE config-t_series.
    IF mv_second IS NOT INITIAL AND mv_kind <> `PIE` AND mv_kind <> `DONUT`.
      INSERT VALUE #( field = `PLAN` label = mv_second color = `#D97706` ) INTO TABLE config-t_series.
    ENDIF.
    LOOP AT rows INTO DATA(row) WHERE table_line IS NOT INITIAL.
      row = replace( val = row sub = |\r| with = `` occ = 0 ).
      IF row IS INITIAL.
        CONTINUE.
      ENDIF.
      SPLIT row AT `;` INTO TABLE cols.
      IF lines( cols ) < 2 OR lines( cols ) > 3 OR cols[ 1 ] IS INITIAL OR cols[ 2 ] IS INITIAL
         OR ( lines( config-t_series ) = 2 AND lines( cols ) < 3 ).
        RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = |Expected category;value;plan in { row }|.
      ENDIF.
      DATA(point) = VALUE ty_point( category = cols[ 1 ] actual = cols[ 2 ] ).
      IF lines( cols ) = 3.
        point-plan = cols[ 3 ].
      ENDIF.
      INSERT point INTO TABLE points.
    ENDLOOP.
    IF points IS INITIAL OR lines( points ) > 500.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Enter between 1 and 500 rows.`.
    ENDIF.
    mv_svg = zabapdoc_cl_adoc_chart=>svg( data = points config = config ).
    mv_image = `data:image/svg+xml;base64,` && z2ui5_cl_utk_util_context=>conv_encode_x_base64(
        z2ui5_cl_utk_util_context=>conv_get_xstring_by_string( mv_svg ) ).
    mv_status = |{ lines( points ) } categories / { lines( config-t_series ) } series|.
    INSERT `TYPES: BEGIN OF ty_point, category TYPE string, actual TYPE p LENGTH 12 DECIMALS 2, plan TYPE p LENGTH 12 DECIMALS 2, END OF ty_point.` INTO TABLE source.
    INSERT `DATA points TYPE STANDARD TABLE OF ty_point WITH EMPTY KEY.` INTO TABLE source.
    LOOP AT points INTO point.
      INSERT |INSERT VALUE #( category = '{ quote( point-category ) }' actual = '{ point-actual NUMBER = RAW }' plan = '{ point-plan NUMBER = RAW }' ) INTO TABLE points.| INTO TABLE source.
    ENDLOOP.
    INSERT `DATA(svg) = zabapdoc_cl_adoc_chart=>svg( data = points config = VALUE #(` INTO TABLE source.
    INSERT |  title = '{ quote( mv_title ) }' type = '{ quote( mv_kind ) }' category = 'CATEGORY' stacked = '{ config-stacked }'| INTO TABLE source.
    INSERT `  t_series = VALUE #(` INTO TABLE source.
    LOOP AT config-t_series INTO DATA(series).
      INSERT |    ( field = '{ series-field }' label = '{ quote( series-label ) }' color = '{ quote( series-color ) }' )| INTO TABLE source.
    ENDLOOP.
    INSERT `  ) ) ).` INTO TABLE source.
    mv_code = concat_lines_of( table = source sep = |\n| ).
  ENDMETHOD.

  METHOD uploaded_text.
    DATA mark TYPE x LENGTH 3.
    DATA(content) = z2ui5_cl_utk_util_context=>conv_get_xstring_by_data_uri( mv_upload ).
    " Excel and Notepad save UTF-8 with a byte order mark in front. It is not part of the text.
    mark = content.
    IF mark = 'EFBBBF'.
      content = content+3.
    ENDIF.
    result = z2ui5_cl_utk_util_context=>conv_get_string_by_xstring( content ).
  ENDMETHOD.

  METHOD download.
    DATA(uri) = |data:{ mime };base64,{ z2ui5_cl_utk_util_context=>conv_encode_x_base64( content ) }|.
    client->follow_up_action( val = z2ui5_if_client=>cs_event-download_b64_file
                              t_arg = VALUE string_table( ( uri ) ( filename ) ) ).
  ENDMETHOD.

  METHOD excel.
    DATA source TYPE string_table.
    INSERT mv_code INTO TABLE source.
    INSERT `" Requires abap2xlsx. Handle zcx_excel in the caller.` INTO TABLE source.
    INSERT `DATA(book) = NEW zcl_excel( ).` INTO TABLE source.
    INSERT `DATA(sheet) = book->get_active_worksheet( ).` INTO TABLE source.
    INSERT `LOOP AT points INTO DATA(measurement).` INTO TABLE source.
    INSERT `  DATA(row_number) = sy-tabix.` INTO TABLE source.
    IF mv_kind = `TREND`.
      INSERT `  sheet->set_cell( ip_column = 'A' ip_row = row_number ip_value = measurement-day ).` INTO TABLE source.
      INSERT `  IF measurement-volume_gap = abap_false.` INTO TABLE source.
      INSERT `    sheet->set_cell( ip_column = 'B' ip_row = row_number ip_value = measurement-volume ).` INTO TABLE source.
      INSERT `  ENDIF.` INTO TABLE source.
      INSERT `  IF measurement-rate_gap = abap_false.` INTO TABLE source.
      INSERT `    sheet->set_cell( ip_column = 'C' ip_row = row_number ip_value = measurement-rate ).` INTO TABLE source.
      INSERT `  ENDIF.` INTO TABLE source.
    ELSE.
      INSERT `  sheet->set_cell( ip_column = 'A' ip_row = row_number ip_value = measurement-category ).` INTO TABLE source.
      INSERT `  sheet->set_cell( ip_column = 'B' ip_row = row_number ip_value = measurement-actual ).` INTO TABLE source.
      IF mv_second IS NOT INITIAL AND mv_kind <> `PIE` AND mv_kind <> `DONUT`.
        INSERT `  sheet->set_cell( ip_column = 'C' ip_row = row_number ip_value = measurement-plan ).` INTO TABLE source.
      ENDIF.
    ENDIF.
    INSERT `ENDLOOP.` INTO TABLE source.
    INSERT `DATA writer TYPE REF TO zif_excel_writer.` INTO TABLE source.
    INSERT `writer = NEW zcl_excel_writer_2007( ).` INTO TABLE source.
    INSERT `DATA(workbook) = writer->write_file( book ).` INTO TABLE source.
    result = concat_lines_of( table = source sep = |\n| ).
  ENDMETHOD.

  METHOD quote.
    result = replace( val = val sub = `'` with = `''` occ = 0 ).
    IF strlen( result ) > 90 OR result CS |\n| OR result CS |\r|.
      RAISE EXCEPTION TYPE z2ui5_cx_utk_util_error EXPORTING val = `Use short, single-line chart labels for ABAP export.`.
    ENDIF.
  ENDMETHOD.

  METHOD view_display.
    DATA view TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA page TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA node TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA bar TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA body TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA grid TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA left TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA right TYPE REF TO z2ui5_cl_ui5_view_builder.
    DATA picker TYPE REF TO z2ui5_cl_ui5_view_builder.

    view = z2ui5_cl_ui5_view_builder=>factory( )->ele( n = `View` ns = `mvc`
        )->a( n = `xmlns` v = `sap.m`
        )->a( n = `xmlns:mvc` v = `sap.ui.core.mvc`
        )->a( n = `xmlns:core` v = `sap.ui.core`
        )->a( n = `xmlns:l` v = `sap.ui.layout`
        )->a( n = `xmlns:z2ui5` v = `z2ui5.cc`
        )->a( n = `displayBlock` v = `true`
        )->a( n = `height` v = `100%` ).
    page = view->ele( `Page`
        )->a( n = `title` v = `Chart Editor`
        )->a( n = `showNavButton` b = client->check_app_prev_stack( )
        )->a( n = `navButtonPress` v = client->_event_nav_app_leave( ) ).
    node = page->ele( `subHeader` ).
    bar = node->ele( `OverflowToolbar` ).
    bar->tag( `Button`
        )->a( n = `text` v = `Example`
        )->a( n = `press` v = client->_event( `EXAMPLE` )
        )->a( n = `icon` v = `sap-icon://education` ).
    bar->tag( n = `FileUploader` ns = `z2ui5`
        )->a( n = `value` v = client->_bind( mv_upload )
        )->a( n = `path` v = client->_bind( mv_filename )
        )->a( n = `buttonText` v = `Open CSV`
        )->a( n = `buttonOnly` v = `true`
        )->a( n = `fileType` v = `csv,txt`
        )->a( n = `checkDirectUpload` v = `true`
        )->a( n = `upload` v = client->_event( `UPLOAD` ) ).
    bar->tag( `Button`
        )->a( n = `text` v = `SVG source`
        )->a( n = `press` v = client->_event( `SVG` )
        )->a( n = `icon` v = `sap-icon://download` ).
    bar->tag( `Button`
        )->a( n = `text` v = `ABAP`
        )->a( n = `press` v = client->_event( `CODE` )
        )->a( n = `icon` v = `sap-icon://download` ).
    bar->tag( `Button` )->a( n = `text` v = `Trend example` )->a( n = `press` v = client->_event( `TREND` ) ).
    bar->tag( `Button` )->a( n = `text` v = `Palette` )->a( n = `press` v = client->_event( `PALETTE` ) ).
    bar->tag( `Button` )->a( n = `text` v = `PDF` )->a( n = `press` v = client->_event( `PDF` ) ).
    bar->tag( `Button` )->a( n = `text` v = `PDF preview` )->a( n = `press` v = client->_event( `SHOWPDF` ) ).
    bar->tag( `Button` )->a( n = `text` v = `Excel ABAP` )->a( n = `press` v = client->_event( `XLSX` ) ).
    bar->tag( `ToolbarSpacer` ).
    bar->tag( `Button`
        )->a( n = `text` v = `Preview`
        )->a( n = `press` v = client->_event( `RUN` )
        )->a( n = `icon` v = `sap-icon://refresh`
        )->a( n = `type` v = `Emphasized` ).
    bar->tag( `Link` )->a( n = `text` v = `XLSX charts` )->a( n = `href` v = `https://abap-documents.github.io/app-chart-editor/tools.html` )->a( n = `target` v = `_blank` ).
    bar->tag( `Link` )->a( n = `text` v = `Studio` )->a( n = `href` v = `https://abap-documents.github.io/app-document-studio/` )->a( n = `target` v = `_blank` ).
    bar->tag( `Link` )->a( n = `text` v = `Docs` )->a( n = `href` v = `https://abap-documents.github.io/docs/` )->a( n = `target` v = `_blank` ).
    body = page->ele( `VBox`
        )->a( n = `class` v = `sapUiResponsiveContentPadding` ).
    body->tag( `MessageStrip`
        )->a( n = `text` v = client->_bind( mv_status )
        )->a( n = `type` v = client->_bind( mv_type )
        )->a( n = `showIcon` v = `true`
        )->a( n = `class` v = `sapUiSmallMarginBottom` ).
    grid = body->ele( n = `Grid` ns = `l`
        )->a( n = `defaultSpan` v = `XL6 L6 M12 S12`
        )->a( n = `hSpacing` v = `1`
        )->a( n = `vSpacing` v = `1`
        )->a( n = `containerQuery` v = `true` ).
    left = grid->ele( `Panel`
        )->a( n = `headerText` v = `Chart settings` ).
    right = grid->ele( `Panel`
        )->a( n = `headerText` v = `SVG preview` ).
    left->tag( `Label`
        )->a( n = `text` v = `Chart title`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `Input`
        )->a( n = `value` v = client->_bind( mv_title ) ).
    left->tag( `Label`
        )->a( n = `text` v = `Chart type`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    picker = left->ele( `Select`
        )->a( n = `selectedKey` v = client->_bind( mv_kind )
        )->a( n = `width` v = `100%` ).
    picker->tag( n = `Item` ns = `core` )->a( n = `key` v = `SCATTER` )->a( n = `text` v = `Scatter (numeric X)` ).
    picker->tag( n = `Item` ns = `core` )->a( n = `key` v = `TREND` )->a( n = `text` v = `Dual axis (YYYYMMDD)` ).
    picker->tag( n = `Item` ns = `core`
        )->a( n = `key` v = `BAR`
        )->a( n = `text` v = `Bar` ).
    picker->tag( n = `Item` ns = `core`
        )->a( n = `key` v = `LINE`
        )->a( n = `text` v = `Line` ).
    picker->tag( n = `Item` ns = `core`
        )->a( n = `key` v = `AREA`
        )->a( n = `text` v = `Area` ).
    picker->tag( n = `Item` ns = `core`
        )->a( n = `key` v = `PIE`
        )->a( n = `text` v = `Pie` ).
    picker->tag( n = `Item` ns = `core`
        )->a( n = `key` v = `DONUT`
        )->a( n = `text` v = `Donut` ).
    left->tag( `CheckBox`
        )->a( n = `selected` v = client->_bind( mv_stack )
        )->a( n = `text` v = `Stack bars or areas` ).
    left->tag( `Label`
        )->a( n = `text` v = `First series`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `Input`
        )->a( n = `value` v = client->_bind( mv_first ) ).
    left->tag( `Label`
        )->a( n = `text` v = `Second series (clear for one series)`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `Input`
        )->a( n = `value` v = client->_bind( mv_second ) ).
    left->tag( `Label`
        )->a( n = `text` v = `First colour (#RRGGBB)`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `Input`
        )->a( n = `value` v = client->_bind( mv_color ) ).
    left->tag( `Label`
        )->a( n = `text` v = `Category;first;second (pie and donut use the first value)`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    left->tag( `TextArea`
        )->a( n = `value` v = client->_bind( mv_rows )
        )->a( n = `width` v = `100%`
        )->a( n = `rows` v = `7` ).
    IF mv_preview IS NOT INITIAL.
      right->tag( n = `HTML` ns = `core` )->a( n = `content` v = client->_bind( mv_preview ) ).
    ENDIF.
    right->tag( `Image`
        )->a( n = `src` v = client->_bind( mv_image )
        )->a( n = `width` v = `100%`
        )->a( n = `alt` v = `Chart preview`
        )->a( n = `decorative` v = `false`
        )->a( n = `densityAware` v = `false` ).
    right->tag( `Label`
        )->a( n = `text` v = `Generated ABAP`
        )->a( n = `width` v = `100%`
        )->a( n = `class` v = `sapUiSmallMarginTop` ).
    right->tag( `TextArea`
        )->a( n = `value` v = client->_bind( mv_code )
        )->a( n = `width` v = `100%`
        )->a( n = `rows` v = `10`
        )->a( n = `editable` v = `false` ).

    client->view_display( view->stringify( ) ).
  ENDMETHOD.
ENDCLASS.
