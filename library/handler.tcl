namespace eval ::ttrek::web::blog {}

proc ::ttrek::web::blog::safe_interp_blog {prefix member services operation instance args} {
    if {![dict exists $services $instance]} {throw {TTREK DATA 404} "Unknown blog instance."}
    switch -- $operation {
        recent {
            if {[llength $args] > 1} {throw {TTREK DATA 422} "Expected an optional post limit."}
            if {![llength $args]} {set args {10}}
            set limit [lindex $args 0]
            if {![string is integer -strict $limit] || $limit < 1 || $limit > 50} {throw {TTREK DATA 422} "Expected a limit from 1 to 50."}
        }
        get {if {[llength $args] != 1} {throw {TTREK DATA 422} "Expected a content path."}}
        create - edit {
            if {$member eq {}} {throw {TTREK DATA 403} "Sign in to edit content."}
            if {[llength $args] != 2} {throw {TTREK DATA 422} "Expected a path and editor fields."}
            set fields [lindex $args 1]
            foreach key [expr {$operation eq "edit" ? {title markdown revision csrf} : {title markdown csrf published_at}}] {
                if {![dict exists $fields $key]} {throw {TTREK DATA 422} "Missing editor field: $key"}
            }
        }
        default {throw {TTREK DATA 422} "Unknown blog operation."}
    }
    tailcall {*}[dict get $services $instance] $operation {*}$args
}

# Hosts bind the prepared mount and the original HTTP request before exposing this service.
proc ::ttrek::web::blog::member_blog {config request context writable operation args} {
    if {![can_read $config $request $context]} {throw {TTREK DATA 403} "Sign in to read this content."}
    set store [dict get $config -store]
    try {
        switch -- $operation {
            recent {return [dict get [db_execute [dict get $store -connection] [recent_posts_query $config [dict create limit [lindex $args 0]] $request $context]] rows]}
            get {
                set row [load $store [lindex $args 0]]
                return [dict filter $row key path parent_path item_type title markdown revision updated_at published_at]
            }
            create - edit {
                if {!$writable} {throw {TTREK DATA 403} "A writable member request is required."}
                lassign $args path fields
                canonical_path $path
                set request [::ttrek::web::core::handler_form $request $fields]
                if {$operation eq "create"} {
                    set result [new $config $request $context $path]
                } else {
                    set result [edit $config $request $context $path]
                }
                return [dict get $result headers location]
            }
        }
    } trap {WEB} {message options} {
        throw [list TTREK DATA [lindex [dict get $options -errorcode] 2]] $message
    }
}

proc ::ttrek::web::blog::safe_interp_blog_sample {prefix writable operation args} {
    switch -- $operation {
        recent {return {}}
        get {return [dict create path [lindex $args 0] parent_path / item_type page title Sample markdown Sample revision 1 updated_at {} published_at {}]}
        default {
            if {!$writable} {throw {TTREK DATA 403} "A writable member request is required."}
            return "[string trimright $prefix /][lindex $args 0]"
        }
    }
}
package provide ttrek-web-blog::handler 1.0
