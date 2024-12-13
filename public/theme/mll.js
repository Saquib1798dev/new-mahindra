$("div[data-react-class*='FacilitiesDashboard'] i[title*='Edit Facility']").parent().prev('td:not(:contains("000000"))').next().hide()

$('#logo-main-nav').next().append('&nbsp;&nbsp;<a href="https://iprism.mahindralogistics.com/" class="pt-0 tipsy_tag" target="blank" original-title="For application support and queries submit ticket"><img src="/theme/default/iPrismlogo.png" alt="" style="height:40px"/><span style="color: #485e88; font-size: 12px"><b>&nbsp;&nbsp;&nbsp;Log Support Ticket</b></span></a>');
$('#lr_skip_late_delivery_reason').val(false);
$('#lr_payment_mode_foc').hide();
$('#new_lr_from_manifest img[src="/assets/plus_small.png"]').hide();
$('#new_lr_from_manifest #fdm_consignor_details').hide();
$('#new_lr_from_manifest #fdm_consignee_details').hide();

$('#trip_ref_label').text("Customer Trip Reference#");

$("p input#user_name").attr('readonly', 'readonly');
$('#user_new p input#user_name').removeAttr('readonly');
$("form#user_edit input#user_name").removeAttr('readonly');

$("p input#user_designation").attr('readonly', 'readonly');
$('form#user_new p input#user_designation').removeAttr('readonly');
$("form#user_edit input#user_designation").removeAttr('readonly');

$("p input#user_email").attr('readonly', 'readonly');
$('form#user_new p input#user_email').removeAttr('readonly');
$("form#user_edit input#user_email").removeAttr('readonly');

$('label[for="lr_is_pod_copy_received"]').hide();
$('#lr_is_pod_copy_received').hide();
$('#bulk_record_select_all_pod').hide();
$('form#bulk_record_delivery th:nth-child(10)').hide();
$('form#bulk_record_delivery td:nth-child(10)').hide();
//$('#bulk_record_select_all_pod').hide();
//$('label[for="lr_vehicle_arrived_at_destination_at"]').hide();
//$('#lr_vehicle_arrived_at_destination_at').hide();
$('form#new_lr fieldset#consignment_entry_payment_mode').removeClass('hidden');
$('form').attr('autocomplete', 'off');
$('#lr_payment_mode_prepaid').hide();
$('#lr_payment_mode_prepaid').next('label').hide();
/* Select Shipper changes */
$("#user_shipper").show();
var lr_sh_len = $("#lr_shipper_id > option").length;
if(lr_sh_len == 2){$("#lr_shipper_id > option").get(0).remove();}

$("#new_lr").submit(function(){
  shipper = $("#lr_shipper_id").val();
  if(shipper==''){
    alert("Requested By cannot be Empty");
    $("#lr_shipper_id").focus();
    return false;
  }
});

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

$('label[for="vehicle_availability_ref1"]').text("D. O. No.");
$('label[for="vehicle_availability_ref2"]').text("Party Name");
$('label[for="vehicle_availability_ref3"]').text("Destination");
$('label[for="vehicle_availability_ref4"]').text("Material");
$('label[for="vehicle_availability_ref5"]').text("Weight");

$('img[alt="Powered by shipX"]').attr('src', '/theme/mll/powered_by.png')

var replacer = function(from, to) {
  return function(i, h) {
    return h.replace(from, to);
  };
};

var replace_all = function(text, from, to) {
  $('span,a,h2,th,label,td,li,p').filter(':contains("' + text + '")').html(replacer(from, to));
}

var customize_text = function() {};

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

// Consignee name autocomplete: increaed delay and minLength. Take care of VODA having 40,000+ nodes starting with INGJ
$('#new_lr #lr_consignee_company_name').focus(function(){
  $('#new_lr #lr_consignee_company_name').autocomplete("option", "delay", 700);
  $('#new_lr #lr_consignee_company_name').autocomplete("option", "minLength", 3);
});

$('#new_lr #lr_consignor_company_name').focus(function(){
  $('#new_lr #lr_consignee_company_name').autocomplete("option", "delay", 700);
  $('#new_lr #lr_consignee_company_name').autocomplete("option", "minLength", 3);
});

