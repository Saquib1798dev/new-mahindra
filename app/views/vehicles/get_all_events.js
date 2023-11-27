$("#events").html("<%= escape_javascript(render(:partial => "common_partials/events",:locals=>{:events => @events}))%>");
