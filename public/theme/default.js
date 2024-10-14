// LogiFreight changes starts

var elms = document.querySelectorAll("[id='search_submit']");
for(var i = 0; i < elms.length; i++)
  if(elms != undefined) {
  elms[i].value="Search";
}

$('img[alt="Powered by shipX"]').removeAttr("src");
$('img[alt="Powered by shipX"]').attr('src', '/theme/default/frontpage/images/poweredby.png');
$('img[alt="On Hold"]').removeAttr("src");
$('img[alt="On Hold"]').attr('src', '/theme/default/frontpage/images/lock_button.png');
$('img[alt="MAHINDRA LOGISTICS LTD"]').removeAttr("src");
$('img[alt="MAHINDRA LOGISTICS LTD"]').attr('src',"/theme/default/frontpage/images/Mahinda_logistics.png");
$('img[alt="MAHINDRA LOGISTICS LTD"]').attr('height','40');
$('img[alt="MAHINDRA LOGISTICS LTD"]').removeAttr("style");
$('img[alt="MAHINDRA LOGISTICS LTD"]').attr('style','max-width: 150px');
$('img[alt="ShipX"]').removeAttr("src");
$('img[alt="ShipX"]').attr('src',"/theme/default/frontpage/images/Mahinda_logistics.png");
$('img[alt="ShipX"]').attr('height','40');
$('img[alt="ShipX"]').removeAttr("style");
$('img[alt="ShipX"]').attr('style','max-width: 150px');

$('#powered_by').next().append('&nbsp;&nbsp;<a href="https://iprism.mahindralogistics.com/" class="pt-0 tipsy_tag" target="blank" original-title="For application support and queries submit ticket"><img src="/theme/default/iPrismlogo.png" alt="" style="height:40px"/><span style="color: #000000; font-size: 12px"><b>&nbsp;&nbsp;&nbsp;Log Support Ticket</b></span></a>')
$("div #company-name-full").children('a.pt-0.tipsy_tag[href="https://iprism.mahindralogistics.com/"]').hide(); 
//ends
//CSV
//$("#file_upload_action option[value='Import Service Lane CSV']").remove();
$("#file_upload_action option[value='Import Freight Charges CSV']").remove();
$("#file_upload_action").trigger("chosen:updated");
//////
$('head').append("<link href='https://fonts.googleapis.com/css?family=Georama' rel='stylesheet'>")
var b = function() {
  let _existing = window.onload;
  window.onload = function() {
    if(typeof _existing == "function") {_existing()}
    $('html,body,a.button span, span.button button,#search_submit, text, button, input,svg text').attr('style', "font-family: Georama !important");
    $('html,body,a.button span, span.button button,#search_submit, text, button, input, svg text').css({"font-stretch": "semi-expanded"})
  }
};
b();
$('link[rel="address bar icon"]').prop("href", '/theme/default/frontpage/images/fav_logo.png')
/////////Cummins Division
$(document).bind('reveal.facebox', function() {
if($('td:contains("CUMMINS") img[alt="Edit Shipper"]').length == 1){
$("#lr_ref2").prop("readonly", true)
}})
//Driver date of birth
$(document).bind('reveal.facebox', function() {
$("#driver_date_of_birth_3i").val('')
$("#driver_date_of_birth_2i").val('')
$("#driver_date_of_birth_1i").val('')
})
$("#driver_date_of_birth_3i").val('')
$("#driver_date_of_birth_2i").val('')
$("#driver_date_of_birth_1i").val('')
/// Planner hide total charge
$("#manifest_lrs_charges").hide()
$("span[class^='lrs_charges_'").hide()
for (let i of $("span[class^='lrs_volume_'")){
  i.innerHTML = i.innerHTML.replace(',',')');
}
// add, hide column and set default value
$(document).bind('reveal.facebox', function() {
$(".contract_index_customer_code").hide()
$(".contract_index_internal_order").show()
//$("#contract_payment_mode option[value='to_bill']").attr("selected", "selected");
$(".contract_index_to_invoice").show()
$(".contract_index_from_invoice").show()
$(".contract_index_customer_name").show()
$(".contract_index_invoice_group").hide()
$(".contract_index_category").hide()
$(".contract_index_addnl_charges_from").hide()
if($("#contract_type").val() == 'customer'){
   $("#contract_is_taxable").prop("checked", true);
   $("#contract_when_to_invoice").val('delivered_with_pod_commercial')
   $("#contract_when_to_invoice").trigger('chosen:updated')
}else if($("#contract_type").val() == 'vendor'){
  $("#contract_when_to_invoice").val('delivered_with_pod')
  $("#contract_when_to_invoice").trigger('chosen:updated')
}
})
///lr list with DO number
$(".transport_order_dos_column").show();
//release fixes
//$("tr:contains('Risk')").hide()
//

//5.1.83 release
$(document).bind('reveal.facebox', function() {
$("h2:contains('Email LR')").parent().find("strong:contains('Print Format:')").hide();
})
///OB Truck
if (window.location.pathname.match('/draft_lrs')!=null){
    //var vehicle = $("td:nth-child(3)").html().split('\n')[2]

    //$("#truck_category_id option:contains('+vehicle+')").attr('selected','selected')
    //$("select#truck_category_id.chosen").hide()
    //$("b:contains('Truck Category')").hide()
    //$("div#truck_category_id_chosen").hide()

    let vehicle = $("td:contains('Vehicle Category')").html().split('\n')[2]
    $("select#truck_category_id option").filter(function() {
      return this.text == vehicle;
    }).attr('selected', 'selected').trigger("chosen:updated").change();
    $(window).bind("load", function()
    {
    //  $("select#truck_category_id.chosen").hide();
      $("b:contains('Truck Category')").hide();
      $("#truck_category_id_chosen").hide();
    });
}

 //Planner Screen Consignment table
	$(document).ajaxStop(function () {
		  $(".lrs_table_consignor_name").hide();
		    $(".lrs_table_consignee_name").hide();
		    });
    $(".lrs_table_purpose").hide();
    $(".transport_order_dos_column").show();
    $(".lrs_table_invoice_number").show();
    $(".lrs_table_inventory_reference_number").show();

// Ticket I638
$(document).ready(function(){
    if($("#contract_type").val() == 'customer'){
        $(".contract_index_internal_order").show()

        var priority_col_idx = $("th:contains('Priority')").index() + 1;
        $("th:nth-child("+priority_col_idx+")").hide();
        $("td:nth-child("+priority_col_idx+")").hide();

        $(".contract_index_invoice_group").hide();
    }
});