$('li a:contains("Record POD")[accesskey]').parent('li').hide(); // hiding record pod from mobile menu

//consignment monitoring report customer select dropdown is mandatory
//$("select[id='shipper_id']" , "#consignment_monitoring_report_form_id").attr('required',1);

//consignment monitoring report customer select dropdown is mandatory
$("button[type='submit']" , "#consignment_monitoring_report_form_id").click(function(){
  $("select[id='shipper_id']" , "#consignment_monitoring_report_form_id").attr('required',1);
  if($("select[id='shipper_id']" , "#consignment_monitoring_report_form_id").val() == ''){		
    $("#shipper_id_chosen").css({'border' : '2px solid red'});	 	
  }	  
});

//shipment and delivery monitoring report shipper, consignee, consignor, pickup, delivery or current location select dropdown is mandatory
$("button[type='submit']" , "#delivery_report_form_id").click(function(){
  if($("select[id='shipper_id']" , "#delivery_report_form_id").val().length <= 0 && $("input[id='consignor_facility_name']" , "#delivery_report_form_id").val().length <= 0 && $("input[id='consignee_facility_name']" , "#delivery_report_form_id").val().length <= 0 && $("select[id='delivery_report_form_delivery_branch']" , "#delivery_report_form_id").val().length <= 0 && $("select[id='delivery_report_form_pickup_branch']" , "#delivery_report_form_id").val().length <= 0 && $("select[id='delivery_report_form_current_location']" , "#delivery_report_form_id").val().length <= 0) 
  {
   $("#delivery_report_form_id").prepend("<div class='error'>Please select one of shipper, consignee, consignor, pickup, delivery or current location");
   }
});

//Execute menu hide
$("#menu_li_Execute").hide();
$("p #user_reference_1").attr("disabled",true);
$("p #user_vertical").attr("disabled",true);
// NK- MLL & MLLN Spot Vehicle Option to be removed while creating Trip/LR BA Challan
//$('#new_challan').find('input[id="challan_transport_order_extension_attributes_is_market_vehicle"]').closest('tr').hide();

/// RFP response related changes
$('.rfp_requests_weight_measure').hide();
$('th.rfp_requests_weight').text('Distance');
$('th.rfp_requests_contents').text('Consignment Details');
if($("p#road_shipment_detail_round_trip").length > 0) {
  var div = $("p#road_shipment_detail_round_trip").parent();
  $('p:contains("Distance")', div).hide();
  var weight = $('p:contains("Total Weight")', div);
  if(weight.length > 0) {
    weight.html(weight.html().replace(/Total Weight/, 'Distance').replace(/>[^>]*$/, '> kms'));
  }

  var content_div = div.siblings('div:contains("Consignment Details")');
  if (content_div.length > 0) {
    var re = /\/.*x.*x/;
    var rep_re = /\s*-\s*[0-9]\s*\w*\s*\/\s*.*x.*/;
    var contents = content_div.find('p').filter(function() {return re.test($(this).text())});
    contents.each(function(){$(this).html($(this).html().replace(rep_re, ''))});
  }
}

$("#consignment_hold_type").hide();
// KH- Update GPS Device id as default for Sim tracker: Intugine in MLL & MLLN
//$("select#gps_device_id.chosen option:contains('Sim Tracker : INTUGINE')").prop('selected', true).trigger("chosen:updated");
//  $('#vehicle_number').blur(function(){
//    $('#gps_device_id').trigger("chosen:updated");
//    if( $("#gps_device_id").val() == "" ){
//      $("select#gps_device_id.chosen option:contains('Sim Tracker : INTUGINE')").prop('selected', true).trigger("chosen:updated");
//    }
//  });



//enableling ship from and ship to while creating facility for customers and vendors
if ($("#new_facility").length == 0){
  var url = (window.location.href).split('?');
  if(url[1] == "partner=vendor" || url[1] == "partner=customer"){
    if ($(".invisible_table #facility_is_ship_from_address").length == 1 && $(".invisible_table #facility_is_ship_to_address").length){
      $(".invisible_table #facility_is_ship_from_address").prop("checked", true);
      $(".invisible_table #facility_is_ship_to_address").prop("checked", true);
    }
 } 
}

