$('#logo-main-nav').next().append('&nbsp;&nbsp;<a href="https://iprism.mahindralogistics.com/" class="pt-0 tipsy_tag" target="blank" original-title="For application support and queries submit ticket"><img src="/theme/default/iPrismlogo.png" alt="" style="height:40px"/><span style="color: #485e88; font-size: 12px"><b>&nbsp;&nbsp;&nbsp;Log Support Ticket</b></span></a>')
$('#lr_payment_mode_foc').hide();
$('img[alt="Generate Package Labels"]').hide();
$('img[alt="Add Invoices"]').hide();
$('img[alt="Record Weight"]').hide();
$('img[alt="Upload File"]').hide();
$('img[alt^=Print]').hide();
$('img[alt="Attach Documents"]').hide();
$('img[alt="Send Message"]').hide();
$('#sp_dashboard_send_message').hide();
$('label[for="lr_is_pod_copy_received"]').hide();
$('#lr_is_pod_copy_received').hide();
$('#bulk_record_select_all_pod').hide();
var tbl = document.getElementById("bulk_record_delivery_table");
if(tbl){
        var rows = tbl.getElementsByTagName('tr');
	$(".pod_checked:visible").hide();
        for (var row=0; row<rows.length;row++) {
          tbl.rows[row].cells[4].style.display = "none";
        }
}

$('form#new_lr_from_manifest #can_unload').prop('checked', false);
$('form#new_lr_from_manifest #auto_unload').hide();

if($('form.small_border_form.threeCol[id*="edit_lr_"]').length == 1){
  $('#lr_provided_service_option_id').val("");
  $('#can_unload').prop('checked', false);
  $('#can_unload').parent().hide();
  $('#vehicle_number').hide();
  $("#manual_number").hide();
  $("#tracking_number").hide();
  $('#truck_category').hide();
//  $('#lr_holds_attributes_0_added').closest('table').removeClass('holds');
  $('#can_unload').closest("p").html('<strong>Notes</strong><br><textarea cols="60" id="lr_notes" name="lr[notes]" rows="2"></textarea><br>');
}

var replacer = function(from, to) {
  return function(i, h) {
    return h.replace(from, to);
  };
};

var replace_all = function(text, from, to) {
  $('span,a,h2,th,label,td,li,p').filter(':contains("' + text + '")').html(replacer(from, to));
}

var customize_text = function() {
	replace_all('Product Invoice', /Product Invoice/g, "Invoice/ LR#");
};
$('#rfp_form_total_value').filter(':contains("Total Value")').html(replacer("Total Value", "Frequency (No. of trips per month)"));
$(document).ready(customize_text);

var dltbl = document.getElementById("destination_lanes_table")
if(dltbl){ dltbl.getElementsByTagName('th')[3].innerHTML = dltbl.getElementsByTagName('th')[3].innerHTML.replace( "Total Value", "Frequency (No. of trips per month)");}

var oltbl = document.getElementById("origin_lanes_table")
if(oltbl){ dltbl.getElementsByTagName('th')[3].innerHTML = dltbl.getElementsByTagName('th')[3].innerHTML.replace( "Total Value", "Frequency (No. of trips per month)");}

var srfph = document.getElementById("show_rfp_header")
if(srfph){ $('th#h_target_price').hide(); $('td#h_target_price').hide(); $('th#h_total_value').show(); $('th#h_total_value').text("Frequency (No. of trips per month)"); $('td#h_total_value').show();}

var ptbl = document.getElementById("proposals")
if(ptbl){ $('th#h_target_price').hide(); $('td#h_target_price').hide(); $('th#h_total_value').show(); $('th#h_total_value').text("Frequency (No. of trips per month)"); $('td#h_total_value').show();}

//consignment monitoring report customer select dropdown is mandatory
//$("select[id='shipper_id']" , "#consignment_monitoring_report_form_id").attr('required',1);

//consignment monitoring report customer select dropdown is mandatory
$("button[type='submit']" , "#consignment_monitoring_report_form_id").click(function(){
  $("select[id='shipper_id']" , "#consignment_monitoring_report_form_id").attr('required',1)
});

//shipment and delivery monitoring report shipper, consignee, consignor, pickup, delivery or current location select dropdown is mandatory
$("button[type='submit']" , "#delivery_report_form_id").click(function(){
  if($("select[id='shipper_id']" , "#delivery_report_form_id").val().length <= 0 && $("input[id='consignor_facility_name']" , "#delivery_report_form_id").val().length <= 0 && $("input[id='consignee_facility_name']" , "#delivery_report_form_id").val().length <= 0 && $("select[id='delivery_report_form_delivery_branch']" , "#delivery_report_form_id").val().length <= 0 && $("select[id='delivery_report_form_pickup_branch']" , "#delivery_report_form_id").val().length <= 0 && $("select[id='delivery_report_form_current_location']" , "#delivery_report_form_id").val().length <= 0) 
  {
   $("#delivery_report_form_id").prepend("<div class='error'>Please select one of shipper, consignee, consignor, pickup, delivery or current location");
   }
});
$('#lr_enquiry_gst_number').hide();
