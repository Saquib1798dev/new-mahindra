$('#logo-main-nav').next().append('&nbsp;&nbsp;<a href="https://iprism.mahindralogistics.com/" class="pt-0 tipsy_tag" target="blank" original-title="For application support and queries submit ticket"><img src="/theme/default/iPrismlogo.png" alt="" style="height:40px"/><span style="color: #485e88; font-size: 12px"><b>&nbsp;&nbsp;&nbsp;Log Support Ticket</b></span></a>')
$('#lr_payment_mode_foc').hide();
$('label[for="lr_is_pod_copy_received"]').hide();
$('#lr_is_pod_copy_received').hide();
//$('label[for="lr_vehicle_arrived_at_destination_at"]').hide();
//$('#lr_vehicle_arrived_at_destination_at').hide();
$('#bulk_record_select_all_pod').hide();
var tbl = document.getElementById("bulk_record_delivery_table");
if(tbl){
var rows = tbl.getElementsByTagName('tr');

    for (var row=0; row<rows.length;row++) {
      tbl.rows[row].cells[9].style.display = "none";
    }
}
$('label[for="vehicle_availability_ref1"]').text("D. O. No.");
$('label[for="vehicle_availability_ref2"]').text("Party Name");
$('label[for="vehicle_availability_ref3"]').text("Destination");
$('label[for="vehicle_availability_ref4"]').text("Material");
$('label[for="vehicle_availability_ref5"]').text("Weight");

$('img[alt="Powered by shipX"]').attr('src', '/theme/mll/powered_by.png');
$('img[alt="Record Weight"]').hide();
$('img[alt="Send Message"]').hide();
$('img[alt="Attach Documents"]').hide();
$('img[alt="Cancel secondary"]').hide();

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