$("form#new_challan tr.fleet_owner_create_challan_now").show();

if($(".inline-form").length == 1){
//  $("#operation_type_is_feeder_lane").hide();
//  $(".inline-form").html($('.inline-form').html().replace('Feeder',''));
}
if($("#lane_is_feeder_lane").length == 1){
	//$("#lane_is_feeder_lane").hide();
	//var x = $("#lane_is_feeder_lane").parent();
	//x.html(x.html().replace(" Feeder ", ""));
	//x.html(x.html().replace("Feeder Lane ", ""));
	//$("#lane_is_feeder_lane").hide();
}


if(window.location.pathname == "/manifests" || window.location.pathname == "/test/manifests"){
  $( "p a:nth-child(3)").hide();
}

$('#lr_enquiry_gst_number').hide();
$(".invisible_table").filter(":first").find("tr:nth-child(2)").find("td:nth-child(2) strong:contains('Ref 1')").text("FISC_YEAR: ");
$(".invisible_table").filter(":first").find("tr:nth-child(2)").find("td:nth-child(3) strong:contains('Ref 2')").text("Doc No: ");
$(".invisible_table").filter(":first").find("tr:nth-child(2)").find("td:nth-child(4) strong:contains('Ref 3')").text("Reversal ODN No: ");

$("form[id^='edit_shipper_'] label[for='shipper_code']").text("SAP Group Key 1")
$("form[id^='edit_facility_'][action*='customer'] label[for='facility_code']").text("SAP Customer Code")
$("form[id^='edit_facility_'][action*='customer'] label[for='facility_facility_ref2']").text("Customer Classification Text **")

function hide_b_weight(){
if($('#form_type').val() == 'turbo_outsourced'){
$('#new_lr #lr_volumetric_weight_input').parent('td').parent('tr').hide();
$('.billable_weight_field').hide();
}
}

$('#new_consignment_link').click(function () {
hide_b_weight()
});

//###############################################SAP#########################################
$(document).ready(function() {

hide_b_weight();
//invoice index screen
$(".invisible_table").filter(":first").find("tr:nth-child(2)").find("td:nth-child(2) strong:contains('Ref 1')").text("FISC_YEAR: ");
$(".invisible_table").filter(":first").find("tr:nth-child(2)").find("td:nth-child(3) strong:contains('Ref 2')").text("Doc No: ");
$(".invisible_table").filter(":first").find("tr:nth-child(2)").find("td:nth-child(4) strong:contains('Ref 3')").text("Reversal ODN No: ");

//invoice edit screen
$(document).bind('reveal.facebox', function() {
$('[id^="edit_invoice_"] div.secondary').find("tr:nth-child(9)").find("td:nth-child(1):contains('Ref 1')").text("FISC_YEAR");
$('[id^="edit_invoice_"] div.secondary').find("tr:nth-child(10)").find("td:nth-child(1):contains('Ref 2')").text("Doc No");
$('[id^="edit_invoice_"] div.secondary').find("tr:nth-child(11)").find("td:nth-child(1):contains('Ref 3')").text("Reversal ODN No");
})

//provision table on P
$("#provision_details_table th:contains('Ref1')").text("Doc Type");
$("#provision_details_table th:contains('Ref2')").text("Base Transaction Type");

//index screen
$("#provision_detail_ref1 b").text("Doc Type");
$("#provision_detail_ref2 b").text("Base Transaction Type");
$("#provision_detail_ref3 b").text("Batch ID");
$("#provision_detail_ref4 b").text("Submitted DOC No");
$("#provision_detail_ref5 b").text("Revised DOC No");
$("#provision_detail_ref6 b:contains('Ref6')").text("FISC YEAR");
$("[id^='provision_detail_'] b:contains('Ref7')").text("Reference");
$("[id^='provision_detail_'] b:contains('Ref8')").text("Assignment");
$("[id^='provision_detail_'] b:contains('Ref9')").text("Item Text");

//index edit screen 
$(document).bind('reveal.facebox', function() {
$("#provision_detail_ref1 b").text("Doc Type");
$("#provision_detail_ref2 b").text("Base Transaction Type");
$("#provision_detail_ref3 b").text("Batch ID");
$("#provision_detail_ref4 b").text("Submitted DOC No");
$("#provision_detail_ref5 b").text("Revised DOC No");
$("#provision_detail_ref6 b:contains('Ref6')").text("FISC YEAR");
$("[id^='provision_detail_'] b:contains('Ref7')").text("Reference");
$("[id^='provision_detail_'] b:contains('Ref8')").text("Assignment");
$("[id^='provision_detail_'] b:contains('Ref9')").text("Item Text");
})

})

