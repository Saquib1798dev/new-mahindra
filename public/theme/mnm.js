$("#consignment_hold_dacc").hide();
$("#consignment_hold_material_hold").hide();
$("#consignment_hold_to-pay").hide();
$("#consignment_hold_waiting_for_permits").hide();
$("#lr_payment_mode_to_pay").hide();
if ($("#new_facility").length == 1){
  var url = (window.location.href).split('?');
  if(url[1] == "partner=vendor" || url[1] == "partner=customer"){
    if ($(".invisible_table #facility_is_ship_from_address").length == 1 && $(".invisible_table #facility_is_ship_to_address").length){
      $(".invisible_table #facility_is_ship_from_address").prop("checked", true);
      $(".invisible_table #facility_is_ship_to_address").prop("checked", true);
    }
  }
}
if ($("h3:contains('Create Secondary Customer')").length == 1){
  $("input#shipper_facilities_attributes_0_is_ship_from_address").prop('checked', true)
  $("input#shipper_facilities_attributes_0_is_ship_to_address").prop('checked', true)
}
window.onload = function() {
if(window.location.href.indexOf("consignment_type") == -1){
if($("select#toe_consignment_type.chosen").length == 1){
$("select#toe_consignment_type.chosen option:contains('INBOUND')").prop('selected', true).trigger("chosen:updated");
change_oc();
}}
//$("select#toe_consignment_type.chosen option:contains('INBOUND')").prop('selected', true).trigger("chosen:updated");
if($("div[data-react-class*='FacilitiesDashboard']").length != 0){
$(document).bind("DOMSubtreeModified",function(){
  $("div[data-react-class*='FacilitiesDashboard'] i[title*='Edit Facility']").parent().hide();
})}
}
$(document).bind('reveal.facebox', function() {
  $("#door_pickup_tr").show();
})
$("#is_inbound").click();
//LogiFreight changes starts
$(document).ready(function() {$("#search_submit").val("Search");});
$('img[alt="Powered by shipX"]').removeAttr("src");
$('img[alt="Powered by shipX"]').attr('src', '/theme/default/frontpage/images/poweredby.png');
$('img[alt="On Hold"]').removeAttr("src");
$('img[alt="On Hold"]').attr('src', '/theme/default/frontpage/images/lock_button.png');
$('img[alt="MLL M&M INBOUND"]').removeAttr("src");
$(document).ready(function() {
$('img[alt="MLL M&M INBOUND"]').attr('src',"/theme/default/frontpage/images/Mahinda_logistics.png");
document.getElementById("logo").src = "/theme/default/frontpage/images/Mahinda_logistics.png";
$('img[alt="MLL M&M INBOUND"]').attr('height','40');
$('img[alt="MLL M&M INBOUND"]').removeAttr("style");
$('img[alt="MLL M&M INBOUND"]').attr('style','max-width: 150px');
});
$("div #company-name-full").children('a.pt-0.tipsy_tag[href="https://iprism.mahindralogistics.com/"]').hide();
$('img[alt="MLL M&M INBOUND"]').removeAttr("src");
$('img[alt="MLL M&M INBOUND"]').attr('src',"/theme/default/frontpage/images/Mahinda_logistics.png");
$('img[alt="MLL M&M INBOUND"]').attr('height','40');
$('img[alt="MLL M&M INBOUND"]').removeAttr("style");
$('img[alt="MLL M&M INBOUND"]').attr('style','max-width: 150px');
//ends

/* theme change release 5.1.84 #16810 */

//------
//
$(document).ajaxStop(function () {
    if($("#company-name-full").text().match(/MLL M&M INBOUND/) == null){
        if ($("#quote_pickup_request_type").val().match('CONSIGNMENT')!=null)
        {
            $("#quote_service_option_id option:contains('PTL-Normal')").attr('selected', 'selected');
            $("#quote_service_option_id").trigger('chosen:updated');
        }
        else
        {
            $("#quote_service_option_id option:contains('FTL-Normal')").attr('selected', 'selected');
            $("#quote_service_option_id").trigger('chosen:updated');
            $("#quote_truck_category_id option:contains('Truck')").attr('selected', 'selected');
            $("#quote_truck_category_id").trigger('chosen:updated');
        }
        $(".inv_ref").hide();
        $("td.inv_ref").hide();
        $("#quote_pickup_request_transporter_id option:contains('MLL M&M INBOUND')").attr('selected', 'selected');
        $("#quote_pickup_request_transporter_id").trigger('chosen:updated');
     
       if ($("#quote_service_option_id option:contains('FTL-Normal')").length == 1)
       {
        $('#unit').show();
        $('#units_0').show();
        /* $('[id^="quote_consignment_contents_attributes_"][id$="units"]').prop("disabled", false);
        $('[id^="quote_consignment_contents_attributes_"][id$="units"]').show(); */
       };
       $(function() {
        $("#new_consignment_link").click(function() {
          var selectedValue = $("#quote_pickup_request_type").val();
          if (['VEHICLE', 'VEHICLE INBOUND', 'VEHICLE OUTBOUND'].includes(selectedValue)) {
              $('[id^="quote_consignment_contents_attributes_"][id$="units"]').show();
              $('#units_0').show();
          }
	  else{
            $("td.hide_for_phone").hide();
          }
        });
      });
    }
    var companyName = $("#company-name-full").text();
    var regex = /(MLL M&M OUTBOUND|MAHINDRA EXPRESS SERVICES PVT LTD|MAHINDRA LOGISTICS LTD)/;
    if(!regex.test(companyName)){
        $(function() {
            $('#unit').show();
            $('#units_0').show();
	    $(".inv_ref").hide();
            $("td.inv_ref").hide();
            $("#new_consignment_link").click(function() {
                var selectedValue = $("#quote_pickup_request_type").val();
                if (['VEHICLE', 'VEHICLE INBOUND', 'VEHICLE OUTBOUND'].includes(selectedValue)) {
                    $('[id^="quote_consignment_contents_attributes_"][id$="units"]').show();
                    $("#units_0").show();
                }
		else{
                   $("td.hide_for_phone").hide();
                }
            });
        });
    }
});



/* end */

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





