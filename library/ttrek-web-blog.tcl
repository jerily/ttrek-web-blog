# Copyright Jerily LTD. All Rights Reserved.
# SPDX-FileCopyrightText: 2026 Neofytos Dimitriou (neo@jerily.cy)
# SPDX-License-Identifier: MIT.

# Load the blog package and its storage dependencies.
package require -exact ttrek-web-blog::manifest 2.1.0
package require Tcl
package require tpersist
package require cmark_gfm 0.1.1
package require tpathexp
package require jinja2
package require tjson
package require topenapi 0.2

namespace eval ::ttrek::web::blog {
    variable root [file dirname [file dirname [info script]]]
    namespace import ::tpersist::db_*
}
source [file join $::ttrek::web::blog::root library content.tcl]
source [file join $::ttrek::web::blog::root library initdb.tcl]
source [file join $::ttrek::web::blog::root library templates.tcl]
source [file join $::ttrek::web::blog::root library http.tcl]
source [file join $::ttrek::web::blog::root library mount.tcl]
package provide ttrek-web-blog 2.1.0