//manage provision table
var a = function() {
  let _existing = window.onload;
  window.onload = function() {
    if(typeof _existing == "function") {_existing()}
    $("#manage_provision").ready( function() {
      $("#manage_provision #provision_detail_ref1 b").text("Doc Type");
      $("#manage_provision #provision_detail_ref2 b").text("Base Transaction Type");
      $("#manage_provision #provision_detail_ref3 b").text("Batch ID");
      $("#manage_provision #provision_detail_ref4 b").text("Submitted DOC #");
      $("#manage_provision #provision_detail_ref5 b").text("Revised DOC #");
      $("#manage_provision [id^='provision_detail_'] b:contains('Ref7')").hide();
      $("#manage_provision [id^='provision_detail_'] b:contains('Ref8')").hide();
      $("#manage_provision [id^='provision_detail_'] b:contains('Ref9')").hide();
      $("#manage_provision #provision_detail_ref6 b").text("FISC YEAR");
    });
  }
};
a();


//################################################SAP############################################

$('[id^="edit_category_code_"] table').find("tr:nth-child(2) strong:contains('Is IC?')").text("Internal Company?");

//OUTSOURCED LR mobile 2 screen - autogenerate LR number
//$('#lr_number_outsourced_with_sec').prop('required',false);
//$('#lr_number_outsourced_with_sec').hide();

//$('#invoice_value_id').show();

$('form#new_shipper input#shipper_facilities_attributes_0_is_ship_from_address').prop( "checked", true );
$('form#new_shipper input#shipper_facilities_attributes_0_is_ship_to_address').prop( "checked", true );
$('form#new_shipper select#shipper_facilities_attributes_0_inventory_facility_id').val("");
$('form#new_shipper select#shipper_facilities_attributes_0_inventory_facility_id').trigger("chosen:updated");


//Facility Dashboard
if($("div[data-react-class*='FacilitiesDashboard']").length != 0){
$(document).bind("DOMSubtreeModified",function(){
	//$("div[data-react-class*='FacilitiesDashboard'] i[title*='Edit Facility']").parent().prev('td:not(:contains("000000"))').next().hide();
})}

$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[title*='Edit Product invoice / Reference Number']").parentsUntil().find( "input[id*='invoice_number'],input[id*='invoice_date'],input[id*='[invoice_value]'],input[id*='inventory_reference'],input[id*='product_name'],input[id*='length'],input[id*='width'],input[id*='height'],select[id*='uom']" ).prop('readonly', true);

$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[title*='Edit Product invoice / Reference Number']").parentsUntil().find( "select[id*='uom'], select[id*=unit_type]").prop('disabled', true);


