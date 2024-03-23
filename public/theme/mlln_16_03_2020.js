$('#lr_payment_mode_foc').hide();
$('label[for="lr_is_pod_copy_received"]').hide();
$('#lr_is_pod_copy_received').hide();

$('a[href="/internal_orders"]').hide();

$('form').attr('autocomplete', 'off');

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

$('img[alt="Powered by shipX"]').attr('src', '/theme/mll/powered_by.png')

document.getElementById("lr_contents_table").rows[0].cells[5].style.display = "none";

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
// NK- MLL & MLLN Spot Vehicle Option to be removed while creating Trip/LR BA Challan
$('#new_challan').find('input[id="challan_transport_order_extension_attributes_is_market_vehicle"]').closest('tr').hide();
// KH- Update GPS Device id as default for Sim tracker: Intugine in MLL & MLLN
//$("select#gps_device_id.chosen option:contains('Sim Tracker : INTUGINE')").prop('selected', true).trigger("chosen:updated");
//  $('#vehicle_number').blur(function(){
//    $('#gps_device_id').trigger("chosen:updated");
//    if( $("#gps_device_id").val() == "" ){
//      $("select#gps_device_id.chosen option:contains('Sim Tracker : INTUGINE')").prop('selected', true).trigger("chosen:updated");
//    }
//  });
$('#lr_enquiry_gst_number').hide();

$(document).on('click', "[id*='edit_lr_']", function(){
  hold_type = $("#lr_holds_attributes_0_hold_type").val();
  if(hold_type=="Discrepancy"){
    $("select#lr_holds_attributes_0_reason_code_id").prop('required',true);
    }
    else
    {
    $("select#lr_holds_attributes_0_reason_code_id").prop('required',false);
    }
});
