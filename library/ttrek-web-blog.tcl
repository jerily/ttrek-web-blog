# Copyright Jerily LTD. All Rights Reserved.
# SPDX-FileCopyrightText: 2026 Neofytos Dimitriou (neo@jerily.cy)
# SPDX-License-Identifier: BSD-3-Clause

# Load the blog package and its storage dependencies.
package require ttrek-web-components 0.1.0
package require -exact ttrek-web-blog::manifest 4.1.3
package require ttrek-web-blog::handler
package require Tcl
package require ttrek-web-i18n 0.2.0
package require tpersist
package require cmark_gfm 0.1.4
package require ttrek-web-adapters 0.2.0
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
package provide ttrek-web-blog 4.1.3