$(document).bind('reveal.facebox', function() {
$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[original-title*='Edit Product invoice / Reference Number']").parentsUntil().find( "input[id*='invoice_number'],input[id*='invoice_date'],input[id*='[invoice_value]'],input[id*='inventory_reference'],input[id*='product_name'],input[id*='length'],input[id*='width'],input[id*='height'],select[id*='uom']" ).prop('readonly', true)
$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[title*='Edit Product invoice / Reference Number']").parentsUntil().find( "input[id*='invoice_number'],input[id*='invoice_date'],input[id*='[invoice_value]'],input[id*='inventory_reference'],input[id*='product_name'],input[id*='length'],input[id*='width'],input[id*='height'],select[id*='uom']" ).prop('readonly', true)
$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[original-title*='Edit Product invoice / Reference Number']").parentsUntil().find( "select[id*='uom'], select[id*=unit_type]").prop('disabled', true)
$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[title*='Edit Product invoice / Reference Number']").parentsUntil().find( "select[id*='uom'], select[id*=unit_type]").prop('disabled', true)
$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[original-title*='Edit Product invoice / Reference Number']").parentsUntil().find( "img[class*='tipsy_tag'][title*='Remove this item']" ).hide()
$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[title*='Edit Product invoice / Reference Number']").parentsUntil().find( "img[class*='tipsy_tag'][title*='Remove this item']" ).hide()
$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[title*='Edit Product invoice / Reference Number']").parentsUntil().find( "input[name*='invoice_date']").removeClass();
$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[original-title*='Edit Product invoice / Reference Number']").parentsUntil().find( "input[name*='invoice_date']").removeClass();
$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[title*='Edit Product invoice / Reference Number']").parentsUntil().find( "input[name*='invoice_date']").prop('readonly', true)
$("td:contains('BAJAJ ELECTRICALS LIMITED(BAJAJ ELEC)')").parentsUntil().find("img[original-title*='Edit Product invoice / Reference Number']").parentsUntil().find( "input[name*='invoice_date']").prop('readonly', true)
});

$("img[alt='add company']").hide();

$("a[href='/partners/new?partner=customer&type=primary']").parent().hide();
$("a[href='/partners/new?partner=vendor&type=primary']").parent().hide();

$(".uom.content_form").val("inches");
$("#uom_0").val("inches");
//////14750
$('form#unload_form input#package-entry-field').on("keydown", function(e) {
    // Should not enter Lr no in Load/Unload trailer by Package Scan      
    // ENTER/TAB PRESSED            
   if(e.keyCode == 13 || e.keyCode == 9){
      let lr_nos_array = $("input#manifest_lr_nos").val();
      console.log("lr_nos_array="+lr_nos_array);
      if(lr_nos_array.length > 0)
      {
        let k = lr_nos_array.split(',');
        //console.log("k="+k);
        entered_no = $("input#package-entry-field").val();
        //console.log("entered_no="+entered_no);      
        entered_no = entered_no.toLowerCase();
        //console.log("entered_no_lower="+entered_no);      
        if(k.includes(entered_no))
        {
          $("input#package-entry-field").val('');
          alert("Lr number not to be entered");
          return false;
        }
      }
    }
  });

$('tr.event td').html(function(i, html){
  return html.replace(/Operational/g, 'In-Transit Delay');
});

var el = $('h3');
if(el != undefined && el.text() == 'Notification audits for Operational'){
  el.text(el.text().replace('Notification audits for Operational','Notification audits for In-Transit Delay'))
}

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
//LogiFreight changes starts
$(document).ready(function() {$("#search_submit").val("Search");});
$('img[alt="Powered by shipX"]').removeAttr("src");
$('img[alt="Powered by shipX"]').attr('src', '/theme/default/frontpage/images/poweredby.png');
$('img[alt="On Hold"]').removeAttr("src");
$('img[alt="On Hold"]').attr('src', '/theme/default/frontpage/images/lock_button.png');
$('img[alt="MAHINDRA LOGISTICS LTD"]').removeAttr("src");
$(document).ready(function() {
$('img[alt="MAHINDRA LOGISTICS LTD"]').attr('src',"/theme/default/frontpage/images/Mahinda_logistics.png");
document.getElementById("logo").src = "/theme/default/frontpage/images/Mahinda_logistics.png";
$('img[alt="MAHINDRA LOGISTICS LTD"]').attr('height','40');
$('img[alt="MAHINDRA LOGISTICS LTD"]').removeAttr("style");
$('img[alt="MAHINDRA LOGISTICS LTD"]').attr('style','max-width: 150px');
});
$("div #company-name-full").children('a.pt-0.tipsy_tag[href="https://iprism.mahindralogistics.com/"]').hide();

//ends





