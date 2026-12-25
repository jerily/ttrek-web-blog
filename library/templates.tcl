namespace eval ::ttrek::web::blog {
    variable templates {}
}

proc ::ttrek::web::blog::init_templates {} {
    variable root
    variable templates
    if {[dict size $templates]} {return}
    set loaded [::ttrek::web::core::widget_templates]
    foreach filename [glob -directory [file join $root templates] *.html.jinja] {
        dict set loaded [file tail $filename] [read_file $filename]
    }
    dict for {name text} $loaded {
        ::jinja2::validate $text -templates $loaded -path $name
    }
    set templates $loaded
}

# All text is explicitly typed; arrays and booleans are never inferred from strings.
proc ::ttrek::web::blog::text_fields {dictionary} {
    set fields {}
    dict for {key value} $dictionary {dict set fields $key [list S $value]}
    return $fields
}

proc ::ttrek::web::blog::rows_field {rows} {
    set values {}
    foreach row $rows {lappend values [list M [text_fields $row]]}
    return [list L $values]
}

proc ::ttrek::web::blog::recent_posts_fields {config rows} {
    set posts {}
    foreach row $rows {
        lappend posts [dict create title [dict get $row title] date [dict get $row published_at] \
            url [url $config [dict get $row path]]]
    }
    dict create posts [rows_field $posts]
}

# Host configuration is local to a mount; package defaults remain unchanged.
proc ::ttrek::web::blog::page_templates {{config {-config {templates {} master_template {}}}} {extraTemplates {}}} {
    variable templates
    init_templates
    set settings [dict get $config -config]
    set available [dict merge $templates [dict get $settings templates] $extraTemplates]
    if {[dict get $settings master_template] ne {}} {
        dict set available layout-page.html.jinja [dict get $settings master_template]
    }
    return $available
}

proc ::ttrek::web::blog::render_page {config name fields {extraTemplates {}}} {
    variable templates
    init_templates
    set navigation {}
    foreach link [dict get $config -navigation] {
        lassign $link label href
        lappend navigation [dict create label $label href $href]
    }
    set context [text_fields [dict create brand [dict get $config -store -title] \
        home [url $config /] assets [dict get $config -prefix]/_assets]]
    dict set context navigation [rows_field $navigation]
    dict set context editing {BOOL 0}
    dict set context allow_images [list BOOL [dict get $config -config blog_allow_images]]
    dict set context creating {BOOL 0}
    dict set context show_edit_controls {BOOL 1}
    dict set context create_url {S {}}
    set context [dict merge $context $fields [::ttrek::web::i18n::package_fields ttrek-web-blog blog_ui [dict getdef $config -request-context {}]]]
    if {$name eq "edit.html.jinja"} {
        set copy [::ttrek::web::i18n::labels ttrek-web-blog blog_ui [dict getdef $config -request-context {}]]
        if {[lindex [dict get $context creating] 1]} {
            dict set context title [dict get $copy new_post]
        } else {
            set title [lindex [dict get $fields item_title] 1]
            dict set context title [list S [string map [list %title% $title] [lindex [dict get $copy edit_title] 1]]]
        }
    }
    if {[dict exists $config -template_context]} {
        set context [dict merge $context [dict get $config -template_context]]
    }
    # Extra templates come from the trusted host, never a request or content row.
    foreach key {image_picker attachment_picker} {
        if {[dict exists $context $key]} {
            ::ttrek::web::core::place_widget context $key [lindex [dict get $context $key] 1]
            dict unset context $key
        }
    }
    set context [::ttrek::web::core::layout_fields $context [dict getdef $config -layout-context {}]]
    set context [::ttrek::web::core::page_layout $context [dict getdef $config -request-context {}]]
    if {[lindex [dict get $context editing] 1]} {
        set context [::ttrek::web::core::page_bundle $context markdown-editor]
    }
    set available [page_templates $config $extraTemplates]
    ::jinja2::render [dict get $available $name] \
        [::tjson::typed_to_json [list M [::ttrek::web::core::browser_fields $context]]] -templates $available -path $name
}
