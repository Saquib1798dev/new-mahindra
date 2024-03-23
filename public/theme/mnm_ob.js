$(document).bind('reveal.facebox', function() {
$("h3:contains('Dispatch Trip')").parent().find("#event_occurred_at").prop("readonly", true);
})

// #16819 theme change of outbound 

// 1st POD recieved 
$("#bulk_record_select_all_pod").hide();
$("#bulk_record_delivery_table").find('td:nth-child(10), th:nth-child(10)').hide();

//2nd and 3rd planner screen
$(window).bind("load", function(){
  if($("a[href*='/lanes2/planner']").length > 0){

        current_href = $("a[title='Planner']").prop('href');
        new_href = current_href + "?utf8=✓&operation_type=is_delivery_lane&shipper_id=&facility_id=";
        $("a[title='Planner']").attr("href", new_href);

        var x = $("#operation_type_is_feeder_lane").parent();
        if(x.length != 0){x.html(x.html().replace("Feeder", ""));}

        $("input#operation_type_is_feeder_lane").hide();

  }
});

//4th trip screen
if (window.location.pathname.match("manifests/")!=null){
    $("th.lrs_table_sub_manifest").hide()
    $(".lrs_table_sub_manifest").hide()
    $("table th:contains('Unload Location')").hide();
    jQuery.each($(".lrs_table_items"), function(index) {
        $(this).prevAll().eq(5).hide()
    });
}


// 5th edit invoice
$(document).bind('reveal.facebox', function() {
    z = $('[id^="edit_lr_"]').find("tr:nth-child(1)").find("td:nth-child(5):contains('COD Amount')")
    if(z.length != 0){$('[id^="edit_lr_"]').find("td:nth-child(5)").hide();}
    //$('[id^="edit_lr_"]').find("tr:nth-child(2)").find("td:nth-child(5)").hide()

    $(".lr_invoice_pickable_hidden_fields").hide()
    $('[id^="edit_lr_"]').find("tr:nth-child(6):contains('Door Delivery')").hide()
});

if($("tr#consignment_ready_for_pickup").length > 0){
    $("b:contains('Consignment Type')").parent("td").parent("tr").hide()
}

//create consignment
if (window.location.pathname.match("/consignments/new")!=null)
{
    $("form#new_lr").find("tr:contains('Consignment Type')").hide()
    $(".lr_invoice_cod_hidden_fields").hide()
    $(".lr_invoice_pickable_hidden_fields").hide()
    $("#consignment_entry_weight_fields").hide()
    $("#consignment_entry_billable_weight_fields").hide()
    $("tr:contains('Volume')").hide()
}


//end
// Reqest - 16987
$(document).bind('reveal.facebox', function() {
  $('#event_event_master_record_id option[value=298]').text('In-Transit Delay');
$("#event_event_master_record_id").change(function(){
    var s_val = $("#event_event_master_record_id option:selected").text();
    if (s_val=="In-Transit Delay"){
      $("#reason_code").val('');
      $("#event_operational_reason_code_id").prop('required', true)
      $('.operational_event_reason').show();
      $('.event_for').hide();
    }
  });
});

//if($(".event a:contains('Confirmed')").length == 0){$("img[alt='Confirm Draft Consignments in Manifest']").hide()}
